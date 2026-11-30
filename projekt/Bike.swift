//   let bike = try? JSONDecoder().decode(Bike.self, from: jsonData)

import Foundation

// MARK: - Bike
struct Bike: Codable {
    let networks: [Network]

    enum CodingKeys: String, CodingKey {
        case networks = "networks"
    }
}

// MARK: - Network
struct Network: Codable {
    let id: String
    let name: String
    let location: Location

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case name = "name"
        case location = "location"
    }
}

// MARK: - Location
struct Location: Codable {
    let latitude: Double
    let longitude: Double
    let city: String
    let country: String

    enum CodingKeys: String, CodingKey {
        case latitude = "latitude"
        case longitude = "longitude"
        case city = "city"
        case country = "country"
    }
}
