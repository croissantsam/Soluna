import SwiftUI

/// Content of the dashboard window. The notch card shows its own summary.
struct DashboardView: View {
    @Environment(AppState.self) private var state
    var showsHeader = true

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if showsHeader {
                header
            }

            if let snapshot = state.snapshot {
                SolarCardView(
                    solarDay: snapshot.solarDay,
                    currentState: state.solarState,
                    timeZone: snapshot.timeZone,
                    night: snapshot.night,
                    now: state.now
                )
                LunarCardView(lunar: snapshot.lunar, timeZone: snapshot.timeZone)
                DayTimelineView(timeline: snapshot.timeline, timeZone: snapshot.timeZone, now: state.now)
                footer(snapshot)
            } else {
                placeholder
            }
        }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                Text("SoluNotch")
                    .font(.system(size: 19, weight: .semibold, design: .rounded))
                    .foregroundStyle(Palette.primaryText)
                Text(String(localized: "A little universe in your notch.", comment: "App tagline"))
                    .font(.system(size: 10))
                    .foregroundStyle(Palette.secondaryText)
            }
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 1) {
                Text(DisplayFormat.time(state.now, timeZone: .current))
                    .font(.system(size: 13, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(Palette.primaryText)
                Text(locationLabel)
                    .font(.system(size: 10))
                    .foregroundStyle(Palette.secondaryText)
                    .lineLimit(1)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var locationLabel: String {
        state.snapshot?.locationLabel ?? String(localized: "No location yet", comment: "Location placeholder")
    }

    @ViewBuilder
    private var placeholder: some View {
        if state.needsLocationConsent {
            consentCard
        } else if let error = state.errorMessage {
            errorCard(error)
        } else {
            loadingCard
        }
    }

    private var consentCard: some View {
        PanelCard(title: String(localized: "Location", comment: "Card title"), systemImage: "location") {
            VStack(alignment: .leading, spacing: 9) {
                Text("SoluNotch uses your location to calculate local Sun and Moon times. Your coordinates stay on this Mac.")
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.primaryText)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) {
                    Button(String(localized: "Use my location", comment: "Button")) {
                        Task { await state.requestAutomaticLocation() }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Palette.amber)
                    .foregroundStyle(.black)

                    Button(String(localized: "Choose a manual location", comment: "Button")) {
                        state.showSettings()
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
    }

    private func errorCard(_ message: String) -> some View {
        PanelCard(title: String(localized: "Location", comment: "Card title"), systemImage: "exclamationmark.triangle") {
            VStack(alignment: .leading, spacing: 9) {
                Text(message)
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.primaryText)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) {
                    Button(String(localized: "Try again", comment: "Button")) {
                        Task { await state.refresh(allowPrompt: true) }
                    }
                    .buttonStyle(.bordered)

                    Button(String(localized: "Location settings", comment: "Button")) {
                        state.showSettings()
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
    }

    private var loadingCard: some View {
        PanelCard(title: String(localized: "Calculating", comment: "Loading state"), systemImage: "sparkles") {
            Text("Working out the Sun and Moon for your location…")
                .font(.system(size: 12))
                .foregroundStyle(Palette.secondaryText)
        }
    }

    private func footer(_ snapshot: AstronomySnapshot) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "location")
                .font(.system(size: 9))
            Text(state.locationSourceDescription)
            Spacer(minLength: 6)
            Text(
                String(
                    localized: "Updated \(DisplayFormat.time(snapshot.generatedAt, timeZone: snapshot.timeZone))",
                    comment: "Last calculation time"
                )
            )
            Spacer(minLength: 6)
            Button {
                state.showSettings()
            } label: {
                Label(String(localized: "Settings…", comment: "Button"), systemImage: "gearshape")
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(String(localized: "Settings…", comment: "Button")))
        }
        .font(.system(size: 10))
        .foregroundStyle(Palette.secondaryText)
        .accessibilityElement(children: .combine)
    }
}
