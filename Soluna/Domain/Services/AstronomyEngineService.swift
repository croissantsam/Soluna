import Foundation

/// Local astronomy calculations.
///
/// Sources, all published formulae implemented from scratch (no vendored code,
/// no runtime dependency, no network):
///
/// - Sun position: NOAA Solar Calculator equations / Meeus, *Astronomical
///   Algorithms* (2nd ed.) chapter 25. Low-precision series, about 0.01°.
/// - Moon position: Meeus chapter 47 (truncated ELP-2000/82). The main
///   longitude, latitude and distance terms are kept, giving roughly 10–30
///   arc-seconds, which is well below one minute of rise/set time.
/// - Moon illumination and phase angle: Meeus chapter 48.
///
/// Accuracy notes:
/// - Rise/set times use the Sun's centre at −0.833° (34′ refraction + 16′
///   semi-diameter) and the Moon's centre at +0.125° (average parallax,
///   refraction and semi-diameter). Errors are expected below about two minutes
///   at mid latitudes for the Sun and four minutes for the Moon.
/// - The Moon's position is geocentric. Topocentric parallax is folded into the
///   rise/set threshold, which is the usual approach for almanac-style rise and
///   set times.
/// - No elevation, terrain or atmospheric-pressure correction is applied.
struct AstronomyEngineService: AstronomyCalculating {
    private let classifier = SolarStateClassifier()

    /// Sampling step for a local day. Two minutes resolve every crossing well
    /// inside the modelled accuracy and keep one day's work at a few thousand
    /// trigonometry calls.
    private static let sampleStep: TimeInterval = 120

    private static let moonRiseSetAltitude = 0.125
    private static let secondsPerDay = 86_400.0

    // MARK: - AstronomyCalculating

    func solarDay(
        for date: Date,
        coordinate: GeoCoordinate,
        timeZone: TimeZone
    ) async throws -> SolarDay {
        try Self.makeSolarDay(date: date, coordinate: coordinate, timeZone: timeZone)
    }

    func lunarSnapshot(
        for date: Date,
        coordinate: GeoCoordinate,
        timeZone: TimeZone
    ) async throws -> LunarSnapshot {
        try Self.makeLunarSnapshot(date: date, coordinate: coordinate, timeZone: timeZone)
    }

    func dayTimeline(
        forDayOf date: Date,
        coordinate: GeoCoordinate,
        timeZone: TimeZone
    ) async throws -> DayTimeline {
        Self.makeTimeline(date: date, coordinate: coordinate, timeZone: timeZone)
    }

    /// Sunset before `date` and the sunrise after it. Added here so the view never
    /// does astronomy, and used for the night progress bar after dark.
    func nightWindow(
        for date: Date,
        coordinate: GeoCoordinate,
        timeZone: TimeZone
    ) async throws -> DateInterval? {
        let today = try Self.makeSolarDay(date: date, coordinate: coordinate, timeZone: timeZone)

        var sunrise = today.sunrise.flatMap { $0 > date ? $0 : nil }
        if sunrise == nil {
            let tomorrow = try Self.makeSolarDay(
                date: date.addingTimeInterval(Self.secondsPerDay),
                coordinate: coordinate,
                timeZone: timeZone
            )
            sunrise = tomorrow.sunrise
        }

        var sunset = today.sunset.flatMap { $0 < date ? $0 : nil }
        if sunset == nil {
            let yesterday = try Self.makeSolarDay(
                date: date.addingTimeInterval(-Self.secondsPerDay),
                coordinate: coordinate,
                timeZone: timeZone
            )
            sunset = yesterday.sunset
        }

        guard let start = sunset, let end = sunrise, end > start else { return nil }
        return DateInterval(start: start, end: end)
    }

    // MARK: - Convenience for the UI

    /// Current state and altitude, cheap enough to run on every display tick.
    func solarState(at date: Date, coordinate: GeoCoordinate) -> (state: SolarState, altitude: Double) {
        let altitude = Self.sunAltitude(at: date, coordinate: coordinate)
        return (classifier.state(forAltitude: altitude), altitude)
    }

    // MARK: - Solar day

    static func makeSolarDay(
        date: Date,
        coordinate: GeoCoordinate,
        timeZone: TimeZone
    ) throws -> SolarDay {
        guard coordinate.isValid else { throw AstronomyError.invalidCoordinate }
        let window = dayWindow(containing: date, timeZone: timeZone)
        let altitude: (Date) -> Double = { sunAltitude(at: $0, coordinate: coordinate) }
        let samples = altitudeSamples(window: window, step: sampleStep, altitude: altitude)

        let horizon = crossings(samples: samples, threshold: SolarStateClassifier.sunriseSunsetAltitude, altitude: altitude)
        let sunrise = horizon.first(where: \.isRising)?.date
        let sunset = horizon.last(where: { !$0.isRising })?.date

        let goldenTop = crossings(samples: samples, threshold: SolarStateClassifier.daylightThreshold, altitude: altitude)
        let horizonZero = crossings(samples: samples, threshold: 0, altitude: altitude)
        let blueTop = crossings(samples: samples, threshold: SolarStateClassifier.blueHourThreshold, altitude: altitude)
        let civil = crossings(samples: samples, threshold: SolarStateClassifier.civilTwilightThreshold, altitude: altitude)
        let nautical = crossings(samples: samples, threshold: SolarStateClassifier.nauticalTwilightThreshold, altitude: altitude)
        let astronomical = crossings(
            samples: samples,
            threshold: SolarStateClassifier.astronomicalTwilightThreshold,
            altitude: altitude
        )

        let goldenMorning = interval(
            from: horizonZero.first(where: \.isRising)?.date,
            to: goldenTop.first(where: \.isRising)?.date
        )
        let goldenEvening = interval(
            from: goldenTop.last(where: { !$0.isRising })?.date,
            to: horizonZero.last(where: { !$0.isRising })?.date
        )
        let blueMorning = interval(
            from: blueTop.first(where: \.isRising)?.date,
            to: horizonZero.first(where: \.isRising)?.date
        )
        let blueEvening = interval(
            from: horizonZero.last(where: { !$0.isRising })?.date,
            to: blueTop.last(where: { !$0.isRising })?.date
        )

        let noonSample = samples.max(by: { $0.altitude < $1.altitude })
        let solarNoon: Date? = noonSample.map {
            refineExtremum(near: $0.date, halfWidth: sampleStep, maximum: true, altitude: altitude)
        }

        return SolarDay(
            dayStart: window.start,
            dayEnd: window.end,
            sunrise: sunrise,
            solarNoon: solarNoon,
            sunset: sunset,
            civilDawn: civil.first(where: \.isRising)?.date,
            civilDusk: civil.last(where: { !$0.isRising })?.date,
            nauticalDawn: nautical.first(where: \.isRising)?.date,
            nauticalDusk: nautical.last(where: { !$0.isRising })?.date,
            astronomicalDawn: astronomical.first(where: \.isRising)?.date,
            astronomicalDusk: astronomical.last(where: { !$0.isRising })?.date,
            goldenHourMorning: goldenMorning,
            goldenHourEvening: goldenEvening,
            blueHourMorning: blueMorning,
            blueHourEvening: blueEvening,
            solarNoonAltitudeDegrees: noonSample?.altitude ?? 0
        )
    }

    // MARK: - Lunar snapshot

    static func makeLunarSnapshot(
        date: Date,
        coordinate: GeoCoordinate,
        timeZone: TimeZone
    ) throws -> LunarSnapshot {
        guard coordinate.isValid else { throw AstronomyError.invalidCoordinate }
        let window = dayWindow(containing: date, timeZone: timeZone)
        let altitude: (Date) -> Double = { moonAltitude(at: $0, coordinate: coordinate) }
        let samples = altitudeSamples(window: window, step: sampleStep, altitude: altitude)
        let events = crossings(samples: samples, threshold: moonRiseSetAltitude, altitude: altitude)

        let geometry = moonGeometry(at: date)
        let maxSample = samples.max(by: { $0.altitude < $1.altitude })

        return LunarSnapshot(
            phaseAngleDegrees: geometry.phaseAngleDegrees,
            illuminationFraction: geometry.illuminationFraction,
            phaseName: phaseName(forElongation: geometry.elongationDegrees),
            elongationDegrees: geometry.elongationDegrees,
            isWaxing: geometry.elongationDegrees < 180,
            distanceKilometers: geometry.distanceKilometers,
            moonrise: events.first(where: \.isRising)?.date,
            moonset: events.last(where: { !$0.isRising })?.date,
            maxAltitudeDegrees: maxSample?.altitude ?? 0,
            nextNewMoon: nextPhaseDate(target: 0, after: date),
            nextFirstQuarter: nextPhaseDate(target: 90, after: date),
            nextFullMoon: nextPhaseDate(target: 180, after: date),
            nextLastQuarter: nextPhaseDate(target: 270, after: date)
        )
    }

    // MARK: - Timeline

    static func makeTimeline(
        date: Date,
        coordinate: GeoCoordinate,
        timeZone: TimeZone
    ) -> DayTimeline {
        let classifier = SolarStateClassifier()
        let window = dayWindow(containing: date, timeZone: timeZone)
        var segments: [DayTimeline.Segment] = []
        var currentState: SolarState?
        var segmentStart = window.start

        var time = window.start
        while time < window.end {
            let state = classifier.state(forAltitude: sunAltitude(at: time, coordinate: coordinate))
            if state != currentState {
                if let previous = currentState, time > segmentStart {
                    segments.append(DayTimeline.Segment(state: previous, interval: DateInterval(start: segmentStart, end: time)))
                }
                currentState = state
                segmentStart = time
            }
            time = time.addingTimeInterval(sampleStep)
        }
        if let previous = currentState, window.end > segmentStart {
            segments.append(DayTimeline.Segment(state: previous, interval: DateInterval(start: segmentStart, end: window.end)))
        }

        return DayTimeline(start: window.start, end: window.end, segments: segments)
    }

    // MARK: - Day window

    /// Local midnight window. The end follows the calendar so that 23- and
    /// 25-hour days around daylight-saving changes are covered correctly.
    static func dayWindow(containing date: Date, timeZone: TimeZone) -> (start: Date, end: Date) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let start = calendar.startOfDay(for: date)
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(secondsPerDay)
        return (start, end)
    }

    // MARK: - Sampling

    struct AltitudeSample {
        let date: Date
        let altitude: Double
    }

    struct AltitudeCrossing {
        let date: Date
        let isRising: Bool
    }

    static func altitudeSamples(
        window: (start: Date, end: Date),
        step: TimeInterval,
        altitude: (Date) -> Double
    ) -> [AltitudeSample] {
        var samples: [AltitudeSample] = []
        var time = window.start
        while time < window.end {
            samples.append(AltitudeSample(date: time, altitude: altitude(time)))
            time = time.addingTimeInterval(step)
        }
        // Include the exact end so polar checks and the last interval are complete.
        samples.append(AltitudeSample(date: window.end, altitude: altitude(window.end)))
        return samples
    }

    static func crossings(
        samples: [AltitudeSample],
        threshold: Double,
        altitude: (Date) -> Double
    ) -> [AltitudeCrossing] {
        guard samples.count > 1 else { return [] }
        var result: [AltitudeCrossing] = []
        for index in 1..<samples.count {
            let previous = samples[index - 1]
            let current = samples[index]
            let before = previous.altitude - threshold
            let after = current.altitude - threshold
            let rising = before < 0 && after >= 0
            let setting = before > 0 && after <= 0
            if rising || setting {
                let date = refineCrossing(
                    lower: previous.date,
                    upper: current.date,
                    threshold: threshold,
                    altitude: altitude
                )
                result.append(AltitudeCrossing(date: date, isRising: rising))
            }
        }
        return result
    }

    /// Bisection on the sign of `altitude - threshold`. Ten iterations already
    /// give below one second on a two-minute bracket.
    static func refineCrossing(
        lower: Date,
        upper: Date,
        threshold: Double,
        altitude: (Date) -> Double
    ) -> Date {
        var low = lower.timeIntervalSince1970
        var high = upper.timeIntervalSince1970
        let lowIsBelow = altitude(Date(timeIntervalSince1970: low)) < threshold
        for _ in 0..<24 {
            let middle = (low + high) / 2
            let middleIsBelow = altitude(Date(timeIntervalSince1970: middle)) < threshold
            if middleIsBelow == lowIsBelow {
                low = middle
            } else {
                high = middle
            }
        }
        return Date(timeIntervalSince1970: (low + high) / 2)
    }

    /// Ternary search for the highest or lowest altitude near a sample.
    static func refineExtremum(
        near date: Date,
        halfWidth: TimeInterval,
        maximum: Bool,
        altitude: (Date) -> Double
    ) -> Date {
        var low = date.addingTimeInterval(-halfWidth).timeIntervalSince1970
        var high = date.addingTimeInterval(halfWidth).timeIntervalSince1970
        for _ in 0..<40 {
            let third = (high - low) / 3
            let leftValue = altitude(Date(timeIntervalSince1970: low + third))
            let rightValue = altitude(Date(timeIntervalSince1970: high - third))
            if maximum {
                if leftValue < rightValue { low += third } else { high -= third }
            } else {
                if leftValue > rightValue { low += third } else { high -= third }
            }
        }
        return Date(timeIntervalSince1970: (low + high) / 2)
    }

    // MARK: - Altitudes

    static func sunAltitude(at date: Date, coordinate: GeoCoordinate) -> Double {
        let jd = julianDay(from: date)
        let sun = sunEquatorial(jd: jd)
        let hourAngle = hourAngle(jd: jd, longitude: coordinate.longitude, rightAscension: sun.rightAscension)
        return altitude(declination: sun.declination, latitude: coordinate.latitude, hourAngle: hourAngle)
    }

    static func moonAltitude(at date: Date, coordinate: GeoCoordinate) -> Double {
        let jd = julianDay(from: date)
        let moon = moonEquatorial(jd: jd)
        let hourAngle = hourAngle(jd: jd, longitude: coordinate.longitude, rightAscension: moon.rightAscension)
        return altitude(declination: moon.declination, latitude: coordinate.latitude, hourAngle: hourAngle)
    }

    static func altitude(declination: Double, latitude: Double, hourAngle: Double) -> Double {
        let sinAltitude = sin(radians(latitude)) * sin(radians(declination))
            + cos(radians(latitude)) * cos(radians(declination)) * cos(radians(hourAngle))
        return degrees(asin(min(max(sinAltitude, -1), 1)))
    }

    static func hourAngle(jd: Double, longitude: Double, rightAscension: Double) -> Double {
        normalize(greenwichSiderealTime(jd: jd) + longitude - rightAscension)
    }

    // MARK: - Sun

    static func sunEquatorial(jd: Double) -> (rightAscension: Double, declination: Double) {
        let lambda = sunApparentLongitude(jd: jd)
        let epsilon = obliquity(jd: jd)
        let rightAscension = degrees(atan2(cos(radians(epsilon)) * sin(radians(lambda)), cos(radians(lambda))))
        let declination = degrees(asin(sin(radians(epsilon)) * sin(radians(lambda))))
        return (normalize(rightAscension), declination)
    }

    static func sunApparentLongitude(jd: Double) -> Double {
        let t = centuries(jd)
        let meanLongitude = 280.46646 + 36000.76983 * t + 0.0003032 * t * t
        let meanAnomaly = 357.52911 + 35999.05029 * t - 0.0001537 * t * t
        let center = (1.914602 - 0.004817 * t - 0.000014 * t * t) * sinDegrees(meanAnomaly)
            + (0.019993 - 0.000101 * t) * sinDegrees(2 * meanAnomaly)
            + 0.000289 * sinDegrees(3 * meanAnomaly)
        let trueLongitude = meanLongitude + center
        let omega = 125.04 - 1934.136 * t
        return normalize(trueLongitude - 0.00569 - 0.00478 * sinDegrees(omega))
    }

    static func obliquity(jd: Double) -> Double {
        let t = centuries(jd)
        let seconds = 21.448 - t * (46.815 + t * (0.00059 - t * 0.001813))
        let mean = 23.0 + 26.0 / 60.0 + seconds / 3600.0
        let omega = 125.04 - 1934.136 * t
        return mean + 0.00256 * cos(radians(omega))
    }

    // MARK: - Moon

    static func moonEcliptic(jd: Double) -> (longitude: Double, latitude: Double, distanceKilometers: Double) {
        let t = centuries(jd)
        let meanLongitude = 218.3164477 + 481267.88123421 * t - 0.0015786 * t * t
            + pow(t, 3) / 538_841 - pow(t, 4) / 65_194_000
        let elongation = 297.8501921 + 445267.1114034 * t - 0.0018819 * t * t
            + pow(t, 3) / 545_868 - pow(t, 4) / 113_065_000
        let sunAnomaly = 357.5291092 + 35999.0502909 * t - 0.0001536 * t * t
            + pow(t, 3) / 24_490_000
        let moonAnomaly = 134.9633964 + 477198.8675055 * t + 0.0087414 * t * t
            + pow(t, 3) / 69_699 - pow(t, 4) / 14_712_000
        let argumentOfLatitude = 93.2720950 + 483202.0175233 * t - 0.0036539 * t * t
            - pow(t, 3) / 3_526_000 + pow(t, 4) / 863_310_000

        let d = normalize(elongation)
        let m = normalize(sunAnomaly)
        let mp = normalize(moonAnomaly)
        let f = normalize(argumentOfLatitude)

        let eccentricity = 1 - 0.002516 * t - 0.0000074 * t * t
        var sumLongitude = 0.0
        var sumDistance = 0.0
        var sumLatitude = 0.0

        for term in longitudeTerms {
            let argument = Double(term.d) * d + Double(term.m) * m + Double(term.mp) * mp + Double(term.f) * f
            var coefficient = Double(term.coefficient)
            if abs(term.m) == 1 { coefficient *= eccentricity }
            if abs(term.m) == 2 { coefficient *= eccentricity * eccentricity }
            sumLongitude += coefficient * sinDegrees(argument)
        }
        for term in latitudeTerms {
            let argument = Double(term.d) * d + Double(term.m) * m + Double(term.mp) * mp + Double(term.f) * f
            var coefficient = Double(term.coefficient)
            if abs(term.m) == 1 { coefficient *= eccentricity }
            if abs(term.m) == 2 { coefficient *= eccentricity * eccentricity }
            sumLatitude += coefficient * sinDegrees(argument)
        }
        for term in distanceTerms {
            let argument = Double(term.d) * d + Double(term.m) * m + Double(term.mp) * mp + Double(term.f) * f
            var coefficient = Double(term.coefficient)
            if abs(term.m) == 1 { coefficient *= eccentricity }
            if abs(term.m) == 2 { coefficient *= eccentricity * eccentricity }
            sumDistance += coefficient * cosDegrees(argument)
        }

        let a1 = 119.75 + 131.849 * t
        let a2 = 53.09 + 479264.290 * t
        let a3 = 313.45 + 481266.484 * t
        sumLongitude += 3958 * sinDegrees(a1) + 1962 * sinDegrees(meanLongitude - f) + 318 * sinDegrees(a2)
        sumLatitude += -2235 * sinDegrees(meanLongitude) + 382 * sinDegrees(a3)
            + 175 * sinDegrees(a1 - f) + 175 * sinDegrees(a1 + f)
            + 127 * sinDegrees(meanLongitude - mp) - 115 * sinDegrees(meanLongitude + mp)

        return (
            longitude: normalize(meanLongitude + sumLongitude / 1_000_000),
            latitude: sumLatitude / 1_000_000,
            distanceKilometers: 385_000.56 + sumDistance / 1000
        )
    }

    static func moonEquatorial(jd: Double) -> (rightAscension: Double, declination: Double, distanceKilometers: Double) {
        let ecliptic = moonEcliptic(jd: jd)
        let epsilon = radians(obliquity(jd: jd))
        let lambda = radians(ecliptic.longitude)
        let beta = radians(ecliptic.latitude)
        let rightAscension = atan2(
            sin(lambda) * cos(epsilon) - tan(beta) * sin(epsilon),
            cos(lambda)
        )
        let declination = asin(sin(beta) * cos(epsilon) + cos(beta) * sin(epsilon) * sin(lambda))
        return (normalize(degrees(rightAscension)), degrees(declination), ecliptic.distanceKilometers)
    }

    struct MoonGeometry {
        let phaseAngleDegrees: Double
        let illuminationFraction: Double
        let elongationDegrees: Double
        let distanceKilometers: Double
    }

    /// Phase angle and illuminated fraction from the geocentric elongation
    /// (Meeus chapter 48). The illuminated fraction is not inferred from a
    /// phase name.
    static func moonGeometry(at date: Date) -> MoonGeometry {
        let jd = julianDay(from: date)
        let ecliptic = moonEcliptic(jd: jd)
        let moon = moonEquatorial(jd: jd)
        let sun = sunEquatorial(jd: jd)
        let sunLongitude = sunApparentLongitude(jd: jd)

        let cosPsi = sin(radians(sun.declination)) * sin(radians(moon.declination))
            + cos(radians(sun.declination)) * cos(radians(moon.declination))
            * cos(radians(sun.rightAscension - moon.rightAscension))
        let psi = acos(min(max(cosPsi, -1), 1))
        let deltaAU = ecliptic.distanceKilometers / 149_597_870.7

        // tan i = sin ψ / (Δ − cos ψ), with the Sun at 1 AU.
        let phaseAngle = degrees(atan2(sin(psi), deltaAU - cos(psi)))
        let illumination = (1 + cos(radians(phaseAngle))) / 2

        return MoonGeometry(
            phaseAngleDegrees: phaseAngle,
            illuminationFraction: min(max(illumination, 0), 1),
            elongationDegrees: normalize(ecliptic.longitude - sunLongitude),
            distanceKilometers: ecliptic.distanceKilometers
        )
    }

    static func phaseName(forElongation elongation: Double) -> MoonPhase {
        switch normalize(elongation) {
        case 0..<22.5: .newMoon
        case 22.5..<67.5: .waxingCrescent
        case 67.5..<112.5: .firstQuarter
        case 112.5..<157.5: .waxingGibbous
        case 157.5..<202.5: .fullMoon
        case 202.5..<247.5: .waningGibbous
        case 247.5..<292.5: .lastQuarter
        case 292.5..<337.5: .waningCrescent
        default: .newMoon
        }
    }

    static func moonElongation(at date: Date) -> Double {
        let jd = julianDay(from: date)
        let moon = moonEcliptic(jd: jd)
        let sun = sunApparentLongitude(jd: jd)
        return normalize(moon.longitude - sun)
    }

    /// First instant after `date` at which the Moon–Sun elongation reaches
    /// `target` degrees. Scans forward three hours at a time, so a phase event is
    /// reported at an instant rather than a date.
    static func nextPhaseDate(target: Double, after date: Date, limitDays: Double = 40) -> Date? {
        let step: TimeInterval = 3 * 3600
        let limit = date.addingTimeInterval(limitDays * secondsPerDay)
        var time = date
        var previous = signedDelta(moonElongation(at: time), target)

        while time < limit {
            let next = time.addingTimeInterval(step)
            let current = signedDelta(moonElongation(at: next), target)
            if previous < 0, current >= 0, current - previous < 90 {
                return bisectPhase(from: time, to: next, target: target)
            }
            previous = current
            time = next
        }
        return nil
    }

    private static func bisectPhase(from start: Date, to end: Date, target: Double) -> Date {
        var low = start.timeIntervalSince1970
        var high = end.timeIntervalSince1970
        for _ in 0..<30 {
            let middle = (low + high) / 2
            let delta = signedDelta(moonElongation(at: Date(timeIntervalSince1970: middle)), target)
            if delta < 0 { low = middle } else { high = middle }
        }
        return Date(timeIntervalSince1970: (low + high) / 2)
    }

    private static func signedDelta(_ value: Double, _ target: Double) -> Double {
        let difference = normalize(value - target)
        return difference > 180 ? difference - 360 : difference
    }

    // MARK: - Time helpers

    static func julianDay(from date: Date) -> Double {
        date.timeIntervalSince1970 / secondsPerDay + 2_440_587.5
    }

    static func centuries(_ jd: Double) -> Double {
        (jd - 2_451_545.0) / 36_525.0
    }

    static func greenwichSiderealTime(jd: Double) -> Double {
        let t = centuries(jd)
        return normalize(
            280.46061837
                + 360.98564736629 * (jd - 2_451_545.0)
                + 0.000387933 * t * t
                - pow(t, 3) / 38_710_000
        )
    }

    static func normalize(_ degreesValue: Double) -> Double {
        let remainder = degreesValue.truncatingRemainder(dividingBy: 360)
        return remainder < 0 ? remainder + 360 : remainder
    }

    static func radians(_ value: Double) -> Double { value * .pi / 180 }
    static func degrees(_ value: Double) -> Double { value * 180 / .pi }
    private static func sinDegrees(_ value: Double) -> Double { sin(radians(normalize(value))) }
    private static func cosDegrees(_ value: Double) -> Double { cos(radians(normalize(value))) }

    private static func interval(from start: Date?, to end: Date?) -> DateInterval? {
        guard let start, let end, end > start else { return nil }
        return DateInterval(start: start, end: end)
    }

    // MARK: - Periodic terms (Meeus tables 47.A and 47.B)

    private struct LunarTerm {
        let d: Int8
        let m: Int8
        let mp: Int8
        let f: Int8
        let coefficient: Int32
    }

    private static let longitudeTerms: [LunarTerm] = [
        LunarTerm(d: 0, m: 0, mp: 1, f: 0, coefficient: 6_288_774),
        LunarTerm(d: 2, m: 0, mp: -1, f: 0, coefficient: 1_274_027),
        LunarTerm(d: 2, m: 0, mp: 0, f: 0, coefficient: 658_314),
        LunarTerm(d: 0, m: 0, mp: 2, f: 0, coefficient: 213_618),
        LunarTerm(d: 0, m: 1, mp: 0, f: 0, coefficient: -185_116),
        LunarTerm(d: 0, m: 0, mp: 0, f: 2, coefficient: -114_332),
        LunarTerm(d: 2, m: 0, mp: -2, f: 0, coefficient: 58_793),
        LunarTerm(d: 2, m: -1, mp: -1, f: 0, coefficient: 57_066),
        LunarTerm(d: 2, m: 0, mp: 1, f: 0, coefficient: 53_322),
        LunarTerm(d: 2, m: -1, mp: 0, f: 0, coefficient: 45_758),
        LunarTerm(d: 0, m: 1, mp: -1, f: 0, coefficient: -40_923),
        LunarTerm(d: 1, m: 0, mp: 0, f: 0, coefficient: -34_720),
        LunarTerm(d: 0, m: 1, mp: 1, f: 0, coefficient: -30_383),
        LunarTerm(d: 2, m: 0, mp: 0, f: -2, coefficient: 15_327),
        LunarTerm(d: 0, m: 0, mp: 1, f: 2, coefficient: -12_528),
        LunarTerm(d: 0, m: 0, mp: 1, f: -2, coefficient: 10_980),
        LunarTerm(d: 4, m: 0, mp: -1, f: 0, coefficient: 10_675),
        LunarTerm(d: 0, m: 0, mp: 3, f: 0, coefficient: 10_034),
        LunarTerm(d: 4, m: 0, mp: -2, f: 0, coefficient: 8_548),
        LunarTerm(d: 2, m: 1, mp: -1, f: 0, coefficient: -7_888),
        LunarTerm(d: 2, m: 1, mp: 0, f: 0, coefficient: -6_766),
        LunarTerm(d: 1, m: 0, mp: -1, f: 0, coefficient: -5_163),
        LunarTerm(d: 1, m: 1, mp: 0, f: 0, coefficient: 4_987),
        LunarTerm(d: 2, m: -1, mp: 1, f: 0, coefficient: 4_036),
        LunarTerm(d: 2, m: 0, mp: 2, f: 0, coefficient: 3_994),
        LunarTerm(d: 4, m: 0, mp: 0, f: 0, coefficient: 3_861),
        LunarTerm(d: 2, m: 0, mp: -3, f: 0, coefficient: 3_665),
        LunarTerm(d: 0, m: 1, mp: -2, f: 0, coefficient: -2_689),
        LunarTerm(d: 2, m: 0, mp: -1, f: 2, coefficient: -2_602),
        LunarTerm(d: 2, m: -1, mp: -2, f: 0, coefficient: 2_390),
        LunarTerm(d: 1, m: 0, mp: 1, f: 0, coefficient: -2_348),
        LunarTerm(d: 2, m: -2, mp: 0, f: 0, coefficient: 2_236)
    ]

    private static let latitudeTerms: [LunarTerm] = [
        LunarTerm(d: 0, m: 0, mp: 0, f: 1, coefficient: 5_128_122),
        LunarTerm(d: 0, m: 0, mp: 1, f: 1, coefficient: 280_602),
        LunarTerm(d: 0, m: 0, mp: 1, f: -1, coefficient: 277_693),
        LunarTerm(d: 2, m: 0, mp: 0, f: -1, coefficient: 173_237),
        LunarTerm(d: 2, m: 0, mp: -1, f: 1, coefficient: 55_413),
        LunarTerm(d: 2, m: 0, mp: -1, f: -1, coefficient: 46_271),
        LunarTerm(d: 2, m: 0, mp: 0, f: 1, coefficient: 32_573),
        LunarTerm(d: 0, m: 0, mp: 2, f: 1, coefficient: 17_198),
        LunarTerm(d: 2, m: 0, mp: 1, f: -1, coefficient: 9_266),
        LunarTerm(d: 0, m: 0, mp: 2, f: -1, coefficient: 8_822),
        LunarTerm(d: 2, m: -1, mp: 0, f: -1, coefficient: 8_216),
        LunarTerm(d: 2, m: 0, mp: -2, f: -1, coefficient: 4_324),
        LunarTerm(d: 2, m: 0, mp: 1, f: 1, coefficient: 4_200),
        LunarTerm(d: 2, m: 1, mp: 0, f: -1, coefficient: -3_359),
        LunarTerm(d: 2, m: -1, mp: -1, f: 1, coefficient: 2_463),
        LunarTerm(d: 2, m: -1, mp: 0, f: 1, coefficient: 2_211),
        LunarTerm(d: 2, m: -1, mp: -1, f: -1, coefficient: 2_065),
        LunarTerm(d: 0, m: 1, mp: -1, f: -1, coefficient: -1_870),
        LunarTerm(d: 4, m: 0, mp: -1, f: -1, coefficient: 1_828),
        LunarTerm(d: 0, m: 1, mp: 0, f: 1, coefficient: -1_794)
    ]

    private static let distanceTerms: [LunarTerm] = [
        LunarTerm(d: 0, m: 0, mp: 1, f: 0, coefficient: -20_905_355),
        LunarTerm(d: 2, m: 0, mp: -1, f: 0, coefficient: -3_699_111),
        LunarTerm(d: 2, m: 0, mp: 0, f: 0, coefficient: -2_955_968),
        LunarTerm(d: 0, m: 0, mp: 2, f: 0, coefficient: -569_925),
        LunarTerm(d: 0, m: 1, mp: 0, f: 0, coefficient: 48_888),
        LunarTerm(d: 0, m: 0, mp: 0, f: 2, coefficient: -3_149),
        LunarTerm(d: 2, m: 0, mp: -2, f: 0, coefficient: 246_158),
        LunarTerm(d: 2, m: -1, mp: -1, f: 0, coefficient: -152_138),
        LunarTerm(d: 2, m: 0, mp: 1, f: 0, coefficient: -170_733),
        LunarTerm(d: 2, m: -1, mp: 0, f: 0, coefficient: -204_586),
        LunarTerm(d: 0, m: 1, mp: -1, f: 0, coefficient: -129_620),
        LunarTerm(d: 1, m: 0, mp: 0, f: 0, coefficient: 108_743),
        LunarTerm(d: 0, m: 1, mp: 1, f: 0, coefficient: 104_755),
        LunarTerm(d: 2, m: 0, mp: 0, f: -2, coefficient: 10_321)
    ]
}
