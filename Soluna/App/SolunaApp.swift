import SwiftUI

@main
struct SolunaApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var state = AppState.shared

    var body: some Scene {
        // A menu-bar utility: the menu-bar item and the notch panel, nothing
        // else. Settings has its own window, opened on request.
        MenuBarExtra {
            MenuBarMenuView()
                .environment(state)
        } label: {
            Image(systemName: "moon.stars.fill")
                .accessibilityLabel(Text("SoluNotch"))
        }
        .menuBarExtraStyle(.menu)
    }
}
