import { describe, expect, it } from "vitest";
import {
  DiscoverRequestSchema,
  DiscoverResponseSchema,
  DiscoverySchema,
} from "../src/schema.js";

describe("schema validation", () => {
  it("accepts a well-formed discover request", () => {
    const result = DiscoverRequestSchema.safeParse({
      latitude: 54.352,
      longitude: 18.646,
      headingDegrees: 74,
      locale: "en-GB",
      interests: ["history", "architecture"],
      excludedDiscoveryIds: ["wd-Q123-history"],
      desiredReadingSeconds: 25,
    });
    expect(result.success).toBe(true);
  });

  it("rejects out-of-range latitude", () => {
    const result = DiscoverRequestSchema.safeParse({
      latitude: 200,
      longitude: 18.646,
      interests: ["history"],
    });
    expect(result.success).toBe(false);
  });

  it("rejects an empty interests array", () => {
    const result = DiscoverRequestSchema.safeParse({
      latitude: 54.352,
      longitude: 18.646,
      interests: [],
    });
    expect(result.success).toBe(false);
  });

  it("defaults locale and desiredReadingSeconds", () => {
    const result = DiscoverRequestSchema.parse({
      latitude: 54.352,
      longitude: 18.646,
      interests: ["history"],
    });
    expect(result.locale).toBe("en-GB");
    expect(result.desiredReadingSeconds).toBe(25);
  });

  it("rejects a discovery with a non-URL source", () => {
    const result = DiscoverySchema.safeParse({
      id: "wp-1",
      category: "history",
      truthLabel: "verified",
      lookInstruction: "Look up",
      title: "Title",
      story: "Story",
      whyItMatters: "Matters",
      distanceMeters: 100,
      bearingDegrees: 90,
      place: { name: "Place", latitude: 54.35, longitude: 18.65 },
      source: { title: "Source", url: "not-a-url", publisher: "Wikipedia" },
      confidence: "high",
    });
    expect(result.success).toBe(false);
  });

  it("validates a found response via the discriminated union", () => {
    const result = DiscoverResponseSchema.safeParse({
      status: "found",
      discovery: {
        id: "wp-1",
        category: "architecture",
        truthLabel: "verified",
        lookInstruction: "Look across the river",
        title: "People once powered that enormous crane",
        story: "Workers walked inside giant wooden wheels.",
        whyItMatters: "It helped Gdańsk grow into a major port.",
        distanceMeters: 170,
        bearingDegrees: 82,
        place: { name: "Żuraw", latitude: 54.3508, longitude: 18.6576 },
        source: {
          title: "Żuraw crane",
          url: "https://en.wikipedia.org/wiki/Gdansk_Crane",
          publisher: "Wikipedia",
        },
        confidence: "high",
      },
    });
    expect(result.success).toBe(true);
  });

  it("validates a none response", () => {
    const result = DiscoverResponseSchema.safeParse({
      status: "none",
      retryAfterMeters: 120,
      message: "Nothing nearby is good enough yet. Keep walking.",
    });
    expect(result.success).toBe(true);
  });
});
