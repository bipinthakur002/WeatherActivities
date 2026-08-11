import XCTest
@testable import WeatherActivities

final class ForecastDTOTests: XCTestCase {

    private let city = CityFactory.makeLondon()

    // MARK: - Valid response

    func test_toDomain_mapsAllFieldsCorrectly() throws {
        let json = """
        {
            "daily": {
                "time": ["2025-12-01"],
                "weathercode": [75],
                "temperature_2m_max": [-3.5],
                "temperature_2m_min": [-8.2],
                "precipitation_sum": [1.2],
                "snowfall_sum": [12.0],
                "windspeed_10m_max": [28.0],
                "windgusts_10m_max": [45.0],
                "uv_index_max": [1.5],
                "sunshine_duration": [14400.0]
            }
        }
        """
        let dto = try decode(json)
        let forecast = try dto.toDomain(city: city)

        XCTAssertEqual(forecast.city.id, city.id)
        XCTAssertEqual(forecast.daily.count, 1)

        let day = forecast.daily[0]
        XCTAssertEqual(day.maxTemperatureCelsius, -3.5, accuracy: 0.001)
        XCTAssertEqual(day.minTemperatureCelsius, -8.2, accuracy: 0.001)
        XCTAssertEqual(day.precipitationSum, 1.2, accuracy: 0.001)
        XCTAssertEqual(day.snowfallSum, 12.0, accuracy: 0.001)
        XCTAssertEqual(day.windspeedMax, 28.0, accuracy: 0.001)
        XCTAssertEqual(day.windgusts, 45.0, accuracy: 0.001)
        XCTAssertEqual(day.weatherCode, .heavySnow)
        XCTAssertEqual(day.uvIndexMax, 1.5, accuracy: 0.001)
        XCTAssertEqual(day.sunshineDuration, 14400.0, accuracy: 0.001)
    }

    func test_toDomain_parsesDateInCityTimezone() throws {
        let json = makeJSON(time: ["2025-07-15"])
        let dto = try decode(json)
        let forecast = try dto.toDomain(city: city)

        let components = Calendar.current.dateComponents(
            in: TimeZone(identifier: city.timezone)!,
            from: forecast.daily[0].date
        )
        XCTAssertEqual(components.year, 2025)
        XCTAssertEqual(components.month, 7)
        XCTAssertEqual(components.day, 15)
    }

    func test_toDomain_skipsInvalidDates() throws {
        let json = """
        {
            "daily": {
                "time": ["2025-12-01", "not-a-date", "2025-12-03"],
                "weathercode": [1, 2, 3],
                "temperature_2m_max": [10.0, 11.0, 12.0],
                "temperature_2m_min": [5.0, 6.0, 7.0],
                "precipitation_sum": [0.0, 0.0, 0.0],
                "snowfall_sum": [0.0, 0.0, 0.0],
                "windspeed_10m_max": [10.0, 10.0, 10.0],
                "windgusts_10m_max": [15.0, 15.0, 15.0],
                "uv_index_max": [3.0, 3.0, 3.0],
                "sunshine_duration": [3600.0, 3600.0, 3600.0]
            }
        }
        """
        let dto = try decode(json)
        let forecast = try dto.toDomain(city: city)
        XCTAssertEqual(forecast.daily.count, 2, "Invalid date string should be skipped, not crash")
    }

    func test_toDomain_mapsUnknownWeatherCode() throws {
        let json = makeJSON(weathercode: [999])
        let dto = try decode(json)
        let forecast = try dto.toDomain(city: city)
        XCTAssertEqual(forecast.daily[0].weatherCode, .unknown)
    }

    func test_toDomain_mapsAllKnownWeatherCodes() throws {
        let knownCodes: [(Int, WMOWeatherCode)] = [
            (0, .clearSky), (1, .mainlyClear), (2, .partlyCloudy), (3, .overcast),
            (45, .fog), (48, .depositionRimeFog),
            (51, .lightDrizzle), (53, .moderateDrizzle), (55, .denseDrizzle),
            (61, .lightRain), (63, .moderateRain), (65, .heavyRain),
            (71, .lightSnow), (73, .moderateSnow), (75, .heavySnow), (77, .snowGrains),
            (80, .slightRainShowers), (81, .moderateRainShowers), (82, .violentRainShowers),
            (85, .slightSnowShowers), (86, .heavySnowShowers),
            (95, .thunderstorm), (96, .thunderstormWithHail), (99, .thunderstormWithHeavyHail)
        ]
        for (raw, expected) in knownCodes {
            let json = makeJSON(weathercode: [raw])
            let dto = try decode(json)
            let forecast = try dto.toDomain(city: city)
            XCTAssertEqual(forecast.daily[0].weatherCode, expected,
                           "WMO code \(raw) should map to \(expected)")
        }
    }

    // MARK: - Mismatched arrays

    func test_toDomain_throwsDecodingFailed_whenArrayLengthsMismatch() throws {
        let json = """
        {
            "daily": {
                "time": ["2025-12-01", "2025-12-02"],
                "weathercode": [1],
                "temperature_2m_max": [10.0, 11.0],
                "temperature_2m_min": [5.0, 6.0],
                "precipitation_sum": [0.0, 0.0],
                "snowfall_sum": [0.0, 0.0],
                "windspeed_10m_max": [10.0, 10.0],
                "windgusts_10m_max": [15.0, 15.0],
                "uv_index_max": [3.0, 3.0],
                "sunshine_duration": [3600.0, 3600.0]
            }
        }
        """
        let dto = try decode(json)
        XCTAssertThrowsError(try dto.toDomain(city: city)) { error in
            if case AppError.decodingFailed = error { } else {
                XCTFail("Expected AppError.decodingFailed, got \(error)")
            }
        }
    }

    func test_toDomain_returnsEmptyDailyArray_whenTimeIsEmpty() throws {
        let json = """
        {
            "daily": {
                "time": [],
                "weathercode": [],
                "temperature_2m_max": [],
                "temperature_2m_min": [],
                "precipitation_sum": [],
                "snowfall_sum": [],
                "windspeed_10m_max": [],
                "windgusts_10m_max": [],
                "uv_index_max": [],
                "sunshine_duration": []
            }
        }
        """
        let dto = try decode(json)
        let forecast = try dto.toDomain(city: city)
        XCTAssertTrue(forecast.daily.isEmpty)
    }

    // MARK: - Helpers

    private func decode(_ json: String) throws -> ForecastResponseDTO {
        try JSONDecoder().decode(ForecastResponseDTO.self, from: json.data(using: .utf8)!)
    }

    private func makeJSON(
        time: [String] = ["2025-12-01"],
        weathercode: [Int] = [1],
        count: Int = 1
    ) -> String {
        let times = time.isEmpty ? "[]" : time.map { "\"\($0)\"" }.joined(separator: ",")
        let codes = weathercode.map { String($0) }.joined(separator: ",")
        let doubles = (0..<max(count, time.count)).map { _ in "10.0" }.joined(separator: ",")
        return """
        {
            "daily": {
                "time": [\(times)],
                "weathercode": [\(codes)],
                "temperature_2m_max": [\(doubles)],
                "temperature_2m_min": [\(doubles)],
                "precipitation_sum": [\(doubles)],
                "snowfall_sum": [\(doubles)],
                "windspeed_10m_max": [\(doubles)],
                "windgusts_10m_max": [\(doubles)],
                "uv_index_max": [\(doubles)],
                "sunshine_duration": [\(doubles)]
            }
        }
        """
    }
}
