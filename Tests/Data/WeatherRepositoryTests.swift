import XCTest
@testable import WeatherActivities

final class WeatherRepositoryTests: XCTestCase {

    private var mockNetwork: MockNetworkService!
    private var mockCache: MockForecastCache!
    private var sut: DefaultWeatherRepository!
    private let city = CityFactory.makeLondon()

    override func setUp() {
        super.setUp()
        mockNetwork = MockNetworkService()
        mockCache = MockForecastCache()
        sut = DefaultWeatherRepository(networkService: mockNetwork, cache: mockCache)
    }

    override func tearDown() {
        sut = nil
        mockNetwork = nil
        mockCache = nil
        super.tearDown()
    }

    func test_fetchForecast_returnsCachedForecast_whenCacheHit() async throws {
        let cached = WeatherForecastFactory.make(city: city)
        mockCache.stubbedForecast = cached

        let result = try await sut.fetchForecast(for: city)

        XCTAssertEqual(result.city.id, city.id)
        XCTAssertEqual(mockNetwork.fetchCallCount, 0, "Should not hit network on cache hit")
    }

    func test_fetchForecast_hitsNetwork_whenCacheMiss() async throws {
        mockCache.stubbedForecast = nil
        let networkForecast = WeatherForecastFactory.make(city: city)
        mockNetwork.stubbedForecast = networkForecast

        let result = try await sut.fetchForecast(for: city)

        XCTAssertEqual(result.city.id, city.id)
        XCTAssertEqual(mockNetwork.fetchCallCount, 1)
    }

    func test_fetchForecast_storesForecastInCache_afterNetworkFetch() async throws {
        mockCache.stubbedForecast = nil
        mockNetwork.stubbedForecast = WeatherForecastFactory.make(city: city)

        _ = try await sut.fetchForecast(for: city)

        XCTAssertEqual(mockCache.storeCallCount, 1, "Should store forecast in cache after network fetch")
        XCTAssertEqual(mockCache.lastStoredCityId, city.id)
    }

    func test_fetchForecast_propagatesNetworkError() async {
        mockCache.stubbedForecast = nil
        mockNetwork.stubbedError = AppError.networkUnavailable

        do {
            _ = try await sut.fetchForecast(for: city)
            XCTFail("Expected error")
        } catch let error as AppError {
            XCTAssertEqual(error, .networkUnavailable)
        } catch {
            XCTFail("Unexpected error type: \(error)")
        }
    }

    func test_fetchForecast_doesNotCacheOnNetworkError() async {
        mockCache.stubbedForecast = nil
        mockNetwork.stubbedError = AppError.networkUnavailable

        _ = try? await sut.fetchForecast(for: city)

        XCTAssertEqual(mockCache.storeCallCount, 0, "Should not cache when network errors")
    }
}

// MARK: - Mock NetworkService

final class MockNetworkService: NetworkService, @unchecked Sendable {
    var stubbedForecast: WeatherForecast?
    var stubbedError: Error?
    var fetchCallCount = 0

    func fetch<T: Decodable>(_ type: T.Type, from endpoint: APIEndpoint) async throws -> T {
        fetchCallCount += 1
        if let error = stubbedError { throw error }
        // Return a ForecastResponseDTO shaped to produce a valid domain object
        if let forecast = stubbedForecast, T.self == ForecastResponseDTO.self {
            return try makeForecastDTO(from: forecast) as! T
        }
        throw AppError.invalidResponse
    }

    private func makeForecastDTO(from forecast: WeatherForecast) throws -> ForecastResponseDTO {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let times = forecast.daily.map { formatter.string(from: $0.date) }
        let json = makeForecastJSON(times: times, count: forecast.daily.count)
        return try JSONDecoder().decode(ForecastResponseDTO.self, from: json.data(using: .utf8)!)
    }

    private func makeForecastJSON(times: [String], count: Int) -> String {
        let timesStr = times.map { "\"\($0)\"" }.joined(separator: ",")
        let zeros = Array(repeating: "0.0", count: count).joined(separator: ",")
        let codes = Array(repeating: "1", count: count).joined(separator: ",")
        return """
        {"daily":{"time":[\(timesStr)],"weathercode":[\(codes)],
        "temperature_2m_max":[\(zeros)],"temperature_2m_min":[\(zeros)],
        "precipitation_sum":[\(zeros)],"snowfall_sum":[\(zeros)],
        "windspeed_10m_max":[\(zeros)],"windgusts_10m_max":[\(zeros)],
        "uv_index_max":[\(zeros)],"sunshine_duration":[\(zeros)]}}
        """
    }
}

// MARK: - Mock ForecastCache

final class MockForecastCache: ForecastCache, @unchecked Sendable {
    var stubbedForecast: WeatherForecast?
    var storeCallCount = 0
    var lastStoredCityId: Int?

    func store(_ forecast: WeatherForecast, for cityId: Int) throws {
        storeCallCount += 1
        lastStoredCityId = cityId
    }

    func retrieve(for cityId: Int) -> WeatherForecast? {
        stubbedForecast
    }

    func invalidate(for cityId: Int) {}
    func invalidateAll() {}
}
