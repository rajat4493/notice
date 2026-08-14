import Foundation
import SwiftData

/// Persisted user settings: interests, onboarding state, and the random
/// installation id used only for server-side rate limiting.
///
/// There is exactly one `UserSettingsRecord` per install; `PersistenceStore`
/// enforces that by always fetching-or-creating a singleton.
@Model
final class UserSettingsRecord {
    /// Comma-joined `Interest` raw values. Stored as a single `String`
    /// rather than `[String]` — SwiftData's Array<String> attribute
    /// materialization has proven unreliable in practice, while String is
    /// unambiguously well-supported. `selectedInterests` below is the only
    /// thing callers should use.
    var selectedInterestsCSV: String
    var hasCompletedOnboarding: Bool
    var installationId: String
    var createdAt: Date
    /// The most recently resolved "neighbourhood, city" label from the last
    /// walk's location, shown on Home instead of a hardcoded placeholder.
    /// `nil` until the user's first walk ever resolves one.
    var lastKnownAreaName: String?

    init(
        selectedInterests: Set<Interest> = Interest.defaultSelected,
        hasCompletedOnboarding: Bool = false,
        installationId: String = UUID().uuidString,
        createdAt: Date = .now,
        lastKnownAreaName: String? = nil
    ) {
        self.selectedInterestsCSV = selectedInterests.map(\.rawValue).joined(separator: ",")
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.installationId = installationId
        self.createdAt = createdAt
        self.lastKnownAreaName = lastKnownAreaName
    }

    var selectedInterests: Set<Interest> {
        get {
            Set(
                selectedInterestsCSV
                    .split(separator: ",")
                    .compactMap { Interest(rawValue: String($0)) }
            )
        }
        set { selectedInterestsCSV = newValue.map(\.rawValue).joined(separator: ",") }
    }
}

/// A discovery the user has already seen and given feedback on (or simply
/// been shown). Used to build `excludedDiscoveryIds` for future requests and
/// to avoid immediate repetition.
@Model
final class SeenDiscoveryRecord {
    @Attribute(.unique) var discoveryId: String
    var feedbackRaw: String?
    var timestamp: Date

    init(discoveryId: String, feedbackRaw: String? = nil, timestamp: Date = .now) {
        self.discoveryId = discoveryId
        self.feedbackRaw = feedbackRaw
        self.timestamp = timestamp
    }

    var feedback: DiscoveryFeedback? {
        get { feedbackRaw.flatMap(DiscoveryFeedback.init(rawValue:)) }
        set { feedbackRaw = newValue?.rawValue }
    }
}
