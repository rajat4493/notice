import SwiftUI

/// Semantic color palette for Notice.
///
/// Colors are defined both as Asset Catalog color sets (see
/// Resources/Assets.xcassets) with light/dark variants, and exposed here as
/// `Color` statics so views never reference raw hex values directly.
///
/// Dark mode design notes (documented per the design brief):
/// - `canvas` becomes a deep warm charcoal (not pure black) so the warm,
///   editorial tone of the app carries over instead of feeling clinical.
/// - `surface` is a touch lighter than canvas to preserve card separation
///   without a hard border.
/// - `inkPrimary`/`inkSecondary` invert to warm off-whites/greys rather than
///   pure white, keeping the same "ink on paper" feeling in reverse.
/// - `accent` and `highlight` are brightened slightly in dark mode because
///   saturated mid-tones lose perceived contrast against dark backgrounds;
///   this keeps both above ~4.5:1 contrast against `canvas`/`surface`.
/// - `divider` is a low-alpha neutral in both modes so it recedes.
extension Color {
    /// Warm limestone background. Light: #F5F1E8, Dark: deep warm charcoal.
    static let canvas = Color("canvas", bundle: .main)

    /// Near-black navy for primary text. Light: #17202A, Dark: warm off-white.
    static let inkPrimary = Color("inkPrimary", bundle: .main)

    /// Slate for secondary text/metadata. Light: #5D6670, Dark: warm grey.
    static let inkSecondary = Color("inkSecondary", bundle: .main)

    /// Oxidised copper accent. Light: #167D78, Dark: brightened teal.
    static let accent = Color("accent", bundle: .main)

    /// Amber highlight. Light: #D79A3B, Dark: brightened amber.
    static let highlight = Color("highlight", bundle: .main)

    /// Card/surface fill. Light: #FFFCF7, Dark: charcoal slightly above canvas.
    static let surface = Color("surface", bundle: .main)

    /// Fixed near-white for text/icons sitting directly on a solid `accent`
    /// fill (e.g. primary button labels, the portal). Deliberately a single
    /// value in both light and dark mode — `surface` is NOT appropriate
    /// here despite the naming similarity, since `surface` itself flips to
    /// a dark charcoal in dark mode (it's a background token, not a
    /// foreground-on-accent token) and using it for button text made
    /// "Start Noticing" and every other filled-button label nearly
    /// unreadable in dark mode.
    static let onAccent = Color("onAccent", bundle: .main)

    /// Hairline divider color. Light: #DED8CD, Dark: low-alpha neutral.
    static let divider = Color("divider", bundle: .main)

    /// Destructive/error affordances. Sparingly used; semantic system red.
    static let destructive = Color.red
}
