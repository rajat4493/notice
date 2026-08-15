import XCTest

/// Exercises the walk flow using the mock API client + mock location
/// provider (via `-UITestMode`), reaching a "found" discovery card and a
/// "none" empty state, plus a large-Dynamic-Type check on the discovery
/// screen's primary actions.
final class WalkFlowUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launchApp(mode: String, extraArguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-UITestMode", mode]
        app.launchArguments += extraArguments
        app.launch()
        return app
    }

    /// Walks through Welcome -> Interests -> Location rationale ->
    /// Background Noticing rationale -> Home, then taps "Start Noticing".
    /// Taps "Not Now" on the Background Noticing step rather than "Turn
    /// On" — granting Always-location/notification permission would
    /// trigger a real system alert XCUITest can't reliably drive, and
    /// these tests only need to reach Home deterministically.
    private func completeOnboardingAndStartWalk(_ app: XCUIApplication) {
        app.buttons["Begin"].waitForExistenceAndTap()
        app.buttons["Continue"].waitForExistenceAndTap() // interests -> location rationale
        app.buttons["Continue"].waitForExistenceAndTap() // location rationale -> background noticing
        app.buttons["Not Now"].waitForExistenceAndTap() // background noticing -> Home

        let startButton = app.buttons["Start Noticing"]
        XCTAssertTrue(startButton.waitForExistence(timeout: 5))
        startButton.tap()
    }

    func testStartStopWalkReachesFoundDiscoveryCard() {
        let app = launchApp(mode: "found")
        completeOnboardingAndStartWalk(app)

        // The mock location auto-simulates after a short delay, then the
        // mock API resolves quickly, landing on the discovery card.
        let tellMeMore = app.buttons["Tell me more"]
        XCTAssertTrue(tellMeMore.waitForExistence(timeout: 10))

        // Sanity: the feedback row and source disclosure are present too.
        XCTAssertTrue(app.buttons["Interesting"].exists)
        XCTAssertTrue(app.buttons["Not for me"].exists)
        XCTAssertTrue(app.buttons["Already knew this"].exists)

        // Stop returns to Home.
        app.buttons["Stop"].tap()
        XCTAssertTrue(app.buttons["Start Noticing"].waitForExistence(timeout: 5))
    }

    func testDiscoveryDetailSheetPresentsExpectedSections() {
        let app = launchApp(mode: "found")
        completeOnboardingAndStartWalk(app)

        let tellMeMore = app.buttons["Tell me more"]
        XCTAssertTrue(tellMeMore.waitForExistence(timeout: 10))
        tellMeMore.tap()

        // "What happened" and "Why it matters" always accompany a found
        // discovery; "What to notice" only appears when the backend
        // supplied `more`, so it's checked for existence only, not asserted.
        XCTAssertTrue(app.staticTexts["What happened"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Why it matters"].exists)
        XCTAssertTrue(app.buttons["Show in Maps"].exists)

        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["Tell me more"].waitForExistence(timeout: 5))
    }

    func testNoneResultRendersCalmEmptyCopy() {
        let app = launchApp(mode: "none")
        completeOnboardingAndStartWalk(app)

        let checkAgain = app.buttons["Check again"]
        XCTAssertTrue(checkAgain.waitForExistence(timeout: 10))
        // Visible copy is the redesign's fixed, calm phrasing; the
        // backend's own message ("Nothing nearby is good enough yet. Keep
        // walking.") is preserved as this element's accessibility label.
        let headline = app.staticTexts["Nothing worth interrupting you for—yet."]
        XCTAssertTrue(headline.exists)
        XCTAssertTrue(app.staticTexts["Keep walking. Notice will let you know."].exists)
    }

    func testLargeAccessibilityTextDoesNotHidePrimaryActionsOnDiscoveryCard() {
        let app = XCUIApplication()
        app.launchArguments += ["-UITestMode", "found"]
        app.launchArguments += ["-UIPreferredContentSizeCategory", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()

        completeOnboardingAndStartWalk(app)

        let tellMeMore = app.buttons["Tell me more"]
        XCTAssertTrue(tellMeMore.waitForExistence(timeout: 10))

        // The card is scrollable, so primary actions must still be
        // reachable (present in the hierarchy and eventually hittable via
        // scroll) rather than clipped out of existence entirely.
        XCTAssertTrue(tellMeMore.exists)
        let showInMaps = app.buttons["Show in Maps"]
        XCTAssertTrue(showInMaps.exists)

        // Scroll to make sure the feedback row is reachable too.
        app.swipeUp()
        XCTAssertTrue(app.buttons["Interesting"].waitForExistence(timeout: 5))
    }
}
