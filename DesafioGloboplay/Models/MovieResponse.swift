//
//  MovieResponse.swift
//  DesafioGloboplay
//
//  Created by marcio.maia on 29/09/25.
//

import Foundation

struct MovieResponse: Decodable {
    let page: Int
    let results: [Movie]
    let totalPages: Int

    enum CodingKeys: String, CodingKey {
        case page
        case results
        case totalPages = "total_pages"
    }
}
