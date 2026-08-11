import Foundation

enum AppError: LocalizedError, Equatable {
    case networkUnavailable
    case cityNotFound
    case forecastUnavailable
    case invalidResponse
    case decodingFailed(String)
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .networkUnavailable: return String(localized: "error_network_unavailable")
        case .cityNotFound: return String(localized: "error_city_not_found")
        case .forecastUnavailable: return String(localized: "error_forecast_unavailable")
        case .invalidResponse: return String(localized: "error_invalid_response")
        case .decodingFailed: return String(localized: "error_invalid_response")
        case .unknown: return String(localized: "error_generic_title")
        }
    }

    var recoverySuggestion: String? {
        switch self {
        case .networkUnavailable: return String(localized: "error_recovery_network")
        case .cityNotFound: return String(localized: "error_recovery_city")
        default: return String(localized: "error_recovery_generic")
        }
    }
}
