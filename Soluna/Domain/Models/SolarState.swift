import Foundation

/// The current state of the Sun relative to the horizon.
///
/// Bands are defined by the geometric (unrefracted) altitude of the Sun's centre.
/// The thresholds are chosen so every state is reachable and so the twilight
/// bands follow the usual civil / nautical / astronomical limits:
///
/// | State                | Sun altitude           |
/// |----------------------|------------------------|
/// | daylight             | ≥ +6°                  |
/// | goldenHour           | 0° … < +6°             |
/// | blueHour             | −4° … < 0°             |
/// | civilTwilight        | −6° … < −4°            |
/// | nauticalTwilight     | −12° … < −6°           |
/// | astronomicalTwilight | −18° … < −12°          |
/// | night                | < −18°                 |
///
/// Golden hour and blue hour have no single standard definition. This app uses
/// the photographic convention "golden hour = Sun up to 6° above the horizon"
/// and treats the part of civil twilight from −4° to 0° as the blue hour. The
/// UI wording follows these thresholds exactly.
enum SolarState: String, Codable, CaseIterable, Sendable {
    case night
    case astronomicalTwilight
    case nauticalTwilight
    case civilTwilight
    case blueHour
    case goldenHour
    case daylight

    var localizedName: String {
        switch self {
        case .night:
            String(localized: "Night", comment: "Solar phase name")
        case .astronomicalTwilight:
            String(localized: "Astronomical twilight", comment: "Solar phase name")
        case .nauticalTwilight:
            String(localized: "Nautical twilight", comment: "Solar phase name")
        case .civilTwilight:
            String(localized: "Civil twilight", comment: "Solar phase name")
        case .blueHour:
            String(localized: "Blue hour", comment: "Solar phase name")
        case .goldenHour:
            String(localized: "Golden hour", comment: "Solar phase name")
        case .daylight:
            String(localized: "Daylight", comment: "Solar phase name")
        }
    }

    /// True while the Sun is above the horizon: daylight and golden hour. The
    /// notch card reads this, so the day and the night layout switch together.
    var isSunlit: Bool {
        self == .daylight || self == .goldenHour
    }

    /// SF Symbol used next to the phase name.
    var symbolName: String {
        switch self {
        case .night: "moon.stars.fill"
        case .astronomicalTwilight: "moon.stars"
        case .nauticalTwilight: "moon"
        case .civilTwilight: "cloud.moon"
        case .blueHour: "cloud.sun"
        case .goldenHour: "sun.horizon.fill"
        case .daylight: "sun.max.fill"
        }
    }
}
