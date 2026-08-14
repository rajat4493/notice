import Foundation

/// Deterministic, offline-safe mock client used for previews, UI
/// development, screenshots, and UI tests. Contains five distinct, sourced,
/// plausible Gdańsk discoveries spanning all four categories (including one
/// legend), matching the "day-one success" bar from the product brief.
final class MockDiscoveryAPIClient: DiscoveryAPIClient, @unchecked Sendable {
    enum Behavior: Sendable {
        case cycleThroughAll
        case alwaysFound
        case alwaysNone
        case alwaysError(WalkError)
    }

    private let behavior: Behavior
    private let artificialDelayNanoseconds: UInt64
    private let lock = NSLock()
    private var cursor = 0

    /// Atomically reads-then-increments `cursor`, since multiple concurrent
    /// `discover(_:)` calls could otherwise race on the raw property (flagged
    /// by the Swift 6 strict-concurrency checker as unsafe on a `Sendable`
    /// class).
    private func nextCursor() -> Int {
        lock.lock()
        defer { lock.unlock() }
        let value = cursor
        cursor += 1
        return value
    }

    init(behavior: Behavior = .cycleThroughAll, artificialDelaySeconds: Double = 0.6) {
        self.behavior = behavior
        self.artificialDelayNanoseconds = UInt64(artificialDelaySeconds * 1_000_000_000)
    }

    func discover(_ query: DiscoverQuery) async -> DiscoverOutcome {
        try? await Task.sleep(nanoseconds: artificialDelayNanoseconds)

        switch behavior {
        case .alwaysNone:
            return .none(
                message: "Nothing nearby is good enough yet. Keep walking.",
                retryAfterMeters: 120,
                areaFact: Self.sampleAreaFact
            )
        case .alwaysError(let error):
            return .failure(error)
        case .alwaysFound:
            return .found(Self.allDiscoveries.first!)
        case .cycleThroughAll:
            let candidates = Self.allDiscoveries.filter { !query.excludedDiscoveryIds.contains($0.id) }
            guard !candidates.isEmpty else {
                return .none(
                    message: "Nothing nearby is good enough yet. Keep walking.",
                    retryAfterMeters: 120,
                    areaFact: Self.sampleAreaFact
                )
            }
            let discovery = candidates[nextCursor() % candidates.count]
            return .found(discovery)
        }
    }

    func checkHealth() async -> Bool { true }

    static let sampleAreaFact = AreaFact(
        text: "Gdańsk — Gdańsk has been a major Baltic seaport for over a thousand years, and was a leading member of the Hanseatic League.",
        source: DiscoverySource(
            title: "Gdańsk",
            url: URL(string: "https://en.wikipedia.org/wiki/Gda%C5%84sk")!,
            publisher: "Wikipedia"
        )
    )

    /// Five distinct, sourced, comprehensible Gdańsk discoveries.
    static let allDiscoveries: [Discovery] = [
        Discovery(
            id: "wd-Q64148-architecture",
            category: .architecture,
            truthLabel: .verified,
            lookInstruction: "Look across the river",
            title: "People once powered that enormous crane",
            story: "Workers walked inside giant wooden wheels to lift cargo and ship masts above the Motława.",
            whyItMatters: "The crane helped Gdańsk grow into one of Europe's major trading ports.",
            more: "Built in the mid-15th century, the Gdańsk Crane (Żuraw) is one of the oldest port cranes in Europe still standing. Two enormous treadwheels, each about 6 meters in diameter, were turned by workers walking inside them like hamsters in a wheel, generating enough torque to lift loads over two tons — heavy enough to step ships' masts. It doubled as a city gate and defensive tower.",
            distanceMeters: 170,
            bearingDegrees: 82,
            place: DiscoveryPlace(name: "Żuraw", latitude: 54.3508, longitude: 18.6576),
            source: DiscoverySource(
                title: "Gdańsk Crane — National Maritime Museum",
                url: URL(string: "https://nmm.pl/en/gdansk-crane/")!,
                publisher: "National Maritime Museum, Gdańsk"
            ),
            confidence: .high,
            // Deliberately no media here: this array backs the UI test
            // suite's mock API client (`-UITestMode found`), and the
            // presentation-style resolver would otherwise turn this specific
            // entry cinematic (real sample media lives only in
            // `DiscoveryCardView`'s own preview, decoupled from this
            // shared fixture — see its "Cinematic" #Preview).
            media: nil
        ),
        Discovery(
            id: "wd-Q2749-history",
            category: .history,
            truthLabel: .verified,
            lookInstruction: "Look at the gate ahead",
            title: "This gate saw the first shots of a war",
            story: "Nearby Westerplatte is where German forces opened fire in September 1939, starting the Second World War in Europe.",
            whyItMatters: "It's one of the most documented openings of a global conflict, and it happened right here.",
            more: nil,
            distanceMeters: 420,
            bearingDegrees: 310,
            place: DiscoveryPlace(name: "Green Gate", latitude: 54.3486, longitude: 18.6553),
            source: DiscoverySource(
                title: "Westerplatte and the outbreak of WWII",
                url: URL(string: "https://muzeum1939.pl/en")!,
                publisher: "Museum of the Second World War"
            ),
            confidence: .high,
            media: nil
        ),
        Discovery(
            id: "wd-Q9231-strange",
            category: .strange,
            truthLabel: .verified,
            lookInstruction: "Look down at the street",
            title: "This street is paved with tiny amber flecks",
            story: "Gdańsk sits on one of the richest amber coastlines in the world, and traces of it still turn up underfoot near the old workshops.",
            whyItMatters: "Amber trading built entire merchant fortunes here for over a thousand years.",
            more: "The Baltic coast around Gdańsk has been a source of amber since the Bronze Age, arriving via the so-called Amber Road trade routes that once connected the Baltic to the Mediterranean. Local workshops still hand-cut and polish it today, largely on Mariacka and Długa streets.",
            distanceMeters: 65,
            bearingDegrees: 15,
            place: DiscoveryPlace(name: "Mariacka Street", latitude: 54.3493, longitude: 18.6555),
            source: DiscoverySource(
                title: "Amber in Gdańsk — a short history",
                url: URL(string: "https://muzeumbursztynu.pl/en/")!,
                publisher: "Amber Museum, Gdańsk"
            ),
            confidence: .medium,
            media: nil
        ),
        Discovery(
            id: "wd-Q5521-dark",
            category: .dark,
            truthLabel: .disputed,
            lookInstruction: "Look up at the tower",
            title: "A prison tower with a torturer's own museum",
            story: "The Torture House and Prison Tower once held and interrogated accused criminals; some of the implements are now on display.",
            whyItMatters: "It's a blunt, physical reminder of how the city once administered justice.",
            more: "Historians debate exactly how frequently certain instruments were used versus displayed as deterrents, which is why this account is marked disputed rather than fully verified.",
            distanceMeters: 260,
            bearingDegrees: 198,
            place: DiscoveryPlace(name: "Prison Tower", latitude: 54.3505, longitude: 18.6493),
            source: DiscoverySource(
                title: "Amber Museum — Prison Tower and Torture House",
                url: URL(string: "https://muzeumgdansk.pl/en/branches/amber-museum/")!,
                publisher: "Gdańsk Museum"
            ),
            confidence: .medium,
            media: nil
        ),
        Discovery(
            id: "wd-Q7788-dark-legend",
            category: .dark,
            truthLabel: .legend,
            lookInstruction: "Look toward the old well",
            title: "Locals once blamed a well for vanishing sailors",
            story: "A persistent legend holds that sailors who drank from a well near the harbor never returned to sea, said to be cursed by a spurned merchant's daughter.",
            whyItMatters: "True or not, the story shaped how sailors treated the harbor for generations — some still avoid the spot out of habit.",
            more: nil,
            distanceMeters: 310,
            bearingDegrees: 45,
            place: DiscoveryPlace(name: "Harbor Crane Square", latitude: 54.3517, longitude: 18.6588),
            source: DiscoverySource(
                title: "Gdańsk folklore and maritime legends",
                url: URL(string: "https://www.gdansk.pl/en/legends")!,
                publisher: "City of Gdańsk"
            ),
            confidence: .low,
            media: nil
        ),
    ]
}
