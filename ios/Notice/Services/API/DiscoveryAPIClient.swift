import Foundation

/// Domain-level request, independent of wire format.
struct DiscoverQuery: Sendable {
    let latitude: Double
    let longitude: Double
    let headingDegrees: Double?
    let locale: String
    let interests: [Interest]
    let excludedDiscoveryIds: [String]
    let desiredReadingSeconds: Int

    init(
        latitude: Double,
        longitude: Double,
        headingDegrees: Double? = nil,
        locale: String = Locale.current.identifier,
        interests: [Interest],
        excludedDiscoveryIds: [String] = [],
        desiredReadingSeconds: Int = 25
    ) {
        self.latitude = latitude
        self.longitude = longitude
        self.headingDegrees = headingDegrees
        self.locale = locale
        self.interests = interests
        self.excludedDiscoveryIds = excludedDiscoveryIds
        self.desiredReadingSeconds = desiredReadingSeconds
    }
}

/// Result of a discover call, expressed as strict domain types.
enum DiscoverOutcome: Equatable, Sendable {
    case found(Discovery)
    case none(message: String, retryAfterMeters: Int, areaFact: AreaFact?)
    case failure(WalkError)
}

/// Abstraction over the backend so views/state machines never depend on
/// URLSession directly, and so tests/previews can use a deterministic mock.
protocol DiscoveryAPIClient: Sendable {
    func discover(_ query: DiscoverQuery) async -> DiscoverOutcome
    func checkHealth() async -> Bool
}
