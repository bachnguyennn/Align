import Foundation
import AlignCore
import Sensors

/// Text formatting shared by screens and VoiceOver. Pure functions, unit-tested.
enum Format {
    /// "45 s", "12 min", "1 h", "1 h 5 min".
    static func duration(_ seconds: Double) -> String {
        let total = max(0, Int(seconds.rounded()))
        if total < 60 {
            return String(localized: "\(total) s")
        }
        let minutes = total / 60
        if minutes < 60 {
            return String(localized: "\(minutes) min")
        }
        let hours = minutes / 60
        let remainder = minutes % 60
        return remainder == 0 ? String(localized: "\(hours) h") : String(localized: "\(hours) h \(remainder) min")
    }

    /// Spoken form for VoiceOver: "1 hour 5 minutes".
    static func spokenDuration(_ seconds: Double) -> String {
        let total = max(0, Int(seconds.rounded()))
        if total < 60 {
            return String(localized: "\(total) seconds")
        }
        let minutes = total / 60
        if minutes < 60 {
            return String(localized: "\(minutes) minutes")
        }
        let hours = minutes / 60
        let remainder = minutes % 60
        if remainder == 0 {
            return String(localized: "\(hours) hours")
        }
        // Two plural phrases side by side. Translators may need one sentence form later.
        let hoursPhrase = String(localized: "\(hours) hours")
        let minutesPhrase = String(localized: "\(remainder) minutes")
        return String(localized: "\(hoursPhrase) \(minutesPhrase)")
    }

    /// "1 reminder", "2 reminders".
    static func reminders(_ count: Int) -> String {
        String(localized: "\(count) reminders")
    }

    /// "1 minute", "2 minutes" for VoiceOver values.
    static func minutes(_ count: Int) -> String {
        String(localized: "\(count) minutes")
    }

    /// Whole degrees with sign dropped: "18°".
    static func degrees(_ value: Double) -> String {
        "\(Int(abs(value).rounded()))°"
    }

    /// Signed degrees for diagnostics: "+18.2°".
    static func signedDegrees(_ value: Double) -> String {
        String(format: "%+.1f°", value)
    }

    static func percent(_ fraction: Double?) -> String {
        guard let fraction else { return "—" }
        return "\(Int((fraction * 100).rounded()))%"
    }

    /// Visible tilt summary, e.g. "18° forward · 2° right" or "Level".
    static func tiltSummary(forward: Double, lateral: Double) -> String {
        var parts: [String] = []
        if abs(forward) >= 1 {
            let text = degrees(forward)
            parts.append(forward > 0 ? String(localized: "\(text) forward") : String(localized: "\(text) back"))
        }
        if abs(lateral) >= 1 {
            let text = degrees(lateral)
            parts.append(lateral > 0 ? String(localized: "\(text) right") : String(localized: "\(text) left"))
        }
        return parts.isEmpty ? String(localized: "Level") : parts.joined(separator: " · ")
    }

    /// VoiceOver tilt description, e.g. "Head tilted 18 degrees forward and 2 degrees to the right".
    static func spokenTilt(forward: Double, lateral: Double) -> String {
        let f = Int(abs(forward).rounded())
        let l = Int(abs(lateral).rounded())
        let vertical: String? = f >= 1
            ? (forward > 0 ? String(localized: "\(f) degrees forward") : String(localized: "\(f) degrees back"))
            : nil
        let side: String? = l >= 1
            ? (lateral > 0 ? String(localized: "\(l) degrees to the right") : String(localized: "\(l) degrees to the left"))
            : nil
        switch (vertical, side) {
        case let (v?, s?):
            return String(localized: "Head tilted \(v) and \(s)")
        case let (v?, nil):
            return String(localized: "Head tilted \(v)")
        case let (nil, s?):
            return String(localized: "Head tilted \(s)")
        case (nil, nil):
            return String(localized: "Head level with your neutral position")
        }
    }
}

extension TiltDirection {
    /// "forward", "back", "to the left", "to the right".
    var phrase: String {
        switch self {
        case .forward: return String(localized: "forward")
        case .backward: return String(localized: "back")
        case .left: return String(localized: "to the left")
        case .right: return String(localized: "to the right")
        }
    }

    var title: String {
        switch self {
        case .forward: return String(localized: "Forward")
        case .backward: return String(localized: "Back")
        case .left: return String(localized: "Left")
        case .right: return String(localized: "Right")
        }
    }
}

extension PostureState {
    var title: String {
        switch self {
        case .unavailable:
            return String(localized: "No sensor data")
        case .needsCalibration:
            return String(localized: "Calibration needed")
        case .calibrating:
            return String(localized: "Calibrating")
        case .neutral:
            return String(localized: "Within your range")
        case .deviating(let direction, _):
            return String(localized: "Tilting \(direction.phrase)")
        case .sustainedTilt(let direction, _):
            return String(localized: "Tilted \(direction.phrase) for a while")
        }
    }

    var systemImage: String {
        switch self {
        case .unavailable:
            return "antenna.radiowaves.left.and.right.slash"
        case .needsCalibration:
            return "scope"
        case .calibrating:
            return "hourglass"
        case .neutral:
            return "checkmark.circle.fill"
        case .deviating:
            return "arrow.down.right.circle"
        case .sustainedTilt:
            return "exclamationmark.circle.fill"
        }
    }
}

extension SensorConnectionState {
    var title: String {
        switch self {
        case .idle:
            return String(localized: "Sensor off")
        case .unavailable(.motionNotSupported):
            return String(localized: "Headphone motion not available")
        case .unavailable(.notAuthorized):
            return String(localized: "Motion access is off")
        case .waitingForHeadphones:
            return String(localized: "Waiting for AirPods")
        case .connected:
            return String(localized: "AirPods connected")
        case .failed:
            return String(localized: "Sensor error")
        }
    }

    var detail: String? {
        switch self {
        case .idle:
            return nil
        case .unavailable(.motionNotSupported):
            return String(localized: "This iPhone or iOS version can't read headphone motion.")
        case .unavailable(.notAuthorized):
            return String(localized: "Allow Motion & Fitness access for Align in Settings.")
        case .waitingForHeadphones:
            return String(localized: "Put in both AirPods and make sure they're connected to this iPhone.")
        case .connected:
            return nil
        case .failed(let message):
            return message
        }
    }

    var systemImage: String {
        switch self {
        case .idle:
            return "airpodspro"
        case .unavailable:
            return "xmark.circle"
        case .waitingForHeadphones:
            return "hourglass"
        case .connected:
            return "airpodspro"
        case .failed:
            return "exclamationmark.triangle"
        }
    }

    var isConnected: Bool {
        self == .connected
    }
}

extension SensorAuthorization {
    var title: String {
        switch self {
        case .notDetermined: return String(localized: "Not requested yet")
        case .restricted: return String(localized: "Restricted")
        case .denied: return String(localized: "Denied")
        case .authorized: return String(localized: "Allowed")
        }
    }
}

extension CalibrationFailure {
    var message: String {
        switch self {
        case .tooMuchMovement:
            return String(localized: "Your head moved a little too much. Rest comfortably, look straight ahead and try again.")
        case .insufficientSamples:
            return String(localized: "Not enough motion data arrived. Check that both AirPods are in and connected, then try again.")
        case .sensorInterrupted:
            return String(localized: "The AirPods connection was interrupted. Reconnect them and try again.")
        }
    }
}

extension AxisCalibrationFailure {
    /// Short heading for the nod result screen.
    var title: String {
        switch self {
        case .noNodDetected, .inconsistentMotion:
            return String(localized: "Let's try that nod again")
        case .sensorInterrupted:
            return String(localized: "The nod didn't finish")
        case .needsBaseline:
            return String(localized: "Neutral position needed first")
        }
    }

    var message: String {
        switch self {
        case .noNodDetected:
            return String(localized: "We didn't see a nod — try a slightly bigger, slower nod.")
        case .inconsistentMotion:
            return String(localized: "That looked like a sideways tilt or turn — nod straight down and up.")
        case .sensorInterrupted:
            return String(localized: "The AirPods connection was interrupted during the nod. Check that both AirPods are in and connected, then try again.")
        case .needsBaseline:
            return String(localized: "The nod is measured from your neutral position. Calibrate your neutral position first, then do the nod.")
        }
    }
}

extension HeadAxisConvention {
    /// "Learned from your nod" or "Default" for Settings and Diagnostics.
    static func sourceTitle(learned: Bool) -> String {
        learned ? String(localized: "Learned from your nod") : String(localized: "Default")
    }
}

extension MockScenario {
    /// "gradualForwardSlouch" → "Gradual forward slouch".
    var displayName: String {
        var words = ""
        for character in rawValue {
            if character.isUppercase {
                words += " " + character.lowercased()
            } else {
                words.append(character)
            }
        }
        return words.prefix(1).uppercased() + words.dropFirst()
    }
}
