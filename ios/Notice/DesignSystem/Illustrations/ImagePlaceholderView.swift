import SwiftUI

/// Branded fallback for Discovery's image slot when no sourced lead image is
/// available (which, for now, is always — see PROGRESS.md: real Wikimedia
/// images are deferred to a fast-follow). Deliberately not a generic grey
/// box: a soft tinted surface with the horizon/compass motif centered, so
/// the "no image" state still reads as an intentional part of the design
/// language rather than a placeholder.
struct ImagePlaceholderView: View {
    var height: CGFloat = 148

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: NoticeSpacing.buttonCornerRadius, style: .continuous)
                .fill(Color.accent.opacity(0.06))
            GdanskHorizonView(height: height * 0.32, showStar: true, lineColor: .accent, lineOpacity: 0.4)
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: NoticeSpacing.buttonCornerRadius, style: .continuous))
        .accessibilityHidden(true)
    }
}

#Preview {
    ImagePlaceholderView()
        .padding()
        .background(Color.canvas)
}
