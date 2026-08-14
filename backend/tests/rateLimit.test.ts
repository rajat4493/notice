import { describe, expect, it } from "vitest";
import { RateLimiter } from "../src/rateLimit.js";

describe("RateLimiter", () => {
  it("allows requests up to capacity then blocks", () => {
    const limiter = new RateLimiter(3, 0);
    expect(limiter.tryConsume("device-1")).toBe(true);
    expect(limiter.tryConsume("device-1")).toBe(true);
    expect(limiter.tryConsume("device-1")).toBe(true);
    expect(limiter.tryConsume("device-1")).toBe(false);
  });

  it("tracks buckets independently per device", () => {
    const limiter = new RateLimiter(1, 0);
    expect(limiter.tryConsume("device-a")).toBe(true);
    expect(limiter.tryConsume("device-b")).toBe(true);
    expect(limiter.tryConsume("device-a")).toBe(false);
  });

  it("refills over time", async () => {
    const limiter = new RateLimiter(1, 1); // 1 token/ms
    expect(limiter.tryConsume("device-1")).toBe(true);
    expect(limiter.tryConsume("device-1")).toBe(false);
    await new Promise((resolve) => setTimeout(resolve, 5));
    expect(limiter.tryConsume("device-1")).toBe(true);
  });
});
