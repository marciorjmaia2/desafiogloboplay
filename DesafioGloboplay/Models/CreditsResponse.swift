import Foundation

struct CreditsResponse: Decodable {
    let cast: [Cast]
    let crew: [Crew]
}

