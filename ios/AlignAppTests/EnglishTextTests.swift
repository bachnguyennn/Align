import XCTest
import AlignCore
@testable import Align

/// Pins the English output of every formatter that moved to the String Catalog.
/// These must keep passing after the change: English text must not change.
final class EnglishTextTests: XCTestCase {
    func testDurationUnits() {
        XCTAssertEqual(Format.duration(0), "0 s")
        XCTAssertEqual(Format.duration(1), "1 s")
        XCTAssertEqual(Format.duration(2), "2 s")
        XCTAssertEqual(Format.duration(59), "59 s")
        XCTAssertEqual(Format.duration(60), "1 min")
        XCTAssertEqual(Format.duration(2 * 60), "2 min")
        XCTAssertEqual(Format.duration(3600), "1 h")
        XCTAssertEqual(Format.duration(2 * 3600), "2 h")
        XCTAssertEqual(Format.duration(3600 + 60), "1 h 1 min")
        XCTAssertEqual(Format.duration(2 * 3600 + 5 * 60), "2 h 5 min")
        XCTAssertEqual(Format.duration(100 * 3600), "100 h")
    }

    func testSpokenDurationPlurals() {
        XCTAssertEqual(Format.spokenDuration(0), "0 seconds")
        XCTAssertEqual(Format.spokenDuration(1), "1 second")
        XCTAssertEqual(Format.spokenDuration(2), "2 seconds")
        XCTAssertEqual(Format.spokenDuration(60), "1 minute")
        XCTAssertEqual(Format.spokenDuration(2 * 60), "2 minutes")
        XCTAssertEqual(Format.spokenDuration(3600), "1 hour")
        XCTAssertEqual(Format.spokenDuration(2 * 3600), "2 hours")
        XCTAssertEqual(Format.spokenDuration(3600 + 60), "1 hour 1 minute")
        XCTAssertEqual(Format.spokenDuration(2 * 3600 + 2 * 60), "2 hours 2 minutes")
        XCTAssertEqual(Format.spokenDuration(3600 + 2 * 60), "1 hour 2 minutes")
    }

    func testSpokenTiltPluralsAndConnector() {
        XCTAssertEqual(Format.spokenTilt(forward: 1, lateral: 0), "Head tilted 1 degree forward")
        XCTAssertEqual(Format.spokenTilt(forward: 2, lateral: 0), "Head tilted 2 degrees forward")
        XCTAssertEqual(Format.spokenTilt(forward: -1, lateral: -1), "Head tilted 1 degree back and 1 degree to the left")
        XCTAssertEqual(Format.spokenTilt(forward: 0, lateral: 5), "Head tilted 5 degrees to the right")
        XCTAssertEqual(Format.spokenTilt(forward: 0, lateral: 0), "Head level with your neutral position")
    }

    func testTiltSummaryWords() {
        XCTAssertEqual(Format.tiltSummary(forward: 1, lateral: 0), "1° forward")
        XCTAssertEqual(Format.tiltSummary(forward: -2, lateral: 0), "2° back")
        XCTAssertEqual(Format.tiltSummary(forward: 0, lateral: 1), "1° right")
        XCTAssertEqual(Format.tiltSummary(forward: 0, lateral: -2), "2° left")
        XCTAssertEqual(Format.tiltSummary(forward: 18, lateral: -3), "18° forward · 3° left")
        XCTAssertEqual(Format.tiltSummary(forward: 0, lateral: 0), "Level")
    }

    func testReminderAndMinuteCounts() {
        XCTAssertEqual(Format.reminders(0), "0 reminders")
        XCTAssertEqual(Format.reminders(1), "1 reminder")
        XCTAssertEqual(Format.reminders(2), "2 reminders")
        XCTAssertEqual(Format.reminders(12), "12 reminders")
        XCTAssertEqual(Format.minutes(1), "1 minute")
        XCTAssertEqual(Format.minutes(2), "2 minutes")
    }

    @MainActor
    func testHoldInstructionUsesConfiguredNumbers() {
        let configuration = PostureConfiguration.default
        let seconds = Int(configuration.calibrationDuration.rounded())
        let countdown = Int(configuration.calibrationCountdown.rounded(.up))
        let expected = countdown > 0
            ? "After a \(countdown)-second countdown, hold still for about \(seconds) seconds."
            : "Hold still for about \(seconds) seconds."
        XCTAssertEqual(CalibrationView.holdInstruction(configuration), expected)
        XCTAssertTrue(CalibrationView.holdInstruction(configuration).hasSuffix("seconds."))
    }

    func testPostureAndConnectionTitles() {
        XCTAssertEqual(PostureState.neutral.title, "Within your range")
        XCTAssertEqual(PostureState.needsCalibration.title, "Calibration needed")
        XCTAssertEqual(PostureState.deviating(direction: .forward, since: 0).title, "Tilting forward")
        XCTAssertEqual(SensorConnectionState.connected.title, "AirPods connected")
        XCTAssertEqual(SensorConnectionState.waitingForHeadphones.title, "Waiting for AirPods")
        XCTAssertEqual(HeadAxisConvention.sourceTitle(learned: false), "Default")
        XCTAssertEqual(HeadAxisConvention.sourceTitle(learned: true), "Learned from your nod")
    }
}
