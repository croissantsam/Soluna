import Foundation

/// Solar events for one local day at one coordinate.
///
/// All values are optional on purpose: at high latitudes the Sun may not cross a
/// given altitude on that day. Missing events stay `nil`; they are never replaced
/// by midnight, noon or a guessed time.
struct SolarDay: Sendable, Equatable {
    /// Start of the local day (midnight in the event's time zone).
    let dayStart: Date
    /// End of the local day: exclusive, and usually 24 hours later (23 or 25 on
    /// daylight-saving transition days).
    let dayEnd: Date

    let sunrise: Date?
    let solarNoon: Date?
    let sunset: Date?

    let civilDawn: Date?
    let civilDusk: Date?
    let nauticalDawn: Date?
    let nauticalDusk: Date?
    let astronomicalDawn: Date?
    let astronomicalDusk: Date?

    let goldenHourMorning: DateInterval?
    let goldenHourEvening: DateInterval?
    let blueHourMorning: DateInterval?
    let blueHourEvening: DateInterval?

    /// Geometric altitude of the Sun at solar noon. Used to word polar day and
    /// polar night honestly.
    let solarNoonAltitudeDegrees: Double

    /// True when the Sun stays above the horizon for the whole local day.
    var isPolarDay: Bool {
        sunrise == nil && sunset == nil && solarNoonAltitudeDegrees > 0
    }

    /// True when the Sun stays below the horizon for the whole local day.
    var isPolarNight: Bool {
        sunrise == nil && sunset == nil && solarNoonAltitudeDegrees < 0
    }
}
