import SwiftUI

struct SolarCardView: View {
    let solarDay: SolarDay
    let currentState: SolarState
    let timeZone: TimeZone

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
