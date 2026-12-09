import SwiftUI

struct SettingsView: View {
    static let contentSize = CGSize(width: 470, height: 430)

    var body: some View {
        TabView {
            LocationSettingsView()
                .tabItem { Label(String(localized: "Location", comment: "Settings tab"), systemImage: "location") }
            GeneralSettingsView()
                .tabItem { Label(String(localized: "General", comment: "Settings tab"), systemImage: "gearshape") }
            AboutSettingsView()
                .tabItem { Label(String(localized: "About", comment: "Settings tab"), systemImage: "info.circle") }
        }
        .frame(width: Self.contentSize.width, height: Self.contentSize.height)
    }
}

struct GeneralSettingsView: View {
    @Environment(AppState.self) private var state

    var body: some View {
        @Bindable var settings = state.settings

        Form {
            Section {
                Toggle(
                    String(localized: "Start Soluna at login", comment: "Settings toggle"),
                    isOn: Binding(
                        get: { state.loginItem.isEnabled },
                        set: { enabled in state.loginItem.setEnabled(enabled) }
                    )
                )

                if state.loginItem.requiresApproval {
                    Text("macOS needs your approval. Allow Soluna in System Settings, General, Login Items.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                if let error = state.loginItem.errorMessage {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            } header: {
                Text(String(localized: "Startup", comment: "Settings section"))
            }

            Section {
                Toggle(
                    String(localized: "Notify me about sunrise, sunset and golden hour", comment: "Settings toggle"),
                    isOn: Binding(
                        get: { settings.notificationsEnabled },
                        set: { enabled in
                            Task { await state.setNotificationsEnabled(enabled) }
                        }
                    )
                )
                Text(
                    "Notifications are off by default. Permission is requested only when you switch this on."
                )
                .font(.caption)
                .foregroundStyle(.secondary)
            } header: {
                Text(String(localized: "Notifications", comment: "Settings section"))
            }

            Section {
                Toggle(String(localized: "Pause animations", comment: "Settings toggle"), isOn: $settings.pauseAnimations)
                Toggle(
                    String(localized: "Show Soluna in the notch", comment: "Settings toggle"),
                    isOn: Binding(
                        get: { settings.showNotchPanel },
                        set: { value in
                            settings.showNotchPanel = value
                            state.syncPanelVisibility()
                        }
                    )
                )
                Text("Soluna places its panel just below the menu bar, centred on the display. It never covers the camera and stays out of full-screen apps.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } header: {
                Text(String(localized: "Panel", comment: "Settings section"))
            }
        }
        .formStyle(.grouped)
        .padding()
        // macOS can change the login item while the app is open, so read the
        // status again each time this tab appears.
        .onAppear { state.loginItem.refresh() }
    }
}

struct AboutSettingsView: View {
    private var version: String {
        let short = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(short) (\(build))"
    }

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "moon.stars.fill")
                .font(.system(size: 34))
                .foregroundStyle(Palette.silver)
            Text("Soluna")
                .font(.system(size: 20, weight: .semibold, design: .rounded))
            Text(String(localized: "A little universe in your notch.", comment: "App tagline"))
                .font(.callout)
                .foregroundStyle(.secondary)
            Text(String(localized: "Version \(version)", comment: "Version line"))
                .font(.caption)
                .foregroundStyle(.secondary)
            Divider().padding(.vertical, 6)
            Text("Sun and Moon positions are calculated on this Mac with published formulae. Soluna needs no account and no network connection. Rise and set times are estimates for a standard horizon; real terrain and elevation are not modelled.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(24)
    }
}
