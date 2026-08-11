import XCTest
@testable import WeatherActivities

// Tests for scoring edge cases not covered in RankActivitiesUseCaseTests:
// ski season detection, hemisphere logic, wind penalty, rationale content,
// surfing snow penalty, outdoor temperature extremes.

final class ScorerEdgeCaseTests: XCTestCase {

    private var sut: DefaultRankActivitiesUseCase!

    override func setUp() {
        super.setUp()
        sut = DefaultRankActivitiesUseCase()
    }

    override func tearDown() {
        sut = nil
        super.tearDown()
    }

    // MARK: - Ski season: hemisphere detection

    func test_skiing_southernHemisphere_inSeason_scoresHigherThanOffSeason() {
        // Wānaka NZ, lat -44.7
        let wanaka = City(id: 1, name: "Wānaka", country: "New Zealand", countryCode: "NZ",
                          latitude: -44.7, longitude: 169.1, timezone: "Pacific/Auckland", adminRegion: "Otago")

        let julyDate = date(year: 2025, month: 7, day: 1)   // Southern winter = ski season
        let januaryDate = date(year: 2025, month: 1, day: 1) // Southern summer = off season

        let coldDay = DailyForecastFactory.make(date: julyDate, maxTemp: 8, minTemp: 0, snowfall: 5, weatherCode: .lightSnow)
        let sameConditionsJan = DailyForecastFactory.make(date: januaryDate, maxTemp: 8, minTemp: 0, snowfall: 5, weatherCode: .lightSnow)

        let inSeasonForecast = WeatherForecastFactory.make(city: wanaka, days: [coldDay])
        let offSeasonForecast = WeatherForecastFactory.make(city: wanaka, days: [sameConditionsJan])

        let inSeasonScore = sut.execute(forecast: inSeasonForecast).first { $0.activity == .skiing }!.score
        let offSeasonScore = sut.execute(forecast: offSeasonForecast).first { $0.activity == .skiing }!.score

        XCTAssertGreaterThan(inSeasonScore, offSeasonScore,
            "Same conditions in ski season should score higher than off season")
    }

    func test_skiing_northernHemisphere_inSeason_isDecemberToMarch() {
        let zermatt = CityFactory.makeZermatt() // lat 46, northern

        let decDate = date(year: 2025, month: 12, day: 15)
        let julDate = date(year: 2025, month: 7, day: 15)

        let snowDay = DailyForecastFactory.make(maxTemp: -2, minTemp: -8, snowfall: 10, weatherCode: .moderateSnow)
        let snowDayDec = DailyForecastFactory.make(date: decDate, maxTemp: -2, minTemp: -8, snowfall: 10, weatherCode: .moderateSnow)
        let snowDayJul = DailyForecastFactory.make(date: julDate, maxTemp: -2, minTemp: -8, snowfall: 10, weatherCode: .moderateSnow)

        _ = snowDay // suppress warning
        let decScore = sut.execute(forecast: WeatherForecastFactory.make(city: zermatt, days: [snowDayDec])).first { $0.activity == .skiing }!.score
        let julScore = sut.execute(forecast: WeatherForecastFactory.make(city: zermatt, days: [snowDayJul])).first { $0.activity == .skiing }!.score

        XCTAssertGreaterThan(decScore, julScore, "December (NH ski season) should score higher than July (off season)")
    }

    func test_skiing_offSeason_multiplierHalvesScore() {
        // Same conditions, same city, different months — off-season should be ~half
        let london = CityFactory.makeLondon() // lat 51.5, northern

        let decDate = date(year: 2025, month: 12, day: 1)
        let augDate = date(year: 2025, month: 8, day: 1)

        let coldSnowDay_dec = DailyForecastFactory.make(date: decDate, maxTemp: -3, minTemp: -8, snowfall: 10, weatherCode: .heavySnow)
        let coldSnowDay_aug = DailyForecastFactory.make(date: augDate, maxTemp: -3, minTemp: -8, snowfall: 10, weatherCode: .heavySnow)

        let decScore = sut.execute(forecast: WeatherForecastFactory.make(city: london, days: [coldSnowDay_dec])).first { $0.activity == .skiing }!.score
        let augScore = sut.execute(forecast: WeatherForecastFactory.make(city: london, days: [coldSnowDay_aug])).first { $0.activity == .skiing }!.score

        XCTAssertEqual(augScore, decScore * 0.5, accuracy: 0.01,
            "Off-season score should be exactly half of in-season score")
    }

    func test_skiing_windGustOver60_reducesScore() {
        let zermatt = CityFactory.makeZermatt()
        let decDate = date(year: 2025, month: 12, day: 1)

        let calmDay  = DailyForecastFactory.make(date: decDate, maxTemp: -3, minTemp: -8, snowfall: 5, windgusts: 30, weatherCode: .lightSnow)
        let windyDay = DailyForecastFactory.make(date: decDate, maxTemp: -3, minTemp: -8, snowfall: 5, windgusts: 70, weatherCode: .lightSnow)

        let calmScore = sut.execute(forecast: WeatherForecastFactory.make(city: zermatt, days: [calmDay])).first { $0.activity == .skiing }!.score
        let windyScore = sut.execute(forecast: WeatherForecastFactory.make(city: zermatt, days: [windyDay])).first { $0.activity == .skiing }!.score

        XCTAssertGreaterThan(calmScore, windyScore, "High gusts should reduce skiing score")
    }

    func test_skiing_severeWeather_scoresZero_evenWithSnow() {
        let zermatt = CityFactory.makeZermatt()
        let decDate = date(year: 2025, month: 12, day: 1)
        let severeSnowDay = DailyForecastFactory.make(date: decDate, maxTemp: -2, minTemp: -6,
                                                      snowfall: 20, weatherCode: .thunderstormWithHail)
        let result = sut.execute(forecast: WeatherForecastFactory.make(city: zermatt, days: [severeSnowDay]))
        XCTAssertEqual(result.first { $0.activity == .skiing }!.score, 0.0, accuracy: 0.001)
    }

    // MARK: - Surfing edge cases

    func test_surfing_snowfallPenalty_reducesScore() {
        let days_noSnow  = [DailyForecastFactory.make(maxTemp: 20, windspeed: 25, weatherCode: .partlyCloudy)]
        let days_withSnow = [DailyForecastFactory.make(maxTemp: 20, snowfall: 2.0, windspeed: 25, weatherCode: .partlyCloudy)]

        let scoreNoSnow  = sut.execute(forecast: WeatherForecastFactory.make(days: days_noSnow)).first  { $0.activity == .surfing }!.score
        let scoreWithSnow = sut.execute(forecast: WeatherForecastFactory.make(days: days_withSnow)).first { $0.activity == .surfing }!.score

        XCTAssertGreaterThan(scoreNoSnow, scoreWithSnow, "Snowfall should penalise surfing score")
    }

    func test_surfing_windTooHigh_reducesScore() {
        let idealWindDays = [DailyForecastFactory.make(maxTemp: 22, windspeed: 25, weatherCode: .partlyCloudy)]
        let tooWindyDays  = [DailyForecastFactory.make(maxTemp: 22, windspeed: 80, weatherCode: .partlyCloudy)]

        let idealScore = sut.execute(forecast: WeatherForecastFactory.make(days: idealWindDays)).first { $0.activity == .surfing }!.score
        let windyScore = sut.execute(forecast: WeatherForecastFactory.make(days: tooWindyDays)).first  { $0.activity == .surfing }!.score

        XCTAssertGreaterThan(idealScore, windyScore)
    }

    func test_surfing_coldTemp_reducesScore() {
        let warmDays = [DailyForecastFactory.make(maxTemp: 22, windspeed: 25, weatherCode: .partlyCloudy)]
        let coldDays = [DailyForecastFactory.make(maxTemp: 5,  windspeed: 25, weatherCode: .partlyCloudy)]

        let warmScore = sut.execute(forecast: WeatherForecastFactory.make(days: warmDays)).first { $0.activity == .surfing }!.score
        let coldScore = sut.execute(forecast: WeatherForecastFactory.make(days: coldDays)).first { $0.activity == .surfing }!.score

        XCTAssertGreaterThan(warmScore, coldScore)
    }

    // MARK: - Outdoor sightseeing edge cases

    func test_outdoor_extremeHeat_scoresLowerThanOptimal() {
        let extremeDays = (0..<7).map { _ in DailyForecastFactory.make(maxTemp: 42, precipitation: 0, weatherCode: .clearSky) }
        let optimalDays = (0..<7).map { _ in DailyForecastFactory.make(maxTemp: 21, precipitation: 0, weatherCode: .clearSky) }
        let extremeScore = sut.execute(forecast: WeatherForecastFactory.make(days: extremeDays)).first { $0.activity == .outdoorSightseeing }!.score
        let optimalScore = sut.execute(forecast: WeatherForecastFactory.make(days: optimalDays)).first { $0.activity == .outdoorSightseeing }!.score
        XCTAssertLessThan(extremeScore, optimalScore, "Extreme heat (42°C) should score lower than optimal temperature")
    }

    func test_outdoor_freezingTemp_scoresLowerThanOptimal() {
        let freezingDays = (0..<7).map { _ in DailyForecastFactory.make(maxTemp: -5, precipitation: 0, weatherCode: .clearSky) }
        let optimalDays  = (0..<7).map { _ in DailyForecastFactory.make(maxTemp: 21, precipitation: 0, weatherCode: .clearSky) }
        let freezingScore = sut.execute(forecast: WeatherForecastFactory.make(days: freezingDays)).first { $0.activity == .outdoorSightseeing }!.score
        let optimalScore  = sut.execute(forecast: WeatherForecastFactory.make(days: optimalDays)).first  { $0.activity == .outdoorSightseeing }!.score
        XCTAssertLessThan(freezingScore, optimalScore, "Freezing (-5°C) should score lower than optimal temperature")
    }

    func test_outdoor_optimalTemp_scoresHighest() {
        let coldDays    = (0..<7).map { _ in DailyForecastFactory.make(maxTemp: 5,  precipitation: 0, weatherCode: .clearSky) }
        let optimalDays = (0..<7).map { _ in DailyForecastFactory.make(maxTemp: 21, precipitation: 0, weatherCode: .clearSky) }
        let hotDays     = (0..<7).map { _ in DailyForecastFactory.make(maxTemp: 38, precipitation: 0, weatherCode: .clearSky) }

        let coldScore    = sut.execute(forecast: WeatherForecastFactory.make(days: coldDays)).first    { $0.activity == .outdoorSightseeing }!.score
        let optimalScore = sut.execute(forecast: WeatherForecastFactory.make(days: optimalDays)).first { $0.activity == .outdoorSightseeing }!.score
        let hotScore     = sut.execute(forecast: WeatherForecastFactory.make(days: hotDays)).first     { $0.activity == .outdoorSightseeing }!.score

        XCTAssertGreaterThan(optimalScore, coldScore)
        XCTAssertGreaterThan(optimalScore, hotScore)
    }

    func test_outdoor_sunshineDuration_boostedByHighSunshine() {
        let noSunDays   = (0..<7).map {
            _ in DailyForecastFactory
                .make(
                    maxTemp: 21,
                    precipitation: 0,
                    weatherCode: .clearSky,
                    sunshine: 0
                )
        }
        let sunnnyDays  = (0..<7).map {
            _ in DailyForecastFactory
                .make(
                    maxTemp: 21,
                    precipitation: 0,
                    weatherCode: .clearSky,
                    sunshine: 36000
                )
        }

        let noSunScore  = sut.execute(forecast: WeatherForecastFactory.make(days: noSunDays)).first  { $0.activity == .outdoorSightseeing }!.score
        let sunnyScore  = sut.execute(forecast: WeatherForecastFactory.make(days: sunnnyDays)).first { $0.activity == .outdoorSightseeing }!.score

        XCTAssertGreaterThan(sunnyScore, noSunScore, "More sunshine hours should boost outdoor score")
    }

    // MARK: - Rationale is always non-empty

    func test_rationale_isNeverEmpty_forAnyConditions() {
        let scenarios: [[DailyForecast]] = [
            [DailyForecastFactory.make(maxTemp: 35, weatherCode: .clearSky)],
            [DailyForecastFactory.make(maxTemp: -10, snowfall: 20, weatherCode: .heavySnow)],
            [DailyForecastFactory.make(maxTemp: 20, precipitation: 30, weatherCode: .thunderstorm)],
            []
        ]
        for days in scenarios {
            let forecast = WeatherForecastFactory.make(days: days)
            let results = sut.execute(forecast: forecast)
            results.forEach { ranking in
                XCTAssertFalse(ranking.rationale.isEmpty,
                    "\(ranking.activity) rationale should never be empty")
            }
        }
    }

    // MARK: - Score bounds under extreme inputs

    func test_scores_alwaysWithinZeroToOne_underExtremeHeat() {
        let days = [DailyForecastFactory.make(maxTemp: 50, minTemp: 45, precipitation: 0, weatherCode: .clearSky)]
        let results = sut.execute(forecast: WeatherForecastFactory.make(days: days))
        results.forEach {
            XCTAssertGreaterThanOrEqual($0.score, 0.0)
            XCTAssertLessThanOrEqual($0.score, 1.0)
        }
    }

    func test_scores_alwaysWithinZeroToOne_underExtremeCold() {
        let days = [DailyForecastFactory.make(maxTemp: -30, minTemp: -40, snowfall: 100, weatherCode: .heavySnow)]
        let results = sut.execute(forecast: WeatherForecastFactory.make(days: days))
        results.forEach {
            XCTAssertGreaterThanOrEqual($0.score, 0.0)
            XCTAssertLessThanOrEqual($0.score, 1.0)
        }
    }

    func test_scores_alwaysWithinZeroToOne_underExtremeWind() {
        let days = [DailyForecastFactory.make(maxTemp: 20, windgusts: 200, weatherCode: .thunderstorm)]
        let results = sut.execute(forecast: WeatherForecastFactory.make(days: days))
        results.forEach {
            XCTAssertGreaterThanOrEqual($0.score, 0.0)
            XCTAssertLessThanOrEqual($0.score, 1.0)
        }
    }

    func test_scores_alwaysWithinZeroToOne_underExtremeRain() {
        let days = [DailyForecastFactory.make(maxTemp: 25, precipitation: 500, weatherCode: .heavyRain)]
        let results = sut.execute(forecast: WeatherForecastFactory.make(days: days))
        results.forEach {
            XCTAssertGreaterThanOrEqual($0.score, 0.0)
            XCTAssertLessThanOrEqual($0.score, 1.0)
        }
    }

    // MARK: - Helper

    private func date(year: Int, month: Int, day: Int) -> Date {
        var c = DateComponents()
        c.year = year; c.month = month; c.day = day
        return Calendar.current.date(from: c)!
    }
}
