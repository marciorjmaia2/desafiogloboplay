import Foundation

struct ProductionCountry: Decodable {
    let code: String
    let name: String
    
    enum CodingKeys: String, CodingKey {
        case code = "iso_3166_1"
        case name
    }
}

