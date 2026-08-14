import { describe, expect, it } from "vitest";
import { attachGeometry, normalizeAndFilter, WikipediaCandidateSource, type Candidate } from "../src/candidates.js";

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

describe("WikipediaCandidateSource — media", () => {
  function fetchImplReturning(thumbnail?: { source: string; width: number; height: number }) {
    return async (url: string | URL) => {
      const urlString = url.toString();
      if (urlString.includes("list=geosearch")) {
        return new Response(
          JSON.stringify({
            query: { geosearch: [{ pageid: 1, title: "Żuraw", lat: 54.3508, lon: 18.6576, dist: 10 }] },
          }),
          { status: 200 },
        );
      }
      // The extract call — assert it asked for pageimages in the same request.
      expect(urlString).toContain("pageimages");
      expect(urlString).toContain("piprop=thumbnail");
      return new Response(
        JSON.stringify({
          query: {
            pages: [
              {
                pageid: 1,
                extract: "A".repeat(100),
                fullurl: "https://en.wikipedia.org/wiki/Gdansk_Crane",
                ...(thumbnail ? { thumbnail } : {}),
              },
            ],
          },
        }),
        { status: 200 },
      );
    };
  }

  it("attaches a real sourced thumbnail as media when Wikipedia returns one, with no extra request", async () => {
    let requestCount = 0;
    const countingFetch = fetchImplReturning({
      source: "https://upload.wikimedia.org/thumb.jpg",
      width: 1200,
      height: 900,
    });
    const fetchImpl = async (...args: Parameters<typeof fetch>) => {
      requestCount += 1;
      return countingFetch(args[0] as string);
    };

    const source = new WikipediaCandidateSource(fetchImpl as typeof fetch);
    const [candidate] = await source.fetchNearby({ latitude: 54.3487, longitude: 18.6531, radiusMeters: 350 });

    expect(requestCount).toBe(2); // geosearch + extracts — unchanged from before this feature
    expect(candidate?.media).toEqual({
      url: "https://upload.wikimedia.org/thumb.jpg",
      width: 1200,
      height: 900,
    });
  });

  it("leaves media undefined when Wikipedia has no thumbnail for the page", async () => {
    const source = new WikipediaCandidateSource(fetchImplReturning(undefined) as unknown as typeof fetch);
    const [candidate] = await source.fetchNearby({ latitude: 54.3487, longitude: 18.6531, radiusMeters: 350 });

    expect(candidate?.media).toBeUndefined();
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
