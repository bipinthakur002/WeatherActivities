import Foundation

protocol SearchCitiesUseCase: Sendable {
    func execute(query: String) async throws -> [City]
}

struct DefaultSearchCitiesUseCase: SearchCitiesUseCase {
    private let repository: GeocodingRepository
    private let minimumQueryLength = 2

    init(repository: GeocodingRepository) {
        self.repository = repository
    }

    func execute(query: String) async throws -> [City] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= minimumQueryLength else { return [] }
        return try await repository.searchCities(query: trimmed)
    }
}
