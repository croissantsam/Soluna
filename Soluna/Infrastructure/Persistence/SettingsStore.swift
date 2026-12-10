import CoreLocation
import Foundation

/// Preferences stored in `UserDefaults`. Only the minimum needed data is kept:
/// the location mode, one manual coordinate, a label and two feature switches.
/// Nothing leaves the Mac.
@MainActor
@Observable
final class SettingsStore {
    enum Key {
        static let locationMode = "soluna.locationMode"
        static let manualLatitude = "soluna.manualLatitude"
        static let manualLongitude = "soluna.manualLongitude"
        static let manualLabel = "soluna.manualLabel"
        static let hasManualLocation = "soluna.hasManualLocation"
        static let notificationsEnabled = "soluna.notificationsEnabled"
        static let pauseAnimations = "soluna.pauseAnimations"
        static let showNotchPanel = "soluna.showNotchPanel"
        static let language = "soluna.language"
    }

    private let defaults: UserDefaults

    var locationMode: LocationMode {
        didSet { defaults.set(locationMode.rawValue, forKey: Key.locationMode) }
    }

    var manualLatitude: Double {
        didSet { defaults.set(manualLatitude, forKey: Key.manualLatitude) }
    }

    var manualLongitude: Double {
        didSet { defaults.set(manualLongitude, forKey: Key.manualLongitude) }
    }

    var manualLabel: String {
        didSet { defaults.set(manualLabel, forKey: Key.manualLabel) }
    }

    /// False until the user has entered coordinates. There is no default place:
    /// the app never invents a location.
    var hasManualLocation: Bool {
        didSet { defaults.set(hasManualLocation, forKey: Key.hasManualLocation) }
    }

    var notificationsEnabled: Bool {
        didSet { defaults.set(notificationsEnabled, forKey: Key.notificationsEnabled) }
    }

    var pauseAnimations: Bool {
        didSet { defaults.set(pauseAnimations, forKey: Key.pauseAnimations) }
    }

    var showNotchPanel: Bool {
        didSet { defaults.set(showNotchPanel, forKey: Key.showNotchPanel) }
    }

    /// Interface language. `system` follows the Mac.
    var language: AppLanguage {
        didSet { defaults.set(language.rawValue, forKey: Key.language) }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let storedMode = defaults.string(forKey: Key.locationMode).flatMap(LocationMode.init(rawValue:))
        self.locationMode = storedMode ?? .automatic
        self.manualLatitude = defaults.object(forKey: Key.manualLatitude) as? Double ?? 0
        self.manualLongitude = defaults.object(forKey: Key.manualLongitude) as? Double ?? 0
        self.manualLabel = defaults.string(forKey: Key.manualLabel) ?? ""
        self.hasManualLocation = defaults.bool(forKey: Key.hasManualLocation)
        self.notificationsEnabled = defaults.bool(forKey: Key.notificationsEnabled)
        self.pauseAnimations = defaults.bool(forKey: Key.pauseAnimations)
        self.showNotchPanel = defaults.object(forKey: Key.showNotchPanel) as? Bool ?? true
        self.language = defaults.string(forKey: Key.language)
            .flatMap(AppLanguage.init(rawValue:)) ?? .system
    }

    /// `nil` when the manual coordinate is not usable, so callers never compute
    /// astronomy for an out-of-range value.
    var manualCoordinate: GeoCoordinate? {
        guard hasManualLocation else { return nil }
        let coordinate = GeoCoordinate(latitude: manualLatitude, longitude: manualLongitude)
        return coordinate.isValid ? coordinate : nil
    }
}

enum LocationMode: String, Codable, CaseIterable, Sendable {
    case automatic
    case manual

    var localizedName: String {
        switch self {
        case .automatic:
            String(localized: "Automatic", comment: "Location mode")
        case .manual:
            String(localized: "Manual", comment: "Location mode")
        }
    }
}
