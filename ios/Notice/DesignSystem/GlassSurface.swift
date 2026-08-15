import SwiftUI

/// Reusable "frosted glass" treatment: translucent material fill, a soft
/// light-catching rim (brighter along the top edge, fading toward the
/// bottom, mimicking how light grazes a glass edge), and a soft drop shadow
/// for depth. Falls back to an opaque `surface` fill with a flat divider
/// border when the user has Reduce Transparency on — same shape and
/// position, just no blur.
struct GlassSurfaceModifier: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    var cornerRadius: CGFloat = NoticeSpacing.surfaceCornerRadius

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(reduceTransparency ? AnyShapeStyle(Color.surface) : AnyShapeStyle(.ultraThinMaterial))
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: reduceTransparency
                                ? [Color.divider, Color.divider]
                                : [Color.white.opacity(0.55), Color.white.opacity(0.06)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: Color.black.opacity(reduceTransparency ? 0.06 : 0.16), radius: 24, y: 12)
    }
}

extension View {
    func glassSurface(cornerRadius: CGFloat = NoticeSpacing.surfaceCornerRadius) -> some View {
        modifier(GlassSurfaceModifier(cornerRadius: cornerRadius))
    }
}

/// Background for `.listRowBackground` in glass-styled lists (Settings). No
/// explicit shape/radius — the List's own grouped-style clipping handles
/// that, matching how the previous flat-color row background worked.
struct GlassListRowBackground: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        Rectangle()
            .fill(reduceTransparency ? AnyShapeStyle(Color.surface) : AnyShapeStyle(.ultraThinMaterial))
    }
}
