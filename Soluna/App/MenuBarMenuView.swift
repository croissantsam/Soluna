import AppKit
import SwiftUI

/// The menu-bar entry: the fallback when a panel cannot be placed, and a stable
/// way to reach every action.
struct MenuBarMenuView: View {
    @Environment(AppState.self) private var state
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Button(String(localized: "Show SoluNotch", comment: "Menu item")) {
            openWindow(id: "dashboard")
            NSApp.activate()
        }

        Divider()

        Menu(String(localized: "Location", comment: "Menu item")) {
            Picker(
                String(localized: "Location mode", comment: "Menu item"),
                selection: Binding(
                    get: { state.settings.locationMode },
                    set: { mode in
                        state.settings.locationMode = mode
                        Task {
                            if mode == .automatic {
                                await state.requestAutomaticLocation()
                            } else {
                                await state.refresh()
                            }
                        }
                    }
                )
            ) {
                ForEach(LocationMode.allCases, id: \.self) { mode in
                    Text(mode.localizedName).tag(mode)
                }
            }
            .pickerStyle(.inline)
        }

        Toggle(
            String(localized: "Pause animations", comment: "Menu item"),
            isOn: Binding(
                get: { state.settings.pauseAnimations },
                set: { state.settings.pauseAnimations = $0 }
            )
        )

        Button(String(localized: "Settings…", comment: "Menu item")) {
            state.showSettings()
        }
        .keyboardShortcut(",")

        Divider()

        Button(String(localized: "Quit SoluNotch", comment: "Menu item")) {
            NSApp.terminate(nil)
        }
        .keyboardShortcut("q")
    }
}
