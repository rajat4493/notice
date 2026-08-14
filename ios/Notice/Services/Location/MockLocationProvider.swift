import Foundation

/// Simulated `LocationProviding` for previews, tests, and demoing the app
/// without real GPS. Feed it coordinates via `simulate(latitude:longitude:)`
/// or `simulateWalk(from:to:steps:)` to drive the walk engine end to end.
final class MockLocationProvider: LocationProviding, @unchecked Sendable {
    private(set) var authorizationStatus: LocationAuthorization
    private var locationContinuations: [UUID: AsyncStream<LocationFix>.Continuation] = [:]
    private var headingContinuations: [UUID: AsyncStream<HeadingFix>.Continuation] = [:]
    private let lock = NSLock()
    private(set) var isUpdating = false
    private(set) var isMonitoringSignificantLocationChanges = false

    /// The most recently simulated fix/heading, replayed to any subscriber
    /// that registers after `simulate(...)` was already called. Without
    /// this, a caller that does `startUpdating()` then `simulate(...)` back
    /// to back — as tests and any code with no intervening suspension point
    /// do — can race ahead of the consuming `Task`'s subscription (which
    /// only registers once the `AsyncStream` actually begins iterating) and
    /// silently drop the update. Real `CLLocationManager` has an analogous
    /// "cached last location" behavior, so this also better models reality.
    private var latestFix: LocationFix?
    private var latestHeading: HeadingFix?

    /// Gdańsk old town, near the Motława river — a reasonable default start
    /// point for demos (roughly outside the Green Gate).
    static let defaultStart = (latitude: 54.3486, longitude: 18.6553)

    /// When true, `startUpdating()` automatically publishes a single fix at
    /// `defaultStart` shortly after being called. Used so UI tests and demo
    /// builds (launched with `-UITestMode`) can exercise the full walk flow
    /// end to end without any test code reaching into the location layer —
    /// the app behaves the same way a real device would once GPS locks on.
    private let autoSimulateFromStart: Bool

    init(initialAuthorization: LocationAuthorization = .whenInUseAuthorized, autoSimulateFromStart: Bool = false) {
        authorizationStatus = initialAuthorization
        self.autoSimulateFromStart = autoSimulateFromStart
    }

    func requestWhenInUseAuthorization() {
        authorizationStatus = .whenInUseAuthorized
    }

    func requestAlwaysAuthorization() {
        authorizationStatus = .whenInUseAuthorized
    }

    func startMonitoringSignificantLocationChanges() {
        isMonitoringSignificantLocationChanges = true
    }

    func stopMonitoringSignificantLocationChanges() {
        isMonitoringSignificantLocationChanges = false
    }

    func startUpdating() {
        isUpdating = true
        guard autoSimulateFromStart else { return }
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: 300_000_000)
            guard let self, self.isUpdating else { return }
            self.simulate(latitude: Self.defaultStart.latitude, longitude: Self.defaultStart.longitude)
            self.simulate(headingDegrees: 90, accuracyDegrees: 8)
        }
    }

    func stopUpdating() { isUpdating = false }

    func locationUpdates() -> AsyncStream<LocationFix> {
        AsyncStream { continuation in
            let id = UUID()
            lock.lock()
            locationContinuations[id] = continuation
            let replay = latestFix
            lock.unlock()
            if let replay {
                continuation.yield(replay)
            }
            continuation.onTermination = { [weak self] _ in
                self?.lock.lock()
                self?.locationContinuations.removeValue(forKey: id)
                self?.lock.unlock()
            }
        }
    }

    func headingUpdates() -> AsyncStream<HeadingFix> {
        AsyncStream { continuation in
            let id = UUID()
            lock.lock()
            headingContinuations[id] = continuation
            let replay = latestHeading
            lock.unlock()
            if let replay {
                continuation.yield(replay)
            }
            continuation.onTermination = { [weak self] _ in
                self?.lock.lock()
                self?.headingContinuations.removeValue(forKey: id)
                self?.lock.unlock()
            }
        }
    }

    /// Publishes a single simulated fix immediately, and caches it so any
    /// subscriber that registers afterwards still receives it (see
    /// `latestFix`).
    func simulate(latitude: Double, longitude: Double, horizontalAccuracy: Double = 5) {
        let fix = LocationFix(latitude: latitude, longitude: longitude, timestamp: .now, horizontalAccuracy: horizontalAccuracy)
        lock.lock()
        latestFix = fix
        let continuations = Array(locationContinuations.values)
        lock.unlock()
        for continuation in continuations {
            continuation.yield(fix)
        }
    }

    func simulate(headingDegrees: Double, accuracyDegrees: Double = 8) {
        let fix = HeadingFix(trueHeadingDegrees: headingDegrees, headingAccuracyDegrees: accuracyDegrees, timestamp: .now)
        lock.lock()
        latestHeading = fix
        let continuations = Array(headingContinuations.values)
        lock.unlock()
        for continuation in continuations {
            continuation.yield(fix)
        }
    }

    /// Simulates a walk by linearly interpolating between two coordinates
    /// over `steps` fixes, pausing `intervalSeconds` between each. Useful in
    /// tests to exercise the movement-threshold gating logic.
    func simulateWalk(
        from start: (latitude: Double, longitude: Double),
        to end: (latitude: Double, longitude: Double),
        steps: Int,
        intervalSeconds: Double = 0
    ) async {
        guard steps > 0 else { return }
        for step in 0...steps {
            let fraction = Double(step) / Double(steps)
            let latitude = start.latitude + (end.latitude - start.latitude) * fraction
            let longitude = start.longitude + (end.longitude - start.longitude) * fraction
            simulate(latitude: latitude, longitude: longitude)
            if intervalSeconds > 0 {
                try? await Task.sleep(nanoseconds: UInt64(intervalSeconds * 1_000_000_000))
            }
        }
    }
}
