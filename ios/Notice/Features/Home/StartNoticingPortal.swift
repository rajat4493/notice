import SwiftUI

/// Home's primary control — a wide, short capsule (same button family as
/// the rest of the app, just the largest and boldest one), rather than the
/// tall oblong arch tried earlier. Deep teal fill, small compass-star
/// alongside a single-line "Start Noticing" label, glass sheen + halo glow
/// for depth.
struct StartNoticingPortal: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: NoticeSpacing.sm) {
                CompassStarMark(size: 20, color: .highlight)
                Text("Start Noticing")
                    .font(NoticeFont.buttonLabel())
                    .foregroundStyle(Color.onAccent)
            }
        }
        .buttonStyle(.noticePortal)
        .accessibilityLabel("Start Noticing")
        .accessibilityHint("Begins looking for a nearby story")
    }
}

#Preview {
    StartNoticingPortal(action: {})
        .padding(.horizontal, 60)
        .background(Color.canvas)
}
