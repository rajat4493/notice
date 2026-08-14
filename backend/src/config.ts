export interface Config {
  port: number;
  openAiApiKey: string | undefined;
  openAiModel: string;
  searchRadiusMeters: number;
  topCandidatesForModel: number;
  cacheTtlMs: number;
  rateLimitCapacity: number;
  rateLimitRefillPerSecond: number;
}

export function loadConfig(env: NodeJS.ProcessEnv = process.env): Config {
  return {
    port: Number(env.PORT ?? 8787),
    openAiApiKey: env.OPENAI_API_KEY?.trim() || undefined,
    // Fast, cost-conscious current model as of this writing; overridable
    // without any code change if OpenAI ships a better default later.
    openAiModel: env.OPENAI_MODEL?.trim() || "gpt-5-mini",
    searchRadiusMeters: Number(env.SEARCH_RADIUS_METERS ?? 350),
    topCandidatesForModel: Number(env.TOP_CANDIDATES_FOR_MODEL ?? 6),
    cacheTtlMs: Number(env.CACHE_TTL_MS ?? 10 * 60 * 1000),
    rateLimitCapacity: Number(env.RATE_LIMIT_CAPACITY ?? 20),
    rateLimitRefillPerSecond: Number(env.RATE_LIMIT_REFILL_PER_SECOND ?? 0.05),
  };
}
