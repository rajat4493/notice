import SwiftUI

/// First screen on first launch — the app's strongest brand moment. Small
/// wordmark + compass-star, an editorial serif headline, generous
/// whitespace, and a single "Begin" CTA. Deliberately restrained in the
/// minimalist pass (see `docs/PRESENTATION_SYSTEM.md`) — dropped the
/// illustrated skyline+figure in favor of quiet negative space, matching
/// the "fewer simultaneous decorative elements" principle that pass set.
struct WelcomeView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let onBegin: () -> Void

    /// See `HomeView.isNightCinematic` — same reasoning, same two-way check.
    private var isNightCinematic: Bool {
        guard !reduceMotion, !reduceTransparency, !dynamicTypeSize.isAccessibilitySize else { return false }
        return NightHours.isNight()
    }

    var body: some View {
        VStack(spacing: NoticeSpacing.xl) {
            Spacer()

            CompassStarMark(size: 32, color: .highlight, animated: !reduceMotion)

            VStack(spacing: NoticeSpacing.sm) {
                Text("NOTICE")
                    .eyebrowStyle()
                    .foregroundStyle(Color.inkSecondary)

                Text("The world around you has something to say.")
                    .font(NoticeFont.editorialTitle())
                    .foregroundStyle(Color.inkPrimary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, NoticeSpacing.pageHorizontal)
            }

            Spacer()
            Spacer()

            Button("Begin") { onBegin() }
                .buttonStyle(.noticePrimary)
                .padding(.horizontal, NoticeSpacing.pageHorizontal)
                .accessibilityHint("Continues to choosing your interests")
        }
        .padding(.vertical, NoticeSpacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AmbientBackground().ignoresSafeArea())
        // See `ConditionalDarkColorScheme` for why not `.preferredColorScheme`.
        .conditionalDarkColorScheme(isNightCinematic)
    }
}

#Preview {
    WelcomeView(onBegin: {})
}
