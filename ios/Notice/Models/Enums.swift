import Foundation

/// Domain enum mirroring the backend's `category` field. Distinct from any
/// wire-format DTO so the rest of the app never depends on JSON shape.
enum DiscoveryCategory: String, Codable, CaseIterable, Sendable {
    case history
    case architecture
    case strange
    case dark

    var displayName: String {
        switch self {
        case .history: "History"
        case .architecture: "Architecture"
        case .strange: "Strange"
        case .dark: "Dark"
        }
    }

    var symbolName: String {
        switch self {
        case .history: "scroll"
        case .architecture: "building.columns"
        case .strange: "sparkles"
        case .dark: "moon.stars"
        }
    }
}

/// Domain enum mirroring the backend's `truthLabel` field.
enum TruthLabel: String, Codable, Sendable {
    case verified
    case disputed
    case legend

    var displayName: String {
        switch self {
        case .verified: "Verified"
        case .disputed: "Disputed"
        case .legend: "Legend"
        }
    }

    var accessibilityDescription: String {
        switch self {
        case .verified: "Verified account"
        case .disputed: "Disputed account, historians disagree"
        case .legend: "Local legend, not verified fact"
        }
    }
}

/// Domain enum mirroring the backend's `confidence` field.
enum Confidence: String, Codable, Sendable {
    case high
    case medium
    case low
}

/// User interest categories. Values match the backend's `interests` enum
/// exactly (`Interest.rawValue` is sent on the wire).
enum Interest: String, Codable, CaseIterable, Identifiable, Sendable {
    case history
    case architecture
    case strange
    case dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .history: "Essential history"
        case .architecture: "Architecture and hidden details"
        case .strange: "Strange facts"
        case .dark: "Dark stories and legends"
        }
    }

    var symbolName: String {
        switch self {
        case .history: "scroll"
        case .architecture: "building.columns"
        case .strange: "sparkles"
        case .dark: "moon.stars"
        }
    }

    /// Default selection state on first launch: all except `dark`.
    static var defaultSelected: Set<Interest> {
        [.history, .architecture, .strange]
    }
}

/// User feedback on a shown discovery.
enum DiscoveryFeedback: String, Codable, Sendable {
    case interesting
    case notForMe
    case alreadyKnew
}
