import SwiftUI

/// Content of the notch panel.
///
/// On a display with a notch the panel is docked: the window starts at the top
/// edge and holds the notch band, so the card below reads as one piece with the
/// camera housing. Collapsed, the panel shows only a Sun or Moon symbol in the
/// menu bar beside the notch. Hovering that symbol, or clicking it, expands the
/// card; leaving it collapses the card.
///
/// The expanded card is a summary, not the dashboard: the current solar phase
/// with the time and the day's progress, then the Moon phase with the next full
/// Moon. The full dashboard lives in its own window.
///
/// On a display without a notch the panel is a small floating pill just below the
/// menu bar, with the same symbol, and a click expands it.
struct NotchView: View {
    let state: AppState
    /// Footprint of the camera housing; `.zero` on a display without a notch.
    let notchSize: CGSize
    let onExpand: () -> Void

    private var isExpanded: Bool { state.isPanelExpanded }
    private var timeZone: TimeZone { state.snapshot?.timeZone ?? .current }

    var body: some View {
        if notchSize.height > 0 {
            docked
        } else {
            floating
        }
    }

    // MARK: - Docked to the notch

    private var docked: some View {
        Group {
            if isExpanded {
                VStack(spacing: 0) {
                    Palette.panelBackground
                        .frame(width: notchSize.width, height: notchSize.height)
                    expanded
                        .background(Palette.panelBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .stroke(Palette.separator, lineWidth: 0.5)
                        )
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            } else {
                symbolButton
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .contentShape(Rectangle())
        .animation(state.settings.pauseAnimations ? nil : .easeOut(duration: 0.18), value: isExpanded)
    }

    /// Sun or Moon symbol, alone, in the menu bar beside the notch.
    private var symbolButton: some View {
        Button(action: onExpand) {
            Image(systemName: symbolName)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(isSunlit ? Palette.amber : Palette.silver)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(accessibilityLabel))
        .accessibilityHint(Text(String(localized: "Click to expand", comment: "Accessibility hint")))
    }

    // MARK: - Floating pill, no notch

    private var floating: some View {
        Group {
            if isExpanded {
                expanded
            } else {
                compact
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Palette.panelBackground)
        .clipShape(RoundedRectangle(cornerRadius: isExpanded ? 20 : 19, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: isExpanded ? 20 : 19, style: .continuous)
                .stroke(Palette.separator, lineWidth: 0.5)
        )
        .animation(state.settings.pauseAnimations ? nil : .easeOut(duration: 0.18), value: isExpanded)
    }

    private var compact: some View {
        Button(action: onExpand) {
            Image(systemName: symbolName)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(isSunlit ? Palette.amber : Palette.silver)
                .frame(width: NotchController.compactSize.width, height: NotchController.compactSize.height)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(accessibilityLabel))
        .accessibilityHint(Text(String(localized: "Click to expand", comment: "Accessibility hint")))
    }

    // MARK: - Expanded card

    private var expanded: some View {
        VStack(alignment: .leading, spacing: 18) {
            sunSection
            moonSection
        }
        .padding(18)
        .frame(width: NotchController.expandedSize.width, height: NotchController.expandedSize.height, alignment: .topLeading)
    }

    private var sunSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            sectionTitle(String(localized: "Sun", comment: "Solar card title"))

            if let day = state.snapshot?.solarDay {
                HStack(spacing: 9) {
                    Image(systemName: state.solarState.symbolName)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Palette.amber)
                    Text(state.solarState.localizedName)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Palette.primaryText)
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    Text(DisplayFormat.time(state.now, timeZone: timeZone))
                        .font(.system(size: 17, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(Palette.amber)
                }
                .accessibilityElement(children: .combine)

                Text(sunLine(day))
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.secondaryText)
                    .lineLimit(1)

                progressBar(fraction: dayProgress(day))
            } else {
                Text(accessibilityLabel)
                    .font(.system(size: 13))
                    .foregroundStyle(Palette.secondaryText)
            }
        }
    }

    private var moonSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            sectionTitle(String(localized: "Moon", comment: "Lunar card title"))

            if let lunar = state.snapshot?.lunar {
                HStack(spacing: 9) {
                    MoonDiscView(illumination: lunar.illuminationFraction, isWaxing: lunar.isWaxing, showsGlow: false)
                        .frame(width: 22, height: 22)
                    Text(lunar.phaseName.localizedName)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Palette.primaryText)
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    Text(DisplayFormat.percent(lunar.illuminationFraction))
                        .font(.system(size: 17, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(Palette.primaryText)
                }
                .accessibilityElement(children: .combine)

                if let fullMoon = lunar.nextFullMoon {
                    Text(
                        "\(String(localized: "Next full moon", comment: "Lunar event")) · \(DisplayFormat.dayAndMonth(fullMoon, timeZone: timeZone))"
                    )
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.secondaryText)
                    .lineLimit(1)
                }
            }
        }
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 10, weight: .semibold))
            .textCase(.uppercase)
            .kerning(0.6)
            .foregroundStyle(Palette.secondaryText)
    }

    /// Sunrise and sunset for today. A missing event shows a dash, never a guess.
    private func sunLine(_ day: SolarDay) -> String {
        let rise = day.sunrise.map { DisplayFormat.time($0, timeZone: timeZone) } ?? "–"
        let set = day.sunset.map { DisplayFormat.time($0, timeZone: timeZone) } ?? "–"
        let sunrise = String(localized: "Sunrise", comment: "Solar event")
        let sunset = String(localized: "Sunset", comment: "Solar event")
        return "\(sunrise) · \(rise) · \(sunset) · \(set)"
    }

    /// How much of the local day has passed, 0…1.
    private func dayProgress(_ day: SolarDay) -> Double {
        let length = day.dayEnd.timeIntervalSince(day.dayStart)
        guard length > 0 else { return 0 }
        return min(max(state.now.timeIntervalSince(day.dayStart) / length, 0), 1)
    }

    private func progressBar(fraction: Double) -> some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Palette.separator)
                Capsule()
                    .fill(Palette.amber)
                    .frame(width: max(2, proxy.size.width * fraction))
            }
        }
        .frame(height: 4)
        .accessibilityElement()
        .accessibilityLabel(Text(String(localized: "Day progress", comment: "Progress bar label")))
        .accessibilityValue(Text(DisplayFormat.percent(fraction)))
    }

    // MARK: - Shared

    private var isSunlit: Bool {
        state.solarState == .daylight || state.solarState == .goldenHour
    }

    /// Sun in daylight and golden hour, Moon the rest of the time.
    private var symbolName: String {
        state.solarState.symbolName
    }

    /// The reduced panel shows no text, so VoiceOver gets the state instead.
    private var accessibilityLabel: String {
        guard state.snapshot != nil else {
            return state.errorMessage == nil
                ? String(localized: "Calculating…", comment: "Compact state label")
                : String(localized: "Location unavailable", comment: "Compact state label")
        }
        return state.solarState.localizedName
    }
}
