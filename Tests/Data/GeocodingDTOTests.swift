import XCTest
@testable import WeatherActivities

final class GeocodingDTOTests: XCTestCase {

    // MARK: - GeocodingResponseDTO decoding

    func test_decode_withResults_parsesAllCities() throws {
        let json = """
        {
            "results": [
                {
                    "id": 1,
                    "name": "London",
                    "country": "United Kingdom",
                    "country_code": "GB",
                    "latitude": 51.5085,
                    "longitude": -0.1257,
                    "timezone": "Europe/London",
                    "admin1": "England"
                },
                {
                    "id": 2,
                    "name": "London",
                    "country": "Canada",
                    "country_code": "CA",
                    "latitude": 42.9834,
                    "longitude": -81.233,
                    "timezone": "America/Toronto",
                    "admin1": "Ontario"
                }
            ]
        }
        """
        let response = try decode(GeocodingResponseDTO.self, from: json)
        XCTAssertEqual(response.results?.count, 2)
    }

    func test_decode_withNullResults_returnsNilResults() throws {
        let json = """
        { "results": null }
        """
        let response = try decode(GeocodingResponseDTO.self, from: json)
        XCTAssertNil(response.results)
    }

    func test_decode_withMissingResultsKey_returnsNilResults() throws {
        let json = """
        {}
        """
        let response = try decode(GeocodingResponseDTO.self, from: json)
        XCTAssertNil(response.results)
    }

    // MARK: - CityDTO.toDomain()

    func test_toDomain_mapsAllFieldsCorrectly() throws {
        let json = """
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
        """
        let dto = try decode(CityDTO.self, from: json)
        let city = dto.toDomain()

        XCTAssertEqual(city.id, 2643743)
        XCTAssertEqual(city.name, "London")
        XCTAssertEqual(city.country, "United Kingdom")
        XCTAssertEqual(city.countryCode, "GB")
        XCTAssertEqual(city.latitude, 51.5085, accuracy: 0.0001)
        XCTAssertEqual(city.longitude, -0.1257, accuracy: 0.0001)
        XCTAssertEqual(city.timezone, "Europe/London")
        XCTAssertEqual(city.adminRegion, "England")
    }

    func test_toDomain_withNilCountry_usesEmptyString() throws {
        let json = """
        {
            "id": 1,
            "name": "San Juan",
            "latitude": 18.4655,
            "longitude": -66.1057,
            "timezone": "America/Puerto_Rico"
        }
        """
        let dto = try decode(CityDTO.self, from: json)
        let city = dto.toDomain()
        XCTAssertEqual(city.country, "")
        XCTAssertEqual(city.countryCode, "")
        XCTAssertNil(city.adminRegion)
    }

    func test_toDomain_withNilAdminRegion_isNil() throws {
        let json = """
        {
            "id": 1,
            "name": "Reykjavik",
            "country": "Iceland",
            "country_code": "IS",
            "latitude": 64.1355,
            "longitude": -21.8954,
            "timezone": "Atlantic/Reykjavik"
        }
        """
        let dto = try decode(CityDTO.self, from: json)
        let city = dto.toDomain()
        XCTAssertNil(city.adminRegion)
    }

    func test_decode_cityDTO_withSnakeCaseCountryCode() throws {
        let json = """
        {
            "results": [{
                "id": 99,
                "name": "Wānaka",
                "country": "New Zealand",
                "country_code": "NZ",
                "latitude": -44.703,
                "longitude": 169.1318,
                "timezone": "Pacific/Auckland",
                "admin1": "Otago"
            }]
        }
        """
        let response = try decode(GeocodingResponseDTO.self, from: json)
        let city = response.results?.first?.toDomain()
        XCTAssertEqual(city?.countryCode, "NZ")
        XCTAssertEqual(city?.name, "Wānaka")
    }

    // MARK: - Helper

    private func decode<T: Decodable>(_ type: T.Type, from json: String) throws -> T {
        try JSONDecoder().decode(T.self, from: json.data(using: .utf8)!)
    }
}
