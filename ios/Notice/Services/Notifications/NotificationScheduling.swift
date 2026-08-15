import Foundation
import os
import UserNotifications

private let logger = Logger(subsystem: "com.headsup.notice", category: "NotificationScheduling")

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
        do {
            let granted = try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
            logger.notice("requestAuthorization granted=\(granted, privacy: .public)")
            return granted
        } catch {
            logger.error("requestAuthorization threw: \(error.localizedDescription, privacy: .public)")
            return false
        }
    }

    func scheduleDiscoveryNotification(identifier: String, title: String, body: String) async {
        // Logs the *actual* OS-level permission state at the moment of
        // scheduling — this is the one authoritative check, since the
        // app's own persisted "enabled" flag can drift from it (e.g. the
        // user later revokes notification permission in iOS Settings
        // directly, which this app has no way to observe until it tries
        // to schedule something and sees this).
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        logger.notice("scheduling id=\(identifier, privacy: .public) — current authorizationStatus=\(settings.authorizationStatus.rawValue, privacy: .public)")
        guard settings.authorizationStatus == .authorized else {
            logger.error("NOT scheduling — authorizationStatus is \(settings.authorizationStatus.rawValue, privacy: .public), not .authorized (2)")
            return
        }

        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: nil)
        do {
            try await UNUserNotificationCenter.current().add(request)
            logger.notice("add(_:) succeeded for id=\(identifier, privacy: .public)")
        } catch {
            logger.error("add(_:) FAILED for id=\(identifier, privacy: .public): \(error.localizedDescription, privacy: .public)")
        }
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
