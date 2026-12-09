import Foundation

/// One immutable bundle of everything the UI needs for one instant and place.
struct AstronomySnapshot: Sendable {
    let coordinate: GeoCoordinate
    let timeZone: TimeZone
    let locationLabel: String
    let generatedAt: Date
    let solarDay: SolarDay
    let lunar: LunarSnapshot
    let timeline: DayTimeline
}

enum AstronomyError: LocalizedError {
    case invalidCoordinate

    var errorDescription: String? {
        switch self {
        case .invalidCoordinate:
            String(
                localized: "The location is not valid. Check the latitude and longitude.",
                comment: "Error shown when a manual location is out of range"
            )
        }
    }
}

/// The calculation boundary used by the app.
///
/// The bundled implementation is synchronous. It keeps the async signature so
/// callers never block the main actor and so another implementation could be
/// swapped in later. No network access happens behind this protocol.
protocol AstronomyCalculating: Sendable {
    func solarDay(
        for date: Date,
        coordinate: GeoCoordinate,
        timeZone: TimeZone
    ) async throws -> SolarDay

    func lunarSnapshot(
        for date: Date,
        coordinate: GeoCoordinate,
        timeZone: TimeZone
    ) async throws -> LunarSnapshot

    func dayTimeline(
        forDayOf date: Date,
        coordinate: GeoCoordinate,
        timeZone: TimeZone
    ) async throws -> DayTimeline
}
