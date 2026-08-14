export interface DiscoverLogEntry {
  event: "discover_request";
  geocell: string;
  interests: string[];
  resultStatus: "found" | "none" | "error";
  candidateCount: number;
  latencyMs: number;
  cacheHit: boolean;
  errorCode?: string;
}

/**
 * Structured, privacy-safe logging: coarse geocell only, never raw
 * latitude/longitude, never a device or personal identifier tied to a
 * precise location trail.
 */
export function logDiscoverRequest(entry: DiscoverLogEntry): void {
  // eslint-disable-next-line no-console
  console.log(JSON.stringify({ ts: new Date().toISOString(), ...entry }));
}
