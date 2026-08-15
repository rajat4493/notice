import UIKit

/// Abstraction over `UIApplication`'s background task extension API, so
/// `WalkEngine` can be unit-tested without a real `UIApplication` instance
/// — matching the pattern used for location/notifications/discovery
/// elsewhere in the app.
///
/// This is a short, standard iOS extension (~30s, no special entitlement),
/// used only to let an *already in-flight* discover request finish after
/// the user backgrounds the app mid-search — never to start new work in
/// the background. That's a deliberately different, much smaller ask than
/// `BackgroundDiscoveryMonitor`'s Always-location opt-in.
protocol BackgroundTaskManaging: Sendable {
    @MainActor func beginTask(expirationHandler: @escaping () -> Void) -> UIBackgroundTaskIdentifier
    @MainActor func endTask(_ identifier: UIBackgroundTaskIdentifier)
}

final class UIKitBackgroundTaskManager: BackgroundTaskManaging {
    @MainActor func beginTask(expirationHandler: @escaping () -> Void) -> UIBackgroundTaskIdentifier {
        UIApplication.shared.beginBackgroundTask(withName: "notice.finish-search", expirationHandler: expirationHandler)
    }

    @MainActor func endTask(_ identifier: UIBackgroundTaskIdentifier) {
        guard identifier != .invalid else { return }
        UIApplication.shared.endBackgroundTask(identifier)
    }
}

/// Deterministic, no-`UIApplication`-needed manager for previews/tests.
final class MockBackgroundTaskManager: BackgroundTaskManaging, @unchecked Sendable {
    private(set) var beginCount = 0
    private(set) var endCount = 0
    private var nextRawValue = 1

    @MainActor func beginTask(expirationHandler: @escaping () -> Void) -> UIBackgroundTaskIdentifier {
        beginCount += 1
        defer { nextRawValue += 1 }
        return UIBackgroundTaskIdentifier(rawValue: nextRawValue)
    }

    @MainActor func endTask(_ identifier: UIBackgroundTaskIdentifier) {
        endCount += 1
    }
}
