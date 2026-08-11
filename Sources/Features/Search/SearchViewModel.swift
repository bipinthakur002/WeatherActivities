import Foundation

@MainActor
@Observable
final class SearchViewModel {

    enum State: Equatable {
        case idle
        case searching
        case results([City])
        case empty
        case error(AppError)
    }

    var query: String = "" {
        didSet { onQueryChanged() }
    }

    private(set) var state: State = .idle

    private let searchCitiesUseCase: SearchCitiesUseCase
    private var searchTask: Task<Void, Never>?
    private let debounceDelay: Duration

    init(
        searchCitiesUseCase: SearchCitiesUseCase,
        debounceDelay: Duration = .milliseconds(350)
    ) {
        self.searchCitiesUseCase = searchCitiesUseCase
        self.debounceDelay = debounceDelay
    }

    private func onQueryChanged() {
        searchTask?.cancel()

        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.count < 2 {
            state = .idle
            return
        }

        state = .searching
        searchTask = Task {
            do {
                try await Task.sleep(for: debounceDelay)
                guard !Task.isCancelled else { return }
                let cities = try await searchCitiesUseCase.execute(query: trimmed)
                guard !Task.isCancelled else { return }
                state = cities.isEmpty ? .empty : .results(cities)
            } catch is CancellationError {
                // Debounce cancel — no state change
            } catch let error as AppError {
                state = .error(error)
            } catch {
                state = .error(.unknown(error.localizedDescription))
            }
        }
    }

    func clearSearch() {
        searchTask?.cancel()
        query = ""
        state = .idle
    }
}
