import XCTest
@testable import Notice

@MainActor
final class PersistenceStoreTests: XCTestCase {
    func testSettingsSingletonIsCreatedOnFirstAccessAndReusedAfter() {
        let store = PersistenceStore.inMemory()
        let first = store.fetchOrCreateSettings()
        let second = store.fetchOrCreateSettings()
        XCTAssertEqual(first.installationId, second.installationId)
    }

    func testDefaultInterestsExcludeDarkStories() {
        let store = PersistenceStore.inMemory()
        let settings = store.fetchOrCreateSettings()
        XCTAssertTrue(settings.selectedInterests.contains(.history))
        XCTAssertTrue(settings.selectedInterests.contains(.architecture))
        XCTAssertTrue(settings.selectedInterests.contains(.strange))
        XCTAssertFalse(settings.selectedInterests.contains(.dark))
    }

    func testUpdateSettingsPersistsInterestChanges() {
        let store = PersistenceStore.inMemory()
        store.updateSettings { $0.selectedInterests = [.dark] }
        let reloaded = store.fetchOrCreateSettings()
        XCTAssertEqual(reloaded.selectedInterests, [.dark])
    }

    func testFeedbackRoundTripsThroughInMemoryStore() {
        let store = PersistenceStore.inMemory()
        store.recordSeen(discoveryId: "wd-Q64148-architecture", feedback: .interesting)

        let records = store.allSeenRecords()
        XCTAssertEqual(records.count, 1)
        XCTAssertEqual(records.first?.discoveryId, "wd-Q64148-architecture")
        XCTAssertEqual(records.first?.feedback, .interesting)
    }

    func testRecordingSeenTwiceUpdatesRatherThanDuplicates() {
        let store = PersistenceStore.inMemory()
        store.recordSeen(discoveryId: "dup-id", feedback: .notForMe)
        store.recordSeen(discoveryId: "dup-id", feedback: .alreadyKnew)

        let records = store.allSeenRecords()
        XCTAssertEqual(records.count, 1)
        XCTAssertEqual(records.first?.feedback, .alreadyKnew)
    }

    func testExcludedDiscoveryIdsContainsAllSeenIds() {
        let store = PersistenceStore.inMemory()
        store.recordSeen(discoveryId: "a", feedback: .interesting)
        store.recordSeen(discoveryId: "b", feedback: .notForMe)
        store.recordSeen(discoveryId: "c", feedback: .alreadyKnew)

        let excluded = store.excludedDiscoveryIds()
        XCTAssertEqual(Set(excluded), ["a", "b", "c"])
    }

    func testHasSeenReflectsRecordedDiscoveries() {
        let store = PersistenceStore.inMemory()
        XCTAssertFalse(store.hasSeen(discoveryId: "unseen"))
        store.recordSeen(discoveryId: "unseen", feedback: .interesting)
        XCTAssertTrue(store.hasSeen(discoveryId: "unseen"))
    }
}
