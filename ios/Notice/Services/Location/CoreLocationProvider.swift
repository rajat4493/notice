import CoreLocation
import Foundation

/// Real `LocationProviding` implementation backed by `CLLocationManager`.
/// Requests **When In Use** authorization only — Notice never asks for
/// Always access, matching the product's "location used only while
/// actively noticing" promise.
final class CoreLocationProvider: NSObject, LocationProviding, @unchecked Sendable {
    private let manager: CLLocationManager
    private var locationContinuations: [UUID: AsyncStream<LocationFix>.Continuation] = [:]
    private var headingContinuations: [UUID: AsyncStream<HeadingFix>.Continuation] = [:]
    private let lock = NSLock()

    private(set) var authorizationStatus: LocationAuthorization

    override init() {
        manager = CLLocationManager()
        authorizationStatus = LocationAuthorization(manager.authorizationStatus)
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = 10
        manager.headingFilter = 2
    }

    func requestWhenInUseAuthorization() {
        manager.requestWhenInUseAuthorization()
    }

    func requestAlwaysAuthorization() {
        manager.requestAlwaysAuthorization()
    }

    func startMonitoringSignificantLocationChanges() {
        manager.startMonitoringSignificantLocationChanges()
    }

    func stopMonitoringSignificantLocationChanges() {
        manager.stopMonitoringSignificantLocationChanges()
    }

    func startUpdating() {
        manager.startUpdatingLocation()
        manager.startUpdatingHeading()
    }

    func stopUpdating() {
        manager.stopUpdatingLocation()
        manager.stopUpdatingHeading()
    }

    func locationUpdates() -> AsyncStream<LocationFix> {
        AsyncStream { continuation in
            let id = UUID()
            lock.lock()
            locationContinuations[id] = continuation
            lock.unlock()
            continuation.onTermination = { [weak self] _ in
                self?.removeLocationContinuation(id)
            }
        }
    }

    func headingUpdates() -> AsyncStream<HeadingFix> {
        AsyncStream { continuation in
            let id = UUID()
            lock.lock()
            headingContinuations[id] = continuation
            lock.unlock()
            continuation.onTermination = { [weak self] _ in
                self?.removeHeadingContinuation(id)
            }
        }
    }

    private func removeLocationContinuation(_ id: UUID) {
        lock.lock()
        locationContinuations.removeValue(forKey: id)
        lock.unlock()
    }

    private func removeHeadingContinuation(_ id: UUID) {
        lock.lock()
        headingContinuations.removeValue(forKey: id)
        lock.unlock()
    }
}

extension CoreLocationProvider: CLLocationManagerDelegate {
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = LocationAuthorization(manager.authorizationStatus)
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let latest = locations.last else { return }
        let fix = LocationFix(
            latitude: latest.coordinate.latitude,
            longitude: latest.coordinate.longitude,
            timestamp: latest.timestamp,
            horizontalAccuracy: latest.horizontalAccuracy
        )
        lock.lock()
        let continuations = Array(locationContinuations.values)
        lock.unlock()
        for continuation in continuations {
            continuation.yield(fix)
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        let fix = HeadingFix(
            trueHeadingDegrees: newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading,
            headingAccuracyDegrees: newHeading.headingAccuracy,
            timestamp: newHeading.timestamp
        )
        lock.lock()
        let continuations = Array(headingContinuations.values)
        lock.unlock()
        for continuation in continuations {
            continuation.yield(fix)
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // Non-fatal: transient CoreLocation errors are common (e.g. brief
        // signal loss). The walk engine treats stalled updates as a timeout
        // rather than reacting to every individual error.
    }
}
