import SwiftUI

/// Primary call-to-action button style: capsule, min 56pt tall, accent fill.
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
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.75), value: configuration.isPressed)
    }
}

/// Secondary button style: outlined, same capsule shape, ink text. A
/// quieter hairline than the primary fill so the primary action stays the
/// one clearly dominant control — part of the minimalist pass's "fewer
/// simultaneous strong elements" principle (see `docs/PRESENTATION_SYSTEM.md`).
struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(NoticeFont.buttonLabel())
            .foregroundStyle(Color.inkPrimary.opacity(0.85))
            .frame(maxWidth: .infinity, minHeight: NoticeSpacing.minTouchTarget)
            .padding(.horizontal, NoticeSpacing.lg)
            .background(
                Capsule(style: .continuous)
                    .strokeBorder(Color.divider, lineWidth: 1)
            )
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
            .opacity(configuration.isPressed ? 0.7 : 1)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.75), value: configuration.isPressed)
    }
}

/// Home's distinctive "Start Noticing" portal control: a tall rounded
/// arch, not a standard capsule — the single most distinctive shape in the
/// app, intentionally unlike any other button. Chrome deliberately quieted
/// in the minimalist pass — a soft, low halo rather than a strong glow, no
/// inner highlight ring — so it reads as calm and confident rather than
/// as a decorative flourish competing with the rest of Home.
struct PortalButtonStyle: ButtonStyle {
    // `Capsule` always produces a perfect stadium shape (semicircular caps)
    // regardless of aspect ratio.
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(width: NoticeSpacing.portalWidth, height: NoticeSpacing.portalHeight)
            .background(
                Capsule(style: .continuous)
                    .fill(Color.accent)
            )
            .shadow(color: Color.accent.opacity(0.18), radius: 20, y: 8)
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
