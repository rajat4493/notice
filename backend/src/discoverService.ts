import type { Config } from "./config.js";
import {
  attachGeometry,
  normalizeAndFilter,
  type Candidate,
  type CandidateSource,
  type ScoredCandidate,
} from "./candidates.js";
import { rankCandidates } from "./scoring.js";
import { rankWithModel } from "./openai.js";
import { TtlCache, discoveryCacheKey } from "./cache.js";
import { geocellKey } from "./geo.js";
import {
  DiscoverySchema,
  type AreaFact,
  type Category,
  type Discovery,
  type DiscoverRequest,
  type DiscoverResponse,
} from "./schema.js";

export interface DiscoverServiceDeps {
  config: Config;
  candidateSources: CandidateSource[];
  cache: TtlCache<Discovery[]>;
  fetchImpl?: typeof fetch;
}

const NONE_MESSAGES = ["Nothing nearby is good enough yet. Keep walking."];

export async function handleDiscover(
  request: DiscoverRequest,
  deps: DiscoverServiceDeps,
): Promise<{ response: DiscoverResponse; candidateCount: number; cacheHit: boolean }> {
  const origin = { latitude: request.latitude, longitude: request.longitude };
  const cell = geocellKey(origin);
  const cacheKey = discoveryCacheKey(cell, request.interests);

  const cached = deps.cache.get(cacheKey);
  const excluded = new Set(request.excludedDiscoveryIds);

  const usableCached = cached?.filter((d) => !excluded.has(d.id)) ?? [];
  if (usableCached.length > 0) {
    return {
      response: { status: "found", discovery: usableCached[0]! },
      candidateCount: usableCached.length,
      cacheHit: true,
    };
  }

  // Fetch once at the wide radius — covers both the tight "worth
  // interrupting you" search below and the areaFact fallback if that tight
  // search comes up empty, so the empty-state path never pays for two
  // sequential network round trips to the same source (it used to: a tight
  // fetch that came back empty, then a second wide fetch just for the
  // areaFact — a real, measured latency bug, not just a theoretical one).
  const rawCandidates: Candidate[] = [];
  for (const source of deps.candidateSources) {
    try {
      const found = await source.fetchNearby({
        latitude: origin.latitude,
        longitude: origin.longitude,
        radiusMeters: WIDE_AREA_FACT_RADIUS_METERS,
      });
      rawCandidates.push(...found);
    } catch {
      // A single failing source should not fail the whole request; try the
      // others and fall through to "none" if everything fails.
    }
  }

  const withGeometry = attachGeometry(normalizeAndFilter(rawCandidates), origin);

  // The "worth interrupting you" set is a hard cutoff at the real
  // interruption radius, taken from the same already-fetched wide set —
  // never widened, so the interruption bar itself is unchanged.
  const withinInterruptionRadius = withGeometry.filter(
    (candidate) => candidate.distanceMeters <= deps.config.searchRadiusMeters,
  );

  const ranked = rankCandidates(withinInterruptionRadius, {
    interests: request.interests,
    excludedIds: excluded,
    maxRadiusMeters: deps.config.searchRadiusMeters,
    topN: deps.config.topCandidatesForModel,
  });

  if (ranked.length === 0) {
    // Nothing worth interrupting for, but that doesn't mean there's nothing
    // sourced *anywhere* nearby to mention — reuse the wide fetch above
    // (no extra network call) to find the single nearest thing for the
    // areaFact aside, since an honest "nothing" and "we didn't even look
    // further" read very differently to the user.
    const nearest = nearestCandidate(withGeometry);
    return {
      response: noneResponse(nearest),
      candidateCount: 0,
      cacheHit: false,
    };
  }

  // Fast path: when the closest candidate is an obvious, strong match —
  // near, matches an interest, and has substantial sourced evidence — skip
  // the AI-writing round trip entirely and serve a templated write-up
  // straight from the source text. This is the single biggest lever on
  // response time (the AI call, plus its network hop, is most of total
  // latency), traded against a plainer, non-AI-polished voice for exactly
  // these obvious cases. Anything less clear-cut still goes through the
  // full model ranking/writing path below.
  const top = ranked[0]!;
  if (isObviousStrongMatch(top, request.interests)) {
    const templated = DiscoverySchema.safeParse(templatedDiscovery(top));
    if (templated.success) {
      deps.cache.set(cacheKey, [templated.data]);
      return {
        response: { status: "found", discovery: templated.data },
        candidateCount: ranked.length,
        cacheHit: false,
      };
    }
    // Falls through to the full model path below if templating somehow
    // produced something the schema rejects (e.g. an overlong sentence).
  }

  const selection = await rankWithModel(
    ranked,
    {
      interests: request.interests,
      desiredReadingSeconds: request.desiredReadingSeconds,
      locale: request.locale,
    },
    {
      apiKey: deps.config.openAiApiKey,
      model: deps.config.openAiModel,
      fetchImpl: deps.fetchImpl,
    },
  );

  if (!selection.selectedCandidateId) {
    return {
      response: noneResponse(ranked[0]),
      candidateCount: ranked.length,
      cacheHit: false,
    };
  }

  const chosen = ranked.find((c) => c.id === selection.selectedCandidateId);
  if (!chosen) {
    // The model referenced an id we never offered it — treat as no result
    // rather than trusting anything it invented.
    return {
      response: noneResponse(ranked[0]),
      candidateCount: ranked.length,
      cacheHit: false,
    };
  }

  const discoveryCandidate = {
    id: chosen.id,
    category: selection.category ?? chosen.category,
    truthLabel: selection.truthLabel ?? (chosen.isLegend ? "legend" : "verified"),
    lookInstruction: selection.lookInstruction ?? `Look toward ${chosen.name}`,
    title: selection.title ?? chosen.name,
    story: selection.story ?? chosen.evidence.slice(0, 300),
    whyItMatters: selection.whyItMatters ?? "It shaped this corner of the city.",
    more: selection.more,
    distanceMeters: chosen.distanceMeters,
    bearingDegrees: chosen.bearingDegrees,
    place: {
      name: chosen.name,
      latitude: chosen.latitude,
      longitude: chosen.longitude,
    },
    source: {
      title: chosen.sourceTitle,
      url: chosen.sourceUrl,
      publisher: chosen.sourcePublisher,
    },
    confidence: selection.confidence ?? "medium",
    media: chosen.media,
  };

  const parsedDiscovery = DiscoverySchema.safeParse(discoveryCandidate);
  if (!parsedDiscovery.success) {
    return {
      response: noneResponse(ranked[0]),
      candidateCount: ranked.length,
      cacheHit: false,
    };
  }

  deps.cache.set(cacheKey, [parsedDiscovery.data]);

  return {
    response: { status: "found", discovery: parsedDiscovery.data },
    candidateCount: ranked.length,
    cacheHit: false,
  };
}

/**
 * The "nothing worth interrupting you for" response. When a nearby candidate
 * with real, sourced evidence existed but didn't clear the interruption bar
 * (rather than there being genuinely nothing indexed nearby), attaches it as
 * a quiet `areaFact` aside — something to read while still moving, not a
 * discovery, so the "one interruption, or honest silence" principle holds.
 */
function noneResponse(fallback?: ScoredCandidate): DiscoverResponse {
  return {
    status: "none",
    retryAfterMeters: 120,
    message: NONE_MESSAGES[0]!,
    areaFact: fallback ? toAreaFact(fallback) : undefined,
  };
}

const WIDE_AREA_FACT_RADIUS_METERS = 5000;

/** Nearest candidate in an already-fetched set, for the areaFact fallback. */
function nearestCandidate(
  candidates: Array<Candidate & { distanceMeters: number; bearingDegrees: number }>,
): ScoredCandidate | undefined {
  if (candidates.length === 0) return undefined;
  const nearest = candidates.reduce((closest, candidate) =>
    candidate.distanceMeters < closest.distanceMeters ? candidate : closest,
  );
  return { ...nearest, score: 0 };
}

function toAreaFact(candidate: ScoredCandidate): AreaFact {
  return {
    text: `${candidate.name} — ${firstSentences(candidate.evidence, 2)}`,
    sourceTitle: candidate.sourceTitle,
    sourceUrl: candidate.sourceUrl,
    sourcePublisher: candidate.sourcePublisher,
  };
}

function firstSentences(text: string, count: number): string {
  const sentences = text.match(/[^.!?]+[.!?]+/g) ?? [text];
  return sentences.slice(0, count).join(" ").trim();
}

const FAST_PATH_MAX_DISTANCE_METERS = 60;
const FAST_PATH_MIN_EVIDENCE_LENGTH = 300;

/** Deliberately conservative: only the clearest cases skip the AI's judgment. */
function isObviousStrongMatch(candidate: ScoredCandidate, interests: Category[]): boolean {
  return (
    candidate.distanceMeters <= FAST_PATH_MAX_DISTANCE_METERS &&
    interests.includes(candidate.category) &&
    candidate.evidence.length >= FAST_PATH_MIN_EVIDENCE_LENGTH &&
    candidate.sourcePublisher.toLowerCase().includes("wikipedia")
  );
}

/**
 * Builds a Discovery straight from a candidate's own sourced evidence, with
 * no AI rewriting step — the same shape/quality bar as mock mode's
 * fallback (see `mockSelection` in openai.ts), reused here for real
 * fast-path traffic. Field lengths are defensively clamped to the schema's
 * own limits since, unlike the model's structured output, nothing has
 * already validated them.
 */
function templatedDiscovery(candidate: ScoredCandidate): unknown {
  return {
    id: candidate.id,
    category: candidate.category,
    truthLabel: candidate.isLegend ? "legend" : "verified",
    lookInstruction: `Look toward ${candidate.name}`.slice(0, 120),
    title: candidate.name.slice(0, 160),
    story: firstSentences(candidate.evidence, 2).slice(0, 400),
    whyItMatters: (firstSentences(candidate.evidence, 1) || "It shaped this corner of the city.").slice(0, 300),
    more: candidate.evidence.slice(0, 600),
    distanceMeters: candidate.distanceMeters,
    bearingDegrees: candidate.bearingDegrees,
    place: {
      name: candidate.name,
      latitude: candidate.latitude,
      longitude: candidate.longitude,
    },
    source: {
      title: candidate.sourceTitle,
      url: candidate.sourceUrl,
      publisher: candidate.sourcePublisher,
    },
    confidence: candidate.distanceMeters < 150 ? "high" : "medium",
    media: candidate.media,
  };
}
