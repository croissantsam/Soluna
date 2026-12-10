import AppKit
import SwiftUI

/// Owns the settings window.
///
/// The app runs as a menu-bar utility without a Settings scene, so this window
/// is created directly. It can then be opened from the panel, the menu-bar menu
/// and the dashboard, using documented AppKit APIs only.
@MainActor
final class SettingsWindowController {
    private let state: AppState
    private var window: NSWindow?

    init(state: AppState) {
        self.state = state
    }

    func show() {
        let window = window ?? makeWindow()
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    private func makeWindow() -> NSWindow {
        let hosting = NSHostingView(
            rootView: SettingsView()
                .environment(state)
                .preferredColorScheme(.dark)
        )
        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: SettingsView.contentSize),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = String(localized: "SoluNotch Settings", comment: "Settings window title")
        window.contentView = hosting
        window.isReleasedWhenClosed = false
        window.center()
        self.window = window
        return window
    }
}
