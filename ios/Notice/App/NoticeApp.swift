import SwiftUI

@main
struct NoticeApp: App {
    @UIApplicationDelegateAdaptor(NoticeAppDelegate.self) private var appDelegate
    @State private var environment = NoticeApp.makeEnvironment()

    var body: some Scene {
        WindowGroup {
            Group {
                if let forced = NoticeApp.forcedSizeCategory {
                    RootView().environment(\.sizeCategory, forced)
                } else {
                    // No override: inherit the user's real system Dynamic
                    // Type setting rather than pinning one.
                    RootView()
                }
            }
            .environment(environment)
            .preferredColorScheme(nil) // honor system light/dark automatically
        }
    }

    /// UI tests launch with `-UITestMode found|none` (see NoticeUITests) to
    /// get a deterministic, offline mock environment instead of hitting
    /// real CoreLocation/network. Production launches always use `.live()`.
    private static func makeEnvironment() -> AppEnvironment {
        let arguments = ProcessInfo.processInfo.arguments
        guard let modeIndex = arguments.firstIndex(of: "-UITestMode"), modeIndex + 1 < arguments.count else {
            return .live()
        }
        switch arguments[modeIndex + 1] {
        case "none":
            return .preview(behavior: .alwaysNone, autoSimulateLocation: true)
        case "error":
            return .preview(behavior: .alwaysError(.offline), autoSimulateLocation: true)
        default:
            return .preview(behavior: .alwaysFound, autoSimulateLocation: true)
        }
    }

    /// UI tests launch with `-UIPreferredContentSizeCategory
    /// UICTContentSizeCategoryAccessibilityXXXL` (the standard XCUITest
    /// mechanism) to exercise Dynamic Type at the largest accessibility
    /// size; SwiftUI honors that automatically via the environment without
    /// any extra plumbing, so this is only a manual override hook for
    /// previews/local testing.
    private static var forcedSizeCategory: ContentSizeCategory? {
        guard let raw = ProcessInfo.processInfo.environment["UITestSizeCategory"] else { return nil }
        switch raw {
        case "accessibilityXXXL": return .accessibilityExtraExtraExtraLarge
        default: return nil
        }
    }
}
