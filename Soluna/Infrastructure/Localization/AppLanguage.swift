import AppKit
import Foundation

/// Interface language for the app.
///
/// macOS chooses the interface language for a bundle only when the app starts,
/// so a change writes the choice into the app's own preferences (`AppleLanguages`
/// and `AppleLocale`) and then starts a fresh copy of the app.
enum AppLanguage: String, Codable, CaseIterable, Identifiable, Sendable {
    case system
    case english = "en"
    case french = "fr"
    case spanish = "es"
    case japanese = "ja"

    var id: String { rawValue }

    /// The name in its own language, so the list reads the same whatever is
    /// selected. The system option has no name of its own and is translated.
    var nativeName: String? {
        switch self {
        case .system: nil
        case .english: "English"
        case .french: "Français"
        case .spanish: "Español"
        case .japanese: "日本語"
        }
    }

    var localeIdentifier: String? {
        switch self {
        case .system: nil
        case .english: "en_US"
        case .french: "fr_FR"
        case .spanish: "es_ES"
        case .japanese: "ja_JP"
        }
    }

    /// The choice saved by the last launch, or the system language.
    static var stored: AppLanguage {
        UserDefaults.standard.string(forKey: SettingsStore.Key.language)
            .flatMap(AppLanguage.init(rawValue:)) ?? .system
    }

    /// Writes the choice where macOS reads it at the next launch. Picking the
    /// system language removes the keys, so the Mac decides again.
    func apply(defaults: UserDefaults = .standard) {
        if let localeIdentifier {
            defaults.set([rawValue], forKey: "AppleLanguages")
            defaults.set(localeIdentifier, forKey: "AppleLocale")
        } else {
            defaults.removeObject(forKey: "AppleLanguages")
            defaults.removeObject(forKey: "AppleLocale")
        }
    }

    /// Starts a new copy of the app and quits this one. The new copy reads the
    /// language written by `apply`.
    ///
    /// The current app quits only when the new copy starts. If it does not, the
    /// app stays open and calls `onFailure`, so the user keeps a running app.
    static func relaunch(onFailure: @escaping @MainActor () -> Void) {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.createsNewApplicationInstance = true
        NSWorkspace.shared.openApplication(
            at: Bundle.main.bundleURL,
            configuration: configuration
        ) { application, _ in
            Task { @MainActor in
                guard application != nil else {
                    onFailure()
                    return
                }
                NSApp.terminate(nil)
            }
        }
    }
}
