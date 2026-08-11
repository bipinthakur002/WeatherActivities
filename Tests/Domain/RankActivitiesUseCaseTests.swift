import XCTest
@testable import WeatherActivities

final class RankActivitiesUseCaseTests: XCTestCase {

    private var sut: DefaultRankActivitiesUseCase!

    override func setUp() {
        super.setUp()
        sut = DefaultRankActivitiesUseCase()
    }

    override func tearDown() {
        sut = nil
        super.tearDown()
    }

    // MARK: - General

    func test_execute_returnsAllFourActivities() {
        let forecast = WeatherForecastFactory.make()
        let result = sut.execute(forecast: forecast)
        XCTAssertEqual(result.count, 4)
    }

    func test_execute_ranksAreUniqueAndConsecutive() {
        let forecast = WeatherForecastFactory.make()
        let result = sut.execute(forecast: forecast)
        let ranks = result.map(\.rank).sorted()
        XCTAssertEqual(ranks, [1, 2, 3, 4])
    }

    func test_execute_scoresAreBetweenZeroAndOne() {
        let forecast = WeatherForecastFactory.make()
        let result = sut.execute(forecast: forecast)
        result.forEach { ranking in
            XCTAssertGreaterThanOrEqual(ranking.score, 0.0, "\(ranking.activity) score below 0")
            XCTAssertLessThanOrEqual(ranking.score, 1.0, "\(ranking.activity) score above 1")
        }
    }

    func test_execute_withEmptyDays_returnsAllZeroScores() {
        let forecast = WeatherForecastFactory.make(days: [])
        let result = sut.execute(forecast: forecast)
        result.forEach { XCTAssertEqual($0.score, 0.0, accuracy: 0.001) }
    }

    // MARK: - Skiing

    func test_skiing_ranksFirst_whenHeavySnowAndColdTemp() {
        // Use a December date so the northern-hemisphere ski scorer applies its full multiplier.
        var components = DateComponents()
        components.year = 2025; components.month = 12; components.day = 15
        let decemberDate = Calendar.current.date(from: components)!
        let days = [
            DailyForecastFactory.make(
                date: decemberDate,
                maxTemp: -5,
                minTemp: -10,
                precipitation: 2,
                snowfall: 15,
                weatherCode: .heavySnow
            )
        ]
        // Use Zermatt (lat 46, northern hemisphere) so ski season is December.
        let forecast = WeatherForecastFactory.make(city: CityFactory.makeZermatt(), days: days)
        let result = sut.execute(forecast: forecast)
        let skiing = result.first { $0.activity == .skiing }!
        XCTAssertEqual(skiing.rank, 1, "Skiing should rank #1 in heavy snow, cold conditions")
    }

    func test_skiing_scoresZero_whenThunderstorm() {
        let days = [
            DailyForecastFactory.make(
                maxTemp: -2,
                minTemp: -8,
                snowfall: 10,
                weatherCode: .thunderstorm
            )
        ]
        let forecast = WeatherForecastFactory.make(days: days)
        let result = sut.execute(forecast: forecast)
        let skiing = result.first { $0.activity == .skiing }!
        XCTAssertEqual(skiing.score, 0.0, accuracy: 0.001, "Severe weather should zero skiing score")
    }

    func test_skiing_scoresLow_whenWarmAndNoSnow() {
        let days = (0..<7).map { _ in
            DailyForecastFactory.make(maxTemp: 28, minTemp: 18, snowfall: 0, weatherCode: .clearSky)
        }
        let forecast = WeatherForecastFactory.make(days: days)
        let result = sut.execute(forecast: forecast)
        let skiing = result.first { $0.activity == .skiing }!
        XCTAssertLessThan(skiing.score, 0.1, "Hot no-snow days should give near-zero skiing score")
    }

    // MARK: - Surfing

    func test_surfing_scoresHigh_withIdealWind() {
        let days = [
            DailyForecastFactory.make(
                maxTemp: 22,
                precipitation: 0,
                windspeed: 25,
                windgusts: 30,
                weatherCode: .partlyCloudy
            )
        ]
        let forecast = WeatherForecastFactory.make(days: days)
        let result = sut.execute(forecast: forecast)
        let surfing = result.first { $0.activity == .surfing }!
        XCTAssertGreaterThan(surfing.score, 0.6, "Ideal wind + warm temp should score surfing high")
    }

    func test_surfing_scoresLower_withCalmWindThanIdealWind() {
        let calmDays  = [DailyForecastFactory.make(maxTemp: 20, windspeed: 2,  weatherCode: .clearSky)]
        let idealDays = [DailyForecastFactory.make(maxTemp: 20, windspeed: 25, weatherCode: .clearSky)]
        let calmScore  = sut.execute(forecast: WeatherForecastFactory.make(days: calmDays)).first  { $0.activity == .surfing }!.score
        let idealScore = sut.execute(forecast: WeatherForecastFactory.make(days: idealDays)).first { $0.activity == .surfing }!.score
        XCTAssertLessThan(calmScore, idealScore, "Calm wind should score lower than ideal surf wind")
    }

    // MARK: - Outdoor Sightseeing

    func test_outdoorSightseeing_ranksHigh_withSunnyMildWeather() {
        let days = (0..<7).map { _ in
            DailyForecastFactory.make(
                maxTemp: 21,
                precipitation: 0,
                weatherCode: .clearSky,
                sunshine: 36000
            )
        }
        let forecast = WeatherForecastFactory.make(days: days)
        let result = sut.execute(forecast: forecast)
        let outdoor = result.first { $0.activity == .outdoorSightseeing }!
        XCTAssertGreaterThan(outdoor.score, 0.6)
    }

    func test_outdoorSightseeing_scoresLow_withHeavyRain() {
        let days = (0..<7).map { _ in
            DailyForecastFactory.make(maxTemp: 15, precipitation: 20, weatherCode: .heavyRain)
        }
        let forecast = WeatherForecastFactory.make(days: days)
        let result = sut.execute(forecast: forecast)
        let outdoor = result.first { $0.activity == .outdoorSightseeing }!
        XCTAssertLessThan(outdoor.score, 0.2)
    }

    // MARK: - Indoor Sightseeing

    func test_indoorSightseeing_alwaysHasBaseScore() {
        let days = (0..<7).map { _ in
            DailyForecastFactory.make(maxTemp: 25, precipitation: 0, weatherCode: .clearSky)
        }
        let forecast = WeatherForecastFactory.make(days: days)
        let result = sut.execute(forecast: forecast)
        let indoor = result.first { $0.activity == .indoorSightseeing }!
        // Even on perfect outdoor days, indoor is always viable
        XCTAssertGreaterThan(indoor.score, 0.3)
    }

    func test_indoorSightseeing_scoresHigher_whenOutdoorIsPoor() {
        let badWeatherDays = (0..<7).map { _ in
            DailyForecastFactory.make(maxTemp: 5, precipitation: 30, weatherCode: .heavyRain)
        }
        let goodWeatherDays = (0..<7).map { _ in
            DailyForecastFactory.make(maxTemp: 22, precipitation: 0, weatherCode: .clearSky)
        }

        let badForecast = WeatherForecastFactory.make(days: badWeatherDays)
        let goodForecast = WeatherForecastFactory.make(days: goodWeatherDays)

        let indoorBadWeather = sut.execute(forecast: badForecast).first { $0.activity == .indoorSightseeing }!
        let indoorGoodWeather = sut.execute(forecast: goodForecast).first { $0.activity == .indoorSightseeing }!

        XCTAssertGreaterThan(indoorBadWeather.score, indoorGoodWeather.score)
    }

    // MARK: - Best Days

    func test_bestDays_areSubsetOfForecastDays() {
        let forecast = WeatherForecastFactory.make()
        let result = sut.execute(forecast: forecast)
        let forecastDates = Set(forecast.daily.map(\.date))
        result.forEach { ranking in
            ranking.bestDays.forEach { day in
                XCTAssertTrue(forecastDates.contains(day.date), "Best day not in forecast days")
            }
        }
    }

    func test_bestDays_areInChronologicalOrder() {
        let forecast = WeatherForecastFactory.make()
        let result = sut.execute(forecast: forecast)
        result.forEach { ranking in
            let dates = ranking.bestDays.map(\.date)
            XCTAssertEqual(dates, dates.sorted(), "\(ranking.activity) best days should be chronological")
        }
    }

    func test_bestDays_countDoesNotExceedForecastDays() {
        let forecast = WeatherForecastFactory.make()
        let result = sut.execute(forecast: forecast)
        result.forEach { ranking in
            XCTAssertLessThanOrEqual(ranking.bestDays.count, forecast.daily.count,
                                     "\(ranking.activity) cannot have more best days than forecast days")
        }
    }
}
