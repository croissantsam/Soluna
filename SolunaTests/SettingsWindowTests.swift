import AppKit
import CoreLocation
import XCTest
@testable import Soluna

@MainActor
private final class SettingsStubLocationProvider: LocationProviding {
    var authorizationStatus: CLAuthorizationStatus = .notDetermined
    func requestCoordinate() async throws -> GeoCoordinate {
        GeoCoordinate(latitude: 0, longitude: 0)
    }
}

final class SettingsWindowTests: XCTestCase {
    @MainActor
    func testSettingsWindowIsCreatedOnceAndReused() throws {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "soluna.settings-window-test"))
        defaults.removePersistentDomain(forName: "soluna.settings-window-test")

        let state = AppState(
            settings: SettingsStore(defaults: defaults),
            engine: AstronomyEngineService(),
            locationProvider: SettingsStubLocationProvider(),
            notifications: NotificationScheduler()
        )
        let controller = SettingsWindowController(state: state)

        controller.show()
        let first = NSApp.windows.filter { $0.title == "SoluNotch Settings" }
        XCTAssertEqual(first.count, 1)
        XCTAssertNotNil(first.first?.contentView)

        controller.show()
        let second = NSApp.windows.filter { $0.title == "SoluNotch Settings" }
        XCTAssertEqual(second.count, 1, "Settings must reuse one window, not stack new ones")

        second.first?.close()
    }

    @MainActor
    func testConsentIsDerivedFromPermissionState() throws {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "soluna.consent-test"))
        defaults.removePersistentDomain(forName: "soluna.consent-test")
        let provider = SettingsStubLocationProvider()
        let state = AppState(
            settings: SettingsStore(defaults: defaults),
            engine: AstronomyEngineService(),
            locationProvider: provider,
            notifications: NotificationScheduler()
        )

        XCTAssertTrue(state.needsLocationConsent, "Automatic mode without permission must show the consent card")

        provider.authorizationStatus = .denied
        XCTAssertFalse(state.needsLocationConsent, "A denied permission is an error, not a consent card")

        state.settings.locationMode = .manual
        XCTAssertFalse(state.needsLocationConsent)
    }
}
