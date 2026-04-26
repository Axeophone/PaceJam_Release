//
//  UserLibraryCacheManager.swift
//  PaceJam_Rebuild
//
//  Created by Ryan Alford on 11/9/25.
//
//  NOW USES DATABASE AS PRIMARY STORAGE
//

import Foundation

@MainActor
class UserLibraryCacheManager: ObservableObject {
    static let shared = UserLibraryCacheManager()
    private init() {}
    
    private let databaseManager = DatabaseManager.shared
    private let trackAnalysis = TrackAnalysisManager.shared
    
    // In-memory cache for quick lookups during active runs
    @Published private(set) var cachedTracks: [Song] = []
    
    /// Current Spotify account ID (set after login)
    private var currentAccountID: Int?
    
    // MARK: - Public Setup
    
    /// Set the active Spotify account (call after login)
    func setActiveAccount(_ accountID: Int) {
        self.currentAccountID = accountID
        loadCacheFromDatabase()
    }
    
    /// Loads cached library data from database into memory
    func loadCacheFromDatabase() {
        guard let accountID = currentAccountID else {
            print("⚠️ No active Spotify account set")
            cachedTracks = []
            return
        }
        
        cachedTracks = databaseManager.getAllSongs(forAccountID: accountID)
        let stats = databaseManager.getSongAnalysisStats(forAccountID: accountID)
        
        print("✅ Loaded \(cachedTracks.count) songs from database")
        print("📊 Analysis: \(stats.analyzed)/\(stats.total) songs have BPM data")
    }
    
    // MARK: - Library Syncing
    
    /// Syncs Spotify library to database (uses existing DatabaseManager method)
    func syncLibraryFromSpotify() async {
        guard let accountID = currentAccountID else {
            print("⚠️ No active Spotify account set")
            return
        }
        
        print("🔄 Syncing Spotify library to database...")
        await databaseManager.cacheSpotifyLibrary(forSpotifyAccountID: accountID)
        
        // Reload cache after sync
        loadCacheFromDatabase()
    }
    
    // MARK: - BPM Analysis
    
    // Progress tracking for batch analysis
    @Published var analysisProgress: Double = 0.0
    @Published var analysisStatus: String = ""
    @Published var isAnalyzing: Bool = false
    
    /// Analyzes songs missing BPM data (fetches from RapidAPI and updates database)
    /// ⚡ Rate limited to 5 requests per second to respect API limits
    func analyzeUnanalyzedSongs(limit: Int = 50) async {
        guard let accountID = currentAccountID else {
            print("⚠️ No active Spotify account set")
            return
        }
        
        // Get songs without BPM
        let unanalyzedSongs = cachedTracks.filter { $0.bpm == nil || $0.bpm == "" }
        
        guard !unanalyzedSongs.isEmpty else {
            print("✅ All songs already have BPM data")
            return
        }
        
        let songsToAnalyze = Array(unanalyzedSongs.prefix(limit))
        print("🔍 Analyzing \(songsToAnalyze.count) songs (rate limited to 5/sec)...")
        
        var processedCount = 0
        
        // Process in batches of 5 (API limit: 5 requests per second)
        let batches = songsToAnalyze.chunked(into: 5)
        
        for batch in batches {
            let batchStartTime = Date()
            
            // Process this batch of 5 in parallel
            await withTaskGroup(of: (String, Double?, String?).self) { group in
                for song in batch {
                    group.addTask {
                        let (tempo, genre) = await self.trackAnalysis.fetchTrackData(for: song.spotifySongID)
                        return (song.spotifySongID, tempo, genre)
                    }
                }
                
                // Collect results and update database
                for await (spotifyID, tempo, genre) in group {
                    databaseManager.updateSongAnalysis(
                        spotifyID: spotifyID,
                        bpm: tempo,
                        genre: genre,
                        forAccountID: accountID
                    )
                    processedCount += 1
                    
                    if let bpm = tempo {
                        print("  ✅ [\(processedCount)/\(songsToAnalyze.count)] BPM: \(String(format: "%.0f", bpm))")
                    }
                }
            }
            
            // Ensure we wait at least 1 second between batches (5 requests per second limit)
            let elapsed = Date().timeIntervalSince(batchStartTime)
            let waitTime = max(0, 1.0 - elapsed) // Wait remaining time to reach 1 second
            if waitTime > 0 {
                try? await Task.sleep(nanoseconds: UInt64(waitTime * 1_000_000_000))
            }
        }
        
        print("✅ Analysis complete. Reloading cache...")
        loadCacheFromDatabase()
    }
    
    /// 🆕 Batch analyze ALL songs in library (for batch analysis UI)
    /// This will analyze every song that doesn't have BPM data
    /// Shows progress and handles rate limiting (5 requests per second)
    func batchAnalyzeAllSongs(batchSize: Int = 5) async {
        guard let accountID = currentAccountID else {
            print("⚠️ No active Spotify account set")
            return
        }
        
        // Mark as analyzing
        await MainActor.run {
            isAnalyzing = true
            analysisProgress = 0.0
            analysisStatus = "Preparing..."
        }
        
        // Get songs without BPM
        let unanalyzedSongs = cachedTracks.filter { $0.bpm == nil || $0.bpm == "" }
        
        guard !unanalyzedSongs.isEmpty else {
            await MainActor.run {
                analysisStatus = "All songs already analyzed!"
                isAnalyzing = false
            }
            print("✅ All songs already have BPM data")
            return
        }
        
        let totalSongs = unanalyzedSongs.count
        // Clamp batch size to max 5 (API limit)
        let safeBatchSize = min(batchSize, 5)
        let estimatedMinutes = Int(Double(totalSongs) / Double(safeBatchSize))
        print("🔍 Starting batch analysis of \(totalSongs) songs...")
        print("⚡ Using rate-limited batches of \(safeBatchSize) (API limit: 5/sec)")
        print("⏱️  Estimated time: ~\(estimatedMinutes) minutes")
        
        await MainActor.run {
            analysisStatus = "Analyzing \(totalSongs) songs..."
        }
        
        var successCount = 0
        var failCount = 0
        
        // Split into batches (max 5 per batch due to API rate limit)
        let batches = unanalyzedSongs.chunked(into: safeBatchSize)
        var processedTotal = 0
        
        for batch in batches {
            // Stop if user cancelled
            if !isAnalyzing {
                print("🛑 Analysis cancelled by user")
                break
            }
            
            let batchStartTime = Date()
            print("📦 Processing batch of \(batch.count) songs:")
            for song in batch {
                print("   🎵 \(song.title) - \(song.artist)")
            }
            
            // Process this batch in parallel
            let batchResults = await withTaskGroup(of: (Song, Double?, String?).self) { group in
                for song in batch {
                    group.addTask {
                        let (tempo, genre) = await self.trackAnalysis.fetchTrackData(for: song.spotifySongID)
                        return (song, tempo, genre)
                    }
                }
                
                // Collect results
                var results: [(Song, Double?, String?)] = []
                for await result in group {
                    results.append(result)
                }
                print("   ✅ Batch complete - got \(results.count) results")
                return results
            }
            
            // Update database with batch results
            for (song, tempo, genre) in batchResults {
                processedTotal += 1
                
                // Update progress
                await MainActor.run {
                    analysisProgress = Double(processedTotal) / Double(totalSongs)
                    analysisStatus = "Analyzing \(processedTotal)/\(totalSongs): \(song.title)"
                }
                
                if tempo != nil || genre != nil {
                    databaseManager.updateSongAnalysis(
                        spotifyID: song.spotifySongID,
                        bpm: tempo,
                        genre: genre,
                        forAccountID: accountID
                    )
                    successCount += 1
                    
                    if let bpm = tempo {
                        print("  ✅ [\(processedTotal)/\(totalSongs)] \(song.title) - BPM: \(String(format: "%.0f", bpm))")
                    }
                } else {
                    failCount += 1
                    print("  ⚠️ [\(processedTotal)/\(totalSongs)] \(song.title) - No data")
                }
            }
            
            // Rate limiting: Ensure we wait at least 1 second between batches (5 requests per second limit)
            let elapsed = Date().timeIntervalSince(batchStartTime)
            let waitTime = max(0, 1.0 - elapsed)
            if waitTime > 0 {
                print("  ⏱️  Batch took \(String(format: "%.2f", elapsed))s - waiting \(String(format: "%.2f", waitTime))s for rate limit...")
                try? await Task.sleep(nanoseconds: UInt64(waitTime * 1_000_000_000))
            } else {
                print("  ⏱️  Batch took \(String(format: "%.2f", elapsed))s - no wait needed")
            }
        }
        
        // Complete
        await MainActor.run {
            analysisProgress = 1.0
            analysisStatus = "Complete! ✅ \(successCount) analyzed, ⚠️ \(failCount) failed"
            isAnalyzing = false
        }
        
        print("✅ Batch analysis complete!")
        print("   📊 Success: \(successCount)")
        print("   ⚠️  Failed: \(failCount)")
        print("   📈 Total: \(totalSongs)")
        
        // Reload cache to reflect new data
        loadCacheFromDatabase()
    }
    
    /// 🆕 Cancel ongoing batch analysis
    func cancelBatchAnalysis() {
        isAnalyzing = false
        analysisStatus = "Cancelled"
        print("🛑 Batch analysis cancelled by user")
    }
    
    /// Full refresh: Sync library from Spotify + analyze unanalyzed songs
    func fullRefresh(syncLimit: Int = 50, analysisLimit: Int = 50) async {
        print("🔄 Starting full library refresh...")
        
        // Step 1: Sync new songs from Spotify
        await syncLibraryFromSpotify()
        
        // Step 2: Analyze songs missing BPM data
        await analyzeUnanalyzedSongs(limit: analysisLimit)
        
        print("✅ Full refresh complete!")
    }
    
    // MARK: - Query Methods (for AdaptiveMusicSelector)
    
    /// Get songs matching target BPM (±tolerance)
    func getSongsForTempo(_ targetBPM: Double, tolerance: Double = 5.0) -> [Song] {
        guard let accountID = currentAccountID else { return [] }
        return databaseManager.getSongsByTempo(
            forAccountID: accountID,
            targetBPM: targetBPM,
            tolerance: tolerance
        )
    }
    
    /// Get songs matching target BPM and genre
    func getSongsForTempoAndGenre(_ targetBPM: Double, genre: String, tolerance: Double = 5.0) -> [Song] {
        guard let accountID = currentAccountID else { return [] }
        return databaseManager.getSongsByTempoAndGenre(
            forAccountID: accountID,
            targetBPM: targetBPM,
            genre: genre,
            tolerance: tolerance
        )
    }
    
    /// Get a specific song by Spotify ID
    func getSong(bySpotifyID spotifyID: String) -> Song? {
        guard let accountID = currentAccountID else { return nil }
        return databaseManager.getSong(bySpotifyID: spotifyID, forAccountID: accountID)
    }
    
    /// Get analysis statistics
    func getAnalysisStats() -> (total: Int, analyzed: Int, percentage: Double) {
        guard let accountID = currentAccountID else { return (0, 0, 0) }
        let stats = databaseManager.getSongAnalysisStats(forAccountID: accountID)
        let percentage = stats.total > 0 ? Double(stats.analyzed) / Double(stats.total) * 100 : 0
        return (stats.total, stats.analyzed, percentage)
    }
}

// MARK: - Backward Compatibility

/// Legacy struct for compatibility (can be removed later)
struct CachedTrack: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let artists: String
    let tempo: Double?
    let genre: String?
    
    static func == (lhs: CachedTrack, rhs: CachedTrack) -> Bool {
        lhs.id == rhs.id
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    /// Convert from Song struct
    init(from song: Song) {
        self.id = song.spotifySongID
        self.name = song.title
        self.artists = song.artist
        self.tempo = song.tempo
        self.genre = song.genre
    }
    
    init(id: String, name: String, artists: String, tempo: Double?, genre: String?) {
        self.id = id
        self.name = name
        self.artists = artists
        self.tempo = tempo
        self.genre = genre
    }
}

// MARK: - Array Extension for Batching

extension Array {
    /// Split array into chunks of specified size
    func chunked(into size: Int) -> [[Element]] {
        stride(from: 0, to: count, by: size).map {
            Array(self[$0..<Swift.min($0 + size, count)])
        }
    }
}
