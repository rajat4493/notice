import SwiftUI

/// First screen on first launch — the app's strongest brand moment. Small
/// wordmark + compass-star, an editorial serif headline, a fine line-art
/// Gdańsk horizon with a figure looking outward, and a single "Begin" CTA.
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
        VStack(spacing: NoticeSpacing.lg) {
            Spacer()

            HStack(spacing: NoticeSpacing.xs) {
                Text("NOTICE")
                    .eyebrowStyle()
                    .foregroundStyle(Color.inkSecondary)
                CompassStarMark(size: 14, color: .highlight, animated: !reduceMotion)
            }

            Text("The world around you has something to say.")
                .font(NoticeFont.editorialTitle())
                .foregroundStyle(Color.inkPrimary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, NoticeSpacing.pageHorizontal)

            ZStack(alignment: .top) {
                GdanskHorizonView(height: NoticeSpacing.illustrationHeightLarge, lineColor: .inkSecondary, lineOpacity: 0.45)
                LookingFigureView(size: 40)
                    .offset(y: -8)
            }
            .padding(.top, NoticeSpacing.sm)

            Spacer()
            Spacer()

            Button("Begin") { onBegin() }
                .buttonStyle(.noticePrimary)
                .padding(.horizontal, NoticeSpacing.pageHorizontal)
                .accessibilityHint("Continues to choosing your interests")
        }
        .padding(.vertical, NoticeSpacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.canvas.ignoresSafeArea())
        // See `ConditionalDarkColorScheme` for why not `.preferredColorScheme`.
        .conditionalDarkColorScheme(isNightCinematic)
    }
}

#Preview {
    WelcomeView(onBegin: {})
}
