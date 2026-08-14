import SwiftUI

/// Friendly client-side cooldown after a manual refresh, independent of the
/// backend's own rate limiting.
struct CooldownView: View {
    let secondsRemaining: Int

    var body: some View {
        VStack(spacing: NoticeSpacing.lg) {
            Spacer()

            Image(systemName: "hourglass")
                .font(.system(size: 36, weight: .medium))
                .foregroundStyle(Color.inkSecondary)
                .accessibilityHidden(true)

            Text("Give it a moment")
                .font(NoticeFont.directional())
                .foregroundStyle(Color.inkPrimary)

            Text("You can check again in \(secondsRemaining)s.")
                .font(NoticeFont.bodySecondary())
                .foregroundStyle(Color.inkSecondary)
                .accessibilityLabel("You can check again in \(secondsRemaining) seconds")

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    CooldownView(secondsRemaining: 12)
        .background(Color.canvas)
}
