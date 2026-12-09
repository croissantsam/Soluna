import Foundation
import Observation
import ServiceManagement

/// Owns the "Start at login" login item.
///
/// Uses `SMAppService.mainApp`, the supported macOS 13 and later API. macOS is
/// the source of truth: the status is read back after every change and each
/// time the settings tab opens, so the switch cannot drift from System Settings.
@MainActor
@Observable
final class LoginItemController {
    private(set) var isEnabled = false
    /// macOS registered the app but wants the user to allow it in System
    /// Settings, General, Login Items.
    private(set) var requiresApproval = false
    private(set) var errorMessage: String?

    private let service = SMAppService.mainApp

    init() {
        refresh()
    }

    func refresh() {
        isEnabled = service.status == .enabled
        requiresApproval = service.status == .requiresApproval
    }

    func setEnabled(_ enabled: Bool) {
        errorMessage = nil
        do {
            if enabled {
                try service.register()
            } else {
                try service.unregister()
            }
        } catch {
            errorMessage = error.localizedDescription
        }
        refresh()
    }
}
