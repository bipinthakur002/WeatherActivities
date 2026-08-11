import XCTest
@testable import WeatherActivities

final class NetworkServiceTests: XCTestCase {

    private var mockClient: MockHTTPClient!
    private var sut: DefaultNetworkService!

    override func setUp() {
        super.setUp()
        mockClient = MockHTTPClient()
        sut = DefaultNetworkService(client: mockClient)
    }

    override func tearDown() {
        sut = nil
        mockClient = nil
        super.tearDown()
    }

    func test_fetch_callsClientOnce() async throws {
        mockClient.stubbedData = try JSONEncoder().encode(["results": [String]?(nil)])
        let endpoint = makeEndpoint()
        _ = try await sut.fetch(GeocodingResponseDTO.self, from: endpoint)
        XCTAssertEqual(mockClient.requestCallCount, 1)
    }

    func test_fetch_throwsNetworkUnavailable_whenClientThrows() async {
        mockClient.stubbedError = URLError(.notConnectedToInternet)
        let endpoint = makeEndpoint()

        do {
            _ = try await sut.fetch(GeocodingResponseDTO.self, from: endpoint)
            XCTFail("Expected error")
        } catch let error as AppError {
            XCTAssertEqual(error, .networkUnavailable)
        } catch {
            XCTFail("Unexpected error type: \(error)")
        }
    }

    func test_fetch_throwsInvalidResponse_whenStatusIs404() async throws {
        mockClient.stubbedResponse = HTTPURLResponse(
            url: URL(string: "https://example.com")!,
            statusCode: 404,
            httpVersion: nil,
            headerFields: nil
        )!
        mockClient.stubbedData = Data()
        let endpoint = makeEndpoint()

        do {
            _ = try await sut.fetch(GeocodingResponseDTO.self, from: endpoint)
            XCTFail("Expected error")
        } catch let error as AppError {
            XCTAssertEqual(error, .invalidResponse)
        } catch {
            XCTFail("Unexpected error type: \(error)")
        }
    }

    func test_fetch_throwsDecodingFailed_withInvalidJSON() async throws {
        mockClient.stubbedData = "not json".data(using: .utf8)!
        let endpoint = makeEndpoint()

        do {
            _ = try await sut.fetch(GeocodingResponseDTO.self, from: endpoint)
            XCTFail("Expected error")
        } catch let error as AppError {
            if case .decodingFailed = error { } else {
                XCTFail("Expected .decodingFailed, got \(error)")
            }
        } catch {
            XCTFail("Unexpected error type: \(error)")
        }
    }

    func test_fetch_decodesValidGeocodingResponse() async throws {
        let json = """
        {
            "results": [
                {
                    "id": 2643743,
                    "name": "London",
                    "country": "United Kingdom",
                    "country_code": "GB",
                    "latitude": 51.5085,
                    "longitude": -0.1257,
                    "timezone": "Europe/London",
                    "admin1": "England"
                }
            ]
        }
        """
        mockClient.stubbedData = json.data(using: .utf8)!
        let endpoint = makeEndpoint()

        let result = try await sut.fetch(GeocodingResponseDTO.self, from: endpoint)
        XCTAssertEqual(result.results?.count, 1)
        XCTAssertEqual(result.results?.first?.name, "London")
    }

    // MARK: - Helpers

    private func makeEndpoint() -> APIEndpoint {
        APIEndpoint(
            baseURL: NetworkConstants.geocodingBase,
            path: "/search",
            queryItems: [URLQueryItem(name: "name", value: "London")]
        )
    }
}
