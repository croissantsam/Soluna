import CoreLocation
import Foundation
import Observation

/// The single source of truth for the UI.
///
/// Responsibilities: resolve a location, run the astronomy engine off the main
/// actor, keep the current solar state fresh, and hand an immutable snapshot to
/// SwiftUI. Calculations live in `AstronomyEngineService`, never in a view.
@MainActor
@Observable
final class AppState {
    static let shared = AppState()

    let settings: SettingsStore
    let notifications: NotificationScheduler
    let loginItem: LoginItemController

    private let engine: AstronomyCalculating
    private let solarEngine = AstronomyEngineService()
    private let locationProvider: LocationProviding
    private let updateChecker: UpdateChecker

    private(set) var snapshot: AstronomySnapshot?
    private(set) var solarState: SolarState = .night
    private(set) var now = Date()
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    var panelController: NotchController?
    var settingsWindowController: SettingsWindowController?
    /// Drives the notch panel layout. The view reads it, so the panel keeps its
    /// identity and its hover tracking when it grows.
    var isPanelExpanded = false

    private var clockTask: Task<Void, Never>?
    private var isRefreshing = false
    private var lastRefreshAttempt: Date?
    private var isPanelVisible = false
    private var isWindowVisible = false

    init(
        settings: SettingsStore,
        engine: AstronomyCalculating,
        locationProvider: LocationProviding,
        notifications: NotificationScheduler,
        updateChecker: UpdateChecker = UpdateChecker()
    ) {
        self.settings = settings
        self.engine = engine
        self.locationProvider = locationProvider
        self.notifications = notifications
        self.updateChecker = updateChecker
        self.loginItem = LoginItemController()
    }

    convenience init() {
        self.init(
            settings: SettingsStore(),
            engine: AstronomyEngineService(),
            locationProvider: CoreLocationProvider(),
            notifications: NotificationScheduler()
        )
    }

    var locationAuthorizationStatus: CLAuthorizationStatus {
        locationProvider.authorizationStatus
    }

    /// True when automatic location is selected, macOS has never asked, and no
    /// data exists yet. Derived, so it cannot go stale.
    var needsLocationConsent: Bool {
        settings.locationMode == .automatic
            && locationProvider.authorizationStatus == .notDetermined
            && snapshot == nil
    }

    var locationSourceDescription: String {
        switch settings.locationMode {
        case .automatic:
            String(localized: "Automatic location", comment: "Location source shown in the footer")
        case .manual:
            String(localized: "Manual location", comment: "Location source shown in the footer")
        }
    }

    // MARK: - Windows

    func showSettings() {
        // The user may have changed the login item in System Settings.
        loginItem.refresh()
        settingsWindowController?.show()
    }

    func syncPanelVisibility() {
        panelController?.syncVisibility()
    }

    func setPanelVisible(_ visible: Bool) {
        isPanelVisible = visible
        updateActivity()
    }

    func setWindowVisible(_ visible: Bool) {
        isWindowVisible = visible
        updateActivity()
    }

    /// The clock runs only while something is on screen, as the resource rules
    /// in the spec require.
    private func updateActivity() {
        guard isPanelVisible || isWindowVisible else {
            stopClock()
            return
        }
        updateSolarState(at: Date())
        startClock()
    }

    // MARK: - Refresh

    /// Recalculates everything for the current date and place.
    ///
    /// - Parameter allowPrompt: true only when the user explicitly asked to use
    ///   their location, so macOS never shows a permission prompt at launch.
    func refresh(allowPrompt: Bool = false) async {
        guard !isRefreshing else { return }
        isRefreshing = true
        isLoading = true
        lastRefreshAttempt = Date()
        defer {
            isLoading = false
            isRefreshing = false
        }

        do {
            guard let resolved = try await resolveLocation(allowPrompt: allowPrompt) else {
                // No permission yet: the consent card explains the next step.
                errorMessage = nil
                return
            }

            let timeZone = TimeZone.current
            let date = Date()
            // The engine is synchronous; awaiting here keeps the main actor free
            // for the duration of the calculation.
            let solar = try await engine.solarDay(for: date, coordinate: resolved.coordinate, timeZone: timeZone)
            let lunar = try await engine.lunarSnapshot(for: date, coordinate: resolved.coordinate, timeZone: timeZone)
            let timeline = try await engine.dayTimeline(forDayOf: date, coordinate: resolved.coordinate, timeZone: timeZone)
            let night = try await engine.nightWindow(for: date, coordinate: resolved.coordinate, timeZone: timeZone)

            let snapshot = AstronomySnapshot(
                coordinate: resolved.coordinate,
                timeZone: timeZone,
                locationLabel: resolved.label,
                generatedAt: date,
                solarDay: solar,
                lunar: lunar,
                timeline: timeline,
                night: night
            )
            self.snapshot = snapshot
            now = date
            errorMessage = nil
            updateSolarState(at: date)

            if settings.notificationsEnabled {
                notifications.schedule(from: snapshot)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Called by the "Use my location" button. This is the first moment macOS
    /// may show a location prompt.
    func requestAutomaticLocation() async {
        settings.locationMode = .automatic
        await refresh(allowPrompt: true)
    }

    private struct ResolvedLocation {
        let coordinate: GeoCoordinate
        let label: String
    }

    private func resolveLocation(allowPrompt: Bool) async throws -> ResolvedLocation? {
        switch settings.locationMode {
        case .manual:
            guard let coordinate = settings.manualCoordinate else {
                throw AstronomyError.invalidCoordinate
            }
            let trimmed = settings.manualLabel.trimmingCharacters(in: .whitespacesAndNewlines)
            return ResolvedLocation(
                coordinate: coordinate,
                label: trimmed.isEmpty ? coordinate.displayDescription : trimmed
            )
        case .automatic:
            if locationProvider.authorizationStatus == .notDetermined && !allowPrompt {
                return nil
            }
            let coordinate = try await locationProvider.requestCoordinate()
            return ResolvedLocation(
                coordinate: coordinate,
                label: String(localized: "Current location", comment: "Location label for a Core Location fix")
            )
        }
    }

    // MARK: - Clock

    /// One timer at 30-second resolution. It only updates the cheap current
    /// state and the timeline marker; events are recalculated once per day.
    func startClock() {
        guard clockTask == nil else { return }
        clockTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                self.updateSolarState(at: Date())
                try? await Task.sleep(for: .seconds(30))
            }
        }
    }

    func stopClock() {
        clockTask?.cancel()
        clockTask = nil
    }

    private func updateSolarState(at date: Date) {
        now = date
        guard let snapshot else { return }
        solarState = solarEngine.solarState(at: date, coordinate: snapshot.coordinate).state

        // A new local day means new events. The attempt is throttled so a failed
        // location cannot trigger a refresh on every tick.
        if !(snapshot.solarDay.dayStart..<snapshot.solarDay.dayEnd).contains(date),
           Date().timeIntervalSince(lastRefreshAttempt ?? .distantPast) > 900 {
            Task { await refresh() }
        }
    }

    // MARK: - Language

    /// Saves the choice, then restarts the app. macOS fixes the interface
    /// language at launch, so the new strings can only appear in a new process.
    func changeLanguage(to language: AppLanguage) {
        guard language != settings.language else { return }
        settings.language = language
        language.apply()
        restartForLanguageChange()
    }

    /// True when the new copy of the app did not start. The app stays open and
    /// the settings window explains what to do.
    private(set) var languageRestartFailed = false

    func retryLanguageRestart() {
        restartForLanguageChange()
    }

    func dismissLanguageRestartFailure() {
        languageRestartFailed = false
    }

    private func restartForLanguageChange() {
        languageRestartFailed = false
        AppLanguage.relaunch { [weak self] in
            self?.languageRestartFailed = true
        }
    }

    // MARK: - Notifications

    func setNotificationsEnabled(_ enabled: Bool) async {
        if enabled {
            let granted = await notifications.requestAuthorization()
            settings.notificationsEnabled = granted
            if granted, let snapshot {
                notifications.schedule(from: snapshot)
            }
        } else {
            settings.notificationsEnabled = false
            notifications.clearScheduled()
        }
    }

    // MARK: - Updates

    private(set) var isCheckingForUpdates = false
    /// The last answer from GitHub, or nil before the first check.
    private(set) var updateResult: UpdateCheckResult?

    /// Asks GitHub for the newest release. This runs only when the user asks, so
    /// the app stays offline the rest of the time.
    func checkForUpdates() async {
        guard !isCheckingForUpdates else { return }
        isCheckingForUpdates = true
        defer { isCheckingForUpdates = false }
        updateResult = await updateChecker.check()
    }
}
