////
////  UserLibraryCacheManager.swift
////  PaceJam_Rebuild
////
////  Created by Ryan Alford on 11/9/25.
////
////  NOW USES DATABASE AS PRIMARY STORAGE
////
//
//import Foundation
//
//@MainActor
//class UserLibraryCacheManager: ObservableObject {
//    static let shared = UserLibraryCacheManager()
//    private init() {}
//    
//    private let databaseManager = DatabaseManager.shared
//    private let trackAnalysis = TrackAnalysisManager.shared
//    
//    // In-memory cache for quick lookups during active runs
//    @Published private(set) var cachedTracks: [Song] = []
//    
//    /// Current Spotify account ID (set after login)
//    private var currentAccountID: Int?
//    
//    // MARK: - Public Setup
//    
//    /// Set the active Spotify account (call after login)
//    func setActiveAccount(_ accountID: Int) {
//        self.currentAccountID = accountID
//        loadCacheFromDatabase()
//    }
//    
//    /// Loads cached library data from database into memory
//    func loadCacheFromDatabase() {
//        guard let accountID = currentAccountID else {
//            print("⚠️ No active Spotify account set")
//            cachedTracks = []
//            return
//        }
//        
//        cachedTracks = databaseManager.getAllSongs(forAccountID: accountID)
//        let stats = databaseManager.getSongAnalysisStats(forAccountID: accountID)
//        
//        print("✅ Loaded \(cachedTracks.count) songs from database")
//        print("📊 Analysis: \(stats.analyzed)/\(stats.total) songs have BPM data")
//    }
//    
//    // MARK: - Library Syncing
//    
//    /// Syncs Spotify library to database (uses existing DatabaseManager method)
//    func syncLibraryFromSpotify() async {
//        guard let accountID = currentAccountID else {
//            print("⚠️ No active Spotify account set")
//            return
//        }
//        
//        print("🔄 Syncing Spotify library to database...")
//        await databaseManager.cacheSpotifyLibrary(forSpotifyAccountID: accountID)
//        
//        // Reload cache after sync
//        loadCacheFromDatabase()
//    }
//    
//    // MARK: - BPM Analysis
//    
//    /// Analyzes songs missing BPM data (fetches from RapidAPI and updates database)
//    func analyzeUnanalyzedSongs(limit: Int = 50) async {
//        guard let accountID = currentAccountID else {
//            print("⚠️ No active Spotify account set")
//            return
//        }
//        
//        // Get songs without BPM
//        let unanalyzedSongs = cachedTracks.filter { $0.bpm == nil || $0.bpm == "" }
//        
//        guard !unanalyzedSongs.isEmpty else {
//            print("✅ All songs already have BPM data")
//            return
//        }
//        
//        let songsToAnalyze = Array(unanalyzedSongs.prefix(limit))
//        print("🔍 Analyzing \(songsToAnalyze.count) songs...")
//        
//        for song in songsToAnalyze {
//            // Fetch tempo and genre from RapidAPI
//            await trackAnalysis.fetchTrackData(for: song.spotifySongID)
//            
//            // Update database with fetched data
//            databaseManager.updateSongAnalysis(
//                spotifyID: song.spotifySongID,
//                bpm: trackAnalysis.tempo,
//                genre: trackAnalysis.genre,
//                forAccountID: accountID
//            )
//            
//            // Respect rate limits
//            try? await Task.sleep(nanoseconds: 200_000_000) // 200ms delay
//        }
//        
//        print("✅ Analysis complete. Reloading cache...")
//        loadCacheFromDatabase()
//    }
//    
//    /// Full refresh: Sync library from Spotify + analyze unanalyzed songs
//    func fullRefresh(syncLimit: Int = 50, analysisLimit: Int = 50) async {
//        print("🔄 Starting full library refresh...")
//        
//        // Step 1: Sync new songs from Spotify
//        await syncLibraryFromSpotify()
//        
//        // Step 2: Analyze songs missing BPM data
//        await analyzeUnanalyzedSongs(limit: analysisLimit)
//        
//        print("✅ Full refresh complete!")
//    }
//    
//    // MARK: - Query Methods (for AdaptiveMusicSelector)
//    
//    /// Get songs matching target BPM (±tolerance)
//    func getSongsForTempo(_ targetBPM: Double, tolerance: Double = 5.0) -> [Song] {
//        guard let accountID = currentAccountID else { return [] }
//        return databaseManager.getSongsByTempo(
//            forAccountID: accountID,
//            targetBPM: targetBPM,
//            tolerance: tolerance
//        )
//    }
//    
//    /// Get songs matching target BPM and genre
//    func getSongsForTempoAndGenre(_ targetBPM: Double, genre: String, tolerance: Double = 5.0) -> [Song] {
//        guard let accountID = currentAccountID else { return [] }
//        return databaseManager.getSongsByTempoAndGenre(
//            forAccountID: accountID,
//            targetBPM: targetBPM,
//            genre: genre,
//            tolerance: tolerance
//        )
//    }
//    
//    /// Get a specific song by Spotify ID
//    func getSong(bySpotifyID spotifyID: String) -> Song? {
//        guard let accountID = currentAccountID else { return nil }
//        return databaseManager.getSong(bySpotifyID: spotifyID, forAccountID: accountID)
//    }
//    
//    /// Get analysis statistics
//    func getAnalysisStats() -> (total: Int, analyzed: Int, percentage: Double) {
//        guard let accountID = currentAccountID else { return (0, 0, 0) }
//        let stats = databaseManager.getSongAnalysisStats(forAccountID: accountID)
//        let percentage = stats.total > 0 ? Double(stats.analyzed) / Double(stats.total) * 100 : 0
//        return (stats.total, stats.analyzed, percentage)
//    }
//}
//
//// MARK: - Backward Compatibility
//
///// Legacy struct for compatibility (can be removed later)
//struct CachedTrack: Codable, Identifiable, Hashable {
//    let id: String
//    let name: String
//    let artists: String
//    let tempo: Double?
//    let genre: String?
//    
//    static func == (lhs: CachedTrack, rhs: CachedTrack) -> Bool {
//        lhs.id == rhs.id
//    }
//    
//    func hash(into hasher: inout Hasher) {
//        hasher.combine(id)
//    }
//    
//    /// Convert from Song struct
//    init(from song: Song) {
//        self.id = song.spotifySongID
//        self.name = song.title
//        self.artists = song.artist
//        self.tempo = song.tempo
//        self.genre = song.genre
//    }
//    
//    init(id: String, name: String, artists: String, tempo: Double?, genre: String?) {
//        self.id = id
//        self.name = name
//        self.artists = artists
//        self.tempo = tempo
//        self.genre = genre
//    }
//}
