import AppKit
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
                Picker(
                    String(localized: "Language", comment: "Settings label"),
                    selection: Binding(
                        get: { settings.language },
                        set: { state.changeLanguage(to: $0) }
                    )
                ) {
                    Text(String(localized: "System", comment: "Language option that follows the Mac"))
                        .tag(AppLanguage.system)
                    ForEach(AppLanguage.allCases.filter { $0 != .system }) { language in
                        Text(language.nativeName ?? language.rawValue).tag(language)
                    }
                }
                .pickerStyle(.menu)

                Text("SoluNotch restarts to apply the language.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } header: {
                Text(String(localized: "Language", comment: "Settings section"))
            }

            Section {
                Toggle(
                    String(localized: "Start SoluNotch at login", comment: "Settings toggle"),
                    isOn: Binding(
                        get: { state.loginItem.isEnabled },
                        set: { enabled in state.loginItem.setEnabled(enabled) }
                    )
                )

                if state.loginItem.requiresApproval {
                    Text("macOS needs your approval. Allow SoluNotch in System Settings, General, Login Items.")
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
                    String(localized: "Show SoluNotch in the notch", comment: "Settings toggle"),
                    isOn: Binding(
                        get: { settings.showNotchPanel },
                        set: { value in
                            settings.showNotchPanel = value
                            state.syncPanelVisibility()
                        }
                    )
                )
                Text("SoluNotch places its panel just below the menu bar, centred on the display. It never covers the camera and stays out of full-screen apps.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } header: {
                Text(String(localized: "Panel", comment: "Settings section"))
            }
        }
        .formStyle(.grouped)
        .padding()
        // The app quits only when the new copy starts. If it does not, the user
        // keeps this window and can try again or open the app by hand.
        .alert(
            String(localized: "SoluNotch could not restart", comment: "Language restart alert title"),
            isPresented: Binding(
                get: { state.languageRestartFailed },
                set: { presented in
                    if !presented { state.dismissLanguageRestartFailure() }
                }
            )
        ) {
            Button(String(localized: "Restart now", comment: "Language restart alert button")) {
                state.retryLanguageRestart()
            }
            Button(String(localized: "OK", comment: "Alert button")) {
                state.dismissLanguageRestartFailure()
            }
        } message: {
            Text("Quit SoluNotch, then open it again to use the new language.")
        }
        // macOS can change the login item while the app is open, so read the
        // status again each time this tab appears.
        .onAppear { state.loginItem.refresh() }
    }

}

struct AboutSettingsView: View {
    @Environment(AppState.self) private var state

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
            Text("SoluNotch")
                .font(.system(size: 20, weight: .semibold, design: .rounded))
            Text(String(localized: "A little universe in your notch.", comment: "App tagline"))
                .font(.callout)
                .foregroundStyle(.secondary)
            Text(String(localized: "Version \(version)", comment: "Version line"))
                .font(.caption)
                .foregroundStyle(.secondary)

            updateSection

            Divider().padding(.vertical, 6)
            Text("Sun and Moon positions are calculated on this Mac with published formulae. SoluNotch needs no account, and only the update check uses the network. Rise and set times are estimates for a standard horizon; real terrain and elevation are not modelled.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(24)
    }

    /// The check runs only on a click, so the app stays offline unless asked.
    private var updateSection: some View {
        VStack(spacing: 6) {
            Button {
                Task { await state.checkForUpdates() }
            } label: {
                Text(
                    state.isCheckingForUpdates
                        ? String(localized: "Checking…", comment: "Update button while checking")
                        : String(localized: "Check for updates", comment: "Update button")
                )
            }
            .controlSize(.small)
            .disabled(state.isCheckingForUpdates)

            if let result = state.updateResult {
                updateResult(result)
            }
        }
        .padding(.top, 2)
    }

    /// The answer of the last check, with the right next step: Terminal for a
    /// Homebrew install, the download page for a manual one.
    @ViewBuilder
    private func updateResult(_ result: UpdateCheckResult) -> some View {
        switch result {
        case .upToDate(let latest):
            Text(String(localized: "SoluNotch \(latest) is the latest version.", comment: "Update check result"))
                .font(.caption)
                .foregroundStyle(.secondary)
        case .available(let latest, let releaseURL):
            VStack(spacing: 4) {
                Text(String(localized: "Version \(latest) is available.", comment: "Update check result"))
                    .font(.caption)
                    .fontWeight(.medium)
                if UpdateChecker.isHomebrewInstall {
                    Text("Installed with Homebrew. Update with this command in Terminal:")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("brew upgrade --cask solunotch")
                        .font(.system(.caption2, design: .monospaced))
                        .textSelection(.enabled)
                } else {
                    // A button, not a Link, so the text matches the check button.
                    Button(String(localized: "Open the download page", comment: "Update button")) {
                        NSWorkspace.shared.open(releaseURL)
                    }
                    .controlSize(.small)
                }
            }
        case .failed:
            VStack(spacing: 2) {
                Text(String(localized: "Could not check for updates.", comment: "Update check result"))
                    .font(.caption)
                Text("Check your connection and try again.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
