import { describe, expect, it } from "vitest";
import { rankCandidates, scoreCandidate } from "../src/scoring.js";
import type { ScoringInput } from "../src/scoring.js";

function makeInput(overrides: Partial<ScoringInput> = {}): ScoringInput {
  return {
    id: "wp-1",
    name: "Żuraw",
    latitude: 54.3508,
    longitude: 18.6576,
    category: "architecture",
    evidence: "A".repeat(400),
    sourceTitle: "Gdańsk Crane",
    sourceUrl: "https://en.wikipedia.org/wiki/Gdansk_Crane",
    sourcePublisher: "Wikipedia",
    isLegend: false,
    distanceMeters: 100,
    bearingDegrees: 90,
    ...overrides,
  };
}

describe("scoreCandidate", () => {
  it("excludes candidates already seen by the user", () => {
    const score = scoreCandidate(makeInput({ id: "seen-1" }), {
      interests: ["architecture"],
      excludedIds: new Set(["seen-1"]),
      maxRadiusMeters: 350,
    });
    expect(score).toBe(-Infinity);
  });

  it("scores closer candidates higher, all else equal", () => {
    const near = scoreCandidate(makeInput({ id: "a", distanceMeters: 20 }), {
      interests: ["architecture"],
      excludedIds: new Set(),
      maxRadiusMeters: 350,
    });
    const far = scoreCandidate(makeInput({ id: "b", distanceMeters: 300 }), {
      interests: ["architecture"],
      excludedIds: new Set(),
      maxRadiusMeters: 350,
    });
    expect(near).toBeGreaterThan(far);
  });

  it("scores matching interests higher than non-matching", () => {
    const matching = scoreCandidate(makeInput({ id: "a", category: "architecture" }), {
      interests: ["architecture"],
      excludedIds: new Set(),
      maxRadiusMeters: 350,
    });
    const nonMatching = scoreCandidate(makeInput({ id: "b", category: "dark" }), {
      interests: ["architecture"],
      excludedIds: new Set(),
      maxRadiusMeters: 350,
    });
    expect(matching).toBeGreaterThan(nonMatching);
  });

  it("is deterministic across repeated calls", () => {
    const options = {
      interests: ["architecture"] as const,
      excludedIds: new Set<string>(),
      maxRadiusMeters: 350,
    };
    const input = makeInput();
    const scores = Array.from({ length: 5 }, () =>
      scoreCandidate(input, { ...options, interests: [...options.interests] }),
    );
    expect(new Set(scores).size).toBe(1);
  });
});

describe("rankCandidates", () => {
  it("returns at most topN candidates sorted by score", () => {
    const inputs = [
      makeInput({ id: "a", distanceMeters: 300 }),
      makeInput({ id: "b", distanceMeters: 10 }),
      makeInput({ id: "c", distanceMeters: 150 }),
    ];
    const ranked = rankCandidates(inputs, {
      interests: ["architecture"],
      excludedIds: new Set(),
      maxRadiusMeters: 350,
      topN: 2,
    });
    expect(ranked).toHaveLength(2);
    expect(ranked[0]!.id).toBe("b");
  });
});
