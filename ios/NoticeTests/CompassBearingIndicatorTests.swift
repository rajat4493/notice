import XCTest
@testable import Notice

final class CompassBearingIndicatorTests: XCTestCase {
    func testNeedleRotationIsNilWithoutGoodHeading() {
        let rotation = CompassBearingIndicator.needleRotationDegrees(
            bearingDegrees: 82,
            heading: .init(headingDegrees: nil, accuracyDegrees: nil, sampleAge: nil)
        )
        XCTAssertNil(rotation)
    }

    func testNeedleRotationIsNilWithPoorAccuracy() {
        let rotation = CompassBearingIndicator.needleRotationDegrees(
            bearingDegrees: 82,
            heading: .init(headingDegrees: 20, accuracyDegrees: 45, sampleAge: 1)
        )
        XCTAssertNil(rotation)
    }

    func testNeedleRotationMatchesRelativeBearingWithGoodHeading() {
        let rotation = CompassBearingIndicator.needleRotationDegrees(
            bearingDegrees: 90,
            heading: .init(headingDegrees: 0, accuracyDegrees: 8, sampleAge: 1)
        )
        XCTAssertEqual(rotation, 90)
    }

    func testNeedleRotationWrapsAcrossNorth() {
        let rotation = CompassBearingIndicator.needleRotationDegrees(
            bearingDegrees: 10,
            heading: .init(headingDegrees: 350, accuracyDegrees: 8, sampleAge: 1)
        )
        XCTAssertEqual(rotation, 20)
    }
}
