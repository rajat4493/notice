import { serve } from "@hono/node-server";
import { Hono } from "hono";
import { loadConfig } from "./config.js";
import { WikipediaCandidateSource } from "./candidates.js";
import { TtlCache } from "./cache.js";
import { RateLimiter } from "./rateLimit.js";
import { logDiscoverRequest } from "./logger.js";
import { handleDiscover } from "./discoverService.js";
import { DiscoverRequestSchema, type Discovery } from "./schema.js";
import { geocellKey } from "./geo.js";

export function createApp() {
  const config = loadConfig();
  const cache = new TtlCache<Discovery[]>(config.cacheTtlMs);
  const rateLimiter = new RateLimiter(
    config.rateLimitCapacity,
    config.rateLimitRefillPerSecond / 1000,
  );
  const candidateSources = [new WikipediaCandidateSource()];

  const app = new Hono();

  app.get("/health", (c) => c.json({ status: "ok" }));

  app.post("/v1/discover", async (c) => {
    const deviceId = c.req.header("x-notice-device-id") ?? "anonymous";
    if (!rateLimiter.tryConsume(deviceId)) {
      return c.json(
        { status: "error", code: "rate_limited", message: "Slow down a little." },
        429,
      );
    }

    let body: unknown;
    try {
      body = await c.req.json();
    } catch {
      return c.json(
        { status: "error", code: "invalid_json", message: "Malformed request body." },
        400,
      );
    }

    const parsed = DiscoverRequestSchema.safeParse(body);
    if (!parsed.success) {
      return c.json(
        {
          status: "error",
          code: "invalid_request",
          message: parsed.error.issues.map((i) => i.message).join("; "),
        },
        400,
      );
    }

    const start = Date.now();
    try {
      const { response, candidateCount, cacheHit } = await handleDiscover(
        parsed.data,
        { config, candidateSources, cache },
      );

      logDiscoverRequest({
        event: "discover_request",
        geocell: geocellKey({
          latitude: parsed.data.latitude,
          longitude: parsed.data.longitude,
        }),
        interests: parsed.data.interests,
        resultStatus: response.status,
        candidateCount,
        latencyMs: Date.now() - start,
        cacheHit,
      });

      return c.json(response, 200);
    } catch {
      logDiscoverRequest({
        event: "discover_request",
        geocell: geocellKey({
          latitude: parsed.data.latitude,
          longitude: parsed.data.longitude,
        }),
        interests: parsed.data.interests,
        resultStatus: "error",
        candidateCount: 0,
        latencyMs: Date.now() - start,
        cacheHit: false,
        errorCode: "upstream_failure",
      });
      return c.json(
        {
          status: "error",
          code: "upstream_failure",
          message: "Could not produce a discovery right now.",
        },
        502,
      );
    }
  });

  return app;
}

if (process.env.NODE_ENV !== "test" && import.meta.url === `file://${process.argv[1]}`) {
  const config = loadConfig();
  const app = createApp();
  serve({ fetch: app.fetch, port: config.port }, (info) => {
    // eslint-disable-next-line no-console
    console.log(`Notice backend listening on http://localhost:${info.port}`);
    if (!config.openAiApiKey) {
      // eslint-disable-next-line no-console
      console.log("OPENAI_API_KEY not set — running in mock ranking mode.");
    }
  });
}
