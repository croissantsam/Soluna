import XCTest
@testable import Soluna

/// Reference values come from published almanac data (IMCCE, timeanddate, NOAA).
/// Tolerances are wide enough for a standard-horizon model without elevation:
/// 5 minutes for the Sun, 15 minutes for lunar phase instants, 10 minutes for
/// the Moon's rise and set.
final class AstronomyTests: XCTestCase {
    private let engine = AstronomyEngineService()
    private let paris = GeoCoordinate(latitude: 48.8566, longitude: 2.3522)
    private let parisZone = TimeZone(identifier: "Europe/Paris")!
    private let tromso = GeoCoordinate(latitude: 69.6492, longitude: 18.9553)
    private let tromsoZone = TimeZone(identifier: "Europe/Oslo")!
    private let longyearbyen = GeoCoordinate(latitude: 78.2232, longitude: 15.6469)
    private let longyearbyenZone = TimeZone(identifier: "Arctic/Longyearbyen")!
    private let utc = TimeZone(identifier: "UTC")!

    // MARK: - Helpers

    private func date(
        _ year: Int,
        _ month: Int,
        _ day: Int,
        _ hour: Int = 12,
        _ minute: Int = 0,
        zone: TimeZone
    ) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar.date(
            from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)
        )!
    }

    private func assertTime(
        _ actual: Date?,
        _ expected: Date,
        toleranceMinutes: Double,
        _ message: String,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        guard let actual else {
            XCTFail("\(message): value is nil", file: file, line: line)
            return
        }
        let difference = actual.timeIntervalSince(expected) / 60
        XCTAssertEqual(difference, 0, accuracy: toleranceMinutes, "\(message) (diff \(difference) min)", file: file, line: line)
    }

    // MARK: - Solar

    func testParisMidsummer() async throws {
        let date = self.date(2024, 6, 21, zone: parisZone)
        let day = try await engine.solarDay(for: date, coordinate: paris, timeZone: parisZone)

        // Published for Paris on 21 June 2024: rise 05:46, transit 13:52, set 21:58 CEST.
        assertTime(day.sunrise, self.date(2024, 6, 21, 5, 46, zone: parisZone), toleranceMinutes: 5, "sunrise")
        assertTime(day.solarNoon, self.date(2024, 6, 21, 13, 52, zone: parisZone), toleranceMinutes: 5, "solar noon")
        assertTime(day.sunset, self.date(2024, 6, 21, 21, 58, zone: parisZone), toleranceMinutes: 5, "sunset")
        XCTAssertTrue(day.isPolarDay == false)
        XCTAssertGreaterThan(day.solarNoonAltitudeDegrees, 60)
        XCTAssertLessThan(day.solarNoonAltitudeDegrees, 66)
    }

    func testParisMidwinter() async throws {
        let date = self.date(2024, 12, 21, zone: parisZone)
        let day = try await engine.solarDay(for: date, coordinate: paris, timeZone: parisZone)

        // Published for Paris on 21 December 2024: rise 08:41, set 16:56 CET.
        assertTime(day.sunrise, self.date(2024, 12, 21, 8, 41, zone: parisZone), toleranceMinutes: 5, "sunrise")
        assertTime(day.sunset, self.date(2024, 12, 21, 16, 56, zone: parisZone), toleranceMinutes: 5, "sunset")
        XCTAssertLessThan(day.solarNoonAltitudeDegrees, 19)
    }

    func testPolarDay() async throws {
        let date = self.date(2024, 6, 21, zone: tromsoZone)
        let day = try await engine.solarDay(for: date, coordinate: tromso, timeZone: tromsoZone)

        XCTAssertNil(day.sunrise, "The Sun stays up at Tromsø in June")
        XCTAssertNil(day.sunset)
        XCTAssertTrue(day.isPolarDay)
        XCTAssertGreaterThan(day.solarNoonAltitudeDegrees, 40)
    }

    func testPolarNight() async throws {
        let date = self.date(2024, 12, 21, zone: tromsoZone)
        let day = try await engine.solarDay(for: date, coordinate: tromso, timeZone: tromsoZone)

        XCTAssertNil(day.sunrise, "The Sun stays below the horizon at Tromsø in December")
        XCTAssertNil(day.sunset)
        XCTAssertTrue(day.isPolarNight)
        XCTAssertLessThan(day.solarNoonAltitudeDegrees, 0)
    }

    func testEquatorEquinox() async throws {
        let equator = GeoCoordinate(latitude: 0, longitude: 0)
        let day = try await engine.solarDay(for: self.date(2024, 3, 20, zone: utc), coordinate: equator, timeZone: utc)

        assertTime(day.sunrise, self.date(2024, 3, 20, 6, 3, zone: utc), toleranceMinutes: 10, "equatorial sunrise")
        assertTime(day.sunset, self.date(2024, 3, 20, 18, 10, zone: utc), toleranceMinutes: 10, "equatorial sunset")
        XCTAssertEqual(day.solarNoonAltitudeDegrees, 90, accuracy: 1, "The Sun is close to the zenith at the equator on an equinox")
    }

    func testGoldenAndBlueHourAreOrdered() async throws {
        let day = try await engine.solarDay(
            for: self.date(2024, 6, 21, zone: parisZone),
            coordinate: paris,
            timeZone: parisZone
        )

        let blue = try XCTUnwrap(day.blueHourMorning)
        let golden = try XCTUnwrap(day.goldenHourMorning)
        let sunrise = try XCTUnwrap(day.sunrise)
        let noon = try XCTUnwrap(day.solarNoon)
        let blueEvening = try XCTUnwrap(day.blueHourEvening)
        let goldenEvening = try XCTUnwrap(day.goldenHourEvening)
        let sunset = try XCTUnwrap(day.sunset)

        XCTAssertLessThan(blue.start, sunrise)
        XCTAssertLessThan(blue.end, golden.start.addingTimeInterval(1))
        XCTAssertEqual(blue.end.timeIntervalSince1970, golden.start.timeIntervalSince1970, accuracy: 1)
        XCTAssertLessThan(golden.start, golden.end)
        XCTAssertLessThan(golden.end, noon)
        XCTAssertLessThan(noon, goldenEvening.start)
        XCTAssertLessThan(goldenEvening.end, sunset)
        XCTAssertEqual(goldenEvening.end.timeIntervalSince1970, blueEvening.start.timeIntervalSince1970, accuracy: 1)
        XCTAssertLessThan(goldenEvening.end, sunset)
        // The blue hour is the last part of civil twilight, so it ends after sunset.
        XCTAssertGreaterThan(blueEvening.end, sunset)
        XCTAssertLessThan(blueEvening.end, sunset.addingTimeInterval(3600))
    }

    func testDaylightSavingDayLength() async throws {
        let spring = try await engine.solarDay(
            for: self.date(2024, 3, 31, zone: parisZone),
            coordinate: paris,
            timeZone: parisZone
        )
        let autumn = try await engine.solarDay(
            for: self.date(2024, 10, 27, zone: parisZone),
            coordinate: paris,
            timeZone: parisZone
        )

        XCTAssertEqual(spring.dayEnd.timeIntervalSince(spring.dayStart), 23 * 3600, accuracy: 1)
        XCTAssertEqual(autumn.dayEnd.timeIntervalSince(autumn.dayStart), 25 * 3600, accuracy: 1)
        XCTAssertNotNil(spring.sunrise)
        XCTAssertNotNil(autumn.sunset)
        // Times stay inside the local day even when the day is short.
        XCTAssertLessThan(spring.sunrise!, spring.dayEnd)
        XCTAssertGreaterThan(autumn.sunset!, autumn.dayStart)
    }

    // MARK: - Lunar

    func testIlluminationAtFullMoon() async throws {
        // Full Moon 2024-04-23 23:49 UTC.
        let fullMoon = self.date(2024, 4, 23, 23, 49, zone: utc)
        let lunar = try await engine.lunarSnapshot(for: fullMoon, coordinate: paris, timeZone: utc)

        XCTAssertGreaterThan(lunar.illuminationFraction, 0.995)
        XCTAssertEqual(lunar.phaseName, .fullMoon)
        XCTAssertLessThan(lunar.phaseAngleDegrees, 6)
    }

    func testIlluminationAtNewMoon() async throws {
        // New Moon 2024-04-08 18:21 UTC.
        let newMoon = self.date(2024, 4, 8, 18, 21, zone: utc)
        let lunar = try await engine.lunarSnapshot(for: newMoon, coordinate: paris, timeZone: utc)

        XCTAssertLessThan(lunar.illuminationFraction, 0.005)
        XCTAssertEqual(lunar.phaseName, .newMoon)
    }

    func testHalfMoonIllumination() async throws {
        // First quarter 2024-04-15 19:13 UTC is about half illuminated.
        let quarter = self.date(2024, 4, 15, 19, 13, zone: utc)
        let lunar = try await engine.lunarSnapshot(for: quarter, coordinate: paris, timeZone: utc)

        XCTAssertEqual(lunar.illuminationFraction, 0.5, accuracy: 0.02)
        XCTAssertEqual(lunar.phaseName, .firstQuarter)
    }

    func testWaxingAndWaningDirections() throws {
        XCTAssertTrue(AstronomyEngineService.phaseName(forElongation: 45) == .waxingCrescent)
        XCTAssertTrue(AstronomyEngineService.phaseName(forElongation: 135) == .waxingGibbous)
        XCTAssertTrue(AstronomyEngineService.phaseName(forElongation: 225) == .waningGibbous)
        XCTAssertTrue(AstronomyEngineService.phaseName(forElongation: 315) == .waningCrescent)

        let waxingDate = self.date(2024, 4, 12, zone: utc)
        let waningDate = self.date(2024, 5, 1, zone: utc)
        XCTAssertTrue(AstronomyEngineService.moonGeometry(at: waxingDate).elongationDegrees < 180)
        XCTAssertTrue(AstronomyEngineService.moonGeometry(at: waningDate).elongationDegrees > 180)
    }

    func testAllPhaseNamesAreReachable() throws {
        var seen = Set<MoonPhase>()
        let start = self.date(2024, 4, 1, 0, 0, zone: utc)
        for hour in stride(from: 0, through: 30 * 24, by: 6) {
            let date = start.addingTimeInterval(TimeInterval(hour) * 3600)
            let geometry = AstronomyEngineService.moonGeometry(at: date)
            seen.insert(AstronomyEngineService.phaseName(forElongation: geometry.elongationDegrees))
        }
        XCTAssertEqual(seen, Set(MoonPhase.allCases))
    }

    func testPhaseEventInstants() async throws {
        let start = self.date(2024, 4, 1, 0, 0, zone: utc)
        let lunar = try await engine.lunarSnapshot(for: start, coordinate: paris, timeZone: utc)

        // Published instants (UTC): new 2024-04-08 18:21, first quarter 2024-04-15 19:13,
        // full 2024-04-23 23:49, last quarter 2024-04-02 03:15.
        assertTime(lunar.nextNewMoon, self.date(2024, 4, 8, 18, 21, zone: utc), toleranceMinutes: 15, "next new Moon")
        assertTime(lunar.nextFirstQuarter, self.date(2024, 4, 15, 19, 13, zone: utc), toleranceMinutes: 15, "next first quarter")
        assertTime(lunar.nextFullMoon, self.date(2024, 4, 23, 23, 49, zone: utc), toleranceMinutes: 15, "next full Moon")
        assertTime(lunar.nextLastQuarter, self.date(2024, 4, 2, 3, 15, zone: utc), toleranceMinutes: 15, "next last quarter")
    }

    func testMoonriseOccursAtTheReportedAltitude() async throws {
        let dayDate = self.date(2024, 4, 15, zone: parisZone)
        let lunar = try await engine.lunarSnapshot(for: dayDate, coordinate: paris, timeZone: parisZone)

        let rise = try XCTUnwrap(lunar.moonrise, "A mid-latitude day should have a moonrise")
        let set = try XCTUnwrap(lunar.moonset, "A mid-latitude day should have a moonset")
        XCTAssertNotEqual(rise, set)

        let altitudeAtRise = AstronomyEngineService.moonAltitude(at: rise, coordinate: paris)
        XCTAssertEqual(altitudeAtRise, 0.125, accuracy: 0.25, "Rise time must match the rise threshold")

        let altitudeAtSet = AstronomyEngineService.moonAltitude(at: set, coordinate: paris)
        XCTAssertEqual(altitudeAtSet, 0.125, accuracy: 0.25)

        let window = AstronomyEngineService.dayWindow(containing: dayDate, timeZone: parisZone)
        XCTAssertGreaterThanOrEqual(rise, window.start)
        XCTAssertLessThanOrEqual(rise, window.end)
        XCTAssertGreaterThanOrEqual(set, window.start)
        XCTAssertLessThanOrEqual(set, window.end)
    }

    func testMoonCanBeBelowTheHorizonAllDay() async throws {
        // At 78° N the Moon can stay below the horizon for a whole day.
        var foundDay: LunarSnapshot?
        var foundDate: Date?
        for offset in 0..<60 {
            let dayDate = self.date(2024, 11, 1, zone: longyearbyenZone).addingTimeInterval(TimeInterval(offset) * 86_400)
            let lunar = try await engine.lunarSnapshot(for: dayDate, coordinate: longyearbyen, timeZone: longyearbyenZone)
            if lunar.isBelowHorizonAllDay {
                foundDay = lunar
                foundDate = dayDate
                break
            }
        }

        let lunar = try XCTUnwrap(foundDay, "No below-horizon day found in 60 days at 78° N")
        _ = foundDate
        XCTAssertNil(lunar.moonrise)
        XCTAssertNil(lunar.moonset)
        XCTAssertLessThanOrEqual(lunar.maxAltitudeDegrees, 0.125)
        XCTAssertTrue(lunar.isBelowHorizonAllDay)
    }

    // MARK: - Day progress

    func testDaylightProgressRunsFromSunriseToSunset() async throws {
        let dayDate = self.date(2024, 12, 21, zone: parisZone)
        let day = try await engine.solarDay(for: dayDate, coordinate: paris, timeZone: parisZone)
        let sunrise = try XCTUnwrap(day.sunrise)
        let sunset = try XCTUnwrap(day.sunset)
        let night = try await engine.nightWindow(for: dayDate, coordinate: paris, timeZone: parisZone)

        let start = DayProgress.sample(at: sunrise, solarDay: day, night: night, isSunUp: true)
        XCTAssertEqual(start.fraction, 0, accuracy: 0.001)
        XCTAssertEqual(start.phase, .daylight)

        let middle = sunrise.addingTimeInterval(sunset.timeIntervalSince(sunrise) / 2)
        let halfway = DayProgress.sample(at: middle, solarDay: day, night: night, isSunUp: true)
        XCTAssertEqual(halfway.fraction, 0.5, accuracy: 0.001)
        XCTAssertEqual(halfway.phase, .daylight)

        let end = DayProgress.sample(at: sunset, solarDay: day, night: night, isSunUp: true)
        XCTAssertEqual(end.fraction, 1, accuracy: 0.001)

        // It grows with time, so the bar cannot stand still.
        let early = DayProgress.sample(at: sunrise.addingTimeInterval(3600), solarDay: day, night: night, isSunUp: true).fraction
        let late = DayProgress.sample(at: sunrise.addingTimeInterval(7200), solarDay: day, night: night, isSunUp: true).fraction
        XCTAssertGreaterThan(late, early)
    }

    func testNightProgressRunsFromSunsetToTheNextSunrise() async throws {
        let dayDate = self.date(2024, 12, 21, zone: parisZone)
        let day = try await engine.solarDay(for: dayDate, coordinate: paris, timeZone: parisZone)
        let sunset = try XCTUnwrap(day.sunset)
        let afterSunset = sunset.addingTimeInterval(3600)
        let window = try await engine.nightWindow(for: afterSunset, coordinate: paris, timeZone: parisZone)
        let night = try XCTUnwrap(window)

        XCTAssertEqual(night.start.timeIntervalSince(sunset), 0, accuracy: 1)
        XCTAssertGreaterThan(night.end, night.start)

        // One minute after sunset the night has just begun.
        let start = DayProgress.sample(at: night.start.addingTimeInterval(60), solarDay: day, night: night, isSunUp: true)
        XCTAssertEqual(start.phase, .night)
        XCTAssertLessThan(start.fraction, 0.01)

        let middle = night.start.addingTimeInterval(night.duration / 2)
        let halfway = DayProgress.sample(at: middle, solarDay: day, night: night, isSunUp: true)
        XCTAssertEqual(halfway.phase, .night)
        XCTAssertEqual(halfway.fraction, 0.5, accuracy: 0.001)

        let end = DayProgress.sample(at: night.end, solarDay: day, night: night, isSunUp: true)
        XCTAssertEqual(end.fraction, 1, accuracy: 0.001)
    }

    func testNightBeforeDawnCountsFromTheSunsetOfTheDayBefore() async throws {
        let dayDate = self.date(2024, 12, 21, 2, 0, zone: parisZone)
        let day = try await engine.solarDay(for: dayDate, coordinate: paris, timeZone: parisZone)
        let sunrise = try XCTUnwrap(day.sunrise)
        let window = try await engine.nightWindow(for: dayDate, coordinate: paris, timeZone: parisZone)
        let night = try XCTUnwrap(window)

        XCTAssertEqual(night.end.timeIntervalSince(sunrise), 0, accuracy: 1)
        XCTAssertLessThan(night.start, dayDate)

        let sample = DayProgress.sample(at: dayDate, solarDay: day, night: night, isSunUp: true)
        XCTAssertEqual(sample.phase, .night)
        XCTAssertGreaterThan(sample.fraction, 0)
        XCTAssertLessThan(sample.fraction, 1)
    }

    func testDayProgressFallsBackToTheLocalDayWhenTheSunStaysUp() async throws {
        let dayDate = self.date(2024, 6, 21, zone: tromsoZone)
        let day = try await engine.solarDay(for: dayDate, coordinate: tromso, timeZone: tromsoZone)
        XCTAssertNil(day.sunrise)
        let polarNight = try await engine.nightWindow(for: dayDate, coordinate: tromso, timeZone: tromsoZone)
        XCTAssertNil(polarNight)

        let morning = DayProgress.sample(
            at: day.dayStart.addingTimeInterval(6 * 3600),
            solarDay: day,
            night: nil,
            isSunUp: true
        )
        XCTAssertEqual(morning.fraction, 0.25, accuracy: 0.01)
        XCTAssertEqual(morning.phase, .daylight)

        let noon = DayProgress.sample(at: day.dayStart.addingTimeInterval(12 * 3600), solarDay: day, night: nil, isSunUp: true)
        XCTAssertEqual(noon.fraction, 0.5, accuracy: 0.01)
    }

    func testFallbackBarTurnsToTheNightColourWhenTheSunIsDown() async throws {
        // Same local-day fallback, but the Sun is below the horizon: the bar must
        // not stay amber.
        let dayDate = self.date(2024, 6, 21, zone: tromsoZone)
        let day = try await engine.solarDay(for: dayDate, coordinate: tromso, timeZone: tromsoZone)

        let sample = DayProgress.sample(
            at: day.dayStart.addingTimeInterval(3 * 3600),
            solarDay: day,
            night: nil,
            isSunUp: false
        )
        XCTAssertEqual(sample.phase, .night)
        XCTAssertEqual(sample.fraction, 0.125, accuracy: 0.01)
    }

}
