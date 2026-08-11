import Foundation

struct ForecastResponseDTO: Decodable {
    let daily: DailyDTO

    struct DailyDTO: Decodable {
        let time: [String]
        let weathercode: [Int]
        let temperature2mMax: [Double]
        let temperature2mMin: [Double]
        let precipitationSum: [Double]
        let snowfallSum: [Double]
        let windspeed10mMax: [Double]
        let windgusts10mMax: [Double]
        let uvIndexMax: [Double]
        let sunshineDuration: [Double]

        enum CodingKeys: String, CodingKey {
            case time, weathercode
            case temperature2mMax = "temperature_2m_max"
            case temperature2mMin = "temperature_2m_min"
            case precipitationSum = "precipitation_sum"
            case snowfallSum = "snowfall_sum"
            case windspeed10mMax = "windspeed_10m_max"
            case windgusts10mMax = "windgusts_10m_max"
            case uvIndexMax = "uv_index_max"
            case sunshineDuration = "sunshine_duration"
        }
    }

    func toDomain(city: City) throws -> WeatherForecast {
        // Validate that all parallel arrays have the same length as the time array.
        // A mismatch means the API response is malformed — throw rather than silently
        // substitute defaults, which would corrupt scoring logic.
        let count = daily.time.count
        let arrays: [Int] = [
            daily.weathercode.count, daily.temperature2mMax.count, daily.temperature2mMin.count,
            daily.precipitationSum.count, daily.snowfallSum.count, daily.windspeed10mMax.count,
            daily.windgusts10mMax.count, daily.uvIndexMax.count, daily.sunshineDuration.count
        ]
        guard arrays.allSatisfy({ $0 == count }) else {
            throw AppError.decodingFailed("Forecast arrays have mismatched lengths")
        }

        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"
        dateFormatter.timeZone = TimeZone(identifier: city.timezone) ?? .current

        let dailyForecasts: [DailyForecast] = (0..<count).compactMap { i in
            guard let date = dateFormatter.date(from: daily.time[i]) else { return nil }
            return DailyForecast(
                date: date,
                maxTemperatureCelsius: daily.temperature2mMax[i],
                minTemperatureCelsius: daily.temperature2mMin[i],
                precipitationSum: daily.precipitationSum[i],
                snowfallSum: daily.snowfallSum[i],
                windspeedMax: daily.windspeed10mMax[i],
                windgusts: daily.windgusts10mMax[i],
                weatherCode: WMOWeatherCode(rawValue: daily.weathercode[i]),
                uvIndexMax: daily.uvIndexMax[i],
                sunshineDuration: daily.sunshineDuration[i]
            )
        }

        return WeatherForecast(city: city, daily: dailyForecasts)
    }
}
