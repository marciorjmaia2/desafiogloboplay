import Foundation

struct MovieDetailResponse: Decodable {
    let id: Int
    let title: String
    let overview: String
    let releaseDate: String?
    let genres: [Genre]
    let productionCountries: [ProductionCountry]

    enum CodingKeys: String, CodingKey {
        case id, title, overview, genres
        case releaseDate = "release_date"
        case productionCountries = "production_countries"
    }
}

