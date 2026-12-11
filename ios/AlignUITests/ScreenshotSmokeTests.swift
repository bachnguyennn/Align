import XCTest

/// Walks every main screen in demo mode and attaches one screenshot per screen, once in light
/// and once in dark mode. CI exports these attachments as the `screenshots` artifact.
/// A screen that does not load fails the test.
final class ScreenshotSmokeTests: XCTestCase {
    private let timeout: TimeInterval = 10

    override func setUp() {
        continueAfterFailure = false
    }

    override func tearDown() {
        XCUIDevice.shared.appearance = .light
    }

    func testWalkLight() {
        walk(appearance: .light, prefix: "light")
    }

    func testWalkDark() {
        walk(appearance: .dark, prefix: "dark")
    }

    private func walk(appearance: XCUIDevice.Appearance, prefix: String) {
        XCUIDevice.shared.appearance = appearance
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting"]
        app.launch()

        // Onboarding: welcome, privacy, permissions, then into the tabs.
        require(app.staticTexts["Welcome to Align"], "Onboarding welcome")
        capture("\(prefix)-01-onboarding", app)
        tap(app.buttons["Continue"], app)
        tap(app.buttons["Continue"], app)
        require(app.navigationBars["AirPods & permissions"], "Onboarding permissions")
        tap(app.buttons["Start using Align"], app)

        // Home, then Calibrate (screenshot only, no calibration run).
        require(app.navigationBars["Align"], "Home")
        capture("\(prefix)-02-home", app)
        tap(app.buttons["Calibrate"], app)
        require(app.navigationBars["Calibrate"], "Calibrate")
        capture("\(prefix)-03-calibrate", app)
        back(app)

        // Live view from Home.
        require(app.navigationBars["Align"], "Home again")
        tap(app.buttons["Live view"], app)
        require(app.navigationBars["Live view"], "Live view")
        capture("\(prefix)-04-live-view", app)
        back(app)

        // History and Settings are tabs; Diagnostics sits inside Settings.
        tap(app.tabBars.buttons["History"], app)
        require(app.navigationBars["History"], "History")
        capture("\(prefix)-05-history", app)

        tap(app.tabBars.buttons["Settings"], app)
        require(app.navigationBars["Settings"], "Settings")
        capture("\(prefix)-06-settings", app)

        tap(app.buttons["Diagnostics"], app)
        require(app.navigationBars["Diagnostics"], "Diagnostics")
        capture("\(prefix)-07-diagnostics", app)
    }

    private func require(_ element: XCUIElement, _ screen: String) {
        XCTAssertTrue(element.waitForExistence(timeout: timeout), "\(screen) did not load")
    }

    /// Scrolls down until the element can be hit, then taps it.
    private func tap(_ element: XCUIElement, _ app: XCUIApplication) {
        require(element, "control \"\(element.label)\"")
        var swipes = 0
        while !element.isHittable && swipes < 4 {
            app.swipeUp()
            swipes += 1
        }
        element.tap()
    }

    private func back(_ app: XCUIApplication) {
        app.navigationBars.buttons.element(boundBy: 0).tap()
    }

    private func capture(_ name: String, _ app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
