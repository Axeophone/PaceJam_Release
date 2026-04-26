//
//  WorkoutManager.swift
//  PaceJam_Rebuild
//
//  Created by Ryan Alford on 10/13/25.
//

import Foundation
import CoreMotion //allows access to pedometer

@MainActor
final class WorkoutManager: ObservableObject {
    static let shared = WorkoutManager()
    
    private let pedometer = CMPedometer() //creates the pedometer
    private var lastSPMSamples: [Double] = []
    private let maxSamples = 10
    
    @Published var currentSPM: Int = 0
    @Published var workoutTime: TimeInterval = 0
    @Published var distanceMiles: Double = 0.0
    @Published private(set) var isRunning: Bool = false // Controls the timer
    
    // Split tracking
    @Published var mileSplits: [Split] = []
    private var lastMileMark: Double = 0.0
    private var splitStartTime: TimeInterval = 0.0
    
    // Cadence history for charts
    @Published var cadenceHistory: [(distance: Double, cadence: Int)] = []
    private var lastCadenceRecordDistance: Double = 0.0
    
    private var timer: Timer?
    
    private var lastStepCount: Int?
    private var lastUpdateTime: Date?
    private var startTime: Date?
    
    private init() {}
    
    func startWorkout() {
        // Reset values
        lastSPMSamples.removeAll()
        currentSPM = 0
        workoutTime = 0
        distanceMiles = 0.0
        mileSplits = []
        cadenceHistory = []
        lastMileMark = 0.0
        splitStartTime = 0.0
        lastCadenceRecordDistance = 0.0
        isRunning = true //starts the timer
        lastStepCount = nil
        lastUpdateTime = nil
        startTime = Date()
        
        // Start pedometer updates
        guard CMPedometer.isStepCountingAvailable() else { return }
        
        pedometer.startUpdates(from: Date()) { [weak self] data, error in
            guard let self = self, error == nil, let data = data else { return }
            
            let currentSteps = data.numberOfSteps.intValue
            let currentTime = data.endDate
            
            // Update distance if available
            if let distance = data.distance?.doubleValue {
                let distanceMeters = distance
                let distanceMiles = distanceMeters * 0.000621371 // meters to miles
                
                Task { @MainActor in
                    self.distanceMiles = distanceMiles
                    
                    // Check if we've crossed a mile marker
                    self.checkForMileSplit()
                    
                    // Record cadence data every 0.1 miles for charting
                    if distanceMiles - self.lastCadenceRecordDistance >= 0.1 {
                        self.cadenceHistory.append((distance: distanceMiles, cadence: self.currentSPM))
                        self.lastCadenceRecordDistance = distanceMiles
                    }
                }
            }
            
            Task { @MainActor in
                if let lastSteps = self.lastStepCount, let lastTime = self.lastUpdateTime {
                    let stepDelta = currentSteps - lastSteps
                    let timeDelta = currentTime.timeIntervalSince(lastTime)
                    
                    if stepDelta > 0 && timeDelta > 0 {
                        let stepsPerSecond = Double(stepDelta) / timeDelta
                        let spm = stepsPerSecond * 60.0
                        self.addStepSample(stepsPerMinute: spm)
                    } else {
                        // No new steps, fade down the SPM gradually
                        self.fadeDownSPM()
                    }
                } else {
                    // First sample, just store values
                    self.addStepSample(stepsPerMinute: 0)
                }
                
                self.lastStepCount = currentSteps
                self.lastUpdateTime = currentTime
            }
        }
        
        // Timer to update workoutTime every second
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.workoutTime += 1
            }
        }
    }
    
    func stopWorkout() {
        pedometer.stopUpdates()
        timer?.invalidate()
        timer = nil
        isRunning = false //stops timer
        lastStepCount = nil
        lastUpdateTime = nil
    }
    
    private func addStepSample(stepsPerMinute spm: Double) {
        // Add to samples buffer
        lastSPMSamples.append(spm)
        if lastSPMSamples.count > maxSamples {
            lastSPMSamples.removeFirst()
        }
        
        // Compute average
        let averageSPM = lastSPMSamples.reduce(0, +) / Double(lastSPMSamples.count)
        currentSPM = Int(averageSPM)
    }
    
    private func fadeDownSPM() {
        // Gradually reduce SPM by a small factor to smooth cadence when no steps detected
        let decayFactor = 0.85
        let lastValue = lastSPMSamples.last ?? 0
        let fadedValue = lastValue * decayFactor
        
        // Add faded value as new sample to keep smoothing
        addStepSample(stepsPerMinute: fadedValue)
    }
    
    // MARK: - Split Tracking
    
    /// Check if we've crossed a mile marker and record the split
    private func checkForMileSplit() {
        let currentMile = floor(distanceMiles)
        
        if currentMile > lastMileMark && currentMile >= 1.0 {
            // We've completed a mile!
            let splitTime = workoutTime - splitStartTime
            
            // Calculate average cadence for this split
            let splitCadence = cadenceHistory
                .filter { $0.distance >= lastMileMark && $0.distance < currentMile }
                .map { $0.cadence }
            let avgCadence = splitCadence.isEmpty ? currentSPM : splitCadence.reduce(0, +) / splitCadence.count
            
            // Create split
            let split = Split.from(
                cadence: avgCadence,
                distanceMiles: 1.0,
                timeSeconds: Int(splitTime)
            )
            
            mileSplits.append(split)
            
            // Update markers
            lastMileMark = currentMile
            splitStartTime = workoutTime
            
            print("🏃 Mile \(Int(currentMile)) completed in \(formatTime(splitTime)) at \(avgCadence) SPM")
        }
    }
    
    // MARK: - Workout Summary
    
    /// Get summary data for saving to database
    func getWorkoutSummary(userID: Int) -> Workout {
        let avgPace = calculateAveragePace()
        let avgCadence = calculateAverageCadence()
        
        return Workout.from(
            totalSeconds: Int(workoutTime),
            distanceMiles: distanceMiles,
            averagePace: avgPace,
            numberOfSplits: mileSplits.count,
            userID: userID
        )
    }
    
    /// Calculate average pace (min/mile)
    func calculateAveragePace() -> String {
        guard distanceMiles > 0 else { return "0:00" }
        
        let secondsPerMile = workoutTime / distanceMiles
        let minutes = Int(secondsPerMile) / 60
        let seconds = Int(secondsPerMile) % 60
        
        return String(format: "%d:%02d", minutes, seconds)
    }
    
    /// Calculate average cadence across entire run
    func calculateAverageCadence() -> Int {
        guard !cadenceHistory.isEmpty else { return currentSPM }
        
        let totalCadence = cadenceHistory.map { $0.cadence }.reduce(0, +)
        return totalCadence / cadenceHistory.count
    }
    
    /// Format time interval as HH:MM:SS or MM:SS
    private func formatTime(_ time: TimeInterval) -> String {
        let hours = Int(time) / 3600
        let minutes = (Int(time) % 3600) / 60
        let seconds = Int(time) % 60
        
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%d:%02d", minutes, seconds)
        }
    }
}
