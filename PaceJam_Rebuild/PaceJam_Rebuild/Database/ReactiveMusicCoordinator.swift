//
//  ReactiveMusicCoordinator.swift
//  PaceJam_Rebuild
//
//  Created by Ryan Alford on 3/23/26.
//
//  Centralizes reactive music logic for all music sources
//

import Foundation

@MainActor
final class ReactiveMusicCoordinator: ObservableObject {
    static let shared = ReactiveMusicCoordinator()
    
    private let playbackManager = SpotifyPlaybackManager.shared
    private let workoutManager = WorkoutManager.shared
    private let setupState = RunSetupState.shared
    private let cacheManager = UserLibraryCacheManager.shared
    private let playlistManager = SpotifyPlaylistManager.shared
    
    @Published var isMatchingMusic = false
    @Published var lastMatchedBPM: Int?
    
    private var lastPlayedTrackID: String?
    private var recentlyPlayedTracks: Set<String> = []
    private let maxRecentTracks = 20 // Avoid repeating same songs
    
    // 🆕 Cooldown timer to prevent rapid song switching
    private var lastSwitchTime: Date?
    private let minimumSwitchInterval: TimeInterval = 30.0 // 30 seconds between switches
    
    private init() {}
    
    // MARK: - Public API
    
    /// Initialize music playback when run starts
    func startReactiveMusic() async {
        resetState()
        await selectAndPlayInitialTrack()
    }
    
    /// React to pace changes during run
    func reactToPaceChange(newPace: Int) async {
        // Only react in responsive mode or when tempo drives music
        guard shouldReactToPace else { return }
        
        // 🆕 Check cooldown timer - prevent rapid switching
        if let lastSwitch = lastSwitchTime {
            let timeSinceLastSwitch = Date().timeIntervalSince(lastSwitch)
            if timeSinceLastSwitch < minimumSwitchInterval {
                let remainingCooldown = Int(minimumSwitchInterval - timeSinceLastSwitch)
                print("⏱️ Song change cooldown: \(remainingCooldown)s remaining (pace: \(newPace) BPM)")
                return
            }
        }
        
        // Debounce: Only change music if pace changed significantly
        if let lastBPM = lastMatchedBPM {
            let bpmDifference = abs(newPace - lastBPM)
            if bpmDifference < 5 {
                return // Not enough change to warrant new song
            }
        }
        
        // Check if we're using a playlist
        if case .personalPlaylist = setupState.musicSource,
           let playlist = setupState.selectedPlaylist {
            await selectAndPlayTrackFromPlaylist(playlist.id, targetPace: newPace)
        } else {
            await selectAndPlayTrackForPace(newPace)
        }
    }
    
    /// React to workout interval changes (Target mode)
    func reactToIntervalChange(targetBPM: Int) async {
        print("🎯 Interval changed to \(targetBPM) BPM")
        
        // Check if we're using a playlist
        if case .personalPlaylist = setupState.musicSource,
           let playlist = setupState.selectedPlaylist {
            await selectAndPlayTrackFromPlaylist(playlist.id, targetPace: targetBPM)
        } else {
            await selectAndPlayTrackForPace(targetBPM)
        }
    }
    
    // MARK: - Private Helpers
    
    private var shouldReactToPace: Bool {
        switch setupState.musicSource {
        case .tempoChooses, .genre, .personalPlaylist:
            return true // All modes now support tempo matching
        case .none:
            return false // No music source selected
        }
    }
    
    private func resetState() {
        lastMatchedBPM = nil
        lastPlayedTrackID = nil
        recentlyPlayedTracks.removeAll()
        isMatchingMusic = false
        lastSwitchTime = nil // 🆕 Reset cooldown timer for new run
    }
    
    /// Select and play initial track when run starts
    private func selectAndPlayInitialTrack() async {
        switch setupState.musicSource {
        case .personalPlaylist:
            // 🆕 Start playlist context playback FIRST
            guard let playlist = setupState.selectedPlaylist else {
                print("⚠️ No playlist selected")
                return
            }
            
            print("🎵 Starting playlist: \(playlist.name)")
            
            // Fetch and cache playlist tracks if not already done
            let playlistSongs = playlistManager.getSongsForPlaylist(playlist.id)
            
            if playlistSongs.isEmpty {
                print("📥 Fetching tracks for playlist: \(playlist.name)")
                _ = await playlistManager.fetchPlaylistTracks(playlistID: playlist.id)
            }
            
            // Calculate initial pace
            let initialPace = calculateInitialPace()
            
            // Find a tempo-matched track from the playlist
            let matchedTrack = findBestMatchFromPlaylist(playlist.id, targetPace: initialPace)
            
            if let track = matchedTrack {
                // Construct Spotify playlist URI with starting position
                let playlistURI = "spotify:playlist:\(playlist.id)"
                
                // Start the playlist context so skip buttons work
                await playbackManager.playContext(uri: playlistURI)
                
                // Give Spotify a moment to start
                try? await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds
                
                // Now jump to the tempo-matched track within the playlist context
                print("🎯 Jumping to tempo-matched track: \(track.title) (\(track.tempo ?? 0) BPM)")
                await playbackManager.playTrack(id: track.spotifySongID)
                
                // Update tracking
                lastMatchedBPM = initialPace
                lastPlayedTrackID = track.spotifySongID
                lastSwitchTime = Date()
                recentlyPlayedTracks.insert(track.spotifySongID)
            } else {
                // No tempo match found, just play the playlist normally
                print("⚠️ No tempo match found, playing playlist from beginning")
                let playlistURI = "spotify:playlist:\(playlist.id)"
                await playbackManager.playContext(uri: playlistURI)
            }
            
        case .tempoChooses:
            // Use starting pace or current cadence
            let initialPace = calculateInitialPace()
            await selectAndPlayTrackForPace(initialPace)
            
        case .genre(let genreName):
            // Use starting pace with genre filter
            let initialPace = calculateInitialPace()
            await selectAndPlayTrackForPace(initialPace, genre: genreName)
            
        case .none:
            print("⚠️ No music source selected - skipping music playback")
            // Don't play anything if no music source selected
        }
    }
    
    /// Calculate initial pace from setup or current cadence
    private func calculateInitialPace() -> Int {
        // Target Mode: Use first segment's target BPM
        if setupState.mode == .target,
           let workout = setupState.selectedWorkout,
           let firstSegment = workout.segments.first {
            print("🎯 Using target mode initial BPM: \(firstSegment.intensity.targetBPM)")
            return firstSegment.intensity.targetBPM
        }
        
        // Try current cadence first
        if workoutManager.currentSPM > 0 {
            return workoutManager.currentSPM
        }
        
        // Fall back to starting pace from setup
        // Convert min/mile pace to approximate SPM (steps per minute)
        // Typical relationship: ~180 SPM ≈ 8:00/mile, ~160 SPM ≈ 10:00/mile
        let totalSecondsPerMile = (setupState.startingPaceMinutes * 60) + setupState.startingPaceSeconds
        
        // Rough approximation: SPM ≈ 180 - ((pace_seconds - 480) / 20)
        // This maps 8:00 → 180 SPM, 10:00 → 174 SPM, 12:00 → 168 SPM
        let estimatedSPM = max(140, min(200, 180 - ((totalSecondsPerMile - 480) / 20)))
        
        return estimatedSPM
    }
    
    /// 🆕 Select and play track from playlist filtered by tempo
    private func selectAndPlayTrackFromPlaylist(_ playlistSpotifyID: String, targetPace: Int) async {
        isMatchingMusic = true
        defer { isMatchingMusic = false }
        
        // Find best match
        guard let selectedSong = findBestMatchFromPlaylist(playlistSpotifyID, targetPace: targetPace) else {
            print("⚠️ No suitable track found in playlist")
            return
        }
        
        // Play the track (this will work within the existing playlist context)
        await playTrack(selectedSong, targetPace: targetPace)
    }
    
    /// Find the best tempo-matched track from a playlist
    private func findBestMatchFromPlaylist(_ playlistSpotifyID: String, targetPace: Int) -> Song? {
        // Get playlist songs from database
        let playlistSongs = playlistManager.getSongsForPlaylist(playlistSpotifyID)
        
        guard !playlistSongs.isEmpty else {
            print("⚠️ No songs cached for playlist")
            return nil
        }
        
        // Filter by tempo (±5 BPM tolerance)
        let tolerance: Double = 5.0
        var candidates = playlistSongs.filter { song in
            guard let tempo = song.tempo else { return false }
            return abs(tempo - Double(targetPace)) <= tolerance
        }
        
        // If no matches with strict tolerance, widen it
        if candidates.isEmpty {
            let widerTolerance: Double = 10.0
            candidates = playlistSongs.filter { song in
                guard let tempo = song.tempo else { return false }
                return abs(tempo - Double(targetPace)) <= widerTolerance
            }
            
            if candidates.isEmpty {
                print("⚠️ No songs in playlist match \(targetPace) BPM (even with ±10 BPM tolerance)")
                // Fall back to any song with tempo data
                let anySongWithTempo = playlistSongs.filter { $0.tempo != nil }
                if let fallbackSong = anySongWithTempo.randomElement() {
                    print("🎵 Using random song from playlist (no tempo match)")
                    return fallbackSong
                }
                return nil
            }
        }
        
        // Filter out recently played tracks
        let availableCandidates = candidates.filter { song in
            !recentlyPlayedTracks.contains(song.spotifySongID)
        }
        
        // If all were recently played, use any candidate
        let finalPool = availableCandidates.isEmpty ? candidates : availableCandidates
        
        // Select random track
        return finalPool.randomElement()
    }
    
    /// Select and play track matching given pace
    private func selectAndPlayTrackForPace(_ targetPace: Int, genre: String? = nil) async {
        isMatchingMusic = true
        defer { isMatchingMusic = false }
        
        // Ensure library is loaded
        if cacheManager.cachedTracks.isEmpty {
            cacheManager.loadCacheFromDatabase()
            
            if cacheManager.cachedTracks.isEmpty {
                print("⚠️ No songs in library. Cannot match music to pace.")
                return
            }
        }
        
        // Query database for matching songs
        let candidates: [Song]
        
        if let genre = genre {
            candidates = cacheManager.getSongsForTempoAndGenre(
                Double(targetPace),
                genre: genre,
                tolerance: 5.0
            )
            
            // If no matches with genre, try without genre filter
            if candidates.isEmpty {
                print("⚠️ No \(genre) tracks at \(targetPace) BPM, trying all genres...")
                return await selectAndPlayTrackForPace(targetPace, genre: nil)
            }
        } else {
            candidates = cacheManager.getSongsForTempo(
                Double(targetPace),
                tolerance: 5.0
            )
        }
        
        // Filter out recently played tracks to add variety
        let availableCandidates = candidates.filter { song in
            !recentlyPlayedTracks.contains(song.spotifySongID)
        }
        
        // If all candidates were recently played, clear the history
        let songsToChooseFrom = availableCandidates.isEmpty ? candidates : availableCandidates
        
        guard !songsToChooseFrom.isEmpty else {
            print("⚠️ No tracks found at \(targetPace) BPM")
            return
        }
        
        // Select random track from candidates
        guard let selectedSong = songsToChooseFrom.randomElement() else { return }
        
        // Play the track
        await playTrack(selectedSong, targetPace: targetPace)
    }
    
    /// Play selected track and update state
    private func playTrack(_ song: Song, targetPace: Int) async {
        // Play via Spotify
        await playbackManager.playTrack(id: song.spotifySongID)
        
        // Update state
        lastMatchedBPM = targetPace
        lastPlayedTrackID = song.spotifySongID
        lastSwitchTime = Date() // 🆕 Record when we switched songs
        
        // Add to recently played (with limit)
        recentlyPlayedTracks.insert(song.spotifySongID)
        if recentlyPlayedTracks.count > maxRecentTracks {
            // Remove oldest (this is a set, so just remove random element)
            recentlyPlayedTracks.removeFirst()
        }
        
        // Log
        let bpmDisplay = song.tempo.map { String(format: "%.0f", $0) } ?? "?"
        let genreDisplay = song.genre.map { " [\($0)]" } ?? ""
        print("🎵 Playing: \(song.title) by \(song.artist) (\(bpmDisplay) BPM)\(genreDisplay) | Target: \(targetPace) BPM")
    }
}

