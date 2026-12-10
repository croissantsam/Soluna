import XCTest
@testable import Soluna

final class TimelineTests: XCTestCase {
    private let engine = AstronomyEngineService()
    private let paris = GeoCoordinate(latitude: 48.8566, longitude: 2.3522)
    private let parisZone = TimeZone(identifier: "Europe/Paris")!
    private let tromso = GeoCoordinate(latitude: 69.6492, longitude: 18.9553)
    private let tromsoZone = TimeZone(identifier: "Europe/Oslo")!

    private func date(_ year: Int, _ month: Int, _ day: Int, zone: TimeZone) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    func testSegmentsAreContiguousAndCoverTheDay() async throws {
        let day = self.date(2024, 6, 21, zone: parisZone)
        let timeline = try await engine.dayTimeline(forDayOf: day, coordinate: paris, timeZone: parisZone)

        XCTAssertGreaterThan(timeline.segments.count, 4)
        XCTAssertEqual(timeline.segments.first?.interval.start, timeline.start)
        XCTAssertEqual(timeline.segments.last?.interval.end, timeline.end)

        for (current, next) in zip(timeline.segments, timeline.segments.dropFirst()) {
            XCTAssertEqual(
                current.interval.end.timeIntervalSince1970,
                next.interval.start.timeIntervalSince1970,
                accuracy: 0.001,
                "A gap or overlap in the timeline"
            )
            XCTAssertNotEqual(current.state, next.state)
        }

        let covered = timeline.segments.reduce(0) { $0 + $1.interval.duration }
        XCTAssertEqual(covered, timeline.end.timeIntervalSince(timeline.start), accuracy: 1)
    }

    func testDaylightSavingDayIsShort() async throws {
        let day = self.date(2024, 3, 31, zone: parisZone)
        let timeline = try await engine.dayTimeline(forDayOf: day, coordinate: paris, timeZone: parisZone)
        XCTAssertEqual(timeline.end.timeIntervalSince(timeline.start), 23 * 3600, accuracy: 1)
    }

    func testPolarNightIsOneBand() async throws {
        // Near the pole the Sun stays below −18° all day, so the whole timeline is night.
        let pole = GeoCoordinate(latitude: 89, longitude: 0)
        let day = self.date(2024, 12, 21, zone: TimeZone(identifier: "UTC")!)
        let timeline = try await engine.dayTimeline(forDayOf: day, coordinate: pole, timeZone: TimeZone(identifier: "UTC")!)

        XCTAssertEqual(timeline.segments.count, 1)
        XCTAssertEqual(timeline.segments.first?.state, .night)
    }

    func testTromsoPolarNightStillHasTwilight() async throws {
        // At 69.6° N the Sun peaks near −3°, so the darkest hours are astronomical
        // twilight and noon is closer to the blue hour. Colour and text must agree.
        let day = self.date(2024, 12, 21, zone: tromsoZone)
        let timeline = try await engine.dayTimeline(forDayOf: day, coordinate: tromso, timeZone: tromsoZone)
        let states = Set(timeline.segments.map(\.state))

        XCTAssertFalse(states.contains(.daylight))
        XCTAssertTrue(states.contains(.night))
        XCTAssertTrue(states.count > 1)
    }

    func testMidsummerHasGoldenHourAndDaylight() async throws {
        let day = self.date(2024, 6, 21, zone: parisZone)
        let timeline = try await engine.dayTimeline(forDayOf: day, coordinate: paris, timeZone: parisZone)
        let states = Set(timeline.segments.map(\.state))

        XCTAssertTrue(states.contains(.daylight))
        XCTAssertTrue(states.contains(.goldenHour))
        // Paris never reaches astronomical night around the June solstice: the Sun
        // stays above −18°, so the darkest band must be a twilight band.
        XCTAssertTrue(states.contains(.astronomicalTwilight))
        XCTAssertFalse(states.contains(.night))
    }

    func testFractionIsClamped() {
        let start = Date(timeIntervalSince1970: 1_000_000)
        let timeline = DayTimeline(start: start, end: start.addingTimeInterval(86_400), segments: [])

        XCTAssertEqual(timeline.fraction(of: start.addingTimeInterval(-5_000)), 0)
        XCTAssertEqual(timeline.fraction(of: start.addingTimeInterval(43_200)), 0.5, accuracy: 1e-9)
        XCTAssertEqual(timeline.fraction(of: start.addingTimeInterval(200_000)), 1)
    }

    // MARK: - Panel placement

    func testPanelIsCentredBelowTheMenuBar() {
        let screen = CGRect(x: 0, y: 0, width: 1512, height: 982)
        let visible = CGRect(x: 0, y: 0, width: 1512, height: 958) // 24 pt menu bar
        let size = CGSize(width: 244, height: 38)

        let frame = NotchGeometry.anchorFrame(for: size, screenFrame: screen, visibleFrame: visible)

        XCTAssertEqual(frame.midX, screen.midX, accuracy: 0.5)
        XCTAssertEqual(frame.size, size)
        XCTAssertLessThanOrEqual(frame.maxY, visible.maxY)
        XCTAssertEqual(frame.maxY, visible.maxY - NotchGeometry.gap, accuracy: 0.5)
        XCTAssertGreaterThan(frame.minY, 0)
    }

    func testPanelIsDockedToTheNotchAndFollowsItsCentre() {
        let screen = CGRect(x: 0, y: 0, width: 1710, height: 1107)
        let visible = CGRect(x: 0, y: 0, width: 1710, height: 1073.5) // 33.5 pt notch band
        let notch = CGRect(x: 762.5, y: 1073.5, width: 185, height: 33.5)
        let size = CGSize(width: 400, height: 33.5 + 588)

        let frame = NotchGeometry.anchorFrame(
            for: size,
            screenFrame: screen,
            visibleFrame: visible,
            notch: notch
        )

        XCTAssertEqual(frame.maxY, screen.maxY, accuracy: 0.5) // starts at the screen top
        XCTAssertEqual(frame.midX, notch.midX, accuracy: 0.5)
        XCTAssertEqual(frame.size, size)
    }

    func testCollapsedWindowCoversTheNotchAndTheSymbol() {
        let screen = CGRect(x: 0, y: 0, width: 1710, height: 1107)
        let notch = CGRect(x: 762.5, y: 1073.5, width: 185, height: 33.5)
        let size = CGSize(width: 185 + 6 + 30, height: 33.5)

        let frame = NotchGeometry.collapsedFrame(for: size, notch: notch, screenFrame: screen)

        XCTAssertEqual(frame.minX, notch.minX, accuracy: 0.5) // starts at the notch
        XCTAssertEqual(frame.maxX, notch.maxX + 36, accuracy: 0.5) // ends past the symbol
        XCTAssertEqual(frame.maxY, notch.maxY, accuracy: 0.5) // same band as the notch
        XCTAssertEqual(frame.height, notch.height, accuracy: 0.5)
    }

    func testCollapsedWindowStaysOnScreenWhenTheNotchIsNearTheEdge() {
        let screen = CGRect(x: 0, y: 0, width: 1000, height: 700)
        let notch = CGRect(x: 900, y: 666.5, width: 90, height: 33.5)
        let size = CGSize(width: 90 + 6 + 30, height: 33.5)

        let frame = NotchGeometry.collapsedFrame(for: size, notch: notch, screenFrame: screen)

        XCTAssertLessThanOrEqual(frame.maxX, screen.maxX)
        XCTAssertEqual(frame.width, size.width, accuracy: 0.5)
    }

    func testPanelStaysInsideASmallScreen() {
        let screen = CGRect(x: 0, y: 0, width: 1024, height: 640)
        let visible = CGRect(x: 0, y: 0, width: 1024, height: 610)
        let size = CGSize(width: 400, height: 588)

        let frame = NotchGeometry.anchorFrame(for: size, screenFrame: screen, visibleFrame: visible)

        XCTAssertGreaterThanOrEqual(frame.minX, screen.minX)
        XCTAssertLessThanOrEqual(frame.maxX, screen.maxX)
        XCTAssertGreaterThanOrEqual(frame.minY, screen.minY)
        XCTAssertLessThanOrEqual(frame.maxY, visible.maxY)
    }

    func testPanelFollowsAnOffsetExternalDisplay() {
        let screen = CGRect(x: 1512, y: 200, width: 1920, height: 1080)
        let visible = CGRect(x: 1512, y: 200, width: 1920, height: 1055)
        let size = CGSize(width: 244, height: 38)

        let frame = NotchGeometry.anchorFrame(for: size, screenFrame: screen, visibleFrame: visible)

        XCTAssertEqual(frame.midX, screen.midX, accuracy: 0.5)
        XCTAssertEqual(frame.maxY, visible.maxY - NotchGeometry.gap, accuracy: 0.5)
    }
}
