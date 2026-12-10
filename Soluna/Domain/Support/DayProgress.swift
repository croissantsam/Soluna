import Foundation

/// Where the Sun is in its own cycle, for the bar under the sunrise and sunset
/// times.
///
/// - Daytime: from sunrise (0 %) to sunset (100 %), in amber.
/// - Night: from sunset (0 %) to the next sunrise (100 %), in silver. Before dawn
///   the bar counts from the sunset of the day before, so it keeps moving through
///   the whole night and never stands at 100 %.
/// - Polar day and polar night, where the Sun does not cross the horizon, fall
///   back to the share of the local day: no event is invented.
enum DayProgress {
    enum Phase: Equatable {
        case daylight
        case night
    }

    struct Sample {
        let fraction: Double
        let phase: Phase
    }

    /// - Parameter isSunUp: current Sun state from the classifier. It decides the
    ///   colour when no rise or set falls inside the local day, as happens far
    ///   from the Mac's own time zone.
    static func sample(
        at date: Date,
        solarDay: SolarDay,
        night: DateInterval?,
        isSunUp: Bool
    ) -> Sample {
        if let sunrise = solarDay.sunrise,
           let sunset = solarDay.sunset,
           sunset > sunrise {
            if date >= sunrise, date <= sunset {
                return Sample(fraction: fraction(of: date, in: sunrise...sunset), phase: .daylight)
            }
            if let night, night.duration > 0, night.start <= date, date <= night.end {
                return Sample(fraction: fraction(of: date, in: night.start...night.end), phase: .night)
            }
            // No night window at all: stay at the nearest end instead of guessing.
            return Sample(fraction: date < sunrise ? 0 : 1, phase: .night)
        }

        return Sample(
            fraction: fraction(of: date, in: solarDay.dayStart...solarDay.dayEnd),
            phase: solarDay.isPolarNight || !isSunUp ? .night : .daylight
        )
    }

    private static func fraction(of date: Date, in interval: ClosedRange<Date>) -> Double {
        let length = interval.upperBound.timeIntervalSince(interval.lowerBound)
        guard length > 0 else { return 0 }
        let value = date.timeIntervalSince(interval.lowerBound) / length
        return min(max(value, 0), 1)
    }
}
