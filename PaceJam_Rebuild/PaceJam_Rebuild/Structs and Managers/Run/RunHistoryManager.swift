//
//  RunHistoryManager.swift
//  PaceJam_Rebuild
//
//  Stores completed PaceJam runs in UserDefaults. No entitlements required.
//

import Foundation

// MARK: - Completed Run Model

struct CompletedRun: Identifiable, Codable {
    let id: UUID
    let startDate: Date
    let duration: TimeInterval     // seconds
    let distanceMiles: Double
    let avgCadence: Int
    let maxCadence: Int

    init(id: UUID = UUID(), startDate: Date, duration: TimeInterval,
         distanceMiles: Double, avgCadence: Int, maxCadence: Int) {
        self.id = id
        self.startDate = startDate
        self.duration = duration
        self.distanceMiles = distanceMiles
        self.avgCadence = avgCadence
        self.maxCadence = maxCadence
    }

    var formattedDate: String {
        let f = DateFormatter()
        f.dateFormat = "EEEE, h:mm a"
        return f.string(from: startDate)
    }

    var formattedDuration: String {
        let mins = Int(duration) / 60
        let secs = Int(duration) % 60
        return String(format: "%d:%02d", mins, secs)
    }

    var avgCadenceLabel: String {
        avgCadence > 0 ? "\(avgCadence) SPM" : "—"
    }
}

// MARK: - Manager

@MainActor
final class RunHistoryManager: ObservableObject {
    static let shared = RunHistoryManager()
    private let key = "pj_run_history"

    @Published var recentRuns: [CompletedRun] = []

    private init() {
        load()
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: key),
              let runs = try? JSONDecoder().decode([CompletedRun].self, from: data) else { return }
        recentRuns = runs
    }

    func save(run: CompletedRun) {
        recentRuns.insert(run, at: 0)
        if recentRuns.count > 100 { recentRuns = Array(recentRuns.prefix(100)) }
        if let data = try? JSONEncoder().encode(recentRuns) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    // MARK: - Derived stats

    var streak: Int {
        let calendar = Calendar.current
        let ranDays = Set(recentRuns.map { calendar.startOfDay(for: $0.startDate) })
        var checkDate = calendar.startOfDay(for: Date())
        if !ranDays.contains(checkDate) {
            checkDate = calendar.date(byAdding: .day, value: -1, to: checkDate)!
        }
        var count = 0
        while ranDays.contains(checkDate) {
            count += 1
            checkDate = calendar.date(byAdding: .day, value: -1, to: checkDate)!
        }
        return count
    }

    /// 7 booleans oldest→newest
    var last7DaysRan: [Bool] {
        let calendar = Calendar.current
        let ranDays = Set(recentRuns.map { calendar.startOfDay(for: $0.startDate) })
        return (0..<7).reversed().map { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: Date()) else { return false }
            return ranDays.contains(calendar.startOfDay(for: day))
        }
    }

    var weeklyRuns: [CompletedRun] {
        guard let weekAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date()) else { return [] }
        return recentRuns.filter { $0.startDate >= weekAgo }
    }

    var weeklyDistanceMiles: Double { weeklyRuns.reduce(0) { $0 + $1.distanceMiles } }
    var weeklyTotalTime: TimeInterval { weeklyRuns.reduce(0) { $0 + $1.duration } }

    var weeklyAvgCadence: Int? {
        let cadences = weeklyRuns.filter { $0.avgCadence > 0 }.map { $0.avgCadence }
        guard !cadences.isEmpty else { return nil }
        return cadences.reduce(0, +) / cadences.count
    }

    /// (day label, duration in minutes) for last 7 days
    var weeklyDurationByDay: [(String, Double)] {
        let calendar = Calendar.current
        let symbols = ["S", "M", "T", "W", "T", "F", "S"] // 0 = Sunday
        return (0..<7).map { offset in
            guard let day = calendar.date(byAdding: .day, value: -(6 - offset), to: Date()) else { return ("?", 0.0) }
            let start = calendar.startOfDay(for: day)
            let end = calendar.date(byAdding: .day, value: 1, to: start)!
            let weekday = calendar.component(.weekday, from: day)
            let label = symbols[weekday - 1]
            let minutes = recentRuns
                .filter { $0.startDate >= start && $0.startDate < end }
                .reduce(0.0) { $0 + $1.duration / 60.0 }
            return (label, minutes)
        }
    }

    var formattedWeeklyTime: String {
        let t = weeklyTotalTime
        let hours = Int(t) / 3600
        let mins = (Int(t) % 3600) / 60
        return hours > 0 ? "\(hours)hr \(mins)m" : "\(mins)m"
    }
}
