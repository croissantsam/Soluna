import SwiftUI

/// Content of the notch panel.
///
/// On a display with a notch the panel is docked: the window starts at the top
/// edge and holds the notch band, so the card below reads as one piece with the
/// camera housing. Collapsed, the panel shows only a Sun or Moon symbol in the
/// menu bar beside the notch. Hovering that symbol, or clicking it, expands the
/// card; leaving it collapses the card.
///
/// The expanded card is a summary, not the dashboard. While the Sun is up it
/// shows the current Sun phase with the time, sunrise and sunset, and the day's
/// progress. After the Sun sets it shows the Moon phase with the time, the length
/// of the night from sunset to sunrise, how much of it is left, and the progress
/// of the night. Sunrise and sunset leave the card at sunset, so no time that has
/// passed stays on screen. The full day timeline lives in the dashboard window.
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
                    // The notch itself. The card continues from it, so this space
                    // stays empty and the same black fills both.
                    Color.clear
                        .frame(width: notchSize.width, height: notchSize.height)
                    expanded
                }
                .background(Palette.background)
                .clipShape(notchExtension)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            } else {
                notchButton
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .contentShape(Rectangle())
        .animation(state.settings.pauseAnimations ? nil : .easeOut(duration: 0.18), value: isExpanded)
    }

    /// The collapsed target: the notch itself, plus the Sun or Moon symbol in the
    /// menu bar to its right. A click anywhere on it opens the card.
    private var notchButton: some View {
        Button(action: onExpand) {
            HStack(spacing: 0) {
                Spacer(minLength: 0)
                Image(systemName: symbolName)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(isSunlit ? Palette.amber : Palette.silver)
                    .frame(width: NotchController.symbolSize.width, height: notchSize.height)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(accessibilityLabel))
        .accessibilityHint(Text(String(localized: "Click to expand", comment: "Accessibility hint")))
    }

    private var notchExtension: NotchExtensionShape {
        NotchExtensionShape()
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
        Group {
            if state.needsLocationConsent {
                consentSection
            } else if let error = state.errorMessage {
                errorSection(error)
            } else if isSunlit {
                sunSection
            } else {
                moonSection
            }
        }
        .padding(18)
        .frame(width: NotchController.expandedSize.width, alignment: .topLeading)
    }

    /// No location yet: the card asks for it, so the panel never sits on a
    /// placeholder. macOS shows its prompt only after this click.
    private var consentSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(String(localized: "Location", comment: "Card title"))
            Text("SoluNotch uses your location to calculate local Sun and Moon times. Your coordinates stay on this Mac.")
                .font(.system(size: 12))
                .foregroundStyle(Palette.primaryText)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                pillButton(
                    String(localized: "Use my location", comment: "Button"),
                    isPrimary: true
                ) {
                    Task { await state.requestAutomaticLocation() }
                }
                pillButton(String(localized: "Choose a manual location", comment: "Button")) {
                    state.showSettings()
                }
            }
        }
    }

    /// A failed fix: the card says what failed and how to retry.
    private func errorSection(_ message: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(String(localized: "Location", comment: "Card title"))
            Text(message)
                .font(.system(size: 12))
                .foregroundStyle(Palette.primaryText)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                pillButton(String(localized: "Try again", comment: "Button"), isPrimary: true) {
                    Task { await state.refresh(allowPrompt: true) }
                }
                pillButton(String(localized: "Location settings", comment: "Button")) {
                    state.showSettings()
                }
            }
        }
    }

    /// A button drawn here, not by AppKit: the panel is not a key window, so
    /// standard buttons render grey and hard to read.
    private func pillButton(
        _ title: String,
        isPrimary: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11, weight: isPrimary ? .semibold : .regular))
                .foregroundStyle(isPrimary ? Color.black : Palette.primaryText)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(
                    Capsule().fill(isPrimary ? Palette.amber : Palette.separator)
                )
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(title))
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

                progressBar(
                    sample: DayProgress.sample(
                        at: state.now,
                        solarDay: day,
                        night: state.snapshot?.night,
                        isSunUp: isSunlit
                    )
                )
            } else {
                Text(accessibilityLabel)
                    .font(.system(size: 13))
                    .foregroundStyle(Palette.secondaryText)
            }
        }
    }

    /// The card after the Sun has set. Sunrise and sunset are gone: the Moon
    /// takes their place, with the same shape as the day card.
    private var moonSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            sectionTitle(
                String(localized: "Moon", comment: "Lunar card title"),
                trailing: state.snapshot.map { illuminationLine($0.lunar) }
            )

            if let snapshot = state.snapshot {
                HStack(spacing: 9) {
                    Image(systemName: state.solarState.symbolName)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Palette.silver)
                    Text(snapshot.lunar.phaseName.localizedName)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Palette.primaryText)
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    Text(DisplayFormat.time(state.now, timeZone: timeZone))
                        .font(.system(size: 17, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(Palette.silver)
                }
                .accessibilityElement(children: .combine)

                Text(nightLine)
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.secondaryText)
                    .lineLimit(1)

                progressBar(
                    sample: DayProgress.sample(
                        at: state.now,
                        solarDay: snapshot.solarDay,
                        night: snapshot.night,
                        isSunUp: isSunlit
                    )
                )
            } else {
                Text(accessibilityLabel)
                    .font(.system(size: 13))
                    .foregroundStyle(Palette.secondaryText)
            }
        }
    }

    /// An optional small value on the right of a section title, such as the
    /// illuminated share of the Moon.
    private func sectionTitle(_ text: String, trailing: String? = nil) -> some View {
        HStack(spacing: 8) {
            Text(text)
            if let trailing {
                Spacer(minLength: 8)
                Text(trailing)
                    .lineLimit(1)
            }
        }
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

    /// The night itself: from sunset to sunrise, its length and how much of it is
    /// left. The bar under it shows where the clock stands in that span. Without
    /// a sunset and a sunrise the card shows a dash, never a guess.
    private var nightLine: String {
        let night = String(localized: "Night", comment: "Solar phase name")
        guard let interval = state.snapshot?.night, interval.duration > 0 else {
            return "\(night) · –"
        }
        let elapsed = min(max(state.now.timeIntervalSince(interval.start), 0), interval.duration)
        let left = String(
            localized: "\(DisplayFormat.duration(interval.duration - elapsed)) left",
            comment: "Time left before sunrise"
        )
        return "\(night) · \(DisplayFormat.duration(interval.duration)) · \(left)"
    }

    private func illuminationLine(_ lunar: LunarSnapshot) -> String {
        String(
            localized: "\(DisplayFormat.percent(lunar.illuminationFraction)) illuminated",
            comment: "Illuminated fraction of the Moon"
        )
    }

    /// Amber through the day, silver through the night: the same bar, the same
    /// meaning, whichever side of sunset the clock is on.
    private func progressBar(sample: DayProgress.Sample) -> some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Palette.separator)
                Capsule()
                    .fill(sample.phase == .daylight ? Palette.amber : Palette.silver)
                    .frame(width: max(2, proxy.size.width * sample.fraction))
            }
        }
        .frame(height: 4)
        .accessibilityElement()
        .accessibilityLabel(
            Text(
                sample.phase == .daylight
                    ? String(localized: "Day progress", comment: "Progress bar label")
                    : String(localized: "Night progress", comment: "Progress bar label")
            )
        )
        .accessibilityValue(Text(DisplayFormat.percent(sample.fraction)))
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
        if state.needsLocationConsent {
            return String(localized: "No location yet", comment: "Compact state label")
        }
        guard state.snapshot != nil else {
            return state.errorMessage == nil
                ? String(localized: "Calculating…", comment: "Compact state label")
                : String(localized: "Location unavailable", comment: "Compact state label")
        }
        return state.solarState.localizedName
    }
}

/// Outline of the open panel. The card starts at the very top edge of the screen
/// and is square there, so it reads as the notch and the menu bar growing
/// downward. Only the bottom corners are rounded.
struct NotchExtensionShape: Shape {
    var bottomRadius: CGFloat = 20

    func path(in rect: CGRect) -> Path {
        let corner = max(0, min(bottomRadius, rect.width / 2, rect.height))
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - corner))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX - corner, y: rect.maxY),
            control: CGPoint(x: rect.maxX, y: rect.maxY)
        )
        path.addLine(to: CGPoint(x: rect.minX + corner, y: rect.maxY))
        path.addQuadCurve(
            to: CGPoint(x: rect.minX, y: rect.maxY - corner),
            control: CGPoint(x: rect.minX, y: rect.maxY)
        )
        path.closeSubpath()
        return path
    }
}
