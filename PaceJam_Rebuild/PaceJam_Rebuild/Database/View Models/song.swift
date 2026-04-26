//
//  song.swift
//  PaceJam_Rebuild
//
//  Created by Ryan Alford on 3/11/26.
//

import Foundation

struct Song: Identifiable, Hashable {
    let songID: Int?
    let spotifyURL: String
    let spotifySongID: String
    let title: String
    let genre: String?
    let artist: String
    let album: String?
    let bpm: String?
    let spotifyAccountID: Int
    
    var id: Int { songID ?? 0 } // ✅ This satisfies Identifiable to allow this object to conform to the "identifiable" Protocol
    
    /// Computed property to convert BPM string to Double
    var tempo: Double? {
        guard let bpmString = bpm else { return nil }
        return Double(bpmString)
    }
    
    // Hashable conformance
    func hash(into hasher: inout Hasher) {
        hasher.combine(spotifySongID)
    }
    
    static func == (lhs: Song, rhs: Song) -> Bool {
        lhs.spotifySongID == rhs.spotifySongID
    }
    
    /// Convenience initializer for creating songs with numeric BPM
    init(songID: Int? = nil, 
         spotifyURL: String, 
         spotifySongID: String, 
         title: String, 
         genre: String? = nil, 
         artist: String, 
         album: String? = nil, 
         bpm: String? = nil,
         bpmDouble: Double? = nil,
         spotifyAccountID: Int) {
        self.songID = songID
        self.spotifyURL = spotifyURL
        self.spotifySongID = spotifySongID
        self.title = title
        self.genre = genre
        self.artist = artist
        self.album = album
        
        // Prefer bpmDouble if provided, otherwise use bpm string
        if let bpmDouble = bpmDouble {
            self.bpm = String(bpmDouble)
        } else {
            self.bpm = bpm
        }
        
        self.spotifyAccountID = spotifyAccountID
    }
}
