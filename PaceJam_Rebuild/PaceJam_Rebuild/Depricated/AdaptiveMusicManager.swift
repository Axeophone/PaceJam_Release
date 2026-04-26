//
//  AdaptiveMusicSelector.swift
//  PaceJam_Rebuild
//
//  Created by Ryan Alford on 11/9/25.
//
//  NOW USES DATABASE-BACKED SONG QUERIES
//

import Foundation

@MainActor
class AdaptiveMusicSelector: ObservableObject {
    static let shared = AdaptiveMusicSelector()
    
    private let playbackManager = SpotifyPlaybackManager.shared
    private let workoutManager = WorkoutManager.shared
    private let cacheManager = UserLibraryCacheManager.shared
    
    @Published var lastMatchedTempo: Double?
    @Published var matchedTrack: Song?
    
    private init() {}
    
    /// Main function: Finds and plays a song from database matching user's current pace
    func matchMusicToPace() async {
        let currentPace = workoutManager.currentSPM
        guard currentPace > 0 else {
            print("⚠️ No valid pace data.")
            return
        }
        
        // 1️⃣ Check if library is loaded in cache
        if cacheManager.cachedTracks.isEmpty {
            cacheManager.loadCacheFromDatabase()
            
            // If still empty, suggest syncing from Spotify
            if cacheManager.cachedTracks.isEmpty {
                print("⚠️ No songs in database. Please sync Spotify library first.")
                return
            }
        }
        
        // 2️⃣ Query database for songs matching tempo (with optional genre filter)
        let candidates: [Song]
        
        if case .genre(let selectedGenre) = RunSetupState.shared.musicSource {
            // Query by tempo AND genre
            candidates = cacheManager.getSongsForTempoAndGenre(
                Double(currentPace),
                genre: selectedGenre,
                tolerance: 5.0
            )
            
            if candidates.isEmpty {
                print("⚠️ No \(selectedGenre) tracks at \(currentPace) BPM — trying without genre filter...")
                // Fallback: query without genre filter
                let tempoCandidates = cacheManager.getSongsForTempo(Double(currentPace), tolerance: 5.0)
                
                guard !tempoCandidates.isEmpty else {
                    print("⚠️ No tracks within ±5 BPM of current pace.")
                    return
                }
                
                // Pick from tempo-only results
                guard let selected = tempoCandidates.randomElement() else { return }
                await playSelectedSong(selected, targetPace: currentPace)
                return
            }
        } else {
            // Query by tempo only (Tempo Chooses mode)
            candidates = cacheManager.getSongsForTempo(Double(currentPace), tolerance: 5.0)
            
            guard !candidates.isEmpty else {
                print("⚠️ No tracks within ±5 BPM of current pace.")
                return
            }
        }
        
        // 3️⃣ Pick a random song from candidates
        guard let selected = candidates.randomElement() else { return }
        
        // 4️⃣ Play the selected track
        await playSelectedSong(selected, targetPace: currentPace)
    }
    
    /// Helper: Play the selected song and update published state
    private func playSelectedSong(_ song: Song, targetPace: Int) async {
        matchedTrack = song
        lastMatchedTempo = song.tempo
        
        // Play via Spotify
        await playbackManager.playTrack(id: song.spotifySongID)
        
        let bpmDisplay = song.tempo.map { String(format: "%.0f", $0) } ?? "?"
        print("🎵 Playing \(song.title) by \(song.artist) (\(bpmDisplay) BPM) | Target: \(targetPace) BPM")
    }
    
    /// Match music to a specific target BPM (for Target mode intervals)
    func matchMusicToTargetBPM(_ targetBPM: Int) async {
        print("🎯 Matching music to target BPM: \(targetBPM)")
        
        // Query database for songs at target BPM
        let candidates: [Song]
        
        if case .genre(let selectedGenre) = RunSetupState.shared.musicSource {
            candidates = cacheManager.getSongsForTempoAndGenre(
                Double(targetBPM),
                genre: selectedGenre,
                tolerance: 5.0
            )
            
            if candidates.isEmpty {
                // Fallback without genre
                let tempoCandidates = cacheManager.getSongsForTempo(Double(targetBPM), tolerance: 5.0)
                guard let selected = tempoCandidates.randomElement() else {
                    print("⚠️ No tracks found at \(targetBPM) BPM")
                    return
                }
                await playSelectedSong(selected, targetPace: targetBPM)
                return
            }
        } else {
            candidates = cacheManager.getSongsForTempo(Double(targetBPM), tolerance: 5.0)
            
            guard !candidates.isEmpty else {
                print("⚠️ No tracks found at \(targetBPM) BPM")
                return
            }
        }
        
        guard let selected = candidates.randomElement() else { return }
        await playSelectedSong(selected, targetPace: targetBPM)
    }
}
