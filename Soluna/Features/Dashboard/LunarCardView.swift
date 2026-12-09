import SwiftUI

struct LunarCardView: View {
    let lunar: LunarSnapshot
    let timeZone: TimeZone

    var body: some View {
        PanelCard(title: String(localized: "Moon", comment: "Lunar card title"), systemImage: "moon") {
            VStack(alignment: .leading, spacing: 9) {
                HStack(spacing: 10) {
                    MoonDiscView(illumination: lunar.illuminationFraction, isWaxing: lunar.isWaxing)
                        .frame(width: 40, height: 40)
                        .accessibilityLabel(moonAccessibilityLabel)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(lunar.phaseName.localizedName)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Palette.primaryText)
                        Text(illuminationText)
                            .font(.system(size: 12))
                            .foregroundStyle(Palette.secondaryText)
                    }
                    Spacer(minLength: 0)
                }
                .accessibilityElement(children: .combine)

                Divider().overlay(Palette.separator)

                InfoRow(label: String(localized: "Moonrise", comment: "Lunar event"), value: moonriseText)
                InfoRow(label: String(localized: "Moonset", comment: "Lunar event"), value: moonsetText)

                if let next = nextMajorPhase {
                    InfoRow(
                        label: next.name.localizedName,
                        value: DisplayFormat.dayAndTime(next.date, timeZone: timeZone)
                    )
                }
            }
        }
    }

    private var illuminationText: String {
        String(
            localized: "\(DisplayFormat.percent(lunar.illuminationFraction)) illuminated",
            comment: "Illuminated fraction of the Moon"
        )
    }

    private var moonAccessibilityLabel: String {
        String(
            localized: "\(lunar.phaseName.localizedName), \(DisplayFormat.percent(lunar.illuminationFraction)) illuminated",
            comment: "VoiceOver description of the Moon"
        )
    }

    private var moonriseText: String { eventText(lunar.moonrise, rising: true) }
    private var moonsetText: String { eventText(lunar.moonset, rising: false) }

    /// Missing events are described honestly; no midnight or noon placeholder.
    private func eventText(_ date: Date?, rising: Bool) -> String {
        if let date {
            return DisplayFormat.time(date, timeZone: timeZone)
        }
        if lunar.isBelowHorizonAllDay {
            return String(localized: "Moon stays below the horizon", comment: "Lunar event missing")
        }
        if lunar.isCircumpolar {
            return String(localized: "Moon does not set today", comment: "Lunar event missing")
        }
        return rising
            ? String(localized: "Moon does not rise today", comment: "Lunar event missing")
            : String(localized: "Moon does not set today", comment: "Lunar event missing")
    }

    private var nextMajorPhase: (name: MoonPhase, date: Date)? {
        let candidates: [(MoonPhase, Date?)] = [
            (.newMoon, lunar.nextNewMoon),
            (.firstQuarter, lunar.nextFirstQuarter),
            (.fullMoon, lunar.nextFullMoon),
            (.lastQuarter, lunar.nextLastQuarter)
        ]
        let upcoming = candidates.compactMap { name, date in date.map { (name, $0) } }
        return upcoming.min { $0.1 < $1.1 }
    }
}
