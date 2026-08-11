import XCTest
@testable import WeatherActivities

@MainActor
final class ActivityRankingViewModelTests: XCTestCase {

    private var mockFetchUseCase: MockFetchForecastUseCase!
    private var mockRankUseCase: MockRankActivitiesUseCase!
    private var sut: ActivityRankingViewModel!
    private let city = CityFactory.makeLondon()

    override func setUp() {
        super.setUp()
        mockFetchUseCase = MockFetchForecastUseCase()
        mockRankUseCase = MockRankActivitiesUseCase()
        sut = ActivityRankingViewModel(
            city: city,
            fetchForecastUseCase: mockFetchUseCase,
            rankActivitiesUseCase: mockRankUseCase
        )
    }

    override func tearDown() {
        sut = nil
        mockFetchUseCase = nil
        mockRankUseCase = nil
        super.tearDown()
    }

    func test_initialState_isIdle() {
        XCTAssertEqual(sut.state, .idle)
    }

    func test_load_transitionsToLoadedState() async {
        let forecast = WeatherForecastFactory.make(city: city)
        mockFetchUseCase.stubbedForecast = forecast
        mockRankUseCase.stubbedRankings = ActivityRankingFactory.makeAll()

        await sut.load()

        if case .loaded(let rankings) = sut.state {
            XCTAssertEqual(rankings.count, 4)
        } else {
            XCTFail("Expected .loaded, got \(sut.state)")
        }
    }

    func test_load_storesForecast() async {
        let forecast = WeatherForecastFactory.make(city: city)
        mockFetchUseCase.stubbedForecast = forecast
        mockRankUseCase.stubbedRankings = ActivityRankingFactory.makeAll()

        await sut.load()

        XCTAssertNotNil(sut.forecast)
        XCTAssertEqual(sut.forecast?.city.id, city.id)
    }

    func test_load_withNetworkError_transitionsToErrorState() async {
        mockFetchUseCase.stubbedError = AppError.networkUnavailable

        await sut.load()

        if case .error(let error) = sut.state {
            XCTAssertEqual(error, .networkUnavailable)
        } else {
            XCTFail("Expected .error, got \(sut.state)")
        }
    }

    func test_load_withForecastUnavailable_transitionsToErrorState() async {
        mockFetchUseCase.stubbedError = AppError.forecastUnavailable

        await sut.load()

        if case .error(let error) = sut.state {
            XCTAssertEqual(error, .forecastUnavailable)
        } else {
            XCTFail("Expected .error, got \(sut.state)")
        }
    }

    func test_load_doesNotReloadWhenAlreadyLoading() async {
        mockFetchUseCase.stubbedForecast = WeatherForecastFactory.make(city: city)
        mockFetchUseCase.stubbedDelay = .milliseconds(100)
        mockRankUseCase.stubbedRankings = ActivityRankingFactory.makeAll()

        let viewModel = sut!
        let task1 = Task { await viewModel.load() }
        try? await Task.sleep(for: .milliseconds(10))
        let task2 = Task { await viewModel.load() }
        await task1.value
        await task2.value

        XCTAssertEqual(mockFetchUseCase.executeCallCount, 1, "Should not call use case when already loading")
    }

    func test_refresh_reloadsFromIdle() async {
        let forecast = WeatherForecastFactory.make(city: city)
        mockFetchUseCase.stubbedForecast = forecast
        mockRankUseCase.stubbedRankings = ActivityRankingFactory.makeAll()

        await sut.refresh()

        XCTAssertEqual(mockFetchUseCase.executeCallCount, 1)
        if case .loaded = sut.state { } else {
            XCTFail("Expected .loaded after refresh")
        }
    }

    func test_city_isCorrectlySet() {
        XCTAssertEqual(sut.city.id, city.id)
        XCTAssertEqual(sut.city.name, city.name)
    }
}
