import type { Category } from "./schema.js";
import type { Candidate, ScoredCandidate } from "./candidates.js";

export interface ScoringInput extends Candidate {
  distanceMeters: number;
  bearingDegrees: number;
}

/**
 * Deterministic scoring over proximity, category match, evidence richness,
 * novelty (not recently excluded), and source quality. The model never sees
 * or influences this score; it only ranks among the top candidates we send.
 */
export function scoreCandidate(
  candidate: ScoringInput,
  options: {
    interests: Category[];
    excludedIds: Set<string>;
    maxRadiusMeters: number;
  },
): number {
  if (options.excludedIds.has(candidate.id)) return -Infinity;

  const proximityScore =
    1 - Math.min(candidate.distanceMeters / options.maxRadiusMeters, 1);

  const categoryScore = options.interests.includes(candidate.category)
    ? 1
    : 0.2;

  const evidenceScore = Math.min(candidate.evidence.length / 600, 1);

  const sourceScore = candidate.sourcePublisher
    .toLowerCase()
    .includes("wikipedia")
    ? 0.9
    : 0.6;

  const noveltyScore = 1; // already excludes seen ids via excludedIds gate above

  return (
    proximityScore * 0.35 +
    categoryScore * 0.3 +
    evidenceScore * 0.15 +
    sourceScore * 0.1 +
    noveltyScore * 0.1
  );
}

export function rankCandidates(
  candidates: ScoringInput[],
  options: {
    interests: Category[];
    excludedIds: Set<string>;
    maxRadiusMeters: number;
    topN: number;
  },
): ScoredCandidate[] {
  return candidates
    .map((candidate) => ({
      ...candidate,
      score: scoreCandidate(candidate, options),
    }))
    .filter((candidate) => candidate.score > -Infinity)
    .sort((a, b) => b.score - a.score)
    .slice(0, options.topN);
}
