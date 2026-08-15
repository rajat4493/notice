import CoreGraphics

/// 4pt spacing scale used throughout Notice. Prefer these tokens over raw
/// numeric literals so layout rhythm stays consistent.
enum NoticeSpacing {
    static let xxs: CGFloat = 4
    static let xs: CGFloat = 8
    static let sm: CGFloat = 12
    static let md: CGFloat = 16
    static let lg: CGFloat = 24
    static let xl: CGFloat = 32

    /// Standard horizontal page padding.
    static let pageHorizontal: CGFloat = 22

    /// Corner radius for rounded surfaces (cards, sheets).
    static let surfaceCornerRadius: CGFloat = 26

    /// Corner radius for primary buttons when not using a capsule.
    static let buttonCornerRadius: CGFloat = 20

    /// Minimum height for primary buttons and touch targets.
    static let minTouchTarget: CGFloat = 56
    static let minTapTarget: CGFloat = 44

    /// Diameter of the circular compass/bearing indicator on the Discovery card.
    static let compassIndicatorDiameter: CGFloat = 104

    /// Height of Home's "Start Noticing" control — a wide capsule, taller
    /// than a standard button but not a tall oblong shape.
    static let portalHeight: CGFloat = 72

    /// Standard height for small line-art illustrations used above headlines
    /// (Home, Searching, Empty, Error). Welcome's illustration reads larger
    /// as the app's strongest brand moment.
    static let illustrationHeight: CGFloat = 72
    static let illustrationHeightLarge: CGFloat = 128
}
