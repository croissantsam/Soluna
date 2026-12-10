import AppKit
import SwiftUI

struct LocationSettingsView: View {
    @Environment(AppState.self) private var state

    var body: some View {
        @Bindable var settings = state.settings

        Form {
            Section {
                Picker(String(localized: "Location mode", comment: "Settings label"), selection: $settings.locationMode) {
                    ForEach(LocationMode.allCases, id: \.self) { mode in
                        Text(mode.localizedName).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .onChange(of: settings.locationMode) { _, mode in
                    Task {
                        if mode == .automatic {
                            await state.requestAutomaticLocation()
                        } else {
                            await state.refresh()
                        }
                    }
                }

                HStack {
                    Text(String(localized: "Permission", comment: "Settings label"))
                    Spacer()
                    Text(permissionText)
                        .foregroundStyle(.secondary)
                }

                Button(String(localized: "Open Location settings…", comment: "Button")) {
                    guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_LocationServices") else { return }
                    NSWorkspace.shared.open(url)
                }
                .buttonStyle(.link)
            } header: {
                Text(String(localized: "Location", comment: "Settings section"))
            } footer: {
                Text("SoluNotch asks for location only when you choose Automatic. Coordinates never leave this Mac, and astronomy works offline afterwards.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section {
                TextField(String(localized: "Latitude", comment: "Settings field"), value: $settings.manualLatitude, format: .number.precision(.fractionLength(0...6)))
                    .onChange(of: settings.manualLatitude) { _, _ in settings.hasManualLocation = true }
                TextField(String(localized: "Longitude", comment: "Settings field"), value: $settings.manualLongitude, format: .number.precision(.fractionLength(0...6)))
                    .onChange(of: settings.manualLongitude) { _, _ in settings.hasManualLocation = true }
                TextField(String(localized: "Label (optional)", comment: "Settings field"), text: $settings.manualLabel)

                if !settings.hasManualLocation {
                    Text("Enter a latitude and longitude, then choose Use this location.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else if settings.manualCoordinate == nil {
                    Text("Latitude must be between −90 and 90 and longitude between −180 and 180.")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }

                Button(String(localized: "Use this location", comment: "Button")) {
                    settings.locationMode = .manual
                    Task { await state.refresh() }
                }
                .disabled(settings.manualCoordinate == nil)
            } header: {
                Text(String(localized: "Manual location", comment: "Settings section"))
            } footer: {
                Text("No geocoding is used: enter coordinates yourself. Times are shown in your Mac's time zone.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .padding()
    }

    private var permissionText: String {
        switch state.locationAuthorizationStatus {
        case .authorized, .authorizedAlways:
            String(localized: "Allowed", comment: "Location permission state")
        case .denied:
            String(localized: "Denied", comment: "Location permission state")
        case .restricted:
            String(localized: "Restricted", comment: "Location permission state")
        case .notDetermined:
            String(localized: "Not requested yet", comment: "Location permission state")
        @unknown default:
            String(localized: "Unknown", comment: "Location permission state")
        }
    }
}
