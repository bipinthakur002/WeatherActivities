import XCTest
@testable import WeatherActivities

final class SearchCitiesUseCaseTests: XCTestCase {

    private var mockRepository: MockGeocodingRepository!
    private var sut: DefaultSearchCitiesUseCase!

    override func setUp() {
        super.setUp()
        mockRepository = MockGeocodingRepository()
        sut = DefaultSearchCitiesUseCase(repository: mockRepository)
    }

    override func tearDown() {
        sut = nil
        mockRepository = nil
        super.tearDown()
    }

    func test_execute_withValidQuery_returnsResults() async throws {
        mockRepository.stubbedCities = [CityFactory.makeLondon()]
        let result = try await sut.execute(query: "London")
        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result.first?.name, "London")
    }

    func test_execute_withShortQuery_returnsEmpty() async throws {
        let result = try await sut.execute(query: "L")
        XCTAssertTrue(result.isEmpty)
        XCTAssertEqual(mockRepository.searchCallCount, 0, "Should not call repository for short queries")
    }

    func test_execute_withEmptyQuery_returnsEmpty() async throws {
        let result = try await sut.execute(query: "")
        XCTAssertTrue(result.isEmpty)
    }

    func test_execute_withWhitespaceOnlyQuery_returnsEmpty() async throws {
        let result = try await sut.execute(query: "   ")
        XCTAssertTrue(result.isEmpty)
    }

    func test_execute_trimsWhitespace() async throws {
        mockRepository.stubbedCities = [CityFactory.makeLondon()]
        _ = try await sut.execute(query: "  London  ")
        XCTAssertEqual(mockRepository.lastQuery, "London")
    }

    func test_execute_propagatesRepositoryError() async {
        mockRepository.stubbedError = AppError.networkUnavailable
        do {
            _ = try await sut.execute(query: "London")
            XCTFail("Expected error to be thrown")
        } catch let error as AppError {
            XCTAssertEqual(error, .networkUnavailable)
        } catch {
            XCTFail("Unexpected error type: \(error)")
        }
    }
}
