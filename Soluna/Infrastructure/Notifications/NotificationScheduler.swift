import Foundation
import UserNotifications

/// Schedules the optional notifications. Permission is requested only from
/// `setEnabled(true)`, which the settings toggle calls.
@MainActor
final class NotificationScheduler {
    private let center = UNUserNotificationCenter.current()
    private let prefix = "soluna.notification."

    /// Asks for permission. Returns false when the user declines.
    func requestAuthorization() async -> Bool {
        do {
            return try await center.requestAuthorization(options: [.alert, .sound])
        } catch {
            return false
        }
    }

    func clearScheduled() {
        let identifiers = ["sunrise", "sunset", "goldenHour", "fullMoon"].map { prefix + $0 }
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
    }

    /// Replaces every Soluna notification with a fresh set calculated from the
    /// snapshot. Identifiers are stable, so no duplicates can pile up.
    func schedule(from snapshot: AstronomySnapshot) {
        clearScheduled()

        let nextFullMoon = snapshot.lunar.nextFullMoon

        if let sunrise = snapshot.solarDay.sunrise {
            schedule(
                id: "sunrise",
                title: String(localized: "Sunrise in 10 minutes", comment: "Notification title"),
                body: String(
                    localized: "The Sun rises at \(DisplayFormat.time(sunrise, timeZone: snapshot.timeZone)).",
                    comment: "Notification body with the sunrise time"
                ),
                fireAt: sunrise.addingTimeInterval(-600)
            )
        }
        if let sunset = snapshot.solarDay.sunset {
            schedule(
                id: "sunset",
                title: String(localized: "Sunset in 10 minutes", comment: "Notification title"),
                body: String(
                    localized: "The Sun sets at \(DisplayFormat.time(sunset, timeZone: snapshot.timeZone)).",
                    comment: "Notification body with the sunset time"
                ),
                fireAt: sunset.addingTimeInterval(-600)
            )
        }
        // One golden-hour alert per day: the next interval still to come.
        if let golden = nextGoldenHour(in: snapshot.solarDay) {
            schedule(
                id: "goldenHour",
                title: String(localized: "Golden hour starts soon", comment: "Notification title"),
                body: String(
                    localized: "Warm light from \(DisplayFormat.time(golden.start, timeZone: snapshot.timeZone)) to \(DisplayFormat.time(golden.end, timeZone: snapshot.timeZone)).",
                    comment: "Notification body with the golden hour interval"
                ),
                fireAt: golden.start.addingTimeInterval(-600)
            )
        }
        if let nextFullMoon,
           let evening = Self.eveningAlertDate(near: nextFullMoon, timeZone: snapshot.timeZone) {
            schedule(
                id: "fullMoon",
                title: String(localized: "Full Moon tonight", comment: "Notification title"),
                body: String(
                    localized: "The Moon is full at \(DisplayFormat.dayAndTime(nextFullMoon, timeZone: snapshot.timeZone)).",
                    comment: "Notification body with the full moon instant"
                ),
                fireAt: evening
            )
        }
    }

    private func nextGoldenHour(in solarDay: SolarDay) -> DateInterval? {
        [solarDay.goldenHourMorning, solarDay.goldenHourEvening]
            .compactMap { $0 }
            .filter { $0.start > Date() }
            .min { $0.start < $1.start }
    }

    /// 19:30 local time on the day of the full Moon. "Tonight" is only true in
    /// the evening, so the alert is not tied to the exact full-Moon instant.
    private static func eveningAlertDate(near instant: Date, timeZone: TimeZone) -> Date? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        var components = calendar.dateComponents([.year, .month, .day], from: instant)
        components.hour = 19
        components.minute = 30
        return calendar.date(from: components)
    }

    private func schedule(id: String, title: String, body: String, fireAt date: Date) {
        guard date > Date() else { return }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let components = calendar.dateComponents(
            [.year, .month, .day, .hour, .minute, .second],
            from: date
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(identifier: prefix + id, content: content, trigger: trigger)
        center.add(request)
    }
}
