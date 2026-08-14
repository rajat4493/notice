import SwiftUI

/// Reuses the onboarding interest-selection UI as a modal sheet reachable
/// from Home's small secondary "Interests" icon button.
struct SettingsInterestsSheet: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.dismiss) private var dismiss
    @State private var selectedInterests: Set<Interest> = []

    var body: some View {
        InterestSelectionView(selectedInterests: $selectedInterests) {
            environment.updateInterests(selectedInterests)
            dismiss()
        }
        .onAppear {
            selectedInterests = environment.selectedInterests
        }
    }
}

#Preview {
    SettingsInterestsSheet()
        .environment(AppEnvironment.preview())
}
