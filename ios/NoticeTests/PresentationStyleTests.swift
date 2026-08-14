import XCTest
@testable import Notice

final class PresentationStyleTests: XCTestCase {
    private func makeDiscovery(
        category: DiscoveryCategory = .architecture,
        media: DiscoveryMedia? = nil
    ) -> Discovery {
        Discovery(
            id: "wp-1",
            category: category,
            truthLabel: .verified,
            lookInstruction: "Look ahead",
            title: "A title",
            story: "A story.",
            whyItMatters: "It matters.",
            more: nil,
            distanceMeters: 100,
            bearingDegrees: 90,
            place: DiscoveryPlace(name: "Place", latitude: 54.35, longitude: 18.65),
            source: DiscoverySource(title: "Source", url: URL(string: "https://example.com")!, publisher: "Publisher"),
            confidence: .high,
            media: media
        )
    }

    /// A fixed daytime moment, so tests aren't sensitive to when they run.
    private let daytime: Date = {
        var components = DateComponents()
        components.year = 2026; components.month = 6; components.day = 1; components.hour = 14
        return Calendar.current.date(from: components)!
    }()

    private let nighttime: Date = {
        var components = DateComponents()
        components.year = 2026; components.month = 6; components.day = 1; components.hour = 22
        return Calendar.current.date(from: components)!
    }()

    func testDefaultsToEditorial() {
        let discovery = makeDiscovery()
        let style = PresentationStyle.resolve(for: discovery, accessibility: .normal, now: daytime)
        XCTAssertEqual(style, .editorial)
    }

    func testDarkCategoryForcesCalm() {
        let discovery = makeDiscovery(category: .dark)
        let style = PresentationStyle.resolve(for: discovery, accessibility: .normal, now: daytime)
        XCTAssertEqual(style, .calm)
    }

    func testExcellentMediaResolvesCinematic() {
        let media = DiscoveryMedia(url: URL(string: "https://example.com/photo.jpg")!, width: 1200, height: 900)
        let discovery = makeDiscovery(media: media)
        let style = PresentationStyle.resolve(for: discovery, accessibility: .normal, now: daytime)
        XCTAssertEqual(style, .cinematic)
    }

    func testSmallMediaDoesNotResolveCinematic() {
        let media = DiscoveryMedia(url: URL(string: "https://example.com/photo.jpg")!, width: 200, height: 150)
        let discovery = makeDiscovery(media: media)
        let style = PresentationStyle.resolve(for: discovery, accessibility: .normal, now: daytime)
        XCTAssertEqual(style, .editorial)
    }

    func testNightWithoutMediaResolvesCinematic() {
        let discovery = makeDiscovery()
        let style = PresentationStyle.resolve(for: discovery, accessibility: .normal, now: nighttime)
        XCTAssertEqual(style, .cinematic)
    }

    func testAccessibilityOverrideWinsOverMediaAndNight() {
        let media = DiscoveryMedia(url: URL(string: "https://example.com/photo.jpg")!, width: 1200, height: 900)
        let discovery = makeDiscovery(media: media)
        let accessibility = PresentationStyle.AccessibilityContext(
            reduceMotion: true,
            reduceTransparency: false,
            prefersAccessibilityTypeSize: false
        )
        let style = PresentationStyle.resolve(for: discovery, accessibility: accessibility, now: nighttime)
        XCTAssertEqual(style, .calm)
    }

    func testDarkCategoryWinsOverExcellentMedia() {
        let media = DiscoveryMedia(url: URL(string: "https://example.com/photo.jpg")!, width: 1200, height: 900)
        let discovery = makeDiscovery(category: .dark, media: media)
        let style = PresentationStyle.resolve(for: discovery, accessibility: .normal, now: daytime)
        XCTAssertEqual(style, .calm)
    }
}

final class NightHoursTests: XCTestCase {
    private func date(hour: Int) -> Date {
        var components = DateComponents()
        components.year = 2026; components.month = 6; components.day = 1; components.hour = hour
        return Calendar.current.date(from: components)!
    }

    func testDaytimeHoursAreNotNight() {
        XCTAssertFalse(NightHours.isNight(at: date(hour: 12)))
        XCTAssertFalse(NightHours.isNight(at: date(hour: 6)))
        XCTAssertFalse(NightHours.isNight(at: date(hour: 19)))
    }

    func testEveningAndOvernightHoursAreNight() {
        XCTAssertTrue(NightHours.isNight(at: date(hour: 20)))
        XCTAssertTrue(NightHours.isNight(at: date(hour: 23)))
        XCTAssertTrue(NightHours.isNight(at: date(hour: 0)))
        XCTAssertTrue(NightHours.isNight(at: date(hour: 5)))
    }
}
