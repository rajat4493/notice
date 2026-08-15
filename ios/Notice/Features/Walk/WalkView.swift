import SwiftUI
import UIKit

/// Hosts the active walk experience: searching, discovery, empty, error,
/// and cooldown states, all driven by `WalkEngine.state`.
struct WalkView: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.scenePhase) private var scenePhase
    let onDismiss: () -> Void

    var body: some View {
        NavigationStack {
            ZStack {
                AmbientBackground().ignoresSafeArea()
                content
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Stop") {
                        environment.walkEngine.stopWalk()
                        onDismiss()
                    }
                    .accessibilityHint("Stops noticing and returns to Home")
                }
            }
        }
        .onAppear {
            environment.walkEngine.startWalk(interests: environment.selectedInterests)
        }
        .onDisappear {
            environment.walkEngine.stopWalk()
        }
        // Backgrounding the app does NOT dismiss this fullScreenCover (so
        // `.onDisappear` above never fires just from that) — this is the
        // hook that lets an in-flight search finish and notify instead of
        // silently continuing where nobody can see it.
        .onChange(of: scenePhase) { _, newPhase in
            environment.walkEngine.handleScenePhaseChange(isBackground: newPhase == .background)
        }
    }

    @ViewBuilder
    private var content: some View {
        switch environment.walkEngine.state {
        case .idle:
            SearchingView(copy: "Getting ready…")
        case .requestingPermission:
            SearchingView(copy: "Waiting for location permission…")
        case .locating:
            SearchingView(copy: "Finding where you are…")
        case .searching:
            SearchingView(mode: .rotating([
                "Looking beyond the obvious…",
                "Finding something worth your attention…",
                "Checking the stories around you…",
            ]))
        case .discovery(let discovery):
            DiscoveryCardView(
                discovery: discovery,
                headingQuality: environment.walkEngine.currentHeadingQuality
            ) { feedback in
                environment.walkEngine.submitFeedback(feedback, for: discovery)
                onDismiss()
            }
        case .empty(let message, _, let areaFact):
            EmptyDiscoveryView(message: message, areaFact: areaFact) {
                environment.walkEngine.manualRefresh(interests: environment.selectedInterests)
            }
        case .error(let error):
            WalkErrorView(error: error) {
                environment.walkEngine.manualRefresh(interests: environment.selectedInterests)
            } onOpenSettings: {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            } onEndWalk: {
                environment.walkEngine.stopWalk()
                onDismiss()
            }
        case .cooldown(let secondsRemaining):
            CooldownView(secondsRemaining: secondsRemaining)
        }
    }
}
