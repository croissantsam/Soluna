import Foundation

/// Maps the Sun's geometric altitude to a `SolarState`.
///
/// Thresholds are documented on `SolarState`. They are deliberately fixed for
/// the first release; nothing in the UI may claim a different definition.
struct SolarStateClassifier: Sendable {
    static let daylightThreshold = 6.0
    static let goldenHourThreshold = 0.0
    static let blueHourThreshold = -4.0
    static let civilTwilightThreshold = -6.0
    static let nauticalTwilightThreshold = -12.0
    static let astronomicalTwilightThreshold = -18.0

    /// Altitude of a rising or setting Sun's centre, including 34′ of refraction
    /// and a 16′ solar semi-diameter.
    static let sunriseSunsetAltitude = -0.833

    func state(forAltitude altitude: Double) -> SolarState {
        switch altitude {
        case Self.daylightThreshold...:
            return .daylight
        case Self.goldenHourThreshold..<Self.daylightThreshold:
            return .goldenHour
        case Self.blueHourThreshold..<Self.goldenHourThreshold:
            return .blueHour
        case Self.civilTwilightThreshold..<Self.blueHourThreshold:
            return .civilTwilight
        case Self.nauticalTwilightThreshold..<Self.civilTwilightThreshold:
            return .nauticalTwilight
        case Self.astronomicalTwilightThreshold..<Self.nauticalTwilightThreshold:
            return .astronomicalTwilight
        default:
            return .night
        }
    }
}
