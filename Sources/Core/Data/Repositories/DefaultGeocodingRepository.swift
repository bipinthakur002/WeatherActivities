import Foundation

struct DefaultGeocodingRepository: GeocodingRepository {
    private let networkService: NetworkService

    init(networkService: NetworkService) {
        self.networkService = networkService
    }

    func searchCities(query: String) async throws -> [City] {
        let endpoint = APIEndpoint(
            baseURL: NetworkConstants.geocodingBase,
            path: "/search",
            queryItems: [
                URLQueryItem(name: "name", value: query),
                URLQueryItem(name: "count", value: "10"),
                URLQueryItem(name: "language", value: "en"),
                URLQueryItem(name: "format", value: "json")
            ]
        )

        let response = try await networkService.fetch(GeocodingResponseDTO.self, from: endpoint)
        return response.results?.map { $0.toDomain() } ?? []
    }
}
