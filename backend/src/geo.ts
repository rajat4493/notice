const EARTH_RADIUS_METERS = 6_371_000;

export function toRadians(degrees: number): number {
  return (degrees * Math.PI) / 180;
}

export function toDegrees(radians: number): number {
  return (radians * 180) / Math.PI;
}

/** Great-circle distance in meters (haversine). */
export function distanceMeters(
  from: { latitude: number; longitude: number },
  to: { latitude: number; longitude: number },
): number {
  const dLat = toRadians(to.latitude - from.latitude);
  const dLon = toRadians(to.longitude - from.longitude);
  const lat1 = toRadians(from.latitude);
  const lat2 = toRadians(to.latitude);

  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(lat1) * Math.cos(lat2) * Math.sin(dLon / 2) ** 2;
  const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
  return EARTH_RADIUS_METERS * c;
}

/** Initial compass bearing in degrees [0, 360) from `from` to `to`. */
export function bearingDegrees(
  from: { latitude: number; longitude: number },
  to: { latitude: number; longitude: number },
): number {
  const lat1 = toRadians(from.latitude);
  const lat2 = toRadians(to.latitude);
  const dLon = toRadians(to.longitude - from.longitude);

  const y = Math.sin(dLon) * Math.cos(lat2);
  const x =
    Math.cos(lat1) * Math.sin(lat2) -
    Math.sin(lat1) * Math.cos(lat2) * Math.cos(dLon);
  const theta = Math.atan2(y, x);
  return (toDegrees(theta) + 360) % 360;
}

/**
 * Rounds coordinates to a coarse "geocell" precision for privacy-preserving
 * candidate search and caching. ~4 decimal places is ~11m; we intentionally
 * round further (3 decimals, ~111m) so raw movement trails cannot be
 * reconstructed from cache keys or logs.
 */
export function roundToGeocell(
  point: { latitude: number; longitude: number },
  precision = 3,
): { latitude: number; longitude: number } {
  const factor = 10 ** precision;
  return {
    latitude: Math.round(point.latitude * factor) / factor,
    longitude: Math.round(point.longitude * factor) / factor,
  };
}

export function geocellKey(
  point: { latitude: number; longitude: number },
  precision = 3,
): string {
  const rounded = roundToGeocell(point, precision);
  return `${rounded.latitude.toFixed(precision)},${rounded.longitude.toFixed(precision)}`;
}
