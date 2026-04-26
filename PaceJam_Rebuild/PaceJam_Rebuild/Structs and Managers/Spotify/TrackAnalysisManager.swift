//
//  TrackAnalysisManager.swift
//  PaceJam_Rebuild
//
//  Created by Ryan Alford on 10/28/25.
//

import Foundation

class TrackAnalysisManager: ObservableObject {
    static let shared = TrackAnalysisManager()
    
    // ⚠️ This value is loaded from Secrets.swift (not committed to Git)
    // See SETUP.md for instructions on obtaining your own RapidAPI key
    private let rapidAPIKey = Secrets.rapidAPIKey
    
    @Published @MainActor var tempo: Double?
    @Published @MainActor var genre: String?
    @Published @MainActor var lastFetchedTrackID: String?
    
    // 🧠 Simple in-memory cache: trackID → (tempo, genre)
    // 🆕 Thread-safe using actor for concurrent access
    private var cache: [String: (tempo: Double?, genre: String?)] = [:]
    private let cacheLock = NSLock() // Thread-safe cache access
    
    private init() {}
    
    /// Fetches track analysis data (tempo + genre) with caching
    /// 🆕 Thread-safe for parallel processing - NOT on MainActor
    func fetchTrackData(for trackID: String) async -> (tempo: Double?, genre: String?) {
        // 1️⃣ Check cache first (thread-safe)
        cacheLock.lock()
        let cached = cache[trackID]
        cacheLock.unlock()
        
        if let cached = cached {
            await MainActor.run {
                self.tempo = cached.tempo
                self.genre = cached.genre
                self.lastFetchedTrackID = trackID
            }
            print("✅ Loaded cached data for \(trackID)")
            return cached
        }
        
        // 2️⃣ Fetch from API
        guard let url = URL(string: "https://track-analysis.p.rapidapi.com/pktx/spotify/\(trackID)") else {
            print("❌ \(trackID): Invalid URL")
            return (nil, nil)
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 10.0 // 10 second timeout
        request.addValue("track-analysis.p.rapidapi.com", forHTTPHeaderField: "x-rapidapi-host")
        request.addValue(rapidAPIKey, forHTTPHeaderField: "x-rapidapi-key")
        
        print("🔄 Fetching \(trackID)...")
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            
            // 🔍 Enhanced logging for debugging
            guard let httpResponse = response as? HTTPURLResponse else {
                print("❌ \(trackID): Invalid response type")
                return (nil, nil)
            }
            
            guard httpResponse.statusCode == 200 else {
                // Log the actual status code and response body
                if let responseString = String(data: data, encoding: .utf8) {
                    print("❌ \(trackID): HTTP \(httpResponse.statusCode) - \(responseString)")
                } else {
                    print("❌ \(trackID): HTTP \(httpResponse.statusCode)")
                }
                return (nil, nil)
            }
            
            // Try to parse JSON
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                let fetchedTempo = json["tempo"] as? Double
                let fetchedGenre = json["genre"] as? String
                
                // 🔍 Log what we got back
                if fetchedTempo == nil && fetchedGenre == nil {
                    if let responseString = String(data: data, encoding: .utf8) {
                        print("⚠️ \(trackID): Got 200 but no tempo/genre - Response: \(responseString)")
                    }
                }
                
                // 3️⃣ Store in cache (thread-safe)
                cacheLock.lock()
                cache[trackID] = (fetchedTempo, fetchedGenre)
                cacheLock.unlock()
                
                // 4️⃣ Update published vars (main thread)
                await MainActor.run {
                    self.tempo = fetchedTempo
                    self.genre = fetchedGenre
                    self.lastFetchedTrackID = trackID
                }
                
                if let bpm = fetchedTempo {
                    print("📊 Fetched \(trackID): \(String(format: "%.0f", bpm)) BPM")
                } else {
                    print("⚠️ \(trackID): No BPM data available")
                }
                
                return (fetchedTempo, fetchedGenre)
            } else {
                // JSON parsing failed
                if let responseString = String(data: data, encoding: .utf8) {
                    print("❌ \(trackID): JSON parse failed - Response: \(responseString)")
                }
            }
        } catch {
            print("❌ Error fetching track data for \(trackID):", error.localizedDescription)
        }
        
        return (nil, nil)
    }
    
    /// Optional: Clears all cached tempo data (for debugging or memory management)
    func clearCache() {
        cacheLock.lock()
        cache.removeAll()
        cacheLock.unlock()
        print("🧹 Cache cleared.")
    }
}
