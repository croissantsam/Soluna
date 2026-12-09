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

    static func interval(_ interval: DateInterval, timeZone: TimeZone) -> String {
        "\(time(interval.start, timeZone: timeZone)) – \(time(interval.end, timeZone: timeZone))"
    }

    static func percent(_ fraction: Double) -> String {
        fraction.formatted(.percent.precision(.fractionLength(0)))
    }
}
