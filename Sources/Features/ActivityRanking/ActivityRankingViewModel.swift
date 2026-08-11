import Foundation

@MainActor
@Observable
final class ActivityRankingViewModel {

    enum State: Equatable {
        case idle
        case loading
        case loaded([ActivityRanking])
        case error(AppError)

        static func == (lhs: State, rhs: State) -> Bool {
            switch (lhs, rhs) {
            case (.idle, .idle), (.loading, .loading): return true
            case (.loaded(let a), .loaded(let b)): return a == b
            case (.error(let a), .error(let b)): return a == b
            default: return false
            }
        }
    }

    let city: City
    private(set) var state: State = .idle
    private(set) var forecast: WeatherForecast?

    private let fetchForecastUseCase: FetchForecastUseCase
    private let rankActivitiesUseCase: RankActivitiesUseCase

    init(
        city: City,
        fetchForecastUseCase: FetchForecastUseCase,
        rankActivitiesUseCase: RankActivitiesUseCase
    ) {
        self.city = city
        self.fetchForecastUseCase = fetchForecastUseCase
        self.rankActivitiesUseCase = rankActivitiesUseCase
    }

    func load() async {
        guard state != .loading else { return }
        state = .loading

        do {
            let weatherForecast = try await fetchForecastUseCase.execute(for: city)
            self.forecast = weatherForecast
            let rankings = rankActivitiesUseCase.execute(forecast: weatherForecast)
            state = .loaded(rankings)
        } catch let error as AppError {
            state = .error(error)
        } catch {
            state = .error(.unknown(error.localizedDescription))
        }
    }

    func refresh() async {
        state = .idle
        await load()
    }
}
