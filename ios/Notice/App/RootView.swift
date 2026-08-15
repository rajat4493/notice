import SwiftUI

/// Top-level router: decides between the first-launch flow (Welcome ->
/// Onboarding -> Interests -> Location rationale) and the returning-user
/// Home screen, based on persisted onboarding state.
struct RootView: View {
    @Environment(AppEnvironment.self) private var environment
    @State private var deepLinkedDiscovery: Discovery?

    var body: some View {
        Group {
            if environment.settings.hasCompletedOnboarding {
                HomeView()
            } else {
                FirstLaunchFlow()
            }
        }
        .background(Color.canvas.ignoresSafeArea())
        // Bridges a tapped background-noticing notification (handled by
        // `NoticeAppDelegate`, outside the SwiftUI environment) back into a
        // view the user can actually see — resolves the tap's discovery id
        // against the monitor's small in-memory cache and shows it directly,
        // independent of whatever Home/onboarding state the app was in.
        .onReceive(NotificationCenter.default.publisher(for: .noticeBackgroundDiscoveryTapped)) { notification in
            guard let id = notification.userInfo?["discoveryId"] as? String else { return }
            deepLinkedDiscovery = environment.backgroundDiscoveryMonitor.discovery(forNotificationId: id)
        }
        .fullScreenCover(item: $deepLinkedDiscovery) { discovery in
            DeepLinkedDiscoveryView(discovery: discovery) {
                deepLinkedDiscovery = nil
            }
        }
    }
}

/// A single discovery shown from a tapped background notification — reuses
/// `DiscoveryCardView` directly rather than the full `WalkState` machine,
/// since there's no live walk/heading session backing this: the discovery
/// was already found and cached by `BackgroundDiscoveryMonitor`.
private struct DeepLinkedDiscoveryView: View {
    @Environment(AppEnvironment.self) private var environment
    let discovery: Discovery
    let onDismiss: () -> Void

    var body: some View {
        NavigationStack {
            ZStack {
                Color.canvas.ignoresSafeArea()
                DiscoveryCardView(
                    discovery: discovery,
                    headingQuality: .init(headingDegrees: nil, accuracyDegrees: nil, sampleAge: nil)
                ) { feedback in
                    environment.walkEngine.submitFeedback(feedback, for: discovery)
                    onDismiss()
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { onDismiss() }
                }
            }
        }
    }
}

/// Coordinates the first-launch sequence as a simple linear flow of screens.
struct FirstLaunchFlow: View {
    @Environment(AppEnvironment.self) private var environment

    // `backgroundNoticing` is deliberately part of the primary flow, not
    // hidden in Settings: being nudged automatically as you walk — not
    // just checked on demand — is the app's actual core value. Still
    // skippable ("Not Now"), since Apple requires the Always-location/
    // notification permissions this requests to stay genuinely optional.
    private enum Step: Int, CaseIterable {
        case welcome, interests, locationRationale, backgroundNoticing
    }

    @State private var step: Step = .welcome
    @State private var selectedInterests: Set<Interest> = Interest.defaultSelected

    var body: some View {
        switch step {
        case .welcome:
            WelcomeView { step = .interests }
        case .interests:
            InterestSelectionView(selectedInterests: $selectedInterests) {
                environment.updateInterests(selectedInterests)
                step = .locationRationale
            }
        case .locationRationale:
            LocationRationaleView {
                step = .backgroundNoticing
            }
        case .backgroundNoticing:
            BackgroundNoticingRationaleView {
                environment.completeOnboarding()
            }
        }
    }
}
