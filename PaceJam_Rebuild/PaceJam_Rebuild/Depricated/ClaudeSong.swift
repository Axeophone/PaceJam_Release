////
////  Song.swift
////  PaceJam_Rebuild
////
////  Created by Ryan Alford on 3/23/26.
////
//
//import Foundation
//
//struct Song: Identifiable, Hashable {
//    let songID: Int?
//    let spotifyURL: String
//    let spotifySongID: String
//    let title: String
//    let genre: String?
//    let artist: String
//    let album: String?
//    let bpm: String?
//    let spotifyAccountID: Int
//    
//    // Identifiable conformance
//    var id: String { spotifySongID }
//    
//    // Hashable conformance
//    func hash(into hasher: inout Hasher) {
//        hasher.combine(spotifySongID)
//    }
//    
//    static func == (lhs: Song, rhs: Song) -> Bool {
//        lhs.spotifySongID == rhs.spotifySongID
//    }
//    
//    /// Computed property to convert bpm String to Double
//    var tempo: Double? {
//        guard let bpmString = bpm, !bpmString.isEmpty else { return nil }
//        return Double(bpmString)
//    }
//}
