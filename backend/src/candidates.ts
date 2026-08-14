import type { Category } from "./schema.js";
import { bearingDegrees, distanceMeters } from "./geo.js";

export interface CandidateMedia {
  url: string;
  width: number;
  height: number;
}

export interface Candidate {
  /** Stable, source-derived id, e.g. "wd-Q123-history". Never model-generated. */
  id: string;
  name: string;
  latitude: number;
  longitude: number;
  category: Category;
  evidence: string;
  sourceTitle: string;
  sourceUrl: string;
  sourcePublisher: string;
  /** True for folklore/legend entries; the model must not upgrade these to "verified". */
  isLegend: boolean;
  /**
   * A real, sourced thumbnail, when the source happened to have one — never
   * fabricated, never AI-generated. Optional: most candidates won't have
   * one, and that's fine (the client falls back to its branded placeholder).
   */
  media?: CandidateMedia;
}

export interface ScoredCandidate extends Candidate {
  distanceMeters: number;
  bearingDegrees: number;
  score: number;
}

export interface CandidateSource {
  name: string;
  fetchNearby(params: {
    latitude: number;
    longitude: number;
    radiusMeters: number;
  }): Promise<Candidate[]>;
}

const WIKIPEDIA_RADIUS_CAP_METERS = 10_000;

interface WikipediaGeoSearchResult {
  pageid: number;
  title: string;
  lat: number;
  lon: number;
  dist: number;
}

interface WikipediaExtractResult {
  extract?: string;
  fullurl?: string;
  thumbnail?: { source: string; width: number; height: number };
}

/** Wikipedia GeoSearch + extracts, used as the primary candidate source. */
export class WikipediaCandidateSource implements CandidateSource {
  name = "wikipedia";

  constructor(
    private readonly fetchImpl: typeof fetch = fetch,
    private readonly locale = "en",
  ) {}

  async fetchNearby(params: {
    latitude: number;
    longitude: number;
    radiusMeters: number;
  }): Promise<Candidate[]> {
    const radius = Math.min(
      Math.max(params.radiusMeters, 10),
      WIKIPEDIA_RADIUS_CAP_METERS,
    );
    const base = `https://${this.locale}.wikipedia.org/w/api.php`;
    const geoUrl = new URL(base);
    geoUrl.search = new URLSearchParams({
      action: "query",
      list: "geosearch",
      gscoord: `${params.latitude}|${params.longitude}`,
      gsradius: String(Math.round(radius)),
      gslimit: "20",
      format: "json",
      formatversion: "2",
    }).toString();

    const geoResponse = await this.fetchImpl(geoUrl.toString(), {
      headers: { "User-Agent": "NoticeApp/1.0 (discovery-backend)" },
    });
    if (!geoResponse.ok) return [];
    const geoJson = (await geoResponse.json()) as {
      query?: { geosearch?: WikipediaGeoSearchResult[] };
    };
    const results = geoJson.query?.geosearch ?? [];
    if (results.length === 0) return [];

    const titles = results.map((r) => r.title);
    const extractUrl = new URL(base);
    extractUrl.search = new URLSearchParams({
      action: "query",
      // "pageimages" is folded into this same request (not a separate
      // call) purely to attach a real, sourced thumbnail when one exists —
      // see `Candidate.media`. Zero additional network round trips.
      prop: "extracts|info|pageimages",
      exintro: "1",
      explaintext: "1",
      inprop: "url",
      piprop: "thumbnail",
      pithumbsize: "1200",
      titles: titles.join("|"),
      format: "json",
      formatversion: "2",
    }).toString();

    const extractResponse = await this.fetchImpl(extractUrl.toString(), {
      headers: { "User-Agent": "NoticeApp/1.0 (discovery-backend)" },
    });
    if (!extractResponse.ok) return [];
    const extractJson = (await extractResponse.json()) as {
      query?: { pages?: Array<{ pageid: number } & WikipediaExtractResult> };
    };
    const pages = extractJson.query?.pages ?? [];
    const extractByPageId = new Map(pages.map((p) => [p.pageid, p]));

    const candidates: Candidate[] = [];
    for (const result of results) {
      const extract = extractByPageId.get(result.pageid);
      const evidence = (extract?.extract ?? "").trim();
      if (evidence.length < 40) continue; // not enough usable evidence
      const thumbnail = extract?.thumbnail;
      candidates.push({
        id: `wp-${result.pageid}`,
        name: result.title,
        latitude: result.lat,
        longitude: result.lon,
        category: guessCategory(evidence),
        evidence: evidence.slice(0, 1200),
        sourceTitle: result.title,
        sourceUrl:
          extract?.fullurl ??
          `https://${this.locale}.wikipedia.org/wiki/${encodeURIComponent(result.title)}`,
        sourcePublisher: "Wikipedia",
        isLegend: /legend|folklore|myth/i.test(evidence),
        media: thumbnail
          ? { url: thumbnail.source, width: thumbnail.width, height: thumbnail.height }
          : undefined,
      });
    }
    return candidates;
  }
}

function guessCategory(evidence: string): Category {
  const text = evidence.toLowerCase();
  if (/(murder|execution|plague|ghost|haunt|curse|tragedy)/.test(text))
    return "dark";
  if (/(architect|facade|façade|tower|gothic|baroque|renaissance|built)/.test(text))
    return "architecture";
  if (/(legend|folklore|myth|strange|unusual|mystery)/.test(text))
    return "strange";
  return "history";
}

export function normalizeAndFilter(candidates: Candidate[]): Candidate[] {
  const seen = new Set<string>();
  const out: Candidate[] = [];
  for (const candidate of candidates) {
    if (seen.has(candidate.id)) continue;
    if (!candidate.evidence || candidate.evidence.trim().length < 40) continue;
    if (!candidate.sourceUrl || !isHttpUrl(candidate.sourceUrl)) continue;
    seen.add(candidate.id);
    out.push(candidate);
  }
  return out;
}

function isHttpUrl(value: string): boolean {
  try {
    const url = new URL(value);
    return url.protocol === "http:" || url.protocol === "https:";
  } catch {
    return false;
  }
}

export function attachGeometry(
  candidates: Candidate[],
  origin: { latitude: number; longitude: number },
): Array<Candidate & { distanceMeters: number; bearingDegrees: number }> {
  return candidates.map((candidate) => ({
    ...candidate,
    distanceMeters: Math.round(
      distanceMeters(origin, {
        latitude: candidate.latitude,
        longitude: candidate.longitude,
      }),
    ),
    bearingDegrees: Math.round(
      bearingDegrees(origin, {
        latitude: candidate.latitude,
        longitude: candidate.longitude,
      }),
    ),
  }));
}
