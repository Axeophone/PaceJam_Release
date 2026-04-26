//
//  SpotifyModels.swift
//  PaceJam_Rebuild
//
//  Created by Ryan Alford on 3/11/26.
//

import Foundation


struct SpotifyLibraryResponse: Codable {
    let items: [LibraryItem]
    let next: String?

    struct LibraryItem: Codable {
        let track: SpotifyLibraryTrack
    }
}

struct SpotifyLibraryTrack: Codable {
    let id: String
    let name: String
    let artists: [SpotifyLibraryArtist]
    let album: SpotifyLibraryAlbum
    let external_urls: SpotifyLibraryExternalURL
}

struct SpotifyLibraryArtist: Codable {
    let name: String
}

struct SpotifyLibraryAlbum: Codable {
    let name: String
}

struct SpotifyLibraryExternalURL: Codable {
    let spotify: String
}
