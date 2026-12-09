import CoreLocation
import Foundation

/// A validated geographic coordinate.
///
/// The astronomy layer uses this value type so that it has no dependency on
/// CoreLocation beyond the small conversion helper.
struct GeoCoordinate: Hashable, Codable, Sendable {
    var latitude: Double
    var longitude: Double

    init(latitude: Double, longitude: Double) {
        self.latitude = latitude
        self.longitude = longitude
    }

    init(_ coordinate: CLLocationCoordinate2D) {
        self.init(latitude: coordinate.latitude, longitude: coordinate.longitude)
    }

    var isValid: Bool {
        latitude.isFinite && longitude.isFinite
            && (-90...90).contains(latitude)
            && (-180...180).contains(longitude)
    }


    /// A neutral, locale-aware coordinate description for display when the user
    /// did not give a place name.
    var displayDescription: String {
        let format = "%.4f°, %.4f°"
        return String(format: format, locale: .current, latitude, longitude)
    }
}
