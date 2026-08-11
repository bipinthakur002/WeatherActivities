import Foundation

protocol RankActivitiesUseCase: Sendable {
    func execute(forecast: WeatherForecast) -> [ActivityRanking]
}

// MARK: - Default Implementation

struct DefaultRankActivitiesUseCase: RankActivitiesUseCase {

    func execute(forecast: WeatherForecast) -> [ActivityRanking] {
        let scorers: [any ActivityScorer] = [
            SkiingScorer(),
            SurfingScorer(),
            OutdoorSightseeingScorer(),
            IndoorSightseeingScorer()
        ]

        let latitude = forecast.city.latitude
        let scored = scorers.map { scorer -> (ActivityType, Double, [DailyForecast], String) in
            let (score, bestDays, rationale) = scorer.score(forecast.daily, latitude: latitude)
            return (scorer.activityType, score, bestDays, rationale)
        }

        return scored.sorted { $0.1 > $1.1 }.enumerated().map { index, item in
            ActivityRanking(
                activity: item.0,
                score: item.1,
                rank: index + 1,
                bestDays: item.2,
                rationale: item.3
            )
        }
    }
}

// MARK: - Scorer Protocol

protocol ActivityScorer: Sendable {
    var activityType: ActivityType { get }
    func score(_ days: [DailyForecast], latitude: Double) -> (score: Double, bestDays: [DailyForecast], rationale: String)
}

// MARK: - Skiing Scorer

// Uses town-level forecast. Open-Meteo doesn't provide mountain-elevation data.
// Night temperature (minTemp) is the primary cold proxy — ski resorts sit ~800–2000m
// above the reported town, making them ~5–13°C colder.
struct SkiingScorer: ActivityScorer {
    let activityType: ActivityType = .skiing

    func score(_ days: [DailyForecast], latitude: Double) -> (score: Double, bestDays: [DailyForecast], rationale: String) {
        guard !days.isEmpty else { return (0, [], "No forecast data available") }

        let calendar = Calendar.current
        let month = calendar.component(.month, from: days[0].date)
        let inSouthernHemisphere = latitude < -20
        let inSkiSeason: Bool
        if inSouthernHemisphere {
            inSkiSeason = (6...9).contains(month)
        } else {
            inSkiSeason = month >= 11 || month <= 3
        }
        let seasonMultiplier = inSkiSeason ? 1.0 : 0.5

        let snowCodes: Set<WMOWeatherCode> = [.lightSnow, .moderateSnow, .heavySnow,
                                               .snowGrains, .slightSnowShowers, .heavySnowShowers]

        let scoredDays = days.map { day -> (day: DailyForecast, score: Double) in
            var s = 0.0
            if day.weatherCode.isSevere { return (day, 0.0) }
            s += min(day.snowfallSum / 8.0, 1.0) * 0.40
            let minTemp = day.minTemperatureCelsius
            if minTemp <= 0 { s += 0.35 } else if minTemp <= 10 { s += 0.35 * (10.0 - minTemp) / 10.0 }
            if day.weatherCode.isClear && day.maxTemperatureCelsius <= 12 { s += 0.12 }
            if snowCodes.contains(day.weatherCode) { s += 0.18 }
            if day.windgusts > 60 { s -= 0.15 }
            return (day, max(0, min(1, s)) * seasonMultiplier)
        }

        let avgScore = scoredDays.map(\.score).reduce(0, +) / Double(scoredDays.count)
        let bestDays = scoredDays.filter { $0.score > 0 }.sorted { $0.day.date < $1.day.date }.map(\.day)

        // Rationale: one sentence describing what the forecast actually shows
        let snowDays = days.filter { snowCodes.contains($0.weatherCode) }.count
        let totalSnowfall = days.reduce(0.0) { $0 + $1.snowfallSum }
        let avgMinTemp = days.map(\.minTemperatureCelsius).reduce(0, +) / Double(days.count)
        let severeDays = days.filter { $0.weatherCode.isSevere }.count

        let rationale: String
        if severeDays == days.count {
            rationale = "Severe weather all week — mountain conditions unsafe"
        } else if !inSkiSeason {
            rationale = inSouthernHemisphere
                ? "Southern hemisphere summer — not ski season"
                : "Northern hemisphere summer — not ski season"
        } else if snowDays > 0 && totalSnowfall >= 5 {
            rationale = "\(snowDays) snowy day\(snowDays > 1 ? "s" : "") with \(Int(totalSnowfall.rounded()))cm forecast — fresh powder likely"
        } else if avgMinTemp <= 0 {
            rationale = "Nights at \(Int(avgMinTemp.rounded()))°C — mountain slopes well below freezing"
        } else if avgMinTemp <= 4 {
            rationale = "Cold nights (\(Int(avgMinTemp.rounded()))°C) with \(snowDays > 0 ? "some" : "no") snowfall — existing pack likely"
        } else {
            rationale = "Nights averaging \(Int(avgMinTemp.rounded()))°C — too warm for reliable mountain snow"
        }

        return (avgScore, bestDays, rationale)
    }
}

// MARK: - Surfing Scorer

// Good surfing: wind 15–35 km/h, warm temps, minimal precipitation, no severe weather.
struct SurfingScorer: ActivityScorer {
    let activityType: ActivityType = .surfing

    func score(_ days: [DailyForecast], latitude: Double) -> (score: Double, bestDays: [DailyForecast], rationale: String) {
        guard !days.isEmpty else { return (0, [], "No forecast data available") }

        let scoredDays = days.map { day -> (day: DailyForecast, score: Double) in
            var s = 0.0
            if day.weatherCode.isSevere { return (day, 0.0) }
            let wind = day.windspeedMax
            if wind >= 15 && wind <= 35 { s += 0.4 }
            else if wind < 15 { s += 0.4 * (wind / 15.0) }
            else { s += max(0, 0.4 - (wind - 35) * 0.01) }
            if day.maxTemperatureCelsius >= 16 { s += 0.3 }
            else if day.maxTemperatureCelsius >= 10 { s += 0.3 * (day.maxTemperatureCelsius - 10) / 6.0 }
            let rainPenalty = min(0.3, day.precipitationSum / 5.0 * 0.1)
            s += max(0, 0.3 - rainPenalty)
            if day.snowfallSum > 0 { s -= 0.2 }
            return (day, max(0, min(1, s)))
        }

        let avgScore = scoredDays.map(\.score).reduce(0, +) / Double(scoredDays.count)
        let bestDays = scoredDays.filter { $0.score > 0 }.sorted { $0.day.date < $1.day.date }.map(\.day)

        // Rationale: what does the wind and temperature actually look like?
        let avgWind = days.map(\.windspeedMax).reduce(0, +) / Double(days.count)
        let avgTemp = days.map(\.maxTemperatureCelsius).reduce(0, +) / Double(days.count)
        let goodWindDays = days.filter { $0.windspeedMax >= 15 && $0.windspeedMax <= 35 }.count
        let severeDays = days.filter { $0.weatherCode.isSevere }.count

        let rationale: String
        if severeDays >= days.count / 2 {
            rationale = "Stormy conditions — too dangerous for surfing this week"
        } else if avgTemp < 10 {
            rationale = "Water too cold at \(Int(avgTemp.rounded()))°C — uncomfortable without a drysuit"
        } else if goodWindDays == 0 {
            rationale = avgWind < 15
                ? "Wind too light (\(Int(avgWind.rounded())) km/h avg) — not enough swell"
                : "Wind too strong (\(Int(avgWind.rounded())) km/h avg) — choppy and unsafe"
        } else {
            rationale = "\(goodWindDays) of \(days.count) days with surf-friendly wind, \(Int(avgTemp.rounded()))°C"
        }

        return (avgScore, bestDays, rationale)
    }
}

// MARK: - Outdoor Sightseeing Scorer

// Good outdoor: clear/partly cloudy, temp 10–28°C, low precipitation.
struct OutdoorSightseeingScorer: ActivityScorer {
    let activityType: ActivityType = .outdoorSightseeing

    func score(_ days: [DailyForecast], latitude: Double) -> (score: Double, bestDays: [DailyForecast], rationale: String) {
        guard !days.isEmpty else { return (0, [], "No forecast data available") }

        let scoredDays = days.map { day -> (day: DailyForecast, score: Double) in
            var s = 0.0
            if day.weatherCode.isSevere { return (day, 0.0) }
            if day.weatherCode.isClear { s += 0.35 } else if day.precipitationSum < 1 { s += 0.15 }
            let temp = day.maxTemperatureCelsius
            if temp >= 18 && temp <= 24 { s += 0.35 }
            else if temp >= 10 && temp < 18 { s += 0.35 * (temp - 10) / 8.0 }
            else if temp > 24 && temp <= 32 { s += 0.35 * (32.0 - temp) / 8.0 }
            s += max(0, 0.2 - day.precipitationSum * 0.04)
            s += min(0.1, (day.sunshineDuration / 3600.0) / 80.0)
            return (day, max(0, min(1, s)))
        }

        let avgScore = scoredDays.map(\.score).reduce(0, +) / Double(scoredDays.count)
        let bestDays = scoredDays.filter { $0.score > 0 }.sorted { $0.day.date < $1.day.date }.map(\.day)

        // Rationale: describe the actual conditions in plain language
        let clearDays = days.filter { $0.weatherCode.isClear }.count
        let avgTemp = days.map(\.maxTemperatureCelsius).reduce(0, +) / Double(days.count)
        let rainyDays = days.filter { $0.precipitationSum > 5 }.count
        let severeDays = days.filter { $0.weatherCode.isSevere }.count

        let rationale: String
        if severeDays >= days.count / 2 {
            rationale = "Severe weather dominates the week — not safe to be outdoors"
        } else if avgTemp > 35 {
            rationale = "Extreme heat (\(Int(avgTemp.rounded()))°C) — limit outdoor exposure"
        } else if avgTemp < 5 {
            rationale = "Very cold (\(Int(avgTemp.rounded()))°C) — dress warmly for outdoor activities"
        } else if clearDays >= days.count - 1 {
            rationale = "Mostly clear skies all week at \(Int(avgTemp.rounded()))°C — great for exploring"
        } else if clearDays == 0 && rainyDays >= days.count / 2 {
            rationale = "Wet week with \(rainyDays) rainy days — outdoor plans may need adjustment"
        } else {
            rationale = "\(clearDays) clear day\(clearDays != 1 ? "s" : ""), \(rainyDays) rainy — mixed week at \(Int(avgTemp.rounded()))°C"
        }

        return (avgScore, bestDays, rationale)
    }
}

// MARK: - Indoor Sightseeing Scorer

// Score is complementary to outdoor — when outdoor is poor, indoor is more appealing.
// Best days for indoor are the days where per-day outdoor scores are lowest.
struct IndoorSightseeingScorer: ActivityScorer {
    let activityType: ActivityType = .indoorSightseeing

    func score(_ days: [DailyForecast], latitude: Double) -> (score: Double, bestDays: [DailyForecast], rationale: String) {
        guard !days.isEmpty else { return (0, [], "No forecast data available") }

        let outdoorScorer = OutdoorSightseeingScorer()
        let (outdoorScore, _, _) = outdoorScorer.score(days, latitude: latitude)

        // Indoor is always viable — base of 0.4, boosted when outdoor is poor.
        let score = min(1.0, 0.4 + (1.0 - outdoorScore) * 0.6 * 0.5)

        // Per-day outdoor score to find the worst outdoor days (= best indoor days)
        let perDayOutdoor = days.map { day -> (day: DailyForecast, outdoorScore: Double) in
            var s = 0.0
            if !day.weatherCode.isSevere {
                if day.weatherCode.isClear { s += 0.35 } else if day.precipitationSum < 1 { s += 0.15 }
                let temp = day.maxTemperatureCelsius
                if temp >= 18 && temp <= 24 { s += 0.35 }
                else if temp >= 10 && temp < 18 { s += 0.35 * (temp - 10) / 8.0 }
                else if temp > 24 && temp <= 32 { s += 0.35 * (32.0 - temp) / 8.0 }
                s += max(0, 0.2 - day.precipitationSum * 0.04)
                s += min(0.1, (day.sunshineDuration / 3600.0) / 80.0)
            }
            return (day, max(0, min(1, s)))
        }

        // Worst outdoor days first, then restore chronological order
        let bestDays = perDayOutdoor
            .sorted { $0.outdoorScore < $1.outdoorScore }
            .map(\.day)
            .sorted { $0.date < $1.date }

        // Rationale: what makes indoor the right call on these days?
        let rainyDays = days.filter { $0.precipitationSum > 5 }.count
        let severeDays = days.filter { $0.weatherCode.isSevere }.count
        let avgTemp = days.map(\.maxTemperatureCelsius).reduce(0, +) / Double(days.count)
        let clearDays = days.filter { $0.weatherCode.isClear }.count

        let rationale: String
        if severeDays >= days.count / 2 {
            rationale = "Stormy week — museums, galleries and cafés are the safe choice"
        } else if rainyDays >= days.count / 2 {
            rationale = "\(rainyDays) rainy days this week — plenty of reason to explore indoors"
        } else if avgTemp > 35 {
            rationale = "Extreme heat outside — air-conditioned venues are a welcome escape"
        } else if clearDays >= days.count - 1 {
            rationale = "Mostly sunny week — but indoor sites are always worth a visit"
        } else {
            rationale = "Mixed conditions — good balance of indoor and outdoor options"
        }

        return (score, bestDays, rationale)
    }
}
