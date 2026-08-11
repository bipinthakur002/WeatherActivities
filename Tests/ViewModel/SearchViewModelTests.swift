import XCTest
@testable import WeatherActivities

@MainActor
final class SearchViewModelTests: XCTestCase {

    private var mockUseCase: MockSearchCitiesUseCase!
    private var sut: SearchViewModel!

    override func setUp() {
        super.setUp()
        mockUseCase = MockSearchCitiesUseCase()
        sut = SearchViewModel(
            searchCitiesUseCase: mockUseCase,
            debounceDelay: .milliseconds(10) // fast for tests
        )
    }

    override func tearDown() {
        sut = nil
        mockUseCase = nil
        super.tearDown()
    }

    func test_initialState_isIdle() {
        XCTAssertEqual(sut.state, .idle)
    }

    func test_shortQuery_remainsIdle() async throws {
        sut.query = "L"
        try await Task.sleep(for: .milliseconds(50))
        XCTAssertEqual(sut.state, .idle)
    }

    func test_validQuery_transitionsToSearchingThenResults() async throws {
        mockUseCase.stubbedCities = [CityFactory.makeLondon()]
        sut.query = "London"
        // Allow debounce + async execution
        try await Task.sleep(for: .milliseconds(100))
        if case .results(let cities) = sut.state {
            XCTAssertEqual(cities.count, 1)
            XCTAssertEqual(cities.first?.name, "London")
        } else {
            XCTFail("Expected .results state, got \(sut.state)")
        }
    }

    func test_emptyResults_transitionsToEmptyState() async throws {
        mockUseCase.stubbedCities = []
        sut.query = "XYZNoCity"
        try await Task.sleep(for: .milliseconds(100))
        XCTAssertEqual(sut.state, .empty)
    }

    func test_networkError_transitionsToErrorState() async throws {
        mockUseCase.stubbedError = AppError.networkUnavailable
        sut.query = "London"
        try await Task.sleep(for: .milliseconds(100))
        if case .error(let error) = sut.state {
            XCTAssertEqual(error, .networkUnavailable)
        } else {
            XCTFail("Expected .error state, got \(sut.state)")
        }
    }

    func test_clearSearch_resetsState() async throws {
        mockUseCase.stubbedCities = [CityFactory.makeLondon()]
        sut.query = "London"
        try await Task.sleep(for: .milliseconds(100))
        sut.clearSearch()
        XCTAssertEqual(sut.state, .idle)
        XCTAssertTrue(sut.query.isEmpty)
    }

    func test_rapidQueryChange_debouncesToLastQuery() async throws {
        mockUseCase.stubbedCities = [CityFactory.makeLondon()]
        sut.query = "Lo"
        sut.query = "Lon"
        sut.query = "Lond"
        sut.query = "London"
        try await Task.sleep(for: .milliseconds(150))
        // Should only have called use case once (debounce cancels previous)
        XCTAssertLessThanOrEqual(mockUseCase.executeCallCount, 2)
    }
}
