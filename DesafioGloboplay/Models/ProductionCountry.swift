//
//  ProductionCountry.swift
//  DesafioGloboplay
//
//  Created by marcio.maia on 30/09/25.
//

import Foundation

struct ProductionCountry: Decodable {
    let code: String
    let name: String
    
    enum CodingKeys: String, CodingKey {
        case code = "iso_3166_1"
        case name
    }
}

