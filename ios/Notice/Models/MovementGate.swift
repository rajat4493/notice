import Foundation

/// Pure logic deciding whether enough movement has happened since the last
/// discover request to justify firing another one automatically. Kept free
/// of CoreLocation/state-machine types so it's directly unit-testable.
enum MovementGate {
    /// Minimum meaningful movement, in meters, required before an automatic
    /// (non-user-triggered) discover request may fire again.
    static let minimumMovementMeters: Double = 120

    /// Returns true if `current` is far enough from `lastRequestLocation`
    /// to justify an automatic new request. A `nil` last location (i.e. no
    /// request has been made yet) always permits a request.
    static func shouldRequestForMovement(
        lastRequestLocation: LocationFix?,
        current: LocationFix
    ) -> Bool {
        guard let lastRequestLocation else { return true }
        return current.distance(to: lastRequestLocation) >= minimumMovementMeters
    }
}

/// Pure logic for the client-side manual-refresh cooldown, independent of
/// the backend's own rate limiter.
enum RefreshCooldown {
    static let durationSeconds: TimeInterval = 20

    static func secondsRemaining(since lastManualRefresh: Date?, now: Date = .now) -> Int {
        guard let lastManualRefresh else { return 0 }
        let elapsed = now.timeIntervalSince(lastManualRefresh)
        let remaining = durationSeconds - elapsed
        return remaining > 0 ? Int(remaining.rounded(.up)) : 0
    }

    static func isActive(since lastManualRefresh: Date?, now: Date = .now) -> Bool {
        secondsRemaining(since: lastManualRefresh, now: now) > 0
    }
}
