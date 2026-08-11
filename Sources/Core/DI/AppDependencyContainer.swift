import Foundation

@MainActor
final class AppDependencyContainer {

    // MARK: - Singletons

    private lazy var networkService: NetworkService = DefaultNetworkService()
    private lazy var forecastCache: ForecastCache = UserDefaultsForecastCache()

    // MARK: - Repositories

    private lazy var geocodingRepository: GeocodingRepository =
        DefaultGeocodingRepository(networkService: networkService)

    private lazy var weatherRepository: WeatherRepository =
        DefaultWeatherRepository(networkService: networkService, cache: forecastCache)

    // MARK: - Use Cases

    func makeSearchCitiesUseCase() -> SearchCitiesUseCase {
        DefaultSearchCitiesUseCase(repository: geocodingRepository)
    }

    func makeFetchForecastUseCase() -> FetchForecastUseCase {
        DefaultFetchForecastUseCase(repository: weatherRepository)
    }

    func makeRankActivitiesUseCase() -> RankActivitiesUseCase {
        DefaultRankActivitiesUseCase()
    }

    // MARK: - ViewModels

    func makeSearchViewModel() -> SearchViewModel {
        SearchViewModel(searchCitiesUseCase: makeSearchCitiesUseCase())
    }

    func makeActivityRankingViewModel(for city: City) -> ActivityRankingViewModel {
        ActivityRankingViewModel(
            city: city,
            fetchForecastUseCase: makeFetchForecastUseCase(),
            rankActivitiesUseCase: makeRankActivitiesUseCase()
        )
    }
}
