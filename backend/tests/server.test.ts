import { describe, expect, it } from "vitest";
import { createApp } from "../src/server.js";

describe("server routes", () => {
  it("GET /health returns ok", async () => {
    const app = createApp();
    const res = await app.request("/health");
    expect(res.status).toBe(200);
    expect(await res.json()).toEqual({ status: "ok" });
  });

  it("POST /v1/discover rejects an invalid body with 400", async () => {
    const app = createApp();
    const res = await app.request("/v1/discover", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ latitude: 999, longitude: 18.6, interests: ["history"] }),
    });
    expect(res.status).toBe(400);
    const body = (await res.json()) as { status: string };
    expect(body.status).toBe("error");
  });

  it("POST /v1/discover in mock mode returns a typed found/none response for a Gdańsk coordinate", async () => {
    const app = createApp();
    const res = await app.request("/v1/discover", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        latitude: 54.3487,
        longitude: 18.6531,
        interests: ["history", "architecture", "strange"],
      }),
    });
    expect(res.status).toBe(200);
    const body = (await res.json()) as { status: string };
    expect(["found", "none"]).toContain(body.status);
  }, 15000);
});
