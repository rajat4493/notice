import { describe, expect, it } from "vitest";
import { rankWithModel } from "../src/openai.js";
import type { ScoredCandidate } from "../src/candidates.js";

const candidate: ScoredCandidate = {
  id: "wp-1",
  name: "Test Place",
  latitude: 54.35,
  longitude: 18.65,
  category: "history",
  evidence: "A".repeat(200),
  sourceTitle: "Test Place",
  sourceUrl: "https://en.wikipedia.org/wiki/Test",
  sourcePublisher: "Wikipedia",
  isLegend: false,
  distanceMeters: 50,
  bearingDegrees: 90,
  score: 1,
};

const context = { interests: ["history"], desiredReadingSeconds: 25, locale: "en-GB" };

function readRequestBody(call: unknown): Record<string, unknown> {
  const [, init] = call as [string, { body: string }];
  return JSON.parse(init.body) as Record<string, unknown>;
}

describe("rankWithModel — request shape", () => {
  it("sends every schema property in 'required', matching OpenAI strict-mode's constraint", async () => {
    let capturedBody: Record<string, unknown> | undefined;
    const fetchImpl = async (...args: unknown[]) => {
      capturedBody = readRequestBody(args);
      return new Response(
        JSON.stringify({ output_text: JSON.stringify({ selectedCandidateId: null }) }),
        { status: 200 },
      );
    };

    await rankWithModel([candidate], context, {
      apiKey: "test-key",
      model: "gpt-5-mini",
      fetchImpl: fetchImpl as typeof fetch,
    });

    const schema = (capturedBody?.text as any).format.schema;
    const propertyNames = Object.keys(schema.properties);
    expect(new Set(schema.required)).toEqual(new Set(propertyNames));
  });

  it("includes reasoning.effort by default", async () => {
    let capturedBody: Record<string, unknown> | undefined;
    const fetchImpl = async (...args: unknown[]) => {
      capturedBody = readRequestBody(args);
      return new Response(
        JSON.stringify({ output_text: JSON.stringify({ selectedCandidateId: null }) }),
        { status: 200 },
      );
    };

    await rankWithModel([candidate], context, {
      apiKey: "test-key",
      model: "gpt-5-mini",
      fetchImpl: fetchImpl as typeof fetch,
    });

    expect(capturedBody?.reasoning).toEqual({ effort: "minimal" });
  });

  it("retries without reasoning.effort if the model rejects it as unsupported, and succeeds", async () => {
    const bodies: Record<string, unknown>[] = [];
    let callCount = 0;
    const fetchImpl = async (...args: unknown[]) => {
      callCount += 1;
      const body = readRequestBody(args);
      bodies.push(body);
      if ("reasoning" in body) {
        return new Response(
          JSON.stringify({
            error: { message: "Unsupported parameter", param: "reasoning.effort" },
          }),
          { status: 400 },
        );
      }
      return new Response(
        JSON.stringify({ output_text: JSON.stringify({ selectedCandidateId: candidate.id }) }),
        { status: 200 },
      );
    };

    const result = await rankWithModel([candidate], context, {
      apiKey: "test-key",
      model: "gpt-4o-mini",
      fetchImpl: fetchImpl as typeof fetch,
    });

    expect(callCount).toBe(2);
    expect(bodies[0]).toHaveProperty("reasoning");
    expect(bodies[1]).not.toHaveProperty("reasoning");
    expect(result.selectedCandidateId).toBe(candidate.id);
  });
});
