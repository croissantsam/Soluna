# Soluna --- macOS App Implementation Instructions

## 1. Project overview

Build **Soluna**, a native macOS application that lives in and around
the MacBook's camera notch. It displays useful-but-delightful
astronomical information about the Sun and Moon:

-   Current solar phase: day, golden hour, blue hour, twilight, or
    night.
-   Sunrise, solar noon, and sunset.
-   Current Moon phase and illuminated percentage.
-   Moonrise and moonset.
-   A compact animated day/night timeline.
-   Optional notifications for golden hour, sunrise, sunset, and notable
    lunar events.

The app should feel like a polished macOS utility: quiet, lightweight,
fluid, and unobtrusive.

**Tagline:** "A little universe in your notch."

The first release should work without an account, backend, or mandatory
third-party API. Calculate astronomical data locally wherever practical.

------------------------------------------------------------------------

## 2. Product principles

1.  **Native first:** use Swift, SwiftUI, AppKit, and Apple frameworks.
2.  **Notch-aware, not notch-dependent:** support MacBooks with a notch
    and Macs without one.
3.  **Respect the system:** never cover the camera, block menu-bar
    interactions, or steal focus unexpectedly.
4.  **Low resource usage:** avoid polling and unnecessary animations
    when the app is hidden.
5.  **Offline by default:** location and astronomy calculations should
    work without a network connection.
6.  **Privacy:** request location only when needed, explain why, and
    provide manual location entry.
7.  **Correctness:** distinguish calculated estimates from authoritative
    local observations and handle polar regions and missing rise/set
    events.

------------------------------------------------------------------------

## 3. Recommended technology

-   **Language:** Swift (use the latest stable Swift version supported
    by the deployment target).
-   **UI:** SwiftUI.
-   **macOS integration:** AppKit through `NSApplication`, `NSWindow`,
    `NSScreen`, and status-bar APIs where necessary.
-   **Location:** CoreLocation.
-   **Persistence:** SwiftData or `UserDefaults` for preferences; use
    `UserDefaults` for the initial lightweight release.
-   **Astronomy:** a small, well-tested astronomy calculation module,
    preferably based on a reputable implementation such as Astronomy
    Engine. Review its license before including it.
-   **Testing:** XCTest and Swift Testing where available.
-   **Build:** Xcode project; use Swift Package Manager for
    dependencies.

Set the deployment target to a recent macOS version that supports the
APIs used. Keep availability checks around newer APIs.

Do not assume that a public API exists for placing a window inside the
notch. Investigate actual macOS window behavior on supported hardware
and implement a safe fallback.

------------------------------------------------------------------------

## 4. Core experience

### 4.1 Compact notch presentation

Create a compact panel that visually integrates with the MacBook's
menu-bar/notch area.

The compact state should show:

-   A small Sun or Moon symbol.
-   A concise state label, such as `Golden hour`, `Daylight`,
    `Blue hour`, or `Night`.
-   The current Moon phase symbol or a small illuminated-disc graphic.

On interaction, expand into a larger panel with:

-   Solar information.
-   Lunar information.
-   A 24-hour day/night timeline.
-   Location and settings controls.

The panel must not obstruct the camera or make menu-bar items
inaccessible. If reliable notch anchoring is not possible, use a
menu-bar extra and a panel positioned immediately below the menu bar.

### 4.2 Expanded panel layout

Suggested hierarchy:

1.  Header: `Soluna`, current local time, location.
2.  Solar card:
    -   Current phase.
    -   Sunrise.
    -   Solar noon.
    -   Sunset.
    -   Golden-hour and blue-hour intervals when available.
3.  Lunar card:
    -   Moon phase name.
    -   Illumination percentage.
    -   Moonrise.
    -   Moonset.
    -   Next major phase.
4.  Timeline:
    -   Night, twilight, daylight, and golden-hour segments.
    -   A marker for the current time.
5.  Footer:
    -   Location source.
    -   Last calculation time.
    -   Settings button.

Use accessible labels and avoid relying on color alone to communicate
astronomical states.

------------------------------------------------------------------------

## 5. Astronomy domain model

Keep astronomy calculations independent from SwiftUI.

Create models similar to:

``` swift
struct SolarDay: Sendable {
    let sunrise: Date?
    let solarNoon: Date?
    let sunset: Date?
    let civilDawn: Date?
    let civilDusk: Date?
    let nauticalDawn: Date?
    let nauticalDusk: Date?
    let goldenHourMorning: DateInterval?
    let goldenHourEvening: DateInterval?
    let blueHourMorning: DateInterval?
    let blueHourEvening: DateInterval?
}

struct LunarSnapshot: Sendable {
    let phaseAngleDegrees: Double
    let illuminationFraction: Double
    let phaseName: MoonPhase
    let moonrise: Date?
    let moonset: Date?
    let nextNewMoon: Date?
    let nextFirstQuarter: Date?
    let nextFullMoon: Date?
    let nextLastQuarter: Date?
}

enum MoonPhase: String, Codable, CaseIterable {
    case newMoon
    case waxingCrescent
    case firstQuarter
    case waxingGibbous
    case fullMoon
    case waningGibbous
    case lastQuarter
    case waningCrescent
}
```

The exact fields may be adjusted to match the chosen astronomy library.
Do not fabricate unavailable values.

Create a service interface such as:

``` swift
protocol AstronomyCalculating: Sendable {
    func solarDay(
        for date: Date,
        coordinate: CLLocationCoordinate2D,
        timeZone: TimeZone
    ) async throws -> SolarDay

    func lunarSnapshot(
        for date: Date,
        coordinate: CLLocationCoordinate2D,
        timeZone: TimeZone
    ) async throws -> LunarSnapshot
}
```

If the chosen library is synchronous, wrap it safely without pretending
it performs asynchronous work.

### 5.1 Solar state

Define a `SolarState` enum:

-   `night`
-   `astronomicalTwilight`
-   `nauticalTwilight`
-   `civilTwilight`
-   `blueHour`
-   `goldenHour`
-   `daylight`

Use the solar altitude or well-defined sunrise/sunset twilight intervals
to classify the current state. Document the thresholds and ensure the UI
wording matches the calculation.

Golden hour and blue hour are not universally defined by one standard.
Pick explicit solar-altitude thresholds, document them, and make them
configurable only if necessary.

### 5.2 Moon phase and illumination

Use a validated astronomical algorithm or library to calculate the
Moon's phase and illuminated fraction.

Important: - Do not infer illumination solely from the phase name. -
Distinguish waxing from waning. - Use the user's local time zone for
display. - Handle dates near phase transitions carefully. - Do not claim
that a phase changes at midnight; astronomical phase events happen at a
precise instant.

### 5.3 Missing rise and set events

At high latitudes, the Sun or Moon may not rise or set on a given date.

Represent these values as optional. Show helpful labels such as: -
`No sunrise today` - `Moon does not rise today` -
`Below horizon all day`

Do not substitute midnight, noon, or a guessed time.

------------------------------------------------------------------------

## 6. Location and privacy

Implement a `LocationProvider` abstraction around CoreLocation.

Requirements:

-   Ask for location permission only after the user enables automatic
    location.
-   Provide a manual location option.
-   Store only the minimum location data needed.
-   Never send coordinates to a server in the default implementation.
-   Handle denied, restricted, and unavailable permissions.
-   Explain that location is used to calculate local Sun and Moon
    events.

Suggested settings:

``` swift
enum LocationMode: Codable {
    case automatic
    case manual
}
```

For manual locations, store latitude, longitude, and a user-visible
place label. Do not require a geocoding service for the initial release;
allow coordinates or a location selected through a future search
feature.

------------------------------------------------------------------------

## 7. macOS app architecture

Use a simple modular architecture. Avoid adding a complex
dependency-injection framework for this small app.

Suggested structure:

``` text
Soluna/
├── App/
│   ├── SolunaApp.swift
│   ├── AppDelegate.swift
│   └── AppState.swift
├── Features/
│   ├── Notch/
│   │   ├── NotchController.swift
│   │   ├── NotchPanel.swift
│   │   └── NotchView.swift
│   ├── Dashboard/
│   │   ├── DashboardView.swift
│   │   ├── SolarCardView.swift
│   │   ├── LunarCardView.swift
│   │   └── DayTimelineView.swift
│   └── Settings/
│       ├── SettingsView.swift
│       └── LocationSettingsView.swift
├── Domain/
│   ├── Models/
│   │   ├── SolarDay.swift
│   │   ├── LunarSnapshot.swift
│   │   └── SolarState.swift
│   └── Services/
│       ├── AstronomyCalculating.swift
│       ├── AstronomyEngineService.swift
│       └── SolarStateClassifier.swift
├── Infrastructure/
│   ├── Location/
│   │   ├── LocationProvider.swift
│   │   └── CoreLocationProvider.swift
│   └── Persistence/
│       └── SettingsStore.swift
├── Resources/
│   ├── Assets.xcassets
│   └── Localizable.xcstrings
└── Tests/
    ├── AstronomyTests.swift
    ├── SolarStateClassifierTests.swift
    └── TimelineTests.swift
```

Keep views declarative. Put calculations and window management in
dedicated types.

------------------------------------------------------------------------

## 8. Notch and window behavior

The notch is a physical display feature, not a normal SwiftUI view.
Treat integration as a macOS window-management problem.

Implementation guidance:

1.  Inspect `NSScreen` and its safe-area information where available.
2.  Identify the built-in display rather than assuming the primary
    screen is always the MacBook display.
3.  Read the screen's visible frame and safe-area information to
    determine a sensible panel position.
4.  Use an AppKit-backed `NSPanel` if a custom floating panel is
    required.
5.  Configure the panel to avoid stealing key-window focus for passive
    interactions.
6.  Recalculate placement when the display configuration or resolution
    changes.
7.  Support external monitors and multiple displays.
8.  Test on a real notched MacBook. Simulators and non-notched Macs
    cannot prove notch alignment.
9.  Do not use private APIs, undocumented selectors, or methods that
    risk breaking macOS security or App Store review.
10. If the panel cannot be placed reliably, fall back to a normal
    menu-bar extra.

Do not make the app permanently `alwaysOnTop` without a clear reason. It
should not cover full-screen apps or interfere with normal window
management.

Provide a menu-bar entry with: - Show Soluna. - Pause animations. -
Location mode. - Settings. - Quit Soluna.

------------------------------------------------------------------------

## 9. Visual design

Aim for a refined, dark, astronomical aesthetic that feels native to
macOS.

### Visual language

-   Near-black or translucent dark surfaces.
-   Warm amber for sunlight.
-   Cool silver or pale blue for moonlight.
-   Subtle gradients, restrained glow, and fine separators.
-   SF Symbols where appropriate.
-   Custom vector rendering for the Moon so its illuminated shape is
    accurate.

### Moon rendering

Do not use a fixed emoji as the primary Moon visualization. Draw a disc
with a terminator/illuminated region based on the calculated phase and
orientation.

The Moon graphic should: - Render correctly for waxing and waning
phases. - Scale cleanly at small sizes. - Use accessibility labels,
e.g. `Waxing gibbous, 82 percent illuminated`. - Avoid expensive
continuous animation.

### Motion

Use subtle animations: - Smooth transition when the solar state
changes. - A slow, optional orbital or glow effect. - A current-time
marker moving along the timeline. - No animation when the panel is
hidden or the app is in a low-power state.

Prefer timeline-driven updates at a low frequency. Do not run a
permanent 60 FPS loop for a mostly static information panel.

------------------------------------------------------------------------

## 10. Refresh and performance strategy

Astronomical data does not need to be recalculated every frame.

Suggested strategy:

-   Recalculate the current solar/lunar snapshot on app launch.
-   Recalculate when the date, location, or time zone changes.
-   Refresh the displayed current-time state at a modest interval, such
    as once per minute.
-   Schedule state-transition updates for sunrise, sunset, twilight, and
    golden-hour boundaries.
-   Stop or reduce UI updates when the panel is hidden.
-   Avoid frequent GPS requests. Use significant location changes or a
    user-triggered refresh.
-   Cache daily event calculations by date, coordinate, and time zone.

Use `Task` cancellation correctly when a view disappears or the selected
location changes. Keep UI updates on the main actor.

------------------------------------------------------------------------

## 11. Notifications

Notifications are optional and disabled by default.

Possible notification types: - Sunrise in 10 minutes. - Golden hour
starts soon. - Sunset in 10 minutes. - Full Moon tonight.

Use `UNUserNotificationCenter`. Request permission only when the user
explicitly enables notifications.

Schedule notifications using the calculated event times. Reschedule them
when the date, location, or time zone changes. Avoid duplicate
notifications.

------------------------------------------------------------------------

## 12. Accessibility and localization

-   Support Dynamic Type where practical.
-   Provide VoiceOver labels for all astronomical graphics.
-   Ensure adequate contrast.
-   Do not use color as the only state indicator.
-   Localize visible strings using String Catalogs.
-   Format dates and times with locale-aware Foundation formatters.
-   Use the user's local time zone for event display.

Start with French and English if both are in scope.

------------------------------------------------------------------------

## 13. Testing requirements

Write unit tests for the domain layer before polishing the UI.

Test at least:

### Solar calculations

-   Sunrise and sunset on a normal mid-latitude date.
-   Summer and winter solstice dates.
-   Dates near daylight-saving-time changes.
-   Polar day and polar night.
-   Twilight and golden-hour boundaries.

### Lunar calculations

-   All eight phase names.
-   Waxing versus waning.
-   Illumination near new and full Moon.
-   Dates around a phase transition.
-   Moonrise/moonset missing at high latitudes.

### UI and system integration

-   MacBook with a notch.
-   Mac without a notch.
-   External display connected and disconnected.
-   Light and dark appearance.
-   Different display scaling settings.
-   App launch at login, if implemented.
-   Location permission denied.
-   App running without network access.

Use known astronomical reference dates and compare calculated results
against a trusted source within a documented tolerance. Avoid tests that
only verify that a value is non-nil.

------------------------------------------------------------------------

## 14. Development milestones

### Milestone 1 --- Working astronomy core

-   Create the Xcode project.
-   Add the astronomy calculation dependency or implement the selected
    algorithms.
-   Define domain models.
-   Calculate solar and lunar information for a fixed coordinate.
-   Add unit tests.

**Done when:** the app can reliably display today's Sun and Moon data
without a network connection.

### Milestone 2 --- Location

-   Add CoreLocation.
-   Add automatic and manual location modes.
-   Handle permissions and failures.
-   Recalculate events when the location changes.

**Done when:** users can get local astronomical data or use a manually
selected coordinate.

### Milestone 3 --- Main dashboard

-   Build solar and lunar cards.
-   Draw the Moon phase.
-   Build the 24-hour timeline.
-   Add loading, unavailable, and error states.

**Done when:** the complete information panel works as a normal macOS
window.

### Milestone 4 --- Menu-bar and notch experience

-   Add a menu-bar extra.
-   Build the compact panel.
-   Investigate safe, documented notch-aware positioning.
-   Add fallback behavior for non-notched Macs.
-   Test multiple displays.

**Done when:** the panel is useful, predictable, and does not obstruct
macOS.

### Milestone 5 --- Polish

-   Add subtle animations.
-   Add optional notifications.
-   Add settings and localization.
-   Profile CPU and memory.
-   Verify that hidden UI does not waste resources.

**Done when:** Soluna feels like a small, polished native macOS utility.

------------------------------------------------------------------------

## 15. Definition of done

The first production-ready version must:

-   Display the correct current solar state.
-   Display Moon phase and illuminated percentage.
-   Display sunrise, solar noon, sunset, moonrise, and moonset when
    available.
-   Handle missing rise/set events honestly.
-   Work offline after location is configured.
-   Support automatic and manual location.
-   Provide a usable menu-bar fallback.
-   Avoid private macOS APIs.
-   Avoid excessive background work.
-   Include automated tests for astronomy and state classification.
-   Respect location privacy and notification consent.

------------------------------------------------------------------------

## 16. Implementation instructions for the coding agent

Work incrementally. Do not attempt to build every feature in one pass.

Before coding: 1. Inspect the repository and existing project
conventions. 2. Confirm the deployment target and available macOS APIs.
3. Choose and document the astronomy calculation source and license. 4.
Write a short implementation plan.

Then: 1. Implement and test the astronomy domain layer. 2. Implement
location and persistence. 3. Build the dashboard. 4. Add the menu-bar
integration. 5. Investigate notch positioning and implement a documented
fallback. 6. Add animations, notifications, and polish. 7. Run tests and
build the app after each milestone.

Important engineering constraints: - Do not invent API names or rely on
undocumented behavior. - Do not place astronomy calculations inside
SwiftUI views. - Do not hardcode a location or time zone. - Do not fake
missing sunrise, sunset, moonrise, or moonset values. - Do not make
network access mandatory. - Do not request location or notification
permissions before the user chooses the feature. - Explain any
limitation discovered on real macOS hardware. - Keep the implementation
simple, modular, and easy to profile.

The result should be a native Swift macOS app named **Soluna**, with a
delightful Sun-and-Moon experience that fits naturally into the MacBook
notch when possible.
