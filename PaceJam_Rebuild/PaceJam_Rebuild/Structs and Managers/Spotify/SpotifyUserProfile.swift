//
//  SpotifyUserProfile.swift
//  PaceJam_Rebuild
//
//  Created by Ryan Alford on 10/13/25.
//

import Foundation

struct SpotifyUserProfile: Decodable {
    let display_name: String?
    let email: String?
    let id: String
    let images: [SpotifyImage]?
    let country: String?
    let product: String? // e.g. "premium"
    
    struct SpotifyImage: Decodable {
        let url: String
        let height: Int?
        let width: Int?
    }
}
