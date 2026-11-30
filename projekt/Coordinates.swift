//   let coordinates = try? JSONDecoder().decode(Coordinates.self, from: jsonData)

import Foundation

// MARK: - Coordinate
struct Coordinate: Codable {
    let lat: String
    let lon: String

    enum CodingKeys: String, CodingKey {
        case lat = "lat"
        case lon = "lon"
    }
}

typealias Coordinates = [Coordinate]