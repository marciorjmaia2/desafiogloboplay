//
//  CreditsResponse.swift
//  DesafioGloboplay
//
//  Created by marcio.maia on 30/09/25.
//

import Foundation

struct CreditsResponse: Decodable {
    let cast: [Cast]
    let crew: [Crew]
}

