import XCTest
@testable import Soluna

final class SolarStateClassifierTests: XCTestCase {
    private let classifier = SolarStateClassifier()
    private let paris = GeoCoordinate(latitude: 48.8566, longitude: 2.3522)
    private let parisZone = TimeZone(identifier: "Europe/Paris")!

    func testThresholdBoundaries() {
        XCTAssertEqual(classifier.state(forAltitude: 45), .daylight)
        XCTAssertEqual(classifier.state(forAltitude: 6), .daylight)
        XCTAssertEqual(classifier.state(forAltitude: 5.999), .goldenHour)
        XCTAssertEqual(classifier.state(forAltitude: 0), .goldenHour)
        XCTAssertEqual(classifier.state(forAltitude: -0.001), .blueHour)
        XCTAssertEqual(classifier.state(forAltitude: -4), .blueHour)
        XCTAssertEqual(classifier.state(forAltitude: -4.001), .civilTwilight)
        XCTAssertEqual(classifier.state(forAltitude: -6), .civilTwilight)
        XCTAssertEqual(classifier.state(forAltitude: -6.001), .nauticalTwilight)
        XCTAssertEqual(classifier.state(forAltitude: -12), .nauticalTwilight)
        XCTAssertEqual(classifier.state(forAltitude: -12.001), .astronomicalTwilight)
        XCTAssertEqual(classifier.state(forAltitude: -18), .astronomicalTwilight)
        XCTAssertEqual(classifier.state(forAltitude: -18.001), .night)
        XCTAssertEqual(classifier.state(forAltitude: -89), .night)
    }

    func testEveryStateIsReachable() {
        var seen = Set<SolarState>()
        for altitude in stride(from: -90.0, through: 90.0, by: 0.25) {
            seen.insert(classifier.state(forAltitude: altitude))
        }
        XCTAssertEqual(seen, Set(SolarState.allCases), "Documented thresholds must make every state reachable")
    }

    func testStateMatchesCalculatedAltitude() async throws {
        let engine = AstronomyEngineService()
        let date = Date(timeIntervalSince1970: 1_719_000_000) // 2024-06-20, mid-morning in Paris
        let result = engine.solarState(at: date, coordinate: paris)

        XCTAssertEqual(result.state, classifier.state(forAltitude: result.altitude))
        XCTAssertEqual(
            result.altitude,
            AstronomyEngineService.sunAltitude(at: date, coordinate: paris),
            accuracy: 1e-9
        )
    }

    func testTimelineAgreesWithClassifier() async throws {
        let engine = AstronomyEngineService()
        let date = Date(timeIntervalSince1970: 1_718_900_000)
        let timeline = try await engine.dayTimeline(forDayOf: date, coordinate: paris, timeZone: parisZone)

        XCTAssertFalse(timeline.segments.isEmpty)
        for segment in timeline.segments where segment.interval.duration > 600 {
            let middle = segment.interval.start.addingTimeInterval(segment.interval.duration / 2)
            let recomputed = engine.solarState(at: middle, coordinate: paris).state
            XCTAssertEqual(recomputed, segment.state, "Timeline band disagrees with the classifier at \(middle)")
        }
    }
}
