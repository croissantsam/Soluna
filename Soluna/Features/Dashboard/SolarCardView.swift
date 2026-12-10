import SwiftUI

struct SolarCardView: View {
    let solarDay: SolarDay
    let currentState: SolarState
    let timeZone: TimeZone
    /// The night around `now`: from the sunset before it to the sunrise after it.
    let night: DateInterval?
    let now: Date

    var body: some View {
        PanelCard(title: String(localized: "Sun", comment: "Solar card title"), systemImage: "sun.max") {
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 7) {
                    Image(systemName: currentState.symbolName)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Palette.amber)
                    Text(currentState.localizedName)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Palette.primaryText)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel(
                    String(localized: "Current phase: \(currentState.localizedName)", comment: "VoiceOver label for the solar phase")
                )

                Divider().overlay(Palette.separator)

                InfoRow(label: String(localized: "Sunrise", comment: "Solar event"), value: sunriseText)
                InfoRow(label: String(localized: "Solar noon", comment: "Solar event"), value: solarNoonText)
                InfoRow(label: String(localized: "Sunset", comment: "Solar event"), value: sunsetText)

                // After sunset the card gives the night itself, the same numbers
                // as the notch card: its length and what is left of it.
                if !currentState.isSunlit, let night, night.duration > 0 {
                    let elapsed = min(max(now.timeIntervalSince(night.start), 0), night.duration)
                    InfoRow(
                        label: String(localized: "Night", comment: "Solar phase name"),
                        value: DisplayFormat.interval(night, timeZone: timeZone)
                    )
                    InfoRow(
                        label: String(localized: "Night left", comment: "Time left before sunrise"),
                        value: DisplayFormat.duration(night.duration - elapsed)
                    )
                }

                if let morning = solarDay.goldenHourMorning {
                    InfoRow(
                        label: String(localized: "Golden hour", comment: "Solar event"),
                        value: DisplayFormat.interval(morning, timeZone: timeZone)
                    )
                }
                if let evening = solarDay.goldenHourEvening {
                    InfoRow(
                        label: String(localized: "Golden hour (evening)", comment: "Solar event"),
                        value: DisplayFormat.interval(evening, timeZone: timeZone)
                    )
                }
                if let morning = solarDay.blueHourMorning {
                    InfoRow(
                        label: String(localized: "Blue hour", comment: "Solar event"),
                        value: DisplayFormat.interval(morning, timeZone: timeZone)
                    )
                }
                if let evening = solarDay.blueHourEvening {
                    InfoRow(
                        label: String(localized: "Blue hour (evening)", comment: "Solar event"),
                        value: DisplayFormat.interval(evening, timeZone: timeZone)
                    )
                }
            }
        }
    }

    // Events can be absent at high latitudes. The labels say so; no time is invented.
    private var sunriseText: String {
        if let sunrise = solarDay.sunrise { return DisplayFormat.time(sunrise, timeZone: timeZone) }
        if solarDay.isPolarDay { return String(localized: "Sun does not set today", comment: "Solar event missing in polar day") }
        if solarDay.isPolarNight { return String(localized: "Below horizon all day", comment: "Solar event missing in polar night") }
        return String(localized: "No sunrise today", comment: "Solar event missing")
    }

    private var sunsetText: String {
        if let sunset = solarDay.sunset { return DisplayFormat.time(sunset, timeZone: timeZone) }
        if solarDay.isPolarDay { return String(localized: "Sun does not set today", comment: "Solar event missing in polar day") }
        if solarDay.isPolarNight { return String(localized: "Below horizon all day", comment: "Solar event missing in polar night") }
        return String(localized: "No sunset today", comment: "Solar event missing")
    }

    private var solarNoonText: String {
        guard let noon = solarDay.solarNoon else {
            return String(localized: "Not available", comment: "Value missing")
        }
        return DisplayFormat.time(noon, timeZone: timeZone)
    }
}
