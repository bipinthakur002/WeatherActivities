import Foundation
@testable import WeatherActivities

// MARK: - City Factory

enum CityFactory {
    static func makeLondon() -> City {
        City(
            id: 2643743,
            name: "London",
            country: "United Kingdom",
            countryCode: "GB",
            latitude: 51.5085,
            longitude: -0.1257,
            timezone: "Europe/London",
            adminRegion: "England"
        )
    }

    static func makeZermatt() -> City {
        City(
            id: 2658441,
            name: "Zermatt",
            country: "Switzerland",
            countryCode: "CH",
            latitude: 46.0207,
            longitude: 7.7491,
            timezone: "Europe/Zurich",
            adminRegion: "Valais"
        )
    }
}

// MARK: - DailyForecast Factory

enum DailyForecastFactory {
    static func make(
        date: Date = Date(),
        maxTemp: Double = 15,
        minTemp: Double = 5,
        precipitation: Double = 0,
        snowfall: Double = 0,
        windspeed: Double = 15,
        windgusts: Double = 20,
        weatherCode: WMOWeatherCode = .clearSky,
        uvIndex: Double = 3,
        sunshine: Double = 28800
    ) -> DailyForecast {
        DailyForecast(
            date: date,
            maxTemperatureCelsius: maxTemp,
            minTemperatureCelsius: minTemp,
            precipitationSum: precipitation,
            snowfallSum: snowfall,
            windspeedMax: windspeed,
            windgusts: windgusts,
            weatherCode: weatherCode,
            uvIndexMax: uvIndex,
            sunshineDuration: sunshine
        )
    }

    static func makeIdealSki() -> DailyForecast {
        make(maxTemp: -3, snowfall: 15, weatherCode: .heavySnow)
    }

    static func makeIdealSurf() -> DailyForecast {
        make(maxTemp: 22, precipitation: 0, windspeed: 25, windgusts: 30, weatherCode: .partlyCloudy)
    }

    static func makeIdealOutdoor() -> DailyForecast {
        make(maxTemp: 22, precipitation: 0, sunshine: 36000, weatherCode: .clearSky)
    }

    static func makeRainy() -> DailyForecast {
        make(maxTemp: 12, precipitation: 15, weatherCode: .heavyRain)
    }
}

// MARK: - WeatherForecast Factory

enum WeatherForecastFactory {
    static func make(
        city: City = CityFactory.makeLondon(),
        days: [DailyForecast]? = nil
    ) -> WeatherForecast {
        let calendar = Calendar.current
        let defaultDays = days ?? (0..<7).map { offset in
            DailyForecastFactory.make(
                date: calendar.date(byAdding: .day, value: offset, to: Date()) ?? Date()
            )
        }
        return WeatherForecast(city: city, daily: defaultDays)
    }
}

// MARK: - ActivityRanking Factory

enum ActivityRankingFactory {
    static func make(
        activity: ActivityType = .outdoorSightseeing,
        score: Double = 0.75,
        rank: Int = 1
    ) -> ActivityRanking {
        ActivityRanking(
            activity: activity,
            score: score,
            rank: rank,
            bestDays: [DailyForecastFactory.makeIdealOutdoor()],
            rationale: "Mostly clear skies all week at 22°C — great for exploring"
        )
    }

    static func makeAll() -> [ActivityRanking] {
        [
            make(activity: .outdoorSightseeing, score: 0.8, rank: 1),
            make(activity: .indoorSightseeing, score: 0.65, rank: 2),
            make(activity: .surfing, score: 0.4, rank: 3),
            make(activity: .skiing, score: 0.1, rank: 4)
        ]
    }
}
