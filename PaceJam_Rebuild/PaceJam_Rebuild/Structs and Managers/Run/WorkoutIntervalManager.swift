//
//  WorkoutIntervalManager.swift
//  PaceJam_Rebuild
//
//  Tracks which workout segment is currently active based on distance covered,
//  fires local notifications on segment transitions, and exposes the current
//  target BPM so ActiveRunView can adjust music accordingly.
//

import Foundation
import UserNotifications

@MainActor
final class WorkoutIntervalManager: ObservableObject {
    static let shared = WorkoutIntervalManager()

    // MARK: - Published State

    @Published private(set) var currentSegmentIndex: Int = 0
    @Published private(set) var currentSegment: WorkoutSegment? = nil
    @Published private(set) var nextSegment: WorkoutSegment? = nil
    @Published private(set) var distanceToNextSegment: Double = 0   // miles
    @Published private(set) var targetBPM: Int = 155
    @Published private(set) var targetBPMMin: Int = 150
    @Published private(set) var targetBPMMax: Int = 160

    // MARK: - Private

    private var workout: WorkoutTemplate? = nil
    private var expandedSegments: [(segment: WorkoutSegment, startMile: Double)] = []
    private var lastNotifiedIndex: Int = -1

    private init() {}

    // MARK: - Setup

    func configure(with workout: WorkoutTemplate) {
        self.workout = workout
        self.expandedSegments = workout.expandedSegments
        self.currentSegmentIndex = 0
        self.lastNotifiedIndex = -1
        updateFromIndex(0)
        requestNotificationPermission()
    }

    func reset() {
        workout = nil
        expandedSegments = []
        currentSegmentIndex = 0
        lastNotifiedIndex = -1
        currentSegment = nil
        nextSegment = nil
        distanceToNextSegment = 0
        targetBPM = 155
        targetBPMMin = 150
        targetBPMMax = 160
    }

    // MARK: - Real-time Update

    /// Call this whenever the WorkoutManager updates distance (miles).
    /// Determines the active segment and fires transition notifications.
    func update(distanceMiles: Double) {
        guard !expandedSegments.isEmpty else { return }

        // Find which segment we're currently in
        var newIndex = expandedSegments.count - 1
        for (i, entry) in expandedSegments.enumerated() {
            let segEnd = entry.startMile + entry.segment.distanceMiles
            if distanceMiles < segEnd {
                newIndex = i
                break
            }
        }

        // Segment transition
        if newIndex != currentSegmentIndex {
            currentSegmentIndex = newIndex
            updateFromIndex(newIndex)

            // Fire a notification if we haven't already for this segment
            if newIndex != lastNotifiedIndex {
                lastNotifiedIndex = newIndex
                fireTransitionNotification(for: expandedSegments[newIndex].segment)
            }
        }

        // Update distance remaining to next segment
        if newIndex < expandedSegments.count - 1 {
            let currentEntry = expandedSegments[newIndex]
            let segEnd = currentEntry.startMile + currentEntry.segment.distanceMiles
            distanceToNextSegment = max(0, segEnd - distanceMiles)
        } else {
            distanceToNextSegment = 0
        }
    }

    // MARK: - Private Helpers

    private func updateFromIndex(_ index: Int) {
        guard index < expandedSegments.count else { return }
        let seg = expandedSegments[index].segment
        currentSegment = seg
        targetBPM = seg.intensity.targetBPM
        targetBPMMin = seg.intensity.bpmRange.lowerBound
        targetBPMMax = seg.intensity.bpmRange.upperBound

        nextSegment = index + 1 < expandedSegments.count
            ? expandedSegments[index + 1].segment
            : nil
    }

    private func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    private func fireTransitionNotification(for segment: WorkoutSegment) {
        let content = UNMutableNotificationContent()
        content.title = "Interval Change"
        content.body = "\(segment.name) — Target: \(segment.intensity.targetBPM) BPM (\(segment.intensity.label))"
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 0.1, repeats: false)
        let request = UNNotificationRequest(
            identifier: "pj-interval-\(UUID().uuidString)",
            content: content,
            trigger: trigger
        )
        UNUserNotificationCenter.current().add(request)
    }
}
