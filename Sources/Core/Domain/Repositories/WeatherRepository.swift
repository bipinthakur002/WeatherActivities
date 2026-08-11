import Foundation

protocol WeatherRepository: Sendable {
    func fetchForecast(for city: City) async throws -> WeatherForecast
}
