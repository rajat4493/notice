import { describe, expect, it } from "vitest";
import { bearingDegrees, distanceMeters, geocellKey, roundToGeocell } from "../src/geo.js";

describe("geo", () => {
  it("computes zero distance for identical points", () => {
    const p = { latitude: 54.352, longitude: 18.646 };
    expect(distanceMeters(p, p)).toBeCloseTo(0, 5);
  });

  it("computes a known distance within tolerance", () => {
    // Gdańsk Main Town Hall to Żuraw crane, roughly ~450m apart.
    const townHall = { latitude: 54.3487, longitude: 18.6531 };
    const zuraw = { latitude: 54.3508, longitude: 18.6576 };
    const d = distanceMeters(townHall, zuraw);
    expect(d).toBeGreaterThan(200);
    expect(d).toBeLessThan(700);
  });

  it("computes bearing due east as ~90 degrees", () => {
    const from = { latitude: 54.35, longitude: 18.65 };
    const to = { latitude: 54.35, longitude: 18.66 };
    const bearing = bearingDegrees(from, to);
    expect(bearing).toBeGreaterThan(80);
    expect(bearing).toBeLessThan(100);
  });

  it("computes bearing due north as ~0 degrees", () => {
    const from = { latitude: 54.35, longitude: 18.65 };
    const to = { latitude: 54.36, longitude: 18.65 };
    const bearing = bearingDegrees(from, to);
    expect(bearing).toBeLessThan(5);
  });

  it("rounds coordinates to a coarse geocell that cannot reconstruct exact movement", () => {
    const rounded = roundToGeocell({ latitude: 54.352123, longitude: 18.646987 }, 3);
    expect(rounded).toEqual({ latitude: 54.352, longitude: 18.647 });
  });

  it("produces a stable geocell key regardless of tiny jitter within the same cell", () => {
    const a = geocellKey({ latitude: 54.35201, longitude: 18.64699 });
    const b = geocellKey({ latitude: 54.35204, longitude: 18.64702 });
    expect(a).toBe(b);
  });
});
