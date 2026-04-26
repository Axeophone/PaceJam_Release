//
//  Split.swift
//  PaceJam_Rebuild
//
//  Created by Ryan Alford on 3/23/26.
//

import Foundation

struct Split: Identifiable, Codable {
    let splitID: Int?
    let cadence: String         // Steps per minute (e.g., "170")
    let splitDistance: String    // Distance for this split in miles (typically "1.0" for mile splits)
    let splitTime: String        // Time for this split (e.g., "8:30" or seconds as string)
    
    var id: Int { splitID ?? 0 }
    
    // MARK: - Computed Properties
    
    /// Convert cadence string to Int
    var cadenceInt: Int? {
        Int(cadence)
    }
    
    /// Convert split distance to Double
    var distanceDouble: Double? {
        Double(splitDistance)
    }
    
    /// Convert split time to seconds
    var timeInSeconds: Int? {
        // If stored as raw seconds
        if let seconds = Int(splitTime) {
            return seconds
        }
        
        // If stored as "MM:SS"
        let components = splitTime.split(separator: ":").compactMap { Int($0) }
        if components.count == 2 {
            return components[0] * 60 + components[1]
        } else if components.count == 3 {
            // "HH:MM:SS"
            return components[0] * 3600 + components[1] * 60 + components[2]
        }
        
        return nil
    }
    
    /// Formatted pace (e.g., "8:30 /mi")
    var formattedPace: String {
        guard let seconds = timeInSeconds,
              let distance = distanceDouble,
              distance > 0 else {
            return splitTime
        }
        
        let paceSeconds = Int(Double(seconds) / distance)
        let minutes = paceSeconds / 60
        let secs = paceSeconds % 60
        return String(format: "%d:%02d /mi", minutes, secs)
    }
    
    // MARK: - Initializers
    
    init(splitID: Int? = nil,
         cadence: String,
         splitDistance: String,
         splitTime: String) {
        self.splitID = splitID
        self.cadence = cadence
        self.splitDistance = splitDistance
        self.splitTime = splitTime
    }
    
    /// Create from live run data
    static func from(cadence: Int,
                     distanceMiles: Double,
                     timeSeconds: Int) -> Split {
        return Split(
            splitID: nil,
            cadence: "\(cadence)",
            splitDistance: String(format: "%.2f", distanceMiles),
            splitTime: "\(timeSeconds)"
        )
    }
}
