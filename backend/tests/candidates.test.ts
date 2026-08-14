import { describe, expect, it } from "vitest";
import { attachGeometry, normalizeAndFilter, type Candidate } from "../src/candidates.js";

function makeCandidate(overrides: Partial<Candidate> = {}): Candidate {
  return {
    id: "wp-1",
    name: "Żuraw",
    latitude: 54.3508,
    longitude: 18.6576,
    category: "architecture",
    evidence:
      "The Gdańsk Crane is a historic port crane, one of the city's most recognizable landmarks, used for loading cargo and mounting masts.",
    sourceTitle: "Gdańsk Crane",
    sourceUrl: "https://en.wikipedia.org/wiki/Gdansk_Crane",
    sourcePublisher: "Wikipedia",
    isLegend: false,
    ...overrides,
  };
}

describe("normalizeAndFilter", () => {
  it("drops candidates with insufficient evidence", () => {
    const result = normalizeAndFilter([makeCandidate({ evidence: "Too short." })]);
    expect(result).toHaveLength(0);
  });

  it("drops candidates with a missing or invalid source URL", () => {
    const result = normalizeAndFilter([makeCandidate({ sourceUrl: "not-a-url" })]);
    expect(result).toHaveLength(0);
  });

  it("keeps well-formed candidates", () => {
    const result = normalizeAndFilter([makeCandidate()]);
    expect(result).toHaveLength(1);
  });

  it("deduplicates by id", () => {
    const result = normalizeAndFilter([makeCandidate(), makeCandidate()]);
    expect(result).toHaveLength(1);
  });
});

describe("attachGeometry", () => {
  it("computes distance and bearing from the origin, not from the model", () => {
    const origin = { latitude: 54.3487, longitude: 18.6531 };
    const [withGeometry] = attachGeometry([makeCandidate()], origin);
    expect(withGeometry).toBeDefined();
    expect(withGeometry!.distanceMeters).toBeGreaterThan(0);
    expect(withGeometry!.bearingDegrees).toBeGreaterThanOrEqual(0);
    expect(withGeometry!.bearingDegrees).toBeLessThan(360);
  });
});
