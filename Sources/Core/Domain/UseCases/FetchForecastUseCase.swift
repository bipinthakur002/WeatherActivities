import Foundation

protocol FetchForecastUseCase: Sendable {
    func execute(for city: City) async throws -> WeatherForecast
}

struct DefaultFetchForecastUseCase: FetchForecastUseCase {
    private let repository: WeatherRepository

    init(repository: WeatherRepository) {
        self.repository = repository
    }

    func execute(for city: City) async throws -> WeatherForecast {
        try await repository.fetchForecast(for: city)
    }
}
