import SwiftUI

/// Content of the notch panel.
///
/// Compact: Sun or Moon symbol, state label, Moon disc and time. A click expands
/// it; the chevron collapses it. No hover tracking, so a pointer passing the
/// menu bar cannot open it by accident.
struct NotchView: View {
    let state: AppState
    let isExpanded: Bool
    let onExpand: () -> Void
    let onCollapse: () -> Void

    var body: some View {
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
            HStack(spacing: 8) {
                Image(systemName: state.snapshot == nil ? "sparkles" : state.solarState.symbolName)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(isSunlit ? Palette.amber : Palette.silver)
                Text(compactLabel)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Palette.primaryText)
                    .lineLimit(1)
                Spacer(minLength: 0)
                if let lunar = state.snapshot?.lunar {
                    MoonDiscView(illumination: lunar.illuminationFraction, isWaxing: lunar.isWaxing, showsGlow: false)
                        .frame(width: 15, height: 15)
                        .accessibilityLabel(
                            String(
                                localized: "\(lunar.phaseName.localizedName), \(DisplayFormat.percent(lunar.illuminationFraction)) illuminated",
                                comment: "VoiceOver description of the Moon"
                            )
                        )
                }
                Text(DisplayFormat.time(state.now, timeZone: .current))
                    .font(.system(size: 11))
                    .monospacedDigit()
                    .foregroundStyle(Palette.secondaryText)
            }
            .padding(.horizontal, 12)
            .frame(height: NotchController.compactSize.height)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint(Text(String(localized: "Click to expand", comment: "Accessibility hint")))
    }

    private var isSunlit: Bool {
        state.solarState == .daylight || state.solarState == .goldenHour
    }

    private var compactLabel: String {
        if state.needsLocationConsent {
            return String(localized: "Choose a location", comment: "Compact state label")
        }
        if state.snapshot == nil {
            return state.errorMessage == nil
                ? String(localized: "Calculating…", comment: "Compact state label")
                : String(localized: "Location unavailable", comment: "Compact state label")
        }
        return state.solarState.localizedName
    }

    private var expanded: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 8) {
                Text("Soluna")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(Palette.primaryText)
                Text(DisplayFormat.time(state.now, timeZone: .current))
                    .font(.system(size: 11))
                    .monospacedDigit()
                    .foregroundStyle(Palette.secondaryText)
                Spacer(minLength: 0)
                Button(action: onCollapse) {
                    Image(systemName: "chevron.up")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(Palette.secondaryText)
                        .padding(4)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(String(localized: "Collapse", comment: "Button")))
            }

            ScrollView {
                DashboardView(showsHeader: false)
            }
            .scrollIndicators(.never)
        }
        .padding(14)
        .frame(height: NotchController.expandedSize.height)
    }
}
