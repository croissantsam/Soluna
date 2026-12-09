import CoreLocation
import Foundation

enum LocationError: LocalizedError {
    case permissionDenied
    case permissionRestricted
    case unavailable
    case timedOut

    var errorDescription: String? {
        switch self {
        case .permissionDenied:
            String(
                localized: "Location access is off. Turn it on in Settings, or choose a manual location.",
                comment: "Location error when permission was denied"
            )
        case .permissionRestricted:
            String(
                localized: "Location is restricted on this Mac. Choose a manual location instead.",
                comment: "Location error when permission is restricted"
            )
        case .unavailable:
            String(
                localized: "Your location is not available right now. Choose a manual location instead.",
                comment: "Location error when no fix could be obtained"
            )
        case .timedOut:
            String(
                localized: "Getting your location took too long. Try again, or choose a manual location.",
                comment: "Location error on timeout"
            )
        }
    }
}

/// The app's only view of CoreLocation. Tests and previews can use a stub.
@MainActor
protocol LocationProviding: AnyObject {
    var authorizationStatus: CLAuthorizationStatus { get }
    /// Asks for permission when it has never been requested, then returns one
    /// coordinate. Never called unless the user picked automatic location.
    func requestCoordinate() async throws -> GeoCoordinate
}
