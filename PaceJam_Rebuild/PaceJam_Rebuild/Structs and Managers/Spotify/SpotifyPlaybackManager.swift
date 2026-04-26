//
//  SpotifyPlaybackManager.swift
//  PaceJam_Rebuild
//
//  Created by Ryan Alford on 10/13/25.
//

import Foundation
import Combine
import SpotifyiOS  // Add this import for SPTAppRemotePlayerState

@MainActor
final class SpotifyPlaybackManager: ObservableObject {
    static let shared = SpotifyPlaybackManager()
    
    @Published var currentTrack: String = "—"
    @Published var currentArtist: String = "—"
    @Published var isPlaying: Bool = false
    @Published var tempo: Double? = nil
    @Published var usingSDK: Bool = false
    @Published var playedTracks: [(name: String, artist: String, tempo: Double?)] = []

    private let spotifyRemote = SpotifyRemote.shared
    private var cancellables = Set<AnyCancellable>()
    
    // 🆕 Active polling for during runs
    private var pollingTimer: Timer?
    private var isActivelyPolling = false

    func recordTrackPlay(name: String, artist: String) {
        guard name != "—", !name.isEmpty else { return }
        if playedTracks.last?.name != name {
            playedTracks.append((name: name, artist: artist, tempo: tempo))
        }
    }

    func resetPlayHistory() {
        playedTracks.removeAll()
    }
    
    // MARK: - Active Polling (for runs)
    
    /// Start polling playback state every 3 seconds during active runs
    func startActivePolling() {
        guard !isActivelyPolling else { return }
        isActivelyPolling = true
        
        // Poll every 3 seconds to keep track info fresh
        pollingTimer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                await self?.refreshPlaybackState()
            }
        }
        
        print("🔄 Started active playback polling (every 3s)")
    }
    
    /// Stop polling when run ends
    func stopActivePolling() {
        pollingTimer?.invalidate()
        pollingTimer = nil
        isActivelyPolling = false
        print("⏸️ Stopped active playback polling")
    }
    
    private init() {
        setupSDKObserver()
    }
    
    // MARK: - SDK State Observer
    
    private func setupSDKObserver() {
        // Observe SDK player state changes via Combine
        spotifyRemote.$playerState
            .compactMap { $0 }
            .sink { [weak self] playerState in
                self?.updateFromSDKState(playerState)
            }
            .store(in: &cancellables)
    }
    
    private func updateFromSDKState(_ playerState: SPTAppRemotePlayerState) {
        currentTrack = playerState.track.name
        currentArtist = playerState.track.artist.name
        isPlaying = !playerState.isPaused
        usingSDK = spotifyRemote.isConnected
        
        // Fetch tempo for current track
        let trackURI = playerState.track.uri
        let trackID = trackURI.replacingOccurrences(of: "spotify:track:", with: "")
        Task {
            await fetchTempo(for: trackID)
        }
    }
    
    // MARK: - Playback Controls (Hybrid: SDK First, Web API Fallback)
    
    func play() async {
        if spotifyRemote.isConnected {
            // Use SDK
            spotifyRemote.play { [weak self] error in
                if error != nil {
                    // SDK failed, try Web API
                    Task { await self?.playViaWebAPI() }
                }
            }
            usingSDK = true
        } else {
            // Use Web API
            await playViaWebAPI()
            usingSDK = false
        }
    }
    
    func pause() async {
        if spotifyRemote.isConnected {
            // Use SDK
            spotifyRemote.pause { [weak self] error in
                if error != nil {
                    // SDK failed, try Web API
                    Task { await self?.pauseViaWebAPI() }
                }
            }
            usingSDK = true
        } else {
            // Use Web API
            await pauseViaWebAPI()
            usingSDK = false
        }
    }
    
    func nextTrack() async {
        if spotifyRemote.isConnected {
            // Use SDK
            spotifyRemote.skipNext { [weak self] error in
                if error != nil {
                    // SDK failed, try Web API
                    Task { await self?.nextTrackViaWebAPI() }
                }
            }
            usingSDK = true
        } else {
            // Use Web API
            await nextTrackViaWebAPI()
            usingSDK = false
        }
    }
    
    func previousTrack() async {
        if spotifyRemote.isConnected {
            // Use SDK
            spotifyRemote.skipPrevious { [weak self] error in
                if error != nil {
                    // SDK failed, try Web API
                    Task { await self?.previousTrackViaWebAPI() }
                }
            }
            usingSDK = true
        } else {
            // Use Web API
            await previousTrackViaWebAPI()
            usingSDK = false
        }
    }
    
    func playTrack(id: String) async {
        let uri = "spotify:track:\(id)"
        
        if spotifyRemote.isConnected {
            // Use SDK
            spotifyRemote.playTrack(uri: uri) { [weak self] error in
                if error != nil {
                    // SDK failed, try Web API
                    Task { await self?.playTrackViaWebAPI(id: id) }
                }
            }
            usingSDK = true
        } else {
            // Use Web API
            await playTrackViaWebAPI(id: id)
            usingSDK = false
        }
    }
    
    func playContext(uri: String) async {
        // Note: SpotifyiOS SDK doesn't have a direct playContext method
        // We'll use Web API for playing playlists/albums/contexts
        await playContextViaWebAPI(uri: uri)
        usingSDK = false
    }
    
    // MARK: - Playback State
    
    func refreshPlaybackState() async {
        if spotifyRemote.isConnected {
            // Use SDK
            spotifyRemote.refreshPlayerState { [weak self] state, error in
                if let state = state {
                    Task { @MainActor in
                        self?.currentTrack = state.track.name
                        self?.currentArtist = state.track.artist.name
                        self?.isPlaying = !state.isPaused
                        self?.usingSDK = true
                        
                        // Fetch tempo
                        let trackURI = state.track.uri
                        let trackID = trackURI.replacingOccurrences(of: "spotify:track:", with: "")
                        await self?.fetchTempo(for: trackID)
                    }
                } else {
                    // SDK failed, try Web API
                    Task { await self?.refreshPlaybackStateViaWebAPI() }
                }
            }
        } else {
            // Use Web API
            await refreshPlaybackStateViaWebAPI()
            usingSDK = false
        }
    }
    
    // MARK: - Web API Fallback Methods
    
    private func playViaWebAPI() async {
        // 🆕 Ensure there's an active device first
        await ensureActiveDevice()
        
        await sendPlaybackCommand(endpoint: "play", method: "PUT")
        await refreshPlaybackStateViaWebAPI()
    }
    
    private func pauseViaWebAPI() async {
        await sendPlaybackCommand(endpoint: "pause", method: "PUT")
        await refreshPlaybackStateViaWebAPI()
    }
    
    private func nextTrackViaWebAPI() async {
        await sendPlaybackCommand(endpoint: "next", method: "POST")
        await refreshPlaybackStateViaWebAPI()
    }
    
    private func previousTrackViaWebAPI() async {
        await sendPlaybackCommand(endpoint: "previous", method: "POST")
        await refreshPlaybackStateViaWebAPI()
    }
    
    private func playTrackViaWebAPI(id: String) async {
        // 🆕 Ensure there's an active device first
        let hasDevice = await ensureActiveDevice()
        guard hasDevice else {
            print("❌ Cannot play track - no active Spotify device. User must open Spotify app first.")
            return
        }
        
        guard let accessToken = TokenStore.shared.accessToken else {
            print("⚠️ No access token available.")
            return
        }

        guard let url = URL(string: "https://api.spotify.com/v1/me/player/play") else { return }

        let body: [String: Any] = [
            "uris": ["spotify:track:\(id)"]
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)

        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 204 {
                print("🎵 [Web API] Successfully started playback of track \(id)")
                
                // 🆕 Refresh playback state after starting track
                // Add small delay to let Spotify process the command
                try? await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds
                await refreshPlaybackStateViaWebAPI()
            } else {
                print("⚠️ [Web API] Playback command returned status:", (response as? HTTPURLResponse)?.statusCode ?? -1)
            }
        } catch {
            print("❌ [Web API] Error starting playback:", error)
        }
    }
    
    private func playContextViaWebAPI(uri: String) async {
        // 🆕 Ensure there's an active device first
        let hasDevice = await ensureActiveDevice()
        guard hasDevice else {
            print("❌ Cannot play context - no active Spotify device. User must open Spotify app first.")
            return
        }
        
        guard let accessToken = TokenStore.shared.accessToken else {
            print("⚠️ No access token available.")
            return
        }

        guard let url = URL(string: "https://api.spotify.com/v1/me/player/play") else { return }

        let body: [String: Any] = [
            "context_uri": uri
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)

        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 204 {
                print("🎵 [Web API] Successfully started playback of context \(uri)")
                
                // 🆕 Refresh playback state after starting context
                // Add small delay to let Spotify process the command
                try? await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds
                await refreshPlaybackStateViaWebAPI()
            } else {
                print("⚠️ [Web API] Context playback returned status:", (response as? HTTPURLResponse)?.statusCode ?? -1)
            }
        } catch {
            print("❌ [Web API] Error starting context playback:", error)
        }
    }
    
    private func refreshPlaybackStateViaWebAPI() async {
        guard let accessToken = TokenStore.shared.accessToken else {
            print("⚠️ No access token found.")
            return
        }
        guard let url = URL(string: "https://api.spotify.com/v1/me/player") else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.addValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                print("⚠️ [Web API] Failed to fetch playback state.")
                return
            }
            let playerState = try JSONDecoder().decode(SpotifyPlayerState.self, from: data)
            
            // Update UI state
            currentTrack = playerState.item?.name ?? "—"
            currentArtist = playerState.item?.artists.first?.name ?? "—"
            isPlaying = playerState.is_playing

            // Fetch tempo data for the current track
            if let trackURI = playerState.item?.uri {
                let trackID = trackURI.replacingOccurrences(of: "spotify:track:", with: "")
                await fetchTempo(for: trackID)
            }
        } catch {
            print("❌ [Web API] Error refreshing playback state: \(error)")
        }
    }

    // MARK: - Tempo Fetching
    
    private func fetchTempo(for trackID: String) async {
        guard let url = URL(string: "https://track-analysis.p.rapidapi.com/pktx/spotify/\(trackID)") else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.addValue("track-analysis.p.rapidapi.com", forHTTPHeaderField: "x-rapidapi-host")
        request.addValue(Secrets.rapidAPIKey, forHTTPHeaderField: "x-rapidapi-key") 
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                print("⚠️ Failed to fetch tempo for track \(trackID).")
                return
            }
            
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let tempo = json["tempo"] as? Double {
                self.tempo = tempo
                print("🎵 Fetched tempo: \(tempo) BPM")
            } else {
                print("⚠️ Could not parse tempo data.")
            }
        } catch {
            print("❌ Error fetching tempo: \(error)")
        }
    }
    
    // MARK: - Helper
    
    private func sendPlaybackCommand(endpoint: String, method: String) async {
        guard let accessToken = TokenStore.shared.accessToken else {
            print("⚠️ No access token found.")
            return
        }
        guard let url = URL(string: "https://api.spotify.com/v1/me/player/\(endpoint)") else { return }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.addValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse,
                  (200...299).contains(httpResponse.statusCode) else {
                print("⚠️ [Web API] Playback command \(endpoint) failed.")
                return
            }
            print("✅ [Web API] Playback command \(endpoint) succeeded")
        } catch {
            print("❌ [Web API] Error sending playback command: \(error)")
        }
    }
    
    // MARK: - Device Management
    
    /// Get available Spotify devices
    private func getAvailableDevices() async -> [SpotifyDevice]? {
        guard let accessToken = TokenStore.shared.accessToken else {
            print("⚠️ No access token available.")
            return nil
        }
        
        guard let url = URL(string: "https://api.spotify.com/v1/me/player/devices") else { return nil }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                print("⚠️ Failed to fetch devices. Status:", (response as? HTTPURLResponse)?.statusCode ?? -1)
                return nil
            }
            
            let decoded = try JSONDecoder().decode(SpotifyDevicesResponse.self, from: data)
            return decoded.devices
        } catch {
            print("❌ Error fetching devices:", error)
            return nil
        }
    }
    
    /// Ensure there's an active device for playback
    /// Returns true if a device is ready, false if no devices available
    @discardableResult
    func ensureActiveDevice() async -> Bool {
        guard let devices = await getAvailableDevices() else {
            print("⚠️ Could not fetch devices")
            return false
        }
        
        guard !devices.isEmpty else {
            print("❌ No Spotify devices available. User must open Spotify app and start playing something first.")
            return false
        }
        
        // Check if there's already an active device
        if let activeDevice = devices.first(where: { $0.is_active }) {
            print("✅ Active device found: \(activeDevice.name) (\(activeDevice.type))")
            return true
        }
        
        // No active device - try to activate the first available one
        if let firstDevice = devices.first {
            print("🔄 Activating device: \(firstDevice.name)")
            let success = await transferPlayback(to: firstDevice.id)
            if success {
                print("✅ Device activated successfully")
                return true
            } else {
                print("⚠️ Failed to activate device")
                return false
            }
        }
        
        return false
    }
    
    /// Transfer playback to a specific device
    private func transferPlayback(to deviceID: String) async -> Bool {
        guard let accessToken = TokenStore.shared.accessToken else {
            print("⚠️ No access token available.")
            return false
        }
        
        guard let url = URL(string: "https://api.spotify.com/v1/me/player") else { return false }
        
        let body: [String: Any] = [
            "device_ids": [deviceID],
            "play": false // Don't start playing yet
        ]
        
        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 204 {
                return true
            } else {
                print("⚠️ Transfer playback failed with status:", (response as? HTTPURLResponse)?.statusCode ?? -1)
                return false
            }
        } catch {
            print("❌ Error transferring playback:", error)
            return false
        }
    }

    // MARK: - Fetch Saved Tracks

    /// Fetches the user's saved (liked) tracks from Spotify.
    /// Requires `user-library-read` scope.
    /// Returns an array of basic track info used by the cache builder.
    func getUserSavedTracks(limit: Int = 50) async -> [SpotifySavedTrack]? {
        guard let accessToken = TokenStore.shared.accessToken else {
            print("⚠️ No access token available.")
            return nil
        }
        let cappedLimit = min(limit, 50)
        guard let url = URL(string: "https://api.spotify.com/v1/me/tracks?limit=\(limit)") else { return nil }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                let status = (response as? HTTPURLResponse)?.statusCode ?? -1
                print("⚠️ Failed to fetch saved tracks. Status:", status)
                return nil
            }

            let decoded = try JSONDecoder().decode(SavedTracksResponse.self, from: data)
            return decoded.items.map { $0.track }
        } catch {
            print("❌ Error fetching saved tracks:", error)
            return nil
        }
    }
    
    
}



// MARK: - Spotify Player State Decoding
struct SpotifyPlayerState: Decodable {
    let is_playing: Bool
    let item: SpotifyTrack?
}

struct SpotifyTrack: Decodable {
    let name: String
    let uri: String
    let artists: [SpotifyArtist]
}

struct SpotifyArtist: Codable {
    let name: String
}

// MARK: - Saved Tracks Response Models

struct SavedTracksResponse: Codable {
    let items: [SavedTrackItem]
}

struct SavedTrackItem: Codable {
    let track: SpotifySavedTrack
}

struct SpotifySavedTrack: Codable, Identifiable {
    let id: String
    let name: String
    let artists: [SpotifyArtist]
    let uri: String?
}

// MARK: - Device Models

struct SpotifyDevicesResponse: Codable {
    let devices: [SpotifyDevice]
}

struct SpotifyDevice: Codable, Identifiable {
    let id: String
    let name: String
    let type: String
    let is_active: Bool
    let volume_percent: Int?
}

