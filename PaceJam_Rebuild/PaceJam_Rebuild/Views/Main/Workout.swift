//
//  Workout.swift
//  PaceJam_Rebuild
//
//  Created by Ryan Alford on 3/23/26.
//

import Foundation

struct Workout: Identifiable, Codable {
    let workoutID: Int?
    let totalTime: String       // Format: "HH:MM:SS" or seconds as string
    let distance: String         // Miles as string (e.g., "3.5")
    let paceAvg: String          // Average pace per mile (e.g., "8:30")
    let date: String             // ISO8601 date string
    let timeOfStart: String      // ISO8601 datetime string
    let lapcount: String         // Number of laps/splits
    let userID: Int
    
    var id: Int { workoutID ?? 0 }
    
    // MARK: - Computed Properties for Display
    
    /// Convert distance string to Double
    var distanceDouble: Double? {
        Double(distance)
    }
    
    /// Convert totalTime to seconds (if stored as "HH:MM:SS" or as raw seconds)
    var totalTimeSeconds: Int? {
        // If stored as seconds directly
        if let seconds = Int(totalTime) {
            return seconds
        }
        
        // If stored as "HH:MM:SS"
        let components = totalTime.split(separator: ":").compactMap { Int($0) }
        if components.count == 3 {
            return components[0] * 3600 + components[1] * 60 + components[2]
        } else if components.count == 2 {
            return components[0] * 60 + components[1]
        }
        
        return nil
    }
    
    /// Formatted date for display (e.g., "Mar 23, 2026")
    var formattedDate: String {
        let formatter = ISO8601DateFormatter()
        guard let date = formatter.date(from: date) else { return date }
        
        let displayFormatter = DateFormatter()
        displayFormatter.dateStyle = .medium
        return displayFormatter.string(from: date)
    }
    
    /// Day of week (e.g., "Monday")
    var dayOfWeek: String {
        let formatter = ISO8601DateFormatter()
        guard let date = formatter.date(from: date) else { return "" }
        
        let dayFormatter = DateFormatter()
        dayFormatter.dateFormat = "EEEE"
        return dayFormatter.string(from: date)
    }
    
    // MARK: - Convenience Initializers
    
    init(workoutID: Int? = nil,
         totalTime: String,
         distance: String,
         paceAvg: String,
         date: String,
         timeOfStart: String,
         lapcount: String,
         userID: Int) {
        self.workoutID = workoutID
        self.totalTime = totalTime
        self.distance = distance
        self.paceAvg = paceAvg
        self.date = date
        self.timeOfStart = timeOfStart
        self.lapcount = lapcount
        self.userID = userID
    }
    
    /// Create from live workout data
    static func from(totalSeconds: Int,
                     distanceMiles: Double,
                     averagePace: String,
                     numberOfSplits: Int,
                     userID: Int) -> Workout {
        let now = Date()
        let formatter = ISO8601DateFormatter()
        
        // Calculate start time (now minus elapsed time)
        let startTime = now.addingTimeInterval(-Double(totalSeconds))
        
        return Workout(
            workoutID: nil,
            totalTime: "\(totalSeconds)", // Store as seconds
            distance: String(format: "%.2f", distanceMiles),
            paceAvg: averagePace,
            date: formatter.string(from: now),
            timeOfStart: formatter.string(from: startTime),
            lapcount: "\(numberOfSplits)",
            userID: userID
        )
    }
}
