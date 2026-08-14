import Foundation
import UserNotifications

/// Abstraction over `UNUserNotificationCenter` so `BackgroundDiscoveryMonitor`
/// never touches it directly, matching the pattern already used for location
/// (`LocationProviding`) and the network client (`DiscoveryAPIClient`) —
/// keeps the monitor's discover-and-notify logic unit-testable without a
/// real device/simulator notification permission prompt.
protocol NotificationScheduling: Sendable {
    /// Requests permission to show alerts. Only ever called after the user
    /// explicitly opts in to Background Noticing in Settings.
    func requestAuthorization() async -> Bool

    /// Schedules an immediate local notification for a background-found
    /// discovery. `identifier` is the discovery's own id, reused so a tap
    /// can be matched back to the discovery that triggered it.
    func scheduleDiscoveryNotification(identifier: String, title: String, body: String) async
}

final class UNNotificationScheduler: NotificationScheduling {
    func requestAuthorization() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    func scheduleDiscoveryNotification(identifier: String, title: String, body: String) async {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: nil)
        try? await UNUserNotificationCenter.current().add(request)
    }
}

/// Deterministic, no-system-prompt scheduler for previews/tests.
final class MockNotificationScheduler: NotificationScheduling, @unchecked Sendable {
    private let lock = NSLock()
    private(set) var scheduledIdentifiers: [String] = []
    var authorizationResult = true

    func requestAuthorization() async -> Bool { authorizationResult }

    func scheduleDiscoveryNotification(identifier: String, title: String, body: String) async {
        lock.lock()
        scheduledIdentifiers.append(identifier)
        lock.unlock()
    }
}
