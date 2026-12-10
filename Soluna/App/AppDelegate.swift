import AppKit

/// Creates the windows and starts the clock. Kept out of `AppState` so that
/// window management and calculation stay separate.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var notchController: NotchController?
    private var settingsWindowController: SettingsWindowController?

    override init() {
        super.init()
        // Apply the saved interface language before any view reads a string.
        AppLanguage.stored.apply()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let state = AppState.shared

        let settingsController = SettingsWindowController(state: state)
        state.settingsWindowController = settingsController
        settingsWindowController = settingsController

        let controller = NotchController(state: state)
        state.panelController = controller
        notchController = controller
        controller.syncVisibility()

        // No permission prompt at launch: this reads automatic location only if
        // the user already allowed it, and otherwise shows the consent card.
        Task { await state.refresh() }
    }

    func applicationWillTerminate(_ notification: Notification) {
        AppState.shared.stopClock()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}
