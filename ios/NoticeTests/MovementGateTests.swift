import XCTest
@testable import Notice

final class MovementGateTests: XCTestCase {
    func testFirstRequestIsAlwaysAllowed() {
        let current = LocationFix(latitude: 54.3486, longitude: 18.6553, timestamp: .now, horizontalAccuracy: 5)
        XCTAssertTrue(MovementGate.shouldRequestForMovement(lastRequestLocation: nil, current: current))
    }

    func testSmallMovementUnderThresholdDoesNotTriggerRequest() {
        let last = LocationFix(latitude: 54.3486, longitude: 18.6553, timestamp: .now, horizontalAccuracy: 5)
        // ~30m north — well under the 120m threshold.
        let current = LocationFix(latitude: 54.34887, longitude: 18.6553, timestamp: .now, horizontalAccuracy: 5)
        XCTAssertFalse(MovementGate.shouldRequestForMovement(lastRequestLocation: last, current: current))
    }

    func testMovementAtOrAboveThresholdTriggersRequest() {
        let last = LocationFix(latitude: 54.3486, longitude: 18.6553, timestamp: .now, horizontalAccuracy: 5)
        // ~150m north — above the 120m threshold.
        let current = LocationFix(latitude: 54.35, longitude: 18.6553, timestamp: .now, horizontalAccuracy: 5)
        XCTAssertTrue(MovementGate.shouldRequestForMovement(lastRequestLocation: last, current: current))
    }

    func testRefreshCooldownIsActiveImmediatelyAfterManualRefresh() {
        let now = Date()
        XCTAssertTrue(RefreshCooldown.isActive(since: now, now: now))
        XCTAssertEqual(RefreshCooldown.secondsRemaining(since: now, now: now), Int(RefreshCooldown.durationSeconds))
    }

    func testRefreshCooldownExpiresAfterDuration() {
        let past = Date().addingTimeInterval(-(RefreshCooldown.durationSeconds + 1))
        XCTAssertFalse(RefreshCooldown.isActive(since: past))
        XCTAssertEqual(RefreshCooldown.secondsRemaining(since: past), 0)
    }

    func testNoRefreshYetMeansNoCooldown() {
        XCTAssertFalse(RefreshCooldown.isActive(since: nil))
    }
}
