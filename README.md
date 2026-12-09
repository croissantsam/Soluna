# Soluna

*A little universe in your notch.*

A native macOS app that shows the current solar phase, sunrise / solar noon /
sunset, the Moon's phase and illumination, moonrise / moonset, and a 24-hour
Sun-and-twilight timeline. It lives in a small panel below the menu bar, with a
dashboard window and a menu-bar entry as fallbacks.

## Build and run

Requirements: macOS 15 or later, Xcode 15 or later, [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
xcodegen generate
xcodebuild -project Soluna.xcodeproj -scheme Soluna -configuration Debug build
xcodebuild -project Soluna.xcodeproj -scheme Soluna -destination 'platform=macOS' test
```

Or open `Soluna.xcodeproj` in Xcode and press Run.

## Releases

GitHub Actions builds and publishes the app: `.github/workflows/release.yml`.

- Push a tag: `git tag v1.0.0 && git push origin v1.0.0`.
- Or run **Release** from the Actions tab; it uses `MARKETING_VERSION` from
  `project.yml`.

The job installs XcodeGen, builds a universal Release archive (Apple Silicon and
Intel) on a macOS 26 runner, checks the signature and the architectures, zips
`Soluna.app`, and creates the GitHub release with generated notes. The tag gives
`CFBundleShortVersionString`, the run number gives `CFBundleVersion`. If the
release for that tag exists, the zip is replaced.

Signing is optional. With these repository secrets the app is signed with a
Developer ID, notarized by Apple and stapled:

| Secret | Content |
|---|---|
| `MACOS_CERTIFICATE` | base64 of the `.p12` holding a "Developer ID Application" certificate |
| `MACOS_CERTIFICATE_PASSWORD` | password of that `.p12` |
| `APPLE_ID` | Apple ID used for notarization |
| `APPLE_APP_PASSWORD` | app-specific password for that Apple ID |
| `APPLE_TEAM_ID` | Developer Team ID |

Without the secrets the build is signed ad hoc, like a local build. macOS then
blocks the first launch of the download, so the release notes give the command
that clears it:

```sh
xattr -dr com.apple.quarantine /Applications/Soluna.app
```

## Launch and windows

Soluna is a menu-bar utility (`LSUIElement`), so it has no Dock icon. At launch it
shows only the menu-bar item and the notch panel; the dashboard window stays
closed until you choose **Show Soluna**.

A click on the compact panel expands it. The chevron collapses it. Settings has
its own window, opened from the panel footer, the menu-bar menu or the Location
settings card.

Menu-bar menu: Show Soluna, Location mode, Pause animations, Settings, Quit.

Settings has three tabs: Location, General, About. General holds "Start Soluna
at login" (off by default, built on `SMAppService`), notifications, pause
animations and the notch panel switch. macOS is the source of truth for the
login item: the switch reads the status again each time the tab opens, and if
macOS asks for approval, allow Soluna in System Settings, General, Login Items.

## Plan and status

| Milestone | State |
|---|---|
| 1. Astronomy core and domain models | Done |
| 2. Location (automatic, manual, permission handling) | Done |
| 3. Dashboard, Moon disc, timeline, empty/error states | Done |
| 4. Menu-bar entry, notch panel, documented fallback | Done |
| 5. Animations, optional notifications, settings, en/fr localization | Done |

## Astronomy source and licence

No third-party astronomy library is vendored or linked. The formulas are public,
published algorithms, implemented from scratch:

- Sun position: NOAA Solar Calculator equations / Meeus, *Astronomical
  Algorithms*, 2nd ed., chapter 25 (low precision, about 0.01°).
- Moon position: Meeus chapter 47, truncated ELP-2000/82 with the principal
  longitude, latitude and distance terms (about 10–30 arc-seconds).
- Moon phase angle and illuminated fraction: Meeus chapter 48. Illumination is
  computed from the phase angle, never from a phase name.
- Rise, set and twilight times: numeric altitude crossings, bisected to below one
  second. The Sun uses −0.833° (34′ refraction plus 16′ semi-diameter); the Moon
  uses +0.125° (average parallax, refraction and semi-diameter).

Because the code is written from published formulae, there is no licence to
review beyond the project's own. No network access is used or required.

## Solar state thresholds

The Sun's geometric altitude decides the state. These bands are fixed and
documented in `SolarState.swift`:

| State | Altitude |
|---|---|
| daylight | ≥ +6° |
| golden hour | 0° to +6° |
| blue hour | −4° to 0° |
| civil twilight | −6° to −4° |
| nautical twilight | −12° to −6° |
| astronomical twilight | −18° to −12° |
| night | below −18° |

Golden hour and blue hour have no single standard. This app uses the
photographic "golden hour = Sun up to 6° above the horizon" and calls the last
part of civil twilight (−4° to 0°) the blue hour. Every band is reachable and a
unit test enforces that.

Missing events are never invented: at high latitudes the app shows "Sun does not
set today", "Below horizon all day" or "Moon does not rise today".

## Location and privacy

- Automatic location is only requested after the user clicks "Use my location" or
  picks Automatic in Settings. A first launch shows a consent card instead.
- There is no default place. Manual mode has no coordinates until you type them,
  so the app never calculates for a place you did not choose.
- Manual latitude / longitude and a label are stored in `UserDefaults`.
- Coordinates never leave the Mac. Astronomy works offline.

## Panel placement and fallback

macOS offers no API to place a window inside the notch. Soluna therefore:

- picks the display with a notch when one exists (`NSScreen.safeAreaInsets.top > 0`),
  otherwise the main display;
- anchors the panel just below the menu bar, centred on that display, never over
  the camera or the menu-bar items;
- uses a borderless, non-activating `NSPanel` at the status-bar level that joins
  all Spaces but stays out of full-screen Spaces;
- moves the panel when the display configuration changes;
- always provides the menu-bar entry as a complete fallback.

No private APIs or undocumented selectors are used.

## Refresh and resources

One 30-second clock updates the current state and the timeline marker. Solar and
lunar events are calculated once per local day, and again when the location, date
or time zone changes. The clock stops when neither the panel nor the window is
visible. No continuous animation loop runs.

## Tests

`SolunaTests` covers:

- Paris midsummer and midwinter sunrise, solar noon and sunset against published
  almanac times (5-minute tolerance).
- Equinox at the equator and solar noon altitude.
- Polar day and polar night at Tromsø.
- Daylight-saving days of 23 and 25 hours.
- Golden-hour / blue-hour ordering and continuity.
- Moon illumination at new, first-quarter and full Moon, plus phase instants
  within 15 minutes of published times.
- All eight phase names, waxing versus waning.
- Moonrise/moonset matching the altitude threshold, and a Moon that stays below
  the horizon all day at 78° N.
- Classifier boundaries, every state reachable, timeline agreeing with the
  classifier.
- Timeline contiguity, full-day coverage, polar night, and panel geometry for
  notched, small and offset displays.

## Known limitations

- **Notch alignment is not verified on notched hardware.** The development machine
  has external displays only (`safeAreaInsets.top == 0`), so the fallback position
  (below the menu bar) is what was exercised. Check the panel on a MacBook with a
  notch, and on a Mac without one.
- Rise and set times assume a standard horizon at sea level. Terrain, buildings
  and altitude are not modelled, so real times can differ by several minutes.
- The Moon's position is geocentric; topocentric parallax is folded into the
  rise/set threshold rather than computed per instant.
- Timeline band edges are sampled every two minutes, so a boundary can be off by
  up to two minutes in the graphic (the text times are exact).
- Manual location has no geocoding or search; enter coordinates directly.
- The panel buttons and the expanded panel were not clicked by hand. Only the
  rendered layout and the launch state were checked.
- "Start at login" was not registered: doing so would add a real login item to
  this Mac. Only the status read and the window flow were checked.
