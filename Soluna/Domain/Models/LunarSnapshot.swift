import Foundation

enum MoonPhase: String, Codable, CaseIterable, Sendable {
    case newMoon
    case waxingCrescent
    case firstQuarter
    case waxingGibbous
    case fullMoon
    case waningGibbous
    case lastQuarter
    case waningCrescent

    var localizedName: String {
        switch self {
        case .newMoon: String(localized: "New Moon", comment: "Moon phase name")
        case .waxingCrescent: String(localized: "Waxing crescent", comment: "Moon phase name")
        case .firstQuarter: String(localized: "First quarter", comment: "Moon phase name")
        case .waxingGibbous: String(localized: "Waxing gibbous", comment: "Moon phase name")
        case .fullMoon: String(localized: "Full Moon", comment: "Moon phase name")
        case .waningGibbous: String(localized: "Waning gibbous", comment: "Moon phase name")
        case .lastQuarter: String(localized: "Last quarter", comment: "Moon phase name")
        case .waningCrescent: String(localized: "Waning crescent", comment: "Moon phase name")
        }
    }
}

/// A Moon observation for one instant at one coordinate.
struct LunarSnapshot: Sendable, Equatable {
    /// Sun–Moon–Earth phase angle in degrees (0 = full, 180 = new).
    let phaseAngleDegrees: Double
    /// Illuminated fraction of the visible disc, 0…1. Calculated from the phase
    /// angle, not inferred from the phase name.
    let illuminationFraction: Double
    let phaseName: MoonPhase
    /// Apparent geocentric elongation, Moon longitude minus Sun longitude, 0…360.
    let elongationDegrees: Double
    /// True while the illuminated fraction grows.
    let isWaxing: Bool
    let distanceKilometers: Double

    let moonrise: Date?
    let moonset: Date?
    /// Geometric altitude of the Moon at its highest point during the local day.
    let maxAltitudeDegrees: Double

    let nextNewMoon: Date?
    let nextFirstQuarter: Date?
    let nextFullMoon: Date?
    let nextLastQuarter: Date?

    /// True when the Moon stays above the horizon for the whole local day.
    var isCircumpolar: Bool { moonrise == nil && moonset == nil && maxAltitudeDegrees > 0 }

    /// True when the Moon stays below the horizon for the whole local day.
    var isBelowHorizonAllDay: Bool { moonrise == nil && moonset == nil && maxAltitudeDegrees <= 0 }
}
