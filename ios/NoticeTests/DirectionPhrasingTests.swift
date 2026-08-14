import XCTest
@testable import Notice

final class DirectionPhrasingTests: XCTestCase {
    func testGoodHeadingUsesRelativePhrasing() {
        let heading = DirectionPhrasing.HeadingQuality(headingDegrees: 90, accuracyDegrees: 10, sampleAge: 1)
        let text = DirectionPhrasing.distanceDirectionText(
            distanceMeters: 100,
            bearingDegrees: 90,
            heading: heading,
            mapRelativeDescriptor: "the river"
        )
        XCTAssertTrue(text.contains("ahead"), "Expected relative phrasing, got: \(text)")
        XCTAssertFalse(text.contains("toward"))
    }

    func testPoorAccuracyFallsBackToMapRelativePhrasing() {
        let heading = DirectionPhrasing.HeadingQuality(headingDegrees: 90, accuracyDegrees: 45, sampleAge: 1)
        let text = DirectionPhrasing.distanceDirectionText(
            distanceMeters: 170,
            bearingDegrees: 82,
            heading: heading,
            mapRelativeDescriptor: "the river"
        )
        XCTAssertTrue(text.contains("toward the river"), "Expected map-relative phrasing, got: \(text)")
    }

    func testStaleHeadingFallsBackToMapRelativePhrasing() {
        let heading = DirectionPhrasing.HeadingQuality(headingDegrees: 90, accuracyDegrees: 5, sampleAge: 30)
        let text = DirectionPhrasing.distanceDirectionText(
            distanceMeters: 170,
            bearingDegrees: 82,
            heading: heading,
            mapRelativeDescriptor: "the river"
        )
        XCTAssertTrue(text.contains("toward the river"), "Stale heading should fall back to map-relative, got: \(text)")
    }

    func testMissingHeadingFallsBackToGenericAwayPhrasing() {
        let heading = DirectionPhrasing.HeadingQuality(headingDegrees: nil, accuracyDegrees: nil, sampleAge: nil)
        let text = DirectionPhrasing.distanceDirectionText(
            distanceMeters: 200,
            bearingDegrees: 82,
            heading: heading,
            mapRelativeDescriptor: nil
        )
        XCTAssertTrue(text.contains("away"), "Expected generic distance phrasing, got: \(text)")
    }

    func testRelativeDirectionAheadWhenAlignedWithBearing() {
        let direction = DirectionPhrasing.relativeDirection(bearingDegrees: 10, headingDegrees: 5)
        XCTAssertEqual(direction, "ahead")
    }

    func testRelativeDirectionRightWhenBearingIsNinetyDegreesClockwise() {
        let direction = DirectionPhrasing.relativeDirection(bearingDegrees: 90, headingDegrees: 0)
        XCTAssertEqual(direction, "to the right")
    }

    func testRelativeDirectionLeftWhenBearingIsNinetyDegreesCounterclockwise() {
        let direction = DirectionPhrasing.relativeDirection(bearingDegrees: 270, headingDegrees: 0)
        XCTAssertEqual(direction, "to the left")
    }

    func testRelativeDirectionBehindWhenOpposite() {
        let direction = DirectionPhrasing.relativeDirection(bearingDegrees: 180, headingDegrees: 0)
        XCTAssertEqual(direction, "behind you")
    }

    func testFormattedDistanceUsesMetersUnderOneKilometer() {
        XCTAssertEqual(DirectionPhrasing.formattedDistance(170), "170 m")
    }

    func testFormattedDistanceUsesKilometersAtOrAboveOneKilometer() {
        XCTAssertEqual(DirectionPhrasing.formattedDistance(1500), "1.5 km")
    }
}
