import SwiftUI

/// Forces `\.colorScheme` to `.dark` when `isDark` is true, otherwise leaves
/// the environment untouched (inherits whatever it already was).
///
/// Used for cinematic presentation (`DiscoveryCardView`, `HomeView`,
/// `WelcomeView` — see `docs/PRESENTATION_SYSTEM.md`) instead of the more
/// obvious `.preferredColorScheme(.dark)`. That modifier does two things:
/// it sets `\.colorScheme` (which is all `Color.xxx` asset-catalog lookups
/// actually read), *and* it pushes an override onto the hosting window's
/// `UITraitCollection`. The second part is what's needed for a whole
/// screen/app to visually reverse, but it reproducibly broke `.sheet`
/// presentation on `DiscoveryCardView` under UI test automation (sheets
/// intermittently failed to present their content at all when the trait
/// override changed mid-view-lifecycle). Setting the environment value
/// directly changes color resolution identically, with no window/trait
/// side effect.
private struct ConditionalDarkColorScheme: ViewModifier {
    let isDark: Bool

    func body(content: Content) -> some View {
        if isDark {
            content.environment(\.colorScheme, .dark)
        } else {
            content
        }
    }
}

extension View {
    func conditionalDarkColorScheme(_ isDark: Bool) -> some View {
        modifier(ConditionalDarkColorScheme(isDark: isDark))
    }
}
