import XCTest
@testable import WeatherActivities

final class ForecastCacheTests: XCTestCase {

    private var sut: UserDefaultsForecastCache!
    private var testDefaults: UserDefaults!
    private var suiteName: String!

    override func setUp() {
        super.setUp()
        suiteName = "test_forecast_cache_\(UUID().uuidString)"
        testDefaults = UserDefaults(suiteName: suiteName)!
        sut = UserDefaultsForecastCache(defaults: testDefaults)
    }

    override func tearDown() {
        sut.invalidateAll()
        testDefaults.removeSuite(named: suiteName)
        sut = nil
        testDefaults = nil
        suiteName = nil
        super.tearDown()
    }

    func test_store_andRetrieve_returnsSameForecast() throws {
        let forecast = WeatherForecastFactory.make()
        try sut.store(forecast, for: forecast.city.id)
        let retrieved = sut.retrieve(for: forecast.city.id)
        XCTAssertNotNil(retrieved)
        XCTAssertEqual(retrieved?.city.id, forecast.city.id)
        XCTAssertEqual(retrieved?.city.name, forecast.city.name)
        XCTAssertEqual(retrieved?.daily.count, forecast.daily.count)
    }

    func test_retrieve_returnsNil_whenNothingStored() {
        let result = sut.retrieve(for: 9999)
        XCTAssertNil(result)
    }

    func test_invalidate_removesStoredForecast() throws {
        let forecast = WeatherForecastFactory.make()
        try sut.store(forecast, for: forecast.city.id)
        sut.invalidate(for: forecast.city.id)
        XCTAssertNil(sut.retrieve(for: forecast.city.id))
    }

    func test_invalidateAll_clearsAllEntries() throws {
        let forecast1 = WeatherForecastFactory.make(city: CityFactory.makeLondon())
        let forecast2 = WeatherForecastFactory.make(city: CityFactory.makeZermatt())
        try sut.store(forecast1, for: forecast1.city.id)
        try sut.store(forecast2, for: forecast2.city.id)
        sut.invalidateAll()
        XCTAssertNil(sut.retrieve(for: forecast1.city.id))
        XCTAssertNil(sut.retrieve(for: forecast2.city.id))
    }

    func test_dailyForecast_weatherCode_survivesRoundTrip() throws {
        let day = DailyForecastFactory.make(weatherCode: .heavySnow)
        let forecast = WeatherForecastFactory.make(days: [day])
        try sut.store(forecast, for: forecast.city.id)
        let retrieved = sut.retrieve(for: forecast.city.id)
        XCTAssertEqual(retrieved?.daily.first?.weatherCode, .heavySnow)
    }
}
