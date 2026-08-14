import UIKit
import UserNotifications

/// Minimal `UIApplicationDelegate`, added solely to support Background
/// Noticing: registering as the `UNUserNotificationCenterDelegate` so a
/// tapped notification can be handled, and to exist early enough in launch
/// for a Significant Location Change wake to relaunch the app correctly.
/// Everything else about the app stays pure SwiftUI lifecycle
/// (`NoticeApp.swift`'s `App` conformance) — this does nothing when
/// Background Noticing has never been enabled.
final class NoticeAppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    /// Lets a notification still show its banner/sound in the rare case the
    /// app happens to be foregrounded right when a background check fires.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }

    /// A tap is turned into a plain `NotificationCenter` post rather than
    /// reaching into `AppEnvironment` directly — this delegate is created by
    /// `@UIApplicationDelegateAdaptor` independently of the SwiftUI
    /// environment, so posting and letting `RootView` observe is the
    /// simplest correct bridge between the two lifecycles.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        NotificationCenter.default.post(
            name: .noticeBackgroundDiscoveryTapped,
            object: nil,
            userInfo: ["discoveryId": response.notification.request.identifier]
        )
        completionHandler()
    }
}

extension Notification.Name {
    static let noticeBackgroundDiscoveryTapped = Notification.Name("noticeBackgroundDiscoveryTapped")
}
