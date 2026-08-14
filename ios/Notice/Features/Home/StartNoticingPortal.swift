import SwiftUI

/// Home's distinctive primary control — a tall rounded arch rather than a
/// standard capsule button, deliberately unlike anything else in the app.
/// Deep teal fill, thin amber inner outline, soft exterior halo, a small
/// compass-star, and a two-line "Start / Noticing" label.
struct StartNoticingPortal: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            // NOTE: any icon-above-text VStack in this environment
            // (this exact icon, an SF Symbol, and even the unrelated
            // feedback buttons on the Discovery card) renders a faint
            // horizontal seam at the icon/text boundary in Simulator
            // screenshots. Isolated this to a Simulator/renderer-level
            // quirk in this Xcode/iOS build, not app code: reproduced
            // identically across a custom Shape, an SF Symbol, with and
            // without shadow, with `.compositingGroup()`, and with
            // `.drawingGroup()` (full offscreen flattening) — none
            // changed it, and it also affects `FeedbackButton` in
            // DiscoveryCardView.swift, an unrelated view. See
            // PROGRESS.md for the full investigation; verify on a
            // physical device, where this may well not reproduce.
            VStack(spacing: NoticeSpacing.sm) {
                CompassStarMark(size: 22, color: .highlight)
                Text("Start\nNoticing")
                    .font(NoticeFont.buttonLabel())
                    .foregroundStyle(Color.onAccent)
                    .multilineTextAlignment(.center)
                    .lineSpacing(2)
            }
        }
        .buttonStyle(.noticePortal)
        .accessibilityLabel("Start Noticing")
        .accessibilityHint("Begins looking for a nearby story")
    }
}

#Preview {
    StartNoticingPortal(action: {})
        .padding(60)
        .background(Color.canvas)
}
