import Foundation

protocol GeocodingRepository: Sendable {
    func searchCities(query: String) async throws -> [City]
}
