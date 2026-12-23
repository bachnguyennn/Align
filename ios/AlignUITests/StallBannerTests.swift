import XCTest

/// Issue 6: the demo sensor goes silent while still connected. The banner must appear on Home and
/// in Live view, the session card must say "On hold", and both must clear when data returns.
final class StallBannerTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testStallLight() {
        check(prefix: "light", arguments: [])
    }

    func testStallDarkWithXXLText() {
        check(
            prefix: "dark-xxl",
            arguments: ["-uiTestingDark", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryXXL"]
        )
    }

    private func check(prefix: String, arguments: [String]) {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting"] + arguments
        app.launch()

        tap(app.buttons["Continue"], app)
        tap(app.buttons["Continue"], app)
        tap(app.buttons["Start using Align"], app)

        // A session needs a neutral position: 3 s countdown plus the 10 s hold.
        tap(app.buttons["Calibrate"], app)
        tap(app.buttons["Start calibration"], app)
        tap(app.buttons["Skip"], app, timeout: 30)
        tap(app.buttons["Done"], app)
        tap(app.buttons["Start monitoring"], app)

        let banner = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", "No data from your AirPods")).firstMatch
        XCTAssertFalse(banner.exists, "no banner while samples flow")

        // Silent 10 s after the scenario starts, back 15 s later, then again (MockScenario).
        tap(app.buttons["Live view"], app)
        tap(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Manual")).firstMatch, app)
        // Tapped directly: a swipe while the menu opens would close it.
        let scenario = app.buttons["Stall mid session"]
        XCTAssertTrue(scenario.waitForExistence(timeout: 5), "no stall scenario in the demo menu")
        scenario.tap()
        XCTAssertTrue(banner.waitForExistence(timeout: 20), "no banner in Live view")
        scrollToTop(app)
        capture("\(prefix)-stall-live-view", app)

        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(banner.waitForExistence(timeout: 40), "no banner on Home")
        XCTAssertTrue(app.staticTexts["On hold"].firstMatch.exists, "the session card must say On hold")
        XCTAssertFalse(app.staticTexts["Monitoring"].exists, "the session card must not say Monitoring")
        scrollToTop(app)
        capture("\(prefix)-stall-home", app)

        let gone = expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: banner)
        wait(for: [gone], timeout: 25)
        XCTAssertTrue(app.staticTexts["Monitoring"].firstMatch.exists)
    }

    private func scrollToTop(_ app: XCUIApplication) {
        app.swipeDown()
        app.swipeDown()
    }

    private func tap(_ element: XCUIElement, _ app: XCUIApplication, timeout: TimeInterval = 10) {
        XCTAssertTrue(element.waitForExistence(timeout: timeout), "\(element) did not appear")
        var swipes = 0
        while !element.isHittable && swipes < 4 {
            app.swipeUp()
            swipes += 1
        }
        element.tap()
    }

    private func capture(_ name: String, _ app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
