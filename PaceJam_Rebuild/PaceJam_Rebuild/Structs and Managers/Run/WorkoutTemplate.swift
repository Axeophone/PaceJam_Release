//
//  WorkoutTemplate.swift
//  PaceJam_Rebuild
//

import Foundation
import SwiftUI

// MARK: - Intensity Level

enum SegmentIntensity: String, Codable {
    case easy = "Easy"
    case moderate = "Moderate"
    case tempo = "Tempo"
    case fast = "Fast"
    case sprint = "Sprint"
    case recovery = "Recovery"
    case walk = "Walk"

    /// Target BPM range for this intensity
    var bpmRange: ClosedRange<Int> {
        switch self {
        case .easy:     return 140...150
        case .moderate: return 150...160
        case .tempo:    return 160...170
        case .fast:     return 170...180
        case .sprint:   return 175...185
        case .recovery: return 130...140
        case .walk:     return 100...120
        }
    }

    var targetBPM: Int { (bpmRange.lowerBound + bpmRange.upperBound) / 2 }

    var color: Color {
        switch self {
        case .easy:     return .green
        case .moderate: return .blue
        case .tempo:    return .orange
        case .fast:     return .red
        case .sprint:   return Color.pjPink
        case .recovery: return .teal
        case .walk:     return .gray
        }
    }

    var label: String { rawValue }
}

// MARK: - Workout Segment

struct WorkoutSegment: Identifiable, Codable {
    let id: UUID
    let name: String
    let distanceMiles: Double
    let repeatCount: Int        // 1 = single segment, >1 = repeated N times
    let intensity: SegmentIntensity

    init(name: String, distanceMiles: Double, repeatCount: Int = 1, intensity: SegmentIntensity) {
        self.id = UUID()
        self.name = name
        self.distanceMiles = distanceMiles
        self.repeatCount = repeatCount
        self.intensity = intensity
    }

    /// Total distance this segment covers (including repeats)
    var totalDistance: Double { distanceMiles * Double(repeatCount) }
}

// MARK: - Workout Template

struct WorkoutTemplate: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let type: String
    let category: WorkoutCategory
    let miles: Double
    let minutes: Int
    let segments: [WorkoutSegment]

    enum WorkoutCategory: String {
        case intervals = "Intervals"
        case speed = "Speed"
        case progressions = "Progressions"
    }

    var timeLabel: String { "\(minutes) min" }

    var milesLabel: String {
        miles.truncatingRemainder(dividingBy: 1) == 0
            ? String(format: "%.0f miles", miles)
            : String(format: "%.1f miles", miles)
    }

    func hash(into hasher: inout Hasher) { hasher.combine(id) }
    static func == (lhs: WorkoutTemplate, rhs: WorkoutTemplate) -> Bool { lhs.id == rhs.id }

    /// Flat list of all segment instances (repeats expanded) with cumulative start distances
    var expandedSegments: [(segment: WorkoutSegment, startMile: Double)] {
        var result: [(WorkoutSegment, Double)] = []
        var cursor: Double = 0
        for seg in segments {
            for _ in 0..<seg.repeatCount {
                result.append((seg, cursor))
                cursor += seg.distanceMiles
            }
        }
        return result
    }
}

// MARK: - Library

extension WorkoutTemplate {

    static let library: [WorkoutTemplate] = [

        // ── INTERVALS ──────────────────────────────────────────────────────────

        WorkoutTemplate(
            name: "6×200 Speed Intervals",
            type: "Speed Interval",
            category: .intervals, miles: 3.0, minutes: 25,
            segments: [
                WorkoutSegment(name: "Warm Up",         distanceMiles: 0.500, intensity: .easy),
                WorkoutSegment(name: "Fast Interval",   distanceMiles: 0.125, repeatCount: 6, intensity: .sprint),
                WorkoutSegment(name: "Recovery Jog",    distanceMiles: 0.125, repeatCount: 6, intensity: .recovery),
                WorkoutSegment(name: "Cool Down",       distanceMiles: 0.500, intensity: .easy)
            ]
        ),

        WorkoutTemplate(
            name: "8×400 Track Intervals",
            type: "Track Interval",
            category: .intervals, miles: 4.0, minutes: 38,
            segments: [
                WorkoutSegment(name: "Warm Up",         distanceMiles: 0.500, intensity: .easy),
                WorkoutSegment(name: "Fast Interval",   distanceMiles: 0.250, repeatCount: 8, intensity: .fast),
                WorkoutSegment(name: "Recovery Jog",    distanceMiles: 0.125, repeatCount: 8, intensity: .recovery),
                WorkoutSegment(name: "Cool Down",       distanceMiles: 0.500, intensity: .easy)
            ]
        ),

        WorkoutTemplate(
            name: "Pyramid Intervals",
            type: "Pyramid",
            category: .intervals, miles: 4.0, minutes: 37,
            segments: [
                WorkoutSegment(name: "Warm Up",         distanceMiles: 0.500,  intensity: .easy),
                WorkoutSegment(name: "Interval – 200m", distanceMiles: 0.125,  intensity: .fast),
                WorkoutSegment(name: "Recovery Jog",    distanceMiles: 0.125,  intensity: .recovery),
                WorkoutSegment(name: "Interval – 400m", distanceMiles: 0.250,  intensity: .fast),
                WorkoutSegment(name: "Recovery Jog",    distanceMiles: 0.125,  intensity: .recovery),
                WorkoutSegment(name: "Interval – 600m", distanceMiles: 0.375,  intensity: .fast),
                WorkoutSegment(name: "Recovery Jog",    distanceMiles: 0.125,  intensity: .recovery),
                WorkoutSegment(name: "Interval – 800m", distanceMiles: 0.500,  intensity: .fast),
                WorkoutSegment(name: "Recovery Jog",    distanceMiles: 0.125,  intensity: .recovery),
                WorkoutSegment(name: "Interval – 600m", distanceMiles: 0.375,  intensity: .fast),
                WorkoutSegment(name: "Recovery Jog",    distanceMiles: 0.125,  intensity: .recovery),
                WorkoutSegment(name: "Interval – 400m", distanceMiles: 0.250,  intensity: .fast),
                WorkoutSegment(name: "Recovery Jog",    distanceMiles: 0.125,  intensity: .recovery),
                WorkoutSegment(name: "Interval – 200m", distanceMiles: 0.125,  intensity: .fast),
                WorkoutSegment(name: "Cool Down",       distanceMiles: 0.500,  intensity: .easy)
            ]
        ),

        WorkoutTemplate(
            name: "VO2 Max 3-Min Intervals",
            type: "VO2 Max",
            category: .intervals, miles: 4.0, minutes: 38,
            segments: [
                WorkoutSegment(name: "Warm Up",         distanceMiles: 0.500, intensity: .easy),
                WorkoutSegment(name: "Hard Interval",   distanceMiles: 0.375, repeatCount: 5, intensity: .fast),
                WorkoutSegment(name: "Recovery Jog",    distanceMiles: 0.250, repeatCount: 5, intensity: .recovery),
                WorkoutSegment(name: "Cool Down",       distanceMiles: 0.375, intensity: .easy)
            ]
        ),

        WorkoutTemplate(
            name: "Tempo Intervals",
            type: "Tempo Interval",
            category: .intervals, miles: 5.0, minutes: 48,
            segments: [
                WorkoutSegment(name: "Warm Up",         distanceMiles: 0.750, intensity: .easy),
                WorkoutSegment(name: "Tempo Interval",  distanceMiles: 0.750, repeatCount: 4, intensity: .tempo),
                WorkoutSegment(name: "Recovery Jog",    distanceMiles: 0.125, repeatCount: 3, intensity: .recovery),
                WorkoutSegment(name: "Cool Down",       distanceMiles: 0.625, intensity: .easy)
            ]
        ),

        WorkoutTemplate(
            name: "4×800 Cruise Intervals",
            type: "Cruise Interval",
            category: .intervals, miles: 4.0, minutes: 39,
            segments: [
                WorkoutSegment(name: "Warm Up",         distanceMiles: 0.500, intensity: .easy),
                WorkoutSegment(name: "Fast Interval",   distanceMiles: 0.500, repeatCount: 4, intensity: .fast),
                WorkoutSegment(name: "Recovery Jog",    distanceMiles: 0.250, repeatCount: 3, intensity: .recovery),
                WorkoutSegment(name: "Cool Down",       distanceMiles: 0.500, intensity: .easy)
            ]
        ),

        // ── SPEED ──────────────────────────────────────────────────────────────

        WorkoutTemplate(
            name: "Fartlek Run",
            type: "Fartlek",
            category: .speed, miles: 4.0, minutes: 36,
            segments: [
                WorkoutSegment(name: "Warm Up",         distanceMiles: 0.500, intensity: .easy),
                WorkoutSegment(name: "Speed Surge",     distanceMiles: 0.200, repeatCount: 6, intensity: .fast),
                WorkoutSegment(name: "Easy Running",    distanceMiles: 0.300, repeatCount: 6, intensity: .easy),
                WorkoutSegment(name: "Cool Down",       distanceMiles: 0.500, intensity: .easy)
            ]
        ),

        WorkoutTemplate(
            name: "Tempo Run",
            type: "Tempo",
            category: .speed, miles: 5.0, minutes: 46,
            segments: [
                WorkoutSegment(name: "Warm Up",         distanceMiles: 0.750, intensity: .easy),
                WorkoutSegment(name: "Tempo Run",       distanceMiles: 3.500, intensity: .tempo),
                WorkoutSegment(name: "Cool Down",       distanceMiles: 0.750, intensity: .easy)
            ]
        ),

        WorkoutTemplate(
            name: "Hill Repeats",
            type: "Hill",
            category: .speed, miles: 3.0, minutes: 30,
            segments: [
                WorkoutSegment(name: "Warm Up",         distanceMiles: 0.500, intensity: .easy),
                WorkoutSegment(name: "Hill Sprint Up",  distanceMiles: 0.125, repeatCount: 8, intensity: .fast),
                WorkoutSegment(name: "Walk/Jog Down",   distanceMiles: 0.125, repeatCount: 8, intensity: .walk),
                WorkoutSegment(name: "Cool Down",       distanceMiles: 0.500, intensity: .easy)
            ]
        ),

        WorkoutTemplate(
            name: "Track Intervals",
            type: "Track",
            category: .speed, miles: 4.0, minutes: 37,
            segments: [
                WorkoutSegment(name: "Warm Up",         distanceMiles: 0.500, intensity: .easy),
                WorkoutSegment(name: "Fast 400",        distanceMiles: 0.250, repeatCount: 8, intensity: .fast),
                WorkoutSegment(name: "Recovery Stride", distanceMiles: 0.125, repeatCount: 8, intensity: .recovery),
                WorkoutSegment(name: "Cool Down",       distanceMiles: 0.500, intensity: .easy)
            ]
        ),

        WorkoutTemplate(
            name: "Speed Pyramids",
            type: "Speed Pyramid",
            category: .speed, miles: 5.0, minutes: 47,
            segments: [
                WorkoutSegment(name: "Warm Up",         distanceMiles: 0.750, intensity: .easy),
                WorkoutSegment(name: "Sprint – 200m",   distanceMiles: 0.125, intensity: .sprint),
                WorkoutSegment(name: "Recovery Jog",    distanceMiles: 0.125, intensity: .recovery),
                WorkoutSegment(name: "Sprint – 400m",   distanceMiles: 0.250, intensity: .fast),
                WorkoutSegment(name: "Recovery Jog",    distanceMiles: 0.125, intensity: .recovery),
                WorkoutSegment(name: "Sprint – 800m",   distanceMiles: 0.500, intensity: .fast),
                WorkoutSegment(name: "Recovery Jog",    distanceMiles: 0.125, intensity: .recovery),
                WorkoutSegment(name: "Sprint – 1200m",  distanceMiles: 0.750, intensity: .tempo),
                WorkoutSegment(name: "Recovery Jog",    distanceMiles: 0.125, intensity: .recovery),
                WorkoutSegment(name: "Sprint – 800m",   distanceMiles: 0.500, intensity: .fast),
                WorkoutSegment(name: "Recovery Jog",    distanceMiles: 0.125, intensity: .recovery),
                WorkoutSegment(name: "Sprint – 400m",   distanceMiles: 0.250, intensity: .fast),
                WorkoutSegment(name: "Recovery Jog",    distanceMiles: 0.125, intensity: .recovery),
                WorkoutSegment(name: "Sprint – 200m",   distanceMiles: 0.125, intensity: .sprint),
                WorkoutSegment(name: "Cool Down",       distanceMiles: 0.750, intensity: .easy)
            ]
        ),

        WorkoutTemplate(
            name: "Strides Workout",
            type: "Strides",
            category: .speed, miles: 3.0, minutes: 27,
            segments: [
                WorkoutSegment(name: "Warm Up",         distanceMiles: 0.500, intensity: .easy),
                WorkoutSegment(name: "Easy Run",        distanceMiles: 0.500, repeatCount: 4, intensity: .easy),
                WorkoutSegment(name: "Stride",          distanceMiles: 0.050, repeatCount: 4, intensity: .sprint),
                WorkoutSegment(name: "Cool Down",       distanceMiles: 0.500, intensity: .easy)
            ]
        ),

        // ── PROGRESSIONS ──────────────────────────────────────────────────────

        WorkoutTemplate(
            name: "Progressive Run",
            type: "Progression",
            category: .progressions, miles: 5.0, minutes: 47,
            segments: [
                WorkoutSegment(name: "Mile 1 – Easy",          distanceMiles: 1.0, intensity: .easy),
                WorkoutSegment(name: "Mile 2 – Moderate",      distanceMiles: 1.0, intensity: .moderate),
                WorkoutSegment(name: "Mile 3 – Moderate/Tempo",distanceMiles: 1.0, intensity: .tempo),
                WorkoutSegment(name: "Mile 4 – Tempo",         distanceMiles: 1.0, intensity: .tempo),
                WorkoutSegment(name: "Mile 5 – Fast",          distanceMiles: 1.0, intensity: .fast)
            ]
        ),

        WorkoutTemplate(
            name: "Negative Split Run",
            type: "Negative Split",
            category: .progressions, miles: 6.0, minutes: 56,
            segments: [
                WorkoutSegment(name: "Easy First Half",  distanceMiles: 3.0, intensity: .easy),
                WorkoutSegment(name: "Moderate Push",    distanceMiles: 1.0, intensity: .moderate),
                WorkoutSegment(name: "Tempo Effort",     distanceMiles: 1.0, intensity: .tempo),
                WorkoutSegment(name: "Fast Finish",      distanceMiles: 1.0, intensity: .fast)
            ]
        ),

        WorkoutTemplate(
            name: "Descending Distance Run",
            type: "Descending",
            category: .progressions, miles: 4.0, minutes: 36,
            segments: [
                WorkoutSegment(name: "Easy – 1.5 mi",    distanceMiles: 1.50, intensity: .easy),
                WorkoutSegment(name: "Moderate – 1.0 mi",distanceMiles: 1.00, intensity: .moderate),
                WorkoutSegment(name: "Tempo – 0.75 mi",  distanceMiles: 0.75, intensity: .tempo),
                WorkoutSegment(name: "Fast – 0.5 mi",    distanceMiles: 0.50, intensity: .fast),
                WorkoutSegment(name: "Sprint – 0.25 mi", distanceMiles: 0.25, intensity: .sprint)
            ]
        ),

        WorkoutTemplate(
            name: "Cut-Down Run",
            type: "Cut-Down",
            category: .progressions, miles: 5.0, minutes: 45,
            segments: [
                WorkoutSegment(name: "Mile 1 – Easy",    distanceMiles: 1.0, intensity: .easy),
                WorkoutSegment(name: "Mile 2 – Easy+",   distanceMiles: 1.0, intensity: .easy),
                WorkoutSegment(name: "Mile 3 – Moderate",distanceMiles: 1.0, intensity: .moderate),
                WorkoutSegment(name: "Mile 4 – Tempo",   distanceMiles: 1.0, intensity: .tempo),
                WorkoutSegment(name: "Mile 5 – Fast",    distanceMiles: 1.0, intensity: .fast)
            ]
        ),

        WorkoutTemplate(
            name: "Progression Fartlek",
            type: "Progression Fartlek",
            category: .progressions, miles: 4.0, minutes: 37,
            segments: [
                WorkoutSegment(name: "Warm Up",         distanceMiles: 0.75, intensity: .easy),
                WorkoutSegment(name: "Speed Surge 1",   distanceMiles: 0.10, intensity: .moderate),
                WorkoutSegment(name: "Easy Running",    distanceMiles: 0.15, intensity: .easy),
                WorkoutSegment(name: "Speed Surge 2",   distanceMiles: 0.15, intensity: .tempo),
                WorkoutSegment(name: "Easy Running",    distanceMiles: 0.15, intensity: .easy),
                WorkoutSegment(name: "Speed Surge 3",   distanceMiles: 0.20, intensity: .tempo),
                WorkoutSegment(name: "Easy Running",    distanceMiles: 0.15, intensity: .easy),
                WorkoutSegment(name: "Speed Surge 4",   distanceMiles: 0.25, intensity: .fast),
                WorkoutSegment(name: "Easy Running",    distanceMiles: 0.15, intensity: .easy),
                WorkoutSegment(name: "Speed Surge 5",   distanceMiles: 0.30, intensity: .fast),
                WorkoutSegment(name: "Cool Down",       distanceMiles: 0.75, intensity: .easy)
            ]
        ),

        WorkoutTemplate(
            name: "Mile Progression",
            type: "Mile Progression",
            category: .progressions, miles: 4.0, minutes: 36,
            segments: [
                WorkoutSegment(name: "Mile 1 – Easy Effort", distanceMiles: 1.0, intensity: .easy),
                WorkoutSegment(name: "Mile 2 – Moderate",    distanceMiles: 1.0, intensity: .moderate),
                WorkoutSegment(name: "Mile 3 – Tempo",       distanceMiles: 1.0, intensity: .tempo),
                WorkoutSegment(name: "Mile 4 – Race Effort", distanceMiles: 1.0, intensity: .fast)
            ]
        )
    ]

    static var byCategory: [(WorkoutCategory, [WorkoutTemplate])] {
        let categories: [WorkoutCategory] = [.intervals, .speed, .progressions]
        return categories.compactMap { cat in
            let items = library.filter { $0.category == cat }
            return items.isEmpty ? nil : (cat, items)
        }
    }
}
