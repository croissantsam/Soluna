import SwiftUI

@main
struct SolunaApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var state = AppState.shared

    var body: some Scene {
        // A menu-bar utility: nothing but the menu-bar item and the panel at
        // launch. The dashboard window opens only on request.
        Window("SoluNotch", id: "dashboard") {
            DashboardWindowView()
                .environment(state)
                .preferredColorScheme(.dark)
        }
        .defaultSize(width: 440, height: 760)
        .defaultLaunchBehavior(.suppressed)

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
