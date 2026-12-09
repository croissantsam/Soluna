import CoreLocation
import Foundation

/// CoreLocation implementation of `LocationProviding`.
///
/// - Permission is requested only when `requestCoordinate()` is called, which
///   only happens after the user selects automatic location.
/// - One fix is requested and then the manager stops; there is no continuous
///   tracking and no polling.
@MainActor
final class CoreLocationProvider: NSObject, LocationProviding {
    private let manager = CLLocationManager()
    private var continuation: CheckedContinuation<GeoCoordinate, Error>?
    private var timeoutTask: Task<Void, Never>?
    private var waitingForAuthorization = false

    var authorizationStatus: CLAuthorizationStatus { manager.authorizationStatus }

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    func requestCoordinate() async throws -> GeoCoordinate {
        switch manager.authorizationStatus {
        case .denied:
            throw LocationError.permissionDenied
        case .restricted:
            throw LocationError.permissionRestricted
        case .notDetermined:
            waitingForAuthorization = true
            manager.requestWhenInUseAuthorization()
        default:
            break
        }

        return try await withCheckedThrowingContinuation { continuation in
            self.continuation = continuation
            if self.manager.authorizationStatus == .authorized || self.manager.authorizationStatus == .authorizedAlways {
                self.manager.requestLocation()
            }
            self.startTimeout()
        }
    }

    private func finish(_ result: Result<GeoCoordinate, Error>) {
        timeoutTask?.cancel()
        timeoutTask = nil
        guard let continuation else { return }
        self.continuation = nil
        switch result {
        case .success(let coordinate):
            continuation.resume(returning: coordinate)
        case .failure(let error):
            continuation.resume(throwing: error)
        }
    }

    private func startTimeout() {
        timeoutTask?.cancel()
        timeoutTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(20))
            guard !Task.isCancelled else { return }
            self?.finish(.failure(LocationError.timedOut))
        }
    }
}

extension CoreLocationProvider: CLLocationManagerDelegate {
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        let coordinate = GeoCoordinate(location.coordinate)
        Task { @MainActor in
            manager.stopUpdatingLocation()
            self.finish(.success(coordinate))
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            self.finish(.failure(LocationError.unavailable))
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            switch manager.authorizationStatus {
            case .denied:
                self.finish(.failure(LocationError.permissionDenied))
            case .restricted:
                self.finish(.failure(LocationError.permissionRestricted))
            case .authorized, .authorizedAlways:
                if self.continuation != nil {
                    manager.requestLocation()
                }
            default:
                break
            }
        }
    }
}
