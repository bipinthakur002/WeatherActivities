import Foundation

struct DefaultWeatherRepository: WeatherRepository {
    private let networkService: NetworkService
    private let cache: ForecastCache

    init(networkService: NetworkService, cache: ForecastCache) {
        self.networkService = networkService
        self.cache = cache
    }

    func fetchForecast(for city: City) async throws -> WeatherForecast {
        if let cached = cache.retrieve(for: city.id) {
            return cached
        }

        let endpoint = APIEndpoint(
            baseURL: NetworkConstants.forecastBase,
            path: "/forecast",
            queryItems: [
                URLQueryItem(name: "latitude", value: String(city.latitude)),
                URLQueryItem(name: "longitude", value: String(city.longitude)),
                URLQueryItem(name: "daily", value: "weathercode,temperature_2m_max,temperature_2m_min,precipitation_sum,snowfall_sum,windspeed_10m_max,windgusts_10m_max,uv_index_max,sunshine_duration"),
                URLQueryItem(name: "forecast_days", value: "7"),
                URLQueryItem(name: "timezone", value: city.timezone),
                URLQueryItem(name: "windspeed_unit", value: "kmh")
            ]
        )

        let dto = try await networkService.fetch(ForecastResponseDTO.self, from: endpoint)
        let forecast = try dto.toDomain(city: city)

        try? cache.store(forecast, for: city.id)
        return forecast
    }
}
