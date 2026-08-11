import Foundation

struct GeocodingResponseDTO: Decodable {
    let results: [CityDTO]?
}

struct CityDTO: Decodable {
    let id: Int
    let name: String
    let country: String?
    let countryCode: String?
    let latitude: Double
    let longitude: Double
    let timezone: String
    let admin1: String?

    enum CodingKeys: String, CodingKey {
        case id, name, country, latitude, longitude, timezone, admin1
        case countryCode = "country_code"
    }

    func toDomain() -> City {
        City(
            id: id,
            name: name,
            country: country ?? "",
            countryCode: countryCode ?? "",
            latitude: latitude,
            longitude: longitude,
            timezone: timezone,
            adminRegion: admin1
        )
    }
}
