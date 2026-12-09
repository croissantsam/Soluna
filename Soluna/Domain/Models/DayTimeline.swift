import Foundation

/// A 24-hour band breakdown for one local day, built with the same classifier
/// that drives the compact label so the graphic and the text always agree.
struct DayTimeline: Sendable, Equatable {
    struct Segment: Sendable, Equatable, Identifiable {
        let state: SolarState
        let interval: DateInterval

        var id: Date { interval.start }
    }

    let start: Date
    let end: Date
    let segments: [Segment]

    var isEmpty: Bool { segments.isEmpty }

    /// Position of `date` inside the day, clamped to 0…1.
    func fraction(of date: Date) -> Double {
        let total = end.timeIntervalSince(start)
        guard total > 0 else { return 0 }
        let elapsed = date.timeIntervalSince(start)
        return min(max(elapsed / total, 0), 1)
    }

    /// A compact, spoken description of the day for VoiceOver.
    func accessibilityDescription(timeZone: TimeZone) -> String {
        segments.map { segment in
            let start = DisplayFormat.time(segment.interval.start, timeZone: timeZone)
            let end = DisplayFormat.time(segment.interval.end, timeZone: timeZone)
            return "\(segment.state.localizedName) \(start)–\(end)"
        }
        .joined(separator: ", ")
    }
}
