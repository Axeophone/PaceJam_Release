////
////  UserLibraryCacheManager.swift
////  PaceJam_Rebuild
////
////  Created by Ryan Alford on 11/9/25.
////
//
//import Foundation
//
//@MainActor
//class UserLibraryCacheManager: ObservableObject {
//    static let shared = UserLibraryCacheManager()
//    private init() {}
//    
//    private let playbackManager = SpotifyPlaybackManager.shared
//    private let trackAnalysis = TrackAnalysisManager.shared
//    
//    @Published private(set) var cachedTracks: [CachedTrack] = []
//    private let cacheFileName = "libraryCache.json"
//    
//    // MARK: - Public
//    
//    /// Loads cached library data from disk into memory.
//    func loadCache() {
//        let url = getCacheURL()
//        guard let data = try? Data(contentsOf: url) else {
//            print("⚠️ No cache file found, starting with empty cache.")
//            cachedTracks = []
//            return
//        }
//        
//        do {
//            cachedTracks = try JSONDecoder().decode([CachedTrack].self, from: data)
//            print("✅ Loaded \(cachedTracks.count) tracks from cache.")
//        } catch {
//            print("❌ Failed to decode cache:", error)
//            cachedTracks = []
//        }
//    }
//    
//    /// Refreshes library cache incrementally — only new songs are fetched/analyzed.
//    func refreshCache(limit: Int = 50) async {
//        let safeLimit = min(limit, 50)
//        print("🔄 Checking for new tracks in library...")
//        
//        guard let savedTracks = await playbackManager.getUserSavedTracks(limit: safeLimit), !savedTracks.isEmpty else {
//            print("⚠️ No saved tracks fetched.")
//            return
//        }
//        
//        print("📥 Fetched \(savedTracks.count) tracks from Spotify.")
//        
//        // Identify new songs that aren’t already cached
//        let cachedIDs = Set(cachedTracks.map { $0.id })
//        let newTracks = savedTracks.filter { !cachedIDs.contains($0.id) }
//        
//        guard !newTracks.isEmpty else {
//            print("✅ No new liked songs to analyze.")
//            return
//        }
//        
//        print("🆕 Found \(newTracks.count) new songs. Analyzing...")
//        
//        var newCacheEntries: [CachedTrack] = []
//        
//        for track in newTracks {
//            await trackAnalysis.fetchTrackData(for: track.id)
//            
//            let entry = CachedTrack(
//                id: track.id,
//                name: track.name,
//                artists: track.artists.map { $0.name }.joined(separator: ", "),
//                tempo: trackAnalysis.tempo,
//                genre: trackAnalysis.genre
//            )
//            
//            newCacheEntries.append(entry)
//            
//            // Respect rate limits
//            try? await Task.sleep(nanoseconds: 200_000_000)
//        }
//        
//        // Merge old + new (remove duplicates)
//        cachedTracks.append(contentsOf: newCacheEntries)
//        cachedTracks = Array(Set(cachedTracks))
//        saveCacheToDisk()
//        
//        print("✅ Cache updated with \(newCacheEntries.count) new songs. Total cached tracks: \(cachedTracks.count).")
//    }
//    
//    /// Rebuilds cache completely (use rarely)
//    func rebuildCache(limit: Int = 50) async {
//        print("🧱 Rebuilding full cache from scratch...")
//        cachedTracks.removeAll()
//        await refreshCache(limit: limit)
//    }
//    
//    // MARK: - Private
//    
//    private func saveCacheToDisk() {
//        let url = getCacheURL()
//        do {
//            let data = try JSONEncoder().encode(cachedTracks)
//            try data.write(to: url, options: [.atomic])
//            print("💾 Cache saved to \(url.lastPathComponent)")
//        } catch {
//            print("❌ Error saving cache:", error)
//        }
//    }
//    
//    private func getCacheURL() -> URL {
//        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
//        return dir.appendingPathComponent(cacheFileName)
//    }
//}
//
//// MARK: - Cached Track Struct
//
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
//}
