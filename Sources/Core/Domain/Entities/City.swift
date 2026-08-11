import Foundation

struct City: Identifiable, Equatable, Sendable, Hashable {
    let id: Int
    let name: String
    let country: String
    let countryCode: String
    let latitude: Double
    let longitude: Double
    let timezone: String
    let adminRegion: String?

    var displayName: String {
        if let region = adminRegion, !region.isEmpty {
            return "\(name), \(region)"
        }
        return "\(name), \(country)"
    }
}
