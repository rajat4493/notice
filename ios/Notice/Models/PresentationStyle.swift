import Foundation

/// Notice's three presentation styles — a **locked architecture/design
/// decision** (see `docs/PRESENTATION_SYSTEM.md`; do not reopen without
/// explicit user approval). Resolved automatically per discovery from data
/// already present in the response; never user-selectable, never worth a
/// network/model request to determine. Screen anatomy, actions, typography
/// roles, compass, feedback, sources, and accessibility are identical
/// across all three — only atmosphere changes.
enum PresentationStyle: Equatable, Sendable {
    /// Default: history, architecture, hidden details, human stories, legends.
    case editorial
    /// Only when content warrants it: excellent sourced media, or ambient
    /// night hours for system chrome (see `resolve` and `NightHours`).
    case cinematic
    /// Fallback: unavailable media, sensitive subjects, accessibility, and
    /// system screens.
    case calm
}

extension PresentationStyle {
    /// The minimum sourced-image width (px) that counts as "excellent" —
    /// large enough to hold up in a full-bleed cinematic treatment. A real,
    /// measured threshold against real Wikipedia thumbnail data, not a
    /// guess: `pithumbsize=1200` on the backend request (see
    /// `backend/src/candidates.ts`) comfortably clears this when the source
    /// image is genuinely large.
    static let excellentMediaMinWidth = 800

    /// Accessibility conditions that force calm regardless of content —
    /// checked first, always wins. Deliberately a plain struct (not read
    /// directly from `@Environment` here) so this stays a pure function,
    /// callable from anywhere including tests, with no SwiftUI dependency.
    struct AccessibilityContext: Equatable, Sendable {
        let reduceMotion: Bool
        let reduceTransparency: Bool
        let prefersAccessibilityTypeSize: Bool

        var forcesCalm: Bool { reduceMotion || reduceTransparency || prefersAccessibilityTypeSize }

        static let normal = AccessibilityContext(
            reduceMotion: false,
            reduceTransparency: false,
            prefersAccessibilityTypeSize: false
        )
    }

    /// Resolves a discovery's presentation style. Pure and synchronous by
    /// construction (no `async` in this signature) — this alone is a
    /// structural guarantee no network/model request can occur here,
    /// satisfying the "style resolution under 10ms, no additional API
    /// request" performance constraint.
    static func resolve(
        for discovery: Discovery,
        accessibility: AccessibilityContext,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> PresentationStyle {
        if accessibility.forcesCalm { return .calm }
        if discovery.category == .dark { return .calm }
        if let media = discovery.media, media.width >= excellentMediaMinWidth { return .cinematic }
        if NightHours.isNight(at: now, calendar: calendar) { return .cinematic }
        return .editorial
    }
}

/// A simple, local, free "is it night right now" check — the only signal
/// available for cinematic's "night" trigger without fabricating real
/// event data (see `docs/PRESENTATION_SYSTEM.md` for why an actual
/// live-events pipeline is deliberately out of scope). Used both for
/// discovery-card resolution and Home/Welcome's ambient night variant.
enum NightHours {
    /// Hour-of-day window treated as "night," in the given calendar's
    /// local time. 20:00 (inclusive) through 6:00 (exclusive).
    static let startHour = 20
    static let endHour = 6

    static func isNight(at date: Date = .now, calendar: Calendar = .current) -> Bool {
        let hour = calendar.component(.hour, from: date)
        return hour >= startHour || hour < endHour
    }
}
