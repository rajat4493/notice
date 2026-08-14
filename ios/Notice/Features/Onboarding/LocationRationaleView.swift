import SwiftUI

/// Shown before the system permission sheet appears, explaining why Notice
/// needs location and that it's used only while actively noticing. The
/// system prompt is triggered separately (from the Walk flow) the first
/// time the user taps "Start Noticing" — this screen only sets
/// expectations and completes onboarding.
struct LocationRationaleView: View {
    let onContinue: () -> Void

    var body: some View {
        VStack(spacing: NoticeSpacing.lg) {
            Spacer()

            ZStack {
                Circle()
                    .stroke(Color.divider, lineWidth: 1.5)
                    .frame(width: 72, height: 72)
                CompassStarMark(size: 26, color: .accent)
            }
            .accessibilityHidden(true)

            Text("Location, only while noticing.")
                .font(NoticeFont.editorialTitle())
                .foregroundStyle(Color.inkPrimary)
                .multilineTextAlignment(.center)

            Text("Used only during an active walk to find what's nearby. Never to build a history of where you've been.")
                .font(NoticeFont.bodySecondary())
                .foregroundStyle(Color.inkSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, NoticeSpacing.pageHorizontal)

            Spacer()
            Spacer()

            Button("Continue") { onContinue() }
                .buttonStyle(.noticePrimary)
                .padding(.horizontal, NoticeSpacing.pageHorizontal)
                .accessibilityHint("Finishes setup and takes you to the Home screen")
        }
        .padding(.vertical, NoticeSpacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.canvas.ignoresSafeArea())
    }
}

#Preview {
    LocationRationaleView(onContinue: {})
}
