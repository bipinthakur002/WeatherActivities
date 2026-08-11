import Foundation

struct WeatherForecast: Equatable, Sendable {
    let city: City
    let daily: [DailyForecast]
}

struct DailyForecast: Equatable, Sendable {
    let date: Date
    let maxTemperatureCelsius: Double
    let minTemperatureCelsius: Double
    let precipitationSum: Double       // mm
    let snowfallSum: Double            // cm
    let windspeedMax: Double           // km/h
    let windgusts: Double              // km/h
    let weatherCode: WMOWeatherCode
    let uvIndexMax: Double
    let sunshineDuration: Double       // seconds
}

// WMO Weather Interpretation Codes (subset)
enum WMOWeatherCode: Int, Equatable, Sendable {
    case clearSky = 0
    case mainlyClear = 1
    case partlyCloudy = 2
    case overcast = 3
    case fog = 45
    case depositionRimeFog = 48
    case lightDrizzle = 51
    case moderateDrizzle = 53
    case denseDrizzle = 55
    case lightRain = 61
    case moderateRain = 63
    case heavyRain = 65
    case lightSnow = 71
    case moderateSnow = 73
    case heavySnow = 75
    case snowGrains = 77
    case slightRainShowers = 80
    case moderateRainShowers = 81
    case violentRainShowers = 82
    case slightSnowShowers = 85
    case heavySnowShowers = 86
    case thunderstorm = 95
    case thunderstormWithHail = 96
    case thunderstormWithHeavyHail = 99
    case unknown = -1

    init(rawValue: Int) {
        switch rawValue {
        case 0: self = .clearSky
        case 1: self = .mainlyClear
        case 2: self = .partlyCloudy
        case 3: self = .overcast
        case 45: self = .fog
        case 48: self = .depositionRimeFog
        case 51: self = .lightDrizzle
        case 53: self = .moderateDrizzle
        case 55: self = .denseDrizzle
        case 61: self = .lightRain
        case 63: self = .moderateRain
        case 65: self = .heavyRain
        case 71: self = .lightSnow
        case 73: self = .moderateSnow
        case 75: self = .heavySnow
        case 77: self = .snowGrains
        case 80: self = .slightRainShowers
        case 81: self = .moderateRainShowers
        case 82: self = .violentRainShowers
        case 85: self = .slightSnowShowers
        case 86: self = .heavySnowShowers
        case 95: self = .thunderstorm
        case 96: self = .thunderstormWithHail
        case 99: self = .thunderstormWithHeavyHail
        default: self = .unknown
        }
    }

    var isClear: Bool {
        switch self {
        case .clearSky, .mainlyClear, .partlyCloudy: return true
        default: return false
        }
    }

    var isSevere: Bool {
        switch self {
        case .thunderstorm, .thunderstormWithHail, .thunderstormWithHeavyHail,
             .violentRainShowers, .heavyRain: return true
        default: return false
        }
    }
}
