import Foundation

protocol NetworkService: Sendable {
    func fetch<T: Decodable>(_ type: T.Type, from endpoint: APIEndpoint) async throws -> T
}

struct DefaultNetworkService: NetworkService {
    private let client: HTTPClient
    private let decoder: JSONDecoder

    init(client: HTTPClient = URLSession.shared) {
        self.client = client
        let d = JSONDecoder()
        self.decoder = d
    }

    func fetch<T: Decodable>(_ type: T.Type, from endpoint: APIEndpoint) async throws -> T {
        guard let url = endpoint.url else {
            throw AppError.invalidResponse
        }

        let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 30)

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await client.data(for: request)
        } catch is CancellationError {
            throw CancellationError()
        } catch let urlError as URLError where urlError.code == .cancelled {
            throw CancellationError()
        } catch {
            throw AppError.networkUnavailable
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AppError.invalidResponse
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            throw AppError.invalidResponse
        }

        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw AppError.decodingFailed(error.localizedDescription)
        }
    }
}
