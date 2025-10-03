//
//  Genre.swift
//  DesafioGloboplay
//
//  Created by marcio.maia on 30/09/25.
//

import Foundation

struct GenreResponse: Decodable {
    let genres: [Genre]
}

struct Genre: Decodable {
    let id: Int
    let name: String
}

