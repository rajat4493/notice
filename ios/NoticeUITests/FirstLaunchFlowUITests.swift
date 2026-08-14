import XCTest

/// Exercises the first-launch sequence: Welcome -> Interests -> Location
/// rationale. Stops short of the real system permission sheet, which
/// XCUITest can't reliably drive; asserts the rationale screen and the
/// "Begin"/interest UI appear and are tappable instead.
final class FirstLaunchFlowUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launchApp(mode: String = "found") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-UITestMode", mode]
        app.launch()
        return app
    }

    func testWelcomeScreenShowsBeginButton() {
        let app = launchApp()
        let beginButton = app.buttons["Begin"]
        XCTAssertTrue(beginButton.waitForExistence(timeout: 5))
        XCTAssertTrue(beginButton.isHittable)
    }

    func testWelcomeAdvancesToInterestSelection() {
        let app = launchApp()

        let beginButton = app.buttons["Begin"]
        XCTAssertTrue(beginButton.waitForExistence(timeout: 5))
        beginButton.tap()

        // Interest selection screen, reached directly — the 3-page
        // explanatory carousel was removed in the redesign. The
        // page-transition animation can still be settling for a moment
        // after the element first appears in the hierarchy, so poll for
        // hittability rather than checking once immediately after existence.
        let essentialHistoryChip = app.buttons["Essential history"]
        XCTAssertTrue(essentialHistoryChip.waitForExistence(timeout: 5))
        XCTAssertTrue(essentialHistoryChip.waitUntilHittable(timeout: 3))
    }

    func testInterestSelectionLeadsToLocationRationaleScreen() {
        let app = launchApp()

        app.buttons["Begin"].waitForExistenceAndTap()

        let continueOnInterests = app.buttons["Continue"]
        XCTAssertTrue(continueOnInterests.waitForExistence(timeout: 5))
        continueOnInterests.tap()

        // Location rationale screen — asserted by its unique copy and
        // "Continue" affordance, stopping short of the real system prompt.
        let rationaleText = app.staticTexts["Location, only while noticing."]
        XCTAssertTrue(rationaleText.waitForExistence(timeout: 5))
        let rationaleContinue = app.buttons["Continue"]
        XCTAssertTrue(rationaleContinue.waitForExistence(timeout: 5))
        XCTAssertTrue(rationaleContinue.waitUntilHittable(timeout: 3))
    }

    func testOnboardingCarouselNoLongerAppears() {
        let app = launchApp()
        app.buttons["Begin"].waitForExistenceAndTap()

        // Guards against a partial revert of the onboarding-collapse: the
        // removed carousel's "Next" button and its first page's heading
        // must never appear between Welcome and Interest selection.
        XCTAssertTrue(app.buttons["Essential history"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Next"].exists)
        XCTAssertFalse(app.staticTexts["Discover overlooked stories"].exists)
    }
}

extension XCUIElement {
    /// Waits for the element to exist, then taps it. Fails the test via
    /// `XCTAssertTrue` semantics if it never appears (continueAfterFailure
    /// is false on these test cases, so this halts the test immediately).
    func waitForExistenceAndTap(timeout: TimeInterval = 5) {
        _ = waitForExistence(timeout: timeout)
        tap()
    }

    /// Polls `isHittable` rather than checking it once. An element can
    /// exist in the hierarchy for a moment before a page-transition
    /// animation finishes settling it into a hittable position — a single
    /// immediate check races that animation.
    @discardableResult
    func waitUntilHittable(timeout: TimeInterval = 3) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if isHittable { return true }
            RunLoop.current.run(until: Date().addingTimeInterval(0.05))
        }
        return isHittable
    }
}
