import Foundation
@testable import WeatherActivities

// MARK: - Mock Geocoding Repository

final class MockGeocodingRepository: GeocodingRepository, @unchecked Sendable {
    var stubbedCities: [City] = []
    var stubbedError: Error?
    var searchCallCount = 0
    var lastQuery: String?

    func searchCities(query: String) async throws -> [City] {
        searchCallCount += 1
        lastQuery = query
        if let error = stubbedError { throw error }
        return stubbedCities
    }
}

// MARK: - Mock Weather Repository

final class MockWeatherRepository: WeatherRepository, @unchecked Sendable {
    var stubbedForecast: WeatherForecast?
    var stubbedError: Error?
    var fetchCallCount = 0

    func fetchForecast(for city: City) async throws -> WeatherForecast {
        fetchCallCount += 1
        if let error = stubbedError { throw error }
        return stubbedForecast ?? WeatherForecastFactory.make(city: city)
    }
}

// MARK: - Mock Search Cities Use Case

final class MockSearchCitiesUseCase: SearchCitiesUseCase, @unchecked Sendable {
    var stubbedCities: [City] = []
    var stubbedError: Error?
    var executeCallCount = 0

    func execute(query: String) async throws -> [City] {
        executeCallCount += 1
        if let error = stubbedError { throw error }
        return stubbedCities
    }
}

// MARK: - Mock Fetch Forecast Use Case

final class MockFetchForecastUseCase: FetchForecastUseCase, @unchecked Sendable {
    var stubbedForecast: WeatherForecast?
    var stubbedError: Error?
    var stubbedDelay: Duration?
    var executeCallCount = 0

    func execute(for city: City) async throws -> WeatherForecast {
        executeCallCount += 1
        if let delay = stubbedDelay { try await Task.sleep(for: delay) }
        if let error = stubbedError { throw error }
        return stubbedForecast ?? WeatherForecastFactory.make(city: city)
    }
}

// MARK: - Mock Rank Activities Use Case

final class MockRankActivitiesUseCase: RankActivitiesUseCase, @unchecked Sendable {
    var stubbedRankings: [ActivityRanking] = []

    func execute(forecast: WeatherForecast) -> [ActivityRanking] {
        stubbedRankings
    }
}

// MARK: - Mock HTTP Client

final class MockHTTPClient: HTTPClient, @unchecked Sendable {
    var stubbedData: Data = Data()
    var stubbedResponse: URLResponse = HTTPURLResponse(
        url: URL(string: "https://example.com")!,
        statusCode: 200,
        httpVersion: nil,
        headerFields: nil
    )!
    var stubbedError: Error?
    var requestCallCount = 0
    var lastRequest: URLRequest?

    func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        requestCallCount += 1
        lastRequest = request
        if let error = stubbedError { throw error }
        return (stubbedData, stubbedResponse)
    }
}
