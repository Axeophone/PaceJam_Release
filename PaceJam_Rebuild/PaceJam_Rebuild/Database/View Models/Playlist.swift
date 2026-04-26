//
//  Playlist.swift
//  PaceJam_Rebuild
//
//  Created by Ryan Alford on 3/23/26.
//

import Foundation

struct Playlist: Identifiable, Codable {
    let playlistID: Int?
    let playlistName: String
    let playlistLength: String?      // Number of tracks as string
    let description: String?
    let hrefPlaylist: String?        // Spotify web URL
    let spotifyPlaylistID: String    // Spotify's unique ID
    let spotifyAccountID: Int
    
    var id: Int { playlistID ?? 0 }
    
    // MARK: - Computed Properties
    
    /// Convert playlist length to Int
    var trackCount: Int? {
        guard let length = playlistLength else { return nil }
        return Int(length)
    }
    
    /// Get Spotify web URL
    var webURL: URL? {
        guard let href = hrefPlaylist else { return nil }
        return URL(string: href)
    }
    
    // MARK: - Initializers
    
    init(playlistID: Int? = nil,
         playlistName: String,
         playlistLength: String? = nil,
         description: String? = nil,
         hrefPlaylist: String? = nil,
         spotifyPlaylistID: String,
         spotifyAccountID: Int) {
        self.playlistID = playlistID
        self.playlistName = playlistName
        self.playlistLength = playlistLength
        self.description = description
        self.hrefPlaylist = hrefPlaylist
        self.spotifyPlaylistID = spotifyPlaylistID
        self.spotifyAccountID = spotifyAccountID
    }
    
    /// Create from Spotify API response
    static func from(_ item: SpotifyPlaylistItem, accountID: Int) -> Playlist {
        // Get cover image URL from first image
        let coverURL = item.images?.first?.url
        
        return Playlist(
            playlistID: nil,
            playlistName: item.name,
            playlistLength: "\(item.tracks.total)",
            description: nil, // Spotify API doesn't return description in /me/playlists
            hrefPlaylist: coverURL, // Store cover image URL in hrefPlaylist
            spotifyPlaylistID: item.id,
            spotifyAccountID: accountID
        )
    }
    
    /// Convert to SpotifyPlaylistItem for UI compatibility
    func toSpotifyPlaylistItem(ownerName: String? = nil) -> SpotifyPlaylistItem {
        let image = hrefPlaylist.map { url in
            SpotifyPlaylistImage(url: url, width: nil, height: nil)
        }
        
        return SpotifyPlaylistItem(
            id: spotifyPlaylistID,
            name: playlistName,
            images: image.map { [$0] },
            owner: PlaylistOwner(display_name: ownerName),
            tracks: PlaylistTracksInfo(total: trackCount ?? 0)
        )
    }
}
