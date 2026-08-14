import { describe, expect, it, vi } from "vitest";
import { logDiscoverRequest } from "../src/logger.js";

describe("logDiscoverRequest", () => {
  it("logs only a coarse geocell string, never raw latitude/longitude fields", () => {
    const spy = vi.spyOn(console, "log").mockImplementation(() => {});

    logDiscoverRequest({
      event: "discover_request",
      geocell: "54.352,18.647",
      interests: ["architecture"],
      resultStatus: "found",
      candidateCount: 3,
      latencyMs: 120,
      cacheHit: false,
    });

    expect(spy).toHaveBeenCalledTimes(1);
    const logged = JSON.parse(spy.mock.calls[0]![0] as string);
    expect(logged).not.toHaveProperty("latitude");
    expect(logged).not.toHaveProperty("longitude");
    expect(logged).not.toHaveProperty("deviceId");
    expect(logged.geocell).toBe("54.352,18.647");

    spy.mockRestore();
  });
});
