//
//  SpotifyPlaylistManager.swift
//  PaceJam_Rebuild
//
//  Fetches the user's Spotify playlists for music source selection.
//

import Foundation

// MARK: - Models

struct SpotifyPlaylistItem: Codable, Identifiable {
    let id: String
    let name: String
    let images: [SpotifyPlaylistImage]?
    let owner: PlaylistOwner
    let tracks: PlaylistTracksInfo

    var coverURL: URL? {
        images?.first.flatMap { URL(string: $0.url) }
    }
}

struct SpotifyPlaylistImage: Codable {
    let url: String
    let width: Int?
    let height: Int?
}

struct PlaylistOwner: Codable {
    let display_name: String?
}

struct PlaylistTracksInfo: Codable {
    let total: Int
}

struct PlaylistsAPIResponse: Codable {
    let items: [SpotifyPlaylistItem]
}

// MARK: - Manager

@MainActor
final class SpotifyPlaylistManager: ObservableObject {
    static let shared = SpotifyPlaylistManager()

    @Published var playlists: [SpotifyPlaylistItem] = []
    @Published var isLoading = false
    
    private let databaseManager = DatabaseManager.shared
    private var currentAccountID: Int?

    private init() {}
    
    // MARK: - Setup
    
    /// Set the active Spotify account (call after login)
    func setActiveAccount(_ accountID: Int) {
        self.currentAccountID = accountID
        loadPlaylistsFromCache()
    }
    
    // MARK: - Cache Management
    
    /// Load playlists from database cache
    func loadPlaylistsFromCache() {
        guard let accountID = currentAccountID else {
            print("⚠️ No active Spotify account set for playlists")
            playlists = []
            return
        }
        
        let cachedPlaylists = databaseManager.getPlaylists(forAccountID: accountID)
        
        // Convert database Playlist to SpotifyPlaylistItem for UI compatibility
        playlists = cachedPlaylists.map { playlist in
            playlist.toSpotifyPlaylistItem(ownerName: nil)
        }
        
        print("✅ Loaded \(playlists.count) playlists from cache")
    }
    
    /// Fetch playlists from Spotify API and cache them
    func fetchPlaylists(forceRefresh: Bool = false) async {
        guard let accountID = currentAccountID else {
            print("⚠️ No active Spotify account set")
            return
        }
        
        // If we have cached playlists and not forcing refresh, use cache
        if !forceRefresh && !playlists.isEmpty {
            print("✅ Using cached playlists (\(playlists.count) items)")
            return
        }
        
        guard let accessToken = TokenStore.shared.accessToken else {
            print("⚠️ No access token for playlist fetch")
            return
        }
        guard let url = URL(string: "https://api.spotify.com/v1/me/playlists?limit=50") else { return }

        isLoading = true
        defer { isLoading = false }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                let code = (response as? HTTPURLResponse)?.statusCode ?? -1
                print("❌ Playlist fetch failed, status: \(code)")
                return
            }
            let decoded = try JSONDecoder().decode(PlaylistsAPIResponse.self, from: data)
            playlists = decoded.items
            
            // Cache to database
            let cachedCount = databaseManager.cachePlaylists(decoded.items, forAccountID: accountID)
            print("✅ Fetched \(decoded.items.count) playlists from Spotify, cached \(cachedCount)")
        } catch {
            print("❌ Error fetching playlists:", error)
        }
    }
    
    /// Refresh playlists from Spotify (forces API call)
    func refreshPlaylists() async {
        await fetchPlaylists(forceRefresh: true)
    }
    
    // MARK: - Playlist Track Fetching
    
    /// Fetch all tracks for a specific playlist and cache them
    func fetchPlaylistTracks(playlistID: String) async -> [PlaylistTrack] {
        guard let accountID = currentAccountID else {
            print("⚠️ No active Spotify account set")
            return []
        }
        
        guard let accessToken = TokenStore.shared.accessToken else {
            print("⚠️ No access token for playlist track fetch")
            return []
        }
        
        // Spotify API endpoint for playlist tracks
        guard let url = URL(string: "https://api.spotify.com/v1/playlists/\(playlistID)/tracks?limit=100") else {
            print("❌ Invalid playlist ID: \(playlistID)")
            return []
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                let code = (response as? HTTPURLResponse)?.statusCode ?? -1
                print("❌ Playlist tracks fetch failed, status: \(code)")
                return []
            }
            
            let decoded = try JSONDecoder().decode(PlaylistTracksResponse.self, from: data)
            let tracks = decoded.items.compactMap { $0.track }
            
            print("✅ Fetched \(tracks.count) tracks from playlist \(playlistID)")
            
            // Cache tracks to database
            await cachePlaylistTracksToDatabase(playlistID: playlistID, tracks: tracks, accountID: accountID)
            
            return tracks
            
        } catch {
            print("❌ Error fetching playlist tracks:", error)
            return []
        }
    }
    
    /// Cache playlist tracks to database (songs table + playlists_has_songs junction)
    private func cachePlaylistTracksToDatabase(playlistID: String, tracks: [PlaylistTrack], accountID: Int) async {
        // Get the internal playlist database ID
        guard let playlist = databaseManager.getPlaylist(bySpotifyID: playlistID, forAccountID: accountID),
              let internalPlaylistID = playlist.playlistID else {
            print("⚠️ Playlist not found in database: \(playlistID)")
            return
        }
        
        var savedCount = 0
        
        for track in tracks {
            // Convert to Song struct
            let song = Song(
                songID: nil,
                spotifyURL: "spotify:track:\(track.id)", // Construct Spotify URI
                spotifySongID: track.id,
                title: track.name,
                genre: nil, // Will be analyzed later
                artist: track.artists.map { $0.name }.joined(separator: ", "),
                album: nil, // Not provided by playlist tracks endpoint
                bpm: nil, // Will be analyzed later
                spotifyAccountID: accountID
            )
            
            // Save song to database (or get existing)
            if let songID = databaseManager.insertSong(song) {
                // Link song to playlist via junction table
                if databaseManager.linkSongToPlaylist(songID: songID, playlistID: internalPlaylistID) {
                    savedCount += 1
                }
            }
        }
        
        print("✅ Cached \(savedCount)/\(tracks.count) tracks for playlist \(playlistID)")
    }
    
    /// Get songs for a playlist from database (for tempo-aware playback)
    func getSongsForPlaylist(_ playlistSpotifyID: String) -> [Song] {
        guard let accountID = currentAccountID else {
            print("⚠️ No active Spotify account set")
            return []
        }
        
        guard let playlist = databaseManager.getPlaylist(bySpotifyID: playlistSpotifyID, forAccountID: accountID),
              let playlistID = playlist.playlistID else {
            print("⚠️ Playlist not found: \(playlistSpotifyID)")
            return []
        }
        
        return databaseManager.getSongsForPlaylist(playlistID: playlistID)
    }
}

// MARK: - Playlist Tracks API Models

struct PlaylistTracksResponse: Codable {
    let items: [PlaylistTrackItem]
}

struct PlaylistTrackItem: Codable {
    let track: PlaylistTrack?
}

struct PlaylistTrack: Codable {
    let id: String
    let name: String
    let artists: [PlaylistArtist]
}

struct PlaylistArtist: Codable {
    let name: String
}

