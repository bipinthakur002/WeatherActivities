import XCTest
@testable import WeatherActivities

final class GeocodingRepositoryTests: XCTestCase {

    private var mockClient: MockHTTPClient!
    private var networkService: DefaultNetworkService!
    private var sut: DefaultGeocodingRepository!

    override func setUp() {
        super.setUp()
        mockClient = MockHTTPClient()
        networkService = DefaultNetworkService(client: mockClient)
        sut = DefaultGeocodingRepository(networkService: networkService)
    }

    override func tearDown() {
        sut = nil
        networkService = nil
        mockClient = nil
        super.tearDown()
    }

    func test_searchCities_returnsEmptyArray_whenAPIReturnsNullResults() async throws {
        mockClient.stubbedData = #"{"results":null}"#.data(using: .utf8)!
        let result = try await sut.searchCities(query: "XYZ")
        XCTAssertTrue(result.isEmpty)
    }

    func test_searchCities_returnsMappedCities() async throws {
        let json = """
        {"results":[
            {"id":1,"name":"London","country":"United Kingdom","country_code":"GB",
             "latitude":51.5085,"longitude":-0.1257,"timezone":"Europe/London","admin1":"England"}
        ]}
        """
        mockClient.stubbedData = json.data(using: .utf8)!
        let result = try await sut.searchCities(query: "London")
        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result[0].name, "London")
        XCTAssertEqual(result[0].countryCode, "GB")
    }

    func test_searchCities_passesQueryInRequest() async throws {
        mockClient.stubbedData = #"{"results":null}"#.data(using: .utf8)!
        _ = try await sut.searchCities(query: "Tokyo")
        let url = mockClient.lastRequest?.url?.absoluteString ?? ""
        XCTAssertTrue(url.contains("name=Tokyo"), "Query string should contain the search term")
    }

    func test_searchCities_requestsCorrectCount() async throws {
        mockClient.stubbedData = #"{"results":null}"#.data(using: .utf8)!
        _ = try await sut.searchCities(query: "Paris")
        let url = mockClient.lastRequest?.url?.absoluteString ?? ""
        XCTAssertTrue(url.contains("count=10"))
    }

    func test_searchCities_propagatesNetworkError() async {
        mockClient.stubbedError = URLError(.notConnectedToInternet)
        do {
            _ = try await sut.searchCities(query: "London")
            XCTFail("Expected error")
        } catch let error as AppError {
            XCTAssertEqual(error, .networkUnavailable)
        } catch {
            XCTFail("Unexpected error type: \(error)")
        }
    }

    func test_searchCities_handlesOptionalCountryFields() async throws {
        let json = """
        {"results":[
            {"id":99,"name":"San Juan","latitude":18.4655,"longitude":-66.1057,
             "timezone":"America/Puerto_Rico"}
        ]}
        """
        mockClient.stubbedData = json.data(using: .utf8)!
        let result = try await sut.searchCities(query: "San Juan")
        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result[0].country, "", "Missing country should default to empty string")
        XCTAssertEqual(result[0].countryCode, "", "Missing country_code should default to empty string")
    }
}
