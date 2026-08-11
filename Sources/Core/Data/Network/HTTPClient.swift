import Foundation

protocol HTTPClient: Sendable {
    func data(for request: URLRequest) async throws -> (Data, URLResponse)
}

extension URLSession: HTTPClient {}

enum HTTPMethod: String {
    case get = "GET"
}

struct APIEndpoint {
    let baseURL: URL
    let path: String
    let queryItems: [URLQueryItem]

    var url: URL? {
        var components = URLComponents(url: baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: true)
        components?.queryItems = queryItems.isEmpty ? nil : queryItems
        return components?.url
    }
}

enum NetworkConstants {
    static let geocodingBase = URL(string: "https://geocoding-api.open-meteo.com/v1")!
    static let forecastBase = URL(string: "https://api.open-meteo.com/v1")!
}
