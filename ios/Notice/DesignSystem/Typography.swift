import SwiftUI

/// Type scale for Notice. SF Pro (system font) only, no custom fonts.
/// Each style uses `.system` with relative sizing so Dynamic Type scales it;
/// `@ScaledMetric` is used where a view needs a numeric size (e.g. icon
/// dimensions) that should track text scaling.
///
/// Rule of thumb enforced across the app: never combine more than four of
/// these text styles on a single screen.
enum NoticeFont {
    /// Editorial serif headline (system serif / New York — no external font
    /// dependency). Size is parameterized: 32pt default suits onboarding/home
    /// headlines; pass a larger size (34-40) for Discovery's hero statement.
    /// Reserved for emotionally-weighted headline moments — never body text.
    static func editorialTitle(size: CGFloat = 32) -> Font {
        .system(size: size, weight: .semibold, design: .serif)
    }

    /// Serif directional instruction, used specifically for Discovery's
    /// "Look across the river" style command — smaller and quieter than
    /// `editorialTitle`, still serif for the same editorial voice.
    static func directionalSerif() -> Font {
        .system(size: 22, weight: .medium, design: .serif)
    }

    /// Directional command, rounded sans — kept for utility/transient
    /// screens (errors, cooldown) that intentionally stay outside the
    /// "emotional headline" register.
    static func directional() -> Font {
        .system(size: 26, weight: .semibold, design: .rounded)
    }

    /// Body copy, 17-19pt regular.
    static func body() -> Font {
        .system(size: 18, weight: .regular, design: .default)
    }

    /// Secondary/supporting body, slightly smaller.
    static func bodySecondary() -> Font {
        .system(size: 17, weight: .regular, design: .default)
    }

    /// Eyebrow/metadata: 12-13pt semibold, used with tracking + uppercase.
    static func eyebrow() -> Font {
        .system(size: 13, weight: .semibold, design: .default)
    }

    /// Button label.
    static func buttonLabel() -> Font {
        .system(size: 17, weight: .semibold, design: .rounded)
    }
}

/// A view modifier that renders text as a tracked, uppercase eyebrow label.
struct EyebrowText: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(NoticeFont.eyebrow())
            .tracking(1.2)
            .textCase(.uppercase)
    }
}

extension View {
    func eyebrowStyle() -> some View {
        modifier(EyebrowText())
    }
}
