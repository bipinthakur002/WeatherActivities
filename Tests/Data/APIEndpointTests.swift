import XCTest
@testable import WeatherActivities

final class APIEndpointTests: XCTestCase {

    func test_url_constructsCorrectly_withQueryItems() {
        let endpoint = APIEndpoint(
            baseURL: NetworkConstants.geocodingBase,
            path: "/search",
            queryItems: [
                URLQueryItem(name: "name", value: "London"),
                URLQueryItem(name: "count", value: "10")
            ]
        )
        let url = endpoint.url
        XCTAssertNotNil(url)
        XCTAssertEqual(url?.host, "geocoding-api.open-meteo.com")
        XCTAssertEqual(url?.path, "/v1/search")

        let components = URLComponents(url: url!, resolvingAgainstBaseURL: false)
        let items = components?.queryItems ?? []
        XCTAssertTrue(items.contains(URLQueryItem(name: "name", value: "London")))
        XCTAssertTrue(items.contains(URLQueryItem(name: "count", value: "10")))
    }

    func test_url_withEmptyQueryItems_hasNoQueryString() {
        let endpoint = APIEndpoint(
            baseURL: NetworkConstants.forecastBase,
            path: "/forecast",
            queryItems: []
        )
        let url = endpoint.url
        XCTAssertNotNil(url)
        XCTAssertNil(url?.query, "Empty query items should produce no query string")
    }

    func test_url_forecastBase_usesCorrectHost() {
        let endpoint = APIEndpoint(
            baseURL: NetworkConstants.forecastBase,
            path: "/forecast",
            queryItems: [URLQueryItem(name: "latitude", value: "51.5")]
        )
        XCTAssertEqual(endpoint.url?.host, "api.open-meteo.com")
    }

    func test_url_encodesSpecialCharactersInQueryValues() {
        let endpoint = APIEndpoint(
            baseURL: NetworkConstants.geocodingBase,
            path: "/search",
            queryItems: [URLQueryItem(name: "name", value: "São Paulo")]
        )
        XCTAssertNotNil(endpoint.url, "URL should be constructable with unicode city names")
    }

    func test_networkConstants_geocodingBaseIsCorrect() {
        XCTAssertEqual(NetworkConstants.geocodingBase.absoluteString,
                       "https://geocoding-api.open-meteo.com/v1")
    }

    func test_networkConstants_forecastBaseIsCorrect() {
        XCTAssertEqual(NetworkConstants.forecastBase.absoluteString,
                       "https://api.open-meteo.com/v1")
    }
}
