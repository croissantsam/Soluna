import Foundation

/// Locale- and time-zone-aware display helpers. Views must not format dates
/// themselves so that every time follows the selected time zone.
enum DisplayFormat {
    static func time(_ date: Date, timeZone: TimeZone) -> String {
        let style = Date.FormatStyle(
            date: .omitted,
            time: .shortened,
            locale: .current,
            calendar: .current,
            timeZone: timeZone
        )
        return date.formatted(style)
    }

    static func dayAndTime(_ date: Date, timeZone: TimeZone) -> String {
        let style = Date.FormatStyle(
            date: .abbreviated,
            time: .shortened,
            locale: .current,
            calendar: .current,
            timeZone: timeZone
        )
        return date.formatted(style)
    }

    /// Day of the month and the full month name, e.g. "24 December" or
    /// "24 décembre". Used for the next full Moon, where a clock time is noise.
    static func dayAndMonth(_ date: Date, timeZone: TimeZone) -> String {
        let style = Date.FormatStyle(
            date: .omitted,
            time: .omitted,
            locale: .current,
            calendar: .current,
            timeZone: timeZone
        )
        .month(.wide)
        .day(.defaultDigits)
        return date.formatted(style)
    }

    static func interval(_ interval: DateInterval, timeZone: TimeZone) -> String {
        "\(time(interval.start, timeZone: timeZone)) – \(time(interval.end, timeZone: timeZone))"
    }

    /// A length of time such as "13 hr, 39 min", in the user's language. Hours and
    /// minutes only: a night is never written in seconds.
    static func duration(_ interval: TimeInterval) -> String {
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.hour, .minute]
        formatter.unitsStyle = .abbreviated
        formatter.maximumUnitCount = 2
        return formatter.string(from: max(0, interval)) ?? ""
    }

    static func percent(_ fraction: Double) -> String {
        fraction.formatted(.percent.precision(.fractionLength(0)))
    }
}
