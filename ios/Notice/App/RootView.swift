import SwiftUI

/// Top-level router: decides between the first-launch flow (Welcome ->
/// Onboarding -> Interests -> Location rationale) and the returning-user
/// Home screen, based on persisted onboarding state.
struct RootView: View {
    @Environment(AppEnvironment.self) private var environment

    var body: some View {
        Group {
            if environment.settings.hasCompletedOnboarding {
                HomeView()
            } else {
                FirstLaunchFlow()
            }
        }
        .background(Color.canvas.ignoresSafeArea())
    }
}

/// Coordinates the first-launch sequence as a simple linear flow of screens.
struct FirstLaunchFlow: View {
    @Environment(AppEnvironment.self) private var environment

    private enum Step: Int, CaseIterable {
        case welcome, interests, locationRationale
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
                environment.completeOnboarding()
            }
        }
    }
}
