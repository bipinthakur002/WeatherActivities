import Foundation

protocol ForecastCache: Sendable {
    func store(_ forecast: WeatherForecast, for cityId: Int) throws
    func retrieve(for cityId: Int) -> WeatherForecast?
    func invalidate(for cityId: Int)
    func invalidateAll()
}

// MARK: - Codable Wrappers (separate from domain to keep domain clean)

private struct CachedForecastEnvelope: Codable {
    let storedAt: Date
    let forecast: CodableForecast

    var isExpired: Bool {
        Date().timeIntervalSince(storedAt) > 3600 // 1 hour TTL
    }
}

private struct CodableForecast: Codable {
    let cityId: Int
    let cityName: String
    let cityCountry: String
    let cityCountryCode: String
    let cityLatitude: Double
    let cityLongitude: Double
    let cityTimezone: String
    let cityAdminRegion: String?
    let daily: [CodableDailyForecast]

    init(from forecast: WeatherForecast) {
        cityId = forecast.city.id
        cityName = forecast.city.name
        cityCountry = forecast.city.country
        cityCountryCode = forecast.city.countryCode
        cityLatitude = forecast.city.latitude
        cityLongitude = forecast.city.longitude
        cityTimezone = forecast.city.timezone
        cityAdminRegion = forecast.city.adminRegion
        daily = forecast.daily.map(CodableDailyForecast.init)
    }

    func toDomain() -> WeatherForecast {
        let city = City(
            id: cityId,
            name: cityName,
            country: cityCountry,
            countryCode: cityCountryCode,
            latitude: cityLatitude,
            longitude: cityLongitude,
            timezone: cityTimezone,
            adminRegion: cityAdminRegion
        )
        return WeatherForecast(city: city, daily: daily.map(\.toDomain))
    }
}

private struct CodableDailyForecast: Codable {
    let date: Date
    let maxTemperatureCelsius: Double
    let minTemperatureCelsius: Double
    let precipitationSum: Double
    let snowfallSum: Double
    let windspeedMax: Double
    let windgusts: Double
    let weatherCodeRaw: Int
    let uvIndexMax: Double
    let sunshineDuration: Double

    init(from daily: DailyForecast) {
        date = daily.date
        maxTemperatureCelsius = daily.maxTemperatureCelsius
        minTemperatureCelsius = daily.minTemperatureCelsius
        precipitationSum = daily.precipitationSum
        snowfallSum = daily.snowfallSum
        windspeedMax = daily.windspeedMax
        windgusts = daily.windgusts
        weatherCodeRaw = daily.weatherCode.rawValue
        uvIndexMax = daily.uvIndexMax
        sunshineDuration = daily.sunshineDuration
    }

    var toDomain: DailyForecast {
        DailyForecast(
            date: date,
            maxTemperatureCelsius: maxTemperatureCelsius,
            minTemperatureCelsius: minTemperatureCelsius,
            precipitationSum: precipitationSum,
            snowfallSum: snowfallSum,
            windspeedMax: windspeedMax,
            windgusts: windgusts,
            weatherCode: WMOWeatherCode(rawValue: weatherCodeRaw),
            uvIndexMax: uvIndexMax,
            sunshineDuration: sunshineDuration
        )
    }
}

// MARK: - UserDefaults-backed cache

final class UserDefaultsForecastCache: ForecastCache, @unchecked Sendable {
    private let defaults: UserDefaults
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()
    private let keyPrefix = "forecast_cache_"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func store(_ forecast: WeatherForecast, for cityId: Int) throws {
        let envelope = CachedForecastEnvelope(
            storedAt: Date(),
            forecast: CodableForecast(from: forecast)
        )
        let data = try encoder.encode(envelope)
        defaults.set(data, forKey: key(for: cityId))
    }

    func retrieve(for cityId: Int) -> WeatherForecast? {
        guard let data = defaults.data(forKey: key(for: cityId)),
              let envelope = try? decoder.decode(CachedForecastEnvelope.self, from: data),
              !envelope.isExpired else {
            return nil
        }
        return envelope.forecast.toDomain()
    }

    func invalidate(for cityId: Int) {
        defaults.removeObject(forKey: key(for: cityId))
    }

    func invalidateAll() {
        defaults.dictionaryRepresentation().keys
            .filter { $0.hasPrefix(keyPrefix) }
            .forEach { defaults.removeObject(forKey: $0) }
    }

    private func key(for cityId: Int) -> String { "\(keyPrefix)\(cityId)" }
}
