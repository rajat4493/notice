import SwiftUI

/// Primary call-to-action button style: capsule, min 56pt tall, accent
/// fill, with a soft top sheen and a matching-hue glow shadow for depth —
/// the filled half of the app's glassmorphism pass (see `GlassSurface.swift`
/// for the translucent half).
struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(NoticeFont.buttonLabel())
            .foregroundStyle(Color.onAccent)
            .frame(maxWidth: .infinity, minHeight: NoticeSpacing.minTouchTarget)
            .padding(.horizontal, NoticeSpacing.lg)
            .background(
                Capsule(style: .continuous)
                    .fill(isEnabled ? Color.accent : Color.inkSecondary.opacity(0.4))
            )
            .overlay(
                Capsule(style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(isEnabled ? 0.24 : 0), Color.white.opacity(0)],
                            startPoint: .top,
                            endPoint: .center
                        )
                    )
            )
            .shadow(color: Color.accent.opacity(isEnabled ? 0.32 : 0), radius: 20, y: 10)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.75), value: configuration.isPressed)
    }
}

/// Secondary button style: true frosted glass — translucent material fill
/// and a light-catching rim, same capsule shape as primary, ink text. Still
/// visually quieter than the primary fill so the primary action stays the
/// one clearly dominant control, but reads as a tactile glass surface
/// rather than a flat hairline outline.
struct SecondaryButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(NoticeFont.buttonLabel())
            .foregroundStyle(Color.inkPrimary.opacity(0.9))
            .frame(maxWidth: .infinity, minHeight: NoticeSpacing.minTouchTarget)
            .padding(.horizontal, NoticeSpacing.lg)
            .background(
                Capsule(style: .continuous)
                    .fill(reduceTransparency ? AnyShapeStyle(Color.surface) : AnyShapeStyle(.ultraThinMaterial))
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: reduceTransparency
                                ? [Color.divider, Color.divider]
                                : [Color.white.opacity(0.55), Color.divider],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: Color.black.opacity(reduceTransparency ? 0 : 0.08), radius: 12, y: 6)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.75), value: configuration.isPressed)
    }
}

/// A quiet icon+label secondary control, used for e.g. Interests/Settings
/// entry points on Home so they never compete visually with the primary CTA.
struct QuietIconButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(NoticeFont.bodySecondary())
            .foregroundStyle(Color.inkSecondary)
            .padding(.vertical, NoticeSpacing.xs)
            .padding(.horizontal, NoticeSpacing.sm)
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

/// A small pill control — quieter than a primary/secondary button, used for
/// e.g. Home's "My Interests" entry point. Tinted rather than filled, so it
/// reads as a compact affordance rather than competing with the portal CTA.
struct PillButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(NoticeFont.bodySecondary())
            .foregroundStyle(Color.accent)
            .padding(.vertical, NoticeSpacing.xs)
            .padding(.horizontal, NoticeSpacing.md)
            .frame(minHeight: NoticeSpacing.minTapTarget)
            .background(
                Capsule(style: .continuous)
                    .fill(Color.accent.opacity(0.10))
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(Color.accent.opacity(0.35), lineWidth: 1)
            )
            .shadow(color: Color.accent.opacity(0.10), radius: 8, y: 4)
            .opacity(configuration.isPressed ? 0.7 : 1)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.75), value: configuration.isPressed)
    }
}

/// Home's primary "Start Noticing" control: a wide, short capsule — same
/// button family as `PrimaryButtonStyle`, just taller and bolder, so it
/// still reads as the clear primary action without being an oddly tall
/// oblong shape. Reads as a floating glass pill over `AmbientBackground`'s
/// glow: solid accent fill for legibility, a soft top sheen for glass
/// depth, a thin light rim, and a real accent-colored halo shadow that
/// echoes the ambient glow behind it.
struct PortalButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(maxWidth: .infinity, minHeight: NoticeSpacing.portalHeight)
            .padding(.horizontal, NoticeSpacing.lg)
            .background(
                Capsule(style: .continuous)
                    .fill(Color.accent)
            )
            .overlay(
                Capsule(style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.30), Color.white.opacity(0)],
                            startPoint: .top,
                            endPoint: .center
                        )
                    )
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(Color.white.opacity(0.28), lineWidth: 1)
            )
            .shadow(color: Color.accent.opacity(0.42), radius: 32, y: 16)
            .shadow(color: Color.accent.opacity(0.20), radius: 8, y: 3)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.75), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == PrimaryButtonStyle {
    static var noticePrimary: PrimaryButtonStyle { PrimaryButtonStyle() }
}

extension ButtonStyle where Self == SecondaryButtonStyle {
    static var noticeSecondary: SecondaryButtonStyle { SecondaryButtonStyle() }
}

extension ButtonStyle where Self == QuietIconButtonStyle {
    static var noticeQuiet: QuietIconButtonStyle { QuietIconButtonStyle() }
}

extension ButtonStyle where Self == PillButtonStyle {
    static var noticePill: PillButtonStyle { PillButtonStyle() }
}

extension ButtonStyle where Self == PortalButtonStyle {
    static var noticePortal: PortalButtonStyle { PortalButtonStyle() }
}
