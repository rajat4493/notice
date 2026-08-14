interface Bucket {
  tokens: number;
  lastRefill: number;
}

/**
 * Simple in-memory token-bucket limiter keyed by a rotated/hashed per-device
 * identifier the client supplies (never an Apple ID or advertising ID).
 * No account is required.
 */
export class RateLimiter {
  private readonly buckets = new Map<string, Bucket>();

  constructor(
    private readonly capacity: number,
    private readonly refillPerMs: number,
  ) {}

  /** Returns true if the request is allowed and consumes one token. */
  tryConsume(key: string): boolean {
    const now = Date.now();
    const bucket = this.buckets.get(key) ?? {
      tokens: this.capacity,
      lastRefill: now,
    };

    const elapsed = now - bucket.lastRefill;
    const refilled = Math.min(
      this.capacity,
      bucket.tokens + elapsed * this.refillPerMs,
    );

    if (refilled < 1) {
      this.buckets.set(key, { tokens: refilled, lastRefill: now });
      return false;
    }

    this.buckets.set(key, { tokens: refilled - 1, lastRefill: now });
    return true;
  }
}
