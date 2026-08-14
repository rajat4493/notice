import CoreLocation
import Foundation

/// A single location fix, decoupled from `CLLocation` so mocks don't need
/// CoreLocation at all.
struct LocationFix: Equatable, Sendable {
    let latitude: Double
    let longitude: Double
    let timestamp: Date
    let horizontalAccuracy: Double

    func distance(to other: LocationFix) -> Double {
        let location = CLLocation(latitude: latitude, longitude: longitude)
        let otherLocation = CLLocation(latitude: other.latitude, longitude: other.longitude)
        return location.distance(from: otherLocation)
    }
}

/// A single heading sample, decoupled from `CLHeading`.
struct HeadingFix: Equatable, Sendable {
    let trueHeadingDegrees: Double
    let headingAccuracyDegrees: Double
    let timestamp: Date
}

/// Mirrors `CLAuthorizationStatus` with a smaller, app-relevant surface.
enum LocationAuthorization: Equatable, Sendable {
    case notDetermined
    case whenInUseAuthorized
    case denied
    case restricted

    init(_ status: CLAuthorizationStatus) {
        switch status {
        case .authorizedWhenInUse, .authorizedAlways:
            self = .whenInUseAuthorized
        case .denied:
            self = .denied
        case .restricted:
            self = .restricted
        case .notDetermined:
            fallthrough
        @unknown default:
            self = .notDetermined
        }
    }
}

/// Abstraction over CoreLocation so the walk engine, previews, and tests
/// never depend on `CLLocationManager` directly.
///
/// Manual testing with real Xcode Simulator: Simulator has no real GPS, so
/// to exercise `CoreLocationProvider` end to end, use
/// Debug > Location > Custom Location… in Simulator, or feed it a `.gpx`
/// route (Xcode scheme > Options > Default Location, or drag a `.gpx` file
/// onto the simulator). A sample walking route around Gdańsk's old town is
/// provided at `Resources/GdanskWalk.gpx` for this purpose. For automated
/// tests and previews, prefer `MockLocationProvider` instead, which needs
/// no simulator location plumbing at all.
protocol LocationProviding: AnyObject, Sendable {
    var authorizationStatus: LocationAuthorization { get }

    func requestWhenInUseAuthorization()
    func startUpdating()
    func stopUpdating()

    /// Async stream of location fixes. Multiple calls may return independent
    /// streams; consumers should hold onto one iterator for the app's
    /// lifetime of interest.
    func locationUpdates() -> AsyncStream<LocationFix>

    /// Async stream of heading fixes (raw, unsmoothed).
    func headingUpdates() -> AsyncStream<HeadingFix>

    // MARK: - Background noticing (opt-in only, see BackgroundDiscoveryMonitor)

    /// Requests the upgrade from "When In Use" to "Always" authorization.
    /// Only ever called after the user explicitly opts in to Background
    /// Noticing in Settings — never as part of core onboarding.
    func requestAlwaysAuthorization()

    /// Starts Significant Location Change monitoring: coarse, cell-tower-based
    /// wake-ups (roughly every 500m-3km of movement) that work even if the
    /// app is suspended or terminated, at a fraction of the battery cost of
    /// continuous GPS. Fixes arrive through the same `locationUpdates()`
    /// stream as regular updates. Deliberately not continuous background
    /// tracking — see `BackgroundDiscoveryMonitor`'s doc comment for why.
    func startMonitoringSignificantLocationChanges()

    /// Stops Significant Location Change monitoring. Called immediately when
    /// the user turns Background Noticing off.
    func stopMonitoringSignificantLocationChanges()
}
