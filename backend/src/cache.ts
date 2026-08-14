export interface CacheEntry<T> {
  value: T;
  expiresAt: number;
}

/**
 * Minimal in-memory TTL cache keyed by geocell + interest set. Deliberately
 * process-local (no external store) to keep hosting portable; a real
 * deployment can swap this for KV/Redis behind the same interface without
 * touching callers.
 */
export class TtlCache<T> {
  private readonly store = new Map<string, CacheEntry<T>>();

  constructor(private readonly ttlMs: number) {}

  get(key: string): T | undefined {
    const entry = this.store.get(key);
    if (!entry) return undefined;
    if (entry.expiresAt < Date.now()) {
      this.store.delete(key);
      return undefined;
    }
    return entry.value;
  }

  set(key: string, value: T): void {
    this.store.set(key, { value, expiresAt: Date.now() + this.ttlMs });
  }

  get size(): number {
    return this.store.size;
  }
}

export function discoveryCacheKey(
  geocell: string,
  interests: string[],
): string {
  return `${geocell}|${[...interests].sort().join(",")}`;
}
