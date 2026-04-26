//
//  ActivityView.swift
//  PaceJam_Rebuild
//

import SwiftUI
import Charts

struct ActivityView: View {
    @StateObject private var cacheManager = UserLibraryCacheManager.shared
    @StateObject private var playlistManager = SpotifyPlaylistManager.shared
    @StateObject private var sessionManager = SessionManager.shared
    
    @State private var selectedWorkout: Workout? = nil
    @State private var showRunSetup = false
    @State private var runNavPath = NavigationPath()
    @State private var showLibrarySync = false
    
    // Database-backed workout data
    @State private var recentWorkouts: [Workout] = []
    @State private var weeklyWorkouts: [Workout] = []
    @State private var currentStreak: Int = 0
    
    // Computed properties from database
    private var weeklyDistance: Double {
        weeklyWorkouts.compactMap { $0.distanceDouble }.reduce(0, +)
    }
    
    private var weeklyTotalTime: Int {
        weeklyWorkouts.compactMap { $0.totalTimeSeconds }.reduce(0, +)
    }
    
    private var formattedWeeklyTime: String {
        let hours = weeklyTotalTime / 3600
        let mins = (weeklyTotalTime % 3600) / 60
        return hours > 0 ? "\(hours)hr \(mins)m" : "\(mins)m"
    }
    
    private var weeklyAvgCadence: Int? {
        let cadences = weeklyWorkouts
            .compactMap { Int($0.paceAvg.split(separator: ":").first ?? "") }
            .filter { $0 > 0 }
        guard !cadences.isEmpty else { return nil }
        return cadences.reduce(0, +) / cadences.count
    }
    
    private var weeklyDurationByDay: [(String, Double)] {
        let calendar = Calendar.current
        let symbols = ["S", "M", "T", "W", "T", "F", "S"]
        let formatter = ISO8601DateFormatter()
        
        return (0..<7).map { offset in
            guard let day = calendar.date(byAdding: .day, value: -(6 - offset), to: Date()) else {
                return ("?", 0.0)
            }
            let start = calendar.startOfDay(for: day)
            let end = calendar.date(byAdding: .day, value: 1, to: start)!
            let weekday = calendar.component(.weekday, from: day)
            let label = symbols[weekday - 1]
            
            let minutes = weeklyWorkouts
                .compactMap { workout -> Double? in
                    guard let workoutDate = formatter.date(from: workout.date),
                          workoutDate >= start && workoutDate < end,
                          let seconds = workout.totalTimeSeconds else { return nil }
                    return Double(seconds) / 60.0
                }
                .reduce(0, +)
            
            return (label, minutes)
        }
    }
    
    private var last7DaysRan: [Bool] {
        let calendar = Calendar.current
        let formatter = ISO8601DateFormatter()
        let ranDays = Set(recentWorkouts.compactMap { workout -> Date? in
            guard let date = formatter.date(from: workout.date) else { return nil }
            return calendar.startOfDay(for: date)
        })
        
        return (0..<7).reversed().map { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: Date()) else { return false }
            return ranDays.contains(calendar.startOfDay(for: day))
        }
    }

    var body: some View {
        ZStack {
            GradientBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {

                    // Header
                    HStack {
                        Text("Your Activity")
                            .font(.custom("OwnersTRIAL-Bold", size: 32))
                            .foregroundColor(.black)
                        Spacer()
                    }
                    .padding(.horizontal, 32)
                    .padding(.top, 16)

                    // Streak
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Streak")
                            .font(.custom("OwnersTRIAL-Bold", size: 14))
                            .foregroundColor(.pjPink)
                        Text(currentStreak == 0 ? "No current streak" : "\(currentStreak) day\(currentStreak == 1 ? "" : "s")")
                            .font(.custom("OwnersTRIAL-Bold", size: 26))
                            .foregroundColor(.black)
                        HStack(spacing: 6) {
                            ForEach(Array(last7DaysRan.enumerated()), id: \.offset) { _, ran in
                                Image(systemName: "flame.fill")
                                    .foregroundColor(ran ? .pjPink : .gray.opacity(0.4))
                                    .font(.system(size: 22))
                            }
                        }
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .glassCard()
                    .padding(.horizontal, 32)

                    // This Week
                    VStack(alignment: .leading, spacing: 12) {
                        Text("This Week")
                            .font(.custom("OwnersTRIAL-Bold", size: 14))
                            .foregroundColor(.pjPink)

                        if weeklyWorkouts.isEmpty {
                            Text("No runs this week")
                                .font(.custom("OwnersTRIAL-Medium", size: 15))
                                .foregroundColor(.black.opacity(0.55))
                                .frame(height: 100, alignment: .center)
                                .frame(maxWidth: .infinity)
                        } else {
                            Text(String(format: "%.1f miles", weeklyDistance))
                                .font(.custom("OwnersTRIAL-Bold", size: 28))
                                .foregroundColor(.black)

                            Chart {
                                ForEach(weeklyDurationByDay, id: \.0) { day, minutes in
                                    BarMark(x: .value("Day", day), y: .value("Minutes", minutes))
                                        .foregroundStyle(Color.pjPink)
                                        .cornerRadius(4)
                                }
                            }
                            .frame(height: 100)
                            .chartYAxis(.hidden)
                            .chartXAxis {
                                AxisMarks { _ in
                                    AxisValueLabel().font(.custom("OwnersTRIALNarrow-Medium", size: 12))
                                }
                            }
                        }

                        HStack {
                            ActivityStatLabel(
                                value: weeklyAvgCadence.map { "\($0) SPM" } ?? "—",
                                title: "Avg Cadence"
                            )
                            Spacer()
                            ActivityStatLabel(value: "\(weeklyWorkouts.count)", title: "Activities")
                            Spacer()
                            ActivityStatLabel(value: weeklyWorkouts.isEmpty ? "—" : formattedWeeklyTime, title: "Time")
                        }
                    }
                    .padding(20)
                    .glassCard()
                    .padding(.horizontal, 32)

                    // Library Sync Section
                    LibrarySyncSection(showLibrarySync: $showLibrarySync)
                        .padding(.horizontal, 32)

                    // Recent Activity
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Recent Activity")
                            .font(.custom("OwnersTRIAL-Bold", size: 14))
                            .foregroundColor(.pjPink)

                        if recentWorkouts.isEmpty {
                            Text("Complete a run to see your activity here.")
                                .font(.custom("OwnersTRIAL-Medium", size: 14))
                                .foregroundColor(.black.opacity(0.55))
                                .padding(.vertical, 8)
                        } else {
                            ForEach(recentWorkouts.prefix(5)) { workout in
                                Button {
                                    selectedWorkout = workout
                                } label: {
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text(workout.formattedDate)
                                            .font(.custom("OwnersTRIAL-Medium", size: 13))
                                            .foregroundColor(.black.opacity(0.55))
                                        HStack {
                                            ActivityStatLabel(
                                                value: String(format: "%.2f", workout.distanceDouble ?? 0),
                                                title: "Miles"
                                            )
                                            Spacer()
                                            ActivityStatLabel(
                                                value: formatDuration(seconds: workout.totalTimeSeconds ?? 0),
                                                title: "Time"
                                            )
                                            Spacer()
                                            ActivityStatLabel(
                                                value: workout.paceAvg.isEmpty ? "—" : workout.paceAvg,
                                                title: "Avg Pace"
                                            )
                                        }
                                    }
                                    .padding(.vertical, 8)
                                }
                                .buttonStyle(.plain)

                                if workout.id != recentWorkouts.prefix(5).last?.id { Divider() }
                            }
                        }
                    }
                    .padding(20)
                    .glassCard()
                    .padding(.horizontal, 32)
                    .padding(.bottom, 100)
                }
            }
        }
        .sheet(isPresented: $showLibrarySync) {
            LibrarySyncSheetView()
        }
        .sheet(item: $selectedWorkout) { workout in
            RunDetailSheet(workout: workout, onRerun: {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    RunSetupState.shared.reset()
                    showRunSetup = true
                }
            })
        }
        .fullScreenCover(isPresented: $showRunSetup) {
            NavigationStack(path: $runNavPath) {
                RunSetupFlowView(navPath: $runNavPath)
                    .navigationDestination(for: String.self) { route in
                        if route == "activeRun" { ActiveRunView() }
                    }
            }
            .onChange(of: RunSetupState.shared.popToRoot) { _, shouldPop in
                if shouldPop {
                    runNavPath = NavigationPath()
                    showRunSetup = false
                    RunSetupState.shared.popToRoot = false
                }
            }
        }
        .onAppear {
            loadWorkoutData()
        }
    }
    
    // MARK: - Helper Functions
    
    private func loadWorkoutData() {
        guard let userID = sessionManager.currentUser?.userID else { return }
        
        // Load recent workouts (last 100)
        recentWorkouts = DatabaseManager.shared.getWorkouts(forUserID: userID, limit: 100)
        
        // Load weekly workouts
        weeklyWorkouts = DatabaseManager.shared.getWeeklyWorkouts(forUserID: userID)
        
        // Load current streak
        currentStreak = DatabaseManager.shared.getCurrentStreak(forUserID: userID)
    }
    
    private func formatDuration(seconds: Int) -> String {
        let mins = seconds / 60
        let secs = seconds % 60
        return String(format: "%d:%02d", mins, secs)
    }
}

// MARK: - Run Detail Sheet

private struct RunDetailSheet: View {
    let workout: Workout
    let onRerun: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            GradientBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {

                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(workout.formattedDate)
                                .font(.custom("OwnersTRIAL-Bold", size: 24))
                                .foregroundColor(.black)
                            Text("Running")
                                .font(.custom("OwnersTRIAL-Medium", size: 14))
                                .foregroundColor(.black.opacity(0.55))
                        }
                        Spacer()
                        Button { dismiss() } label: {
                            Text("Done")
                                .font(.custom("OwnersTRIALNarrow-Bold", size: 15))
                                .foregroundColor(.black)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                                .glassCard(cornerRadius: 14)
                        }
                    }
                    .padding(.horizontal, 28)
                    .padding(.top, 24)

                    VStack(spacing: 14) {
                        HStack {
                            PostStatItem(
                                value: String(format: "%.2f mi", workout.distanceDouble ?? 0),
                                label: "Distance"
                            )
                            Spacer()
                            PostStatItem(
                                value: formatDuration(seconds: workout.totalTimeSeconds ?? 0),
                                label: "Time"
                            )
                            Spacer()
                            PostStatItem(
                                value: workout.paceAvg.isEmpty ? "—" : workout.paceAvg,
                                label: "Avg Pace"
                            )
                        }
                    }
                    .padding(20)
                    .glassCard()
                    .padding(.horizontal, 28)

                    Button {
                        dismiss()
                        onRerun()
                    } label: {
                        Text("Re-run This Workout")
                            .font(.custom("OwnersTRIALNarrow-Bold", size: 18))
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                    }
                    .buttonStyle(.glass)
                    .clipShape(Capsule())
                    .padding(.horizontal, 28)
                    .padding(.bottom, 40)
                }
            }
        }
        .presentationDragIndicator(.visible)
    }
    
    private func formatDuration(seconds: Int) -> String {
        let mins = seconds / 60
        let secs = seconds % 60
        return String(format: "%d:%02d", mins, secs)
    }
}

// MARK: - Helpers

private struct ActivityStatLabel: View {
    let value: String
    let title: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.custom("OwnersTRIAL-Bold", size: 17)).foregroundColor(.black)
            Text(title).font(.custom("OwnersTRIAL-Medium", size: 11)).foregroundColor(.black.opacity(0.55))
        }
    }
}

private struct PostStatItem: View {
    let value: String
    let label: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.custom("OwnersTRIALNarrow-Medium", size: 12))
                .foregroundColor(.black.opacity(0.55))
            Text(value)
                .font(.custom("OwnersTRIAL-Bold", size: 18))
                .foregroundColor(.black)
        }
    }
}

// MARK: - Library Sync Section

private struct LibrarySyncSection: View {
    @StateObject private var cacheManager = UserLibraryCacheManager.shared
    @StateObject private var playlistManager = SpotifyPlaylistManager.shared
    @Binding var showLibrarySync: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Music Library")
                .font(.custom("OwnersTRIAL-Bold", size: 14))
                .foregroundColor(.pjPink)
            
            let stats = cacheManager.getAnalysisStats()
            
            VStack(alignment: .leading, spacing: 16) {
                // Library Stats
                HStack(spacing: 20) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(cacheManager.cachedTracks.count)")
                            .font(.custom("OwnersTRIAL-Bold", size: 24))
                            .foregroundColor(.black)
                        Text("Songs Cached")
                            .font(.custom("OwnersTRIAL-Medium", size: 11))
                            .foregroundColor(.black.opacity(0.55))
                    }
                    
                    Divider()
                        .frame(height: 40)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(stats.analyzed)")
                            .font(.custom("OwnersTRIAL-Bold", size: 24))
                            .foregroundColor(.black)
                        Text("With BPM Data")
                            .font(.custom("OwnersTRIAL-Medium", size: 11))
                            .foregroundColor(.black.opacity(0.55))
                    }
                    
                    Divider()
                        .frame(height: 40)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(playlistManager.playlists.count)")
                            .font(.custom("OwnersTRIAL-Bold", size: 24))
                            .foregroundColor(.black)
                        Text("Playlists")
                            .font(.custom("OwnersTRIAL-Medium", size: 11))
                            .foregroundColor(.black.opacity(0.55))
                    }
                }
                
                // Progress Bar
                if stats.total > 0 {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Analysis Progress")
                                .font(.custom("OwnersTRIAL-Medium", size: 11))
                                .foregroundColor(.black.opacity(0.55))
                            Spacer()
                            Text("\(Int(stats.percentage))%")
                                .font(.custom("OwnersTRIAL-Bold", size: 11))
                                .foregroundColor(stats.percentage > 50 ? .green : .orange)
                        }
                        
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(Color.black.opacity(0.1))
                                    .frame(height: 6)
                                
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(stats.percentage > 50 ? Color.green : Color.orange)
                                    .frame(width: geo.size.width * stats.percentage / 100, height: 6)
                            }
                        }
                        .frame(height: 6)
                    }
                }
                
                // Sync Button
                Button {
                    showLibrarySync = true
                } label: {
                    HStack {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 16, weight: .semibold))
                        Text("Sync Music Library")
                            .font(.custom("OwnersTRIALNarrow-Bold", size: 15))
                    }
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .glassButton(cornerRadius: 20)
                }
            }
        }
        .padding(20)
        .glassCard()
        .onAppear {
            cacheManager.loadCacheFromDatabase()
            playlistManager.loadPlaylistsFromCache()
        }
    }
}

// MARK: - Library Sync Sheet

private struct LibrarySyncSheetView: View {
    @StateObject private var cacheManager = UserLibraryCacheManager.shared
    @StateObject private var playlistManager = SpotifyPlaylistManager.shared
    @Environment(\.dismiss) private var dismiss
    
    @State private var isSyncingSongs = false
    @State private var isSyncingPlaylists = false
    @State private var isAnalyzing = false
    @State private var showBatchAnalysis = false
    
    var body: some View {
        ZStack {
            GradientBackground()
            
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 24) {
                    
                    // Header
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Music Library")
                                .font(.custom("OwnersTRIAL-Bold", size: 32))
                                .foregroundColor(.black)
                            Text("Sync your Spotify library and analyze song tempos")
                                .font(.custom("OwnersTRIAL-Medium", size: 14))
                                .foregroundColor(.black.opacity(0.55))
                        }
                        Spacer()
                        Button {
                            dismiss()
                        } label: {
                            Text("Done")
                                .font(.custom("OwnersTRIALNarrow-Bold", size: 15))
                                .foregroundColor(.black)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                                .glassCard(cornerRadius: 14)
                        }
                    }
                    .padding(.horizontal, 28)
                    .padding(.top, 24)
                    
                    // Quick Actions
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Quick Actions")
                            .font(.custom("OwnersTRIAL-Bold", size: 14))
                            .foregroundColor(.pjPink)
                        
                        // Sync Songs
                        Button {
                            Task {
                                isSyncingSongs = true
                                await cacheManager.syncLibraryFromSpotify()
                                isSyncingSongs = false
                            }
                        } label: {
                            HStack {
                                if isSyncingSongs {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .black))
                                        .scaleEffect(0.8)
                                } else {
                                    Image(systemName: "music.note.list")
                                        .font(.system(size: 18, weight: .semibold))
                                }
                                
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(isSyncingSongs ? "Syncing Songs..." : "Sync Songs from Spotify")
                                        .font(.custom("OwnersTRIAL-Bold", size: 15))
                                        .foregroundColor(.black)
                                    Text("Updates your local song library")
                                        .font(.custom("OwnersTRIAL-Medium", size: 11))
                                        .foregroundColor(.black.opacity(0.55))
                                }
                                
                                Spacer()
                                
                                if !isSyncingSongs {
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(.black.opacity(0.3))
                                }
                            }
                            .padding(16)
                            .glassButton(cornerRadius: 16)
                        }
                        .disabled(isSyncingSongs)
                        
                        // Sync Playlists
                        Button {
                            Task {
                                isSyncingPlaylists = true
                                await playlistManager.refreshPlaylists()
                                isSyncingPlaylists = false
                            }
                        } label: {
                            HStack {
                                if isSyncingPlaylists {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .black))
                                        .scaleEffect(0.8)
                                } else {
                                    Image(systemName: "music.note.list")
                                        .font(.system(size: 18, weight: .semibold))
                                }
                                
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(isSyncingPlaylists ? "Syncing Playlists..." : "Sync Playlists")
                                        .font(.custom("OwnersTRIAL-Bold", size: 15))
                                        .foregroundColor(.black)
                                    Text("Updates your playlist library")
                                        .font(.custom("OwnersTRIAL-Medium", size: 11))
                                        .foregroundColor(.black.opacity(0.55))
                                }
                                
                                Spacer()
                                
                                if !isSyncingPlaylists {
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(.black.opacity(0.3))
                                }
                            }
                            .padding(16)
                            .glassButton(cornerRadius: 16)
                        }
                        .disabled(isSyncingPlaylists)
                        
                        // Quick Analyze
                        Button {
                            Task {
                                isAnalyzing = true
                                await cacheManager.analyzeUnanalyzedSongs(limit: 50)
                                isAnalyzing = false
                            }
                        } label: {
                            HStack {
                                if isAnalyzing {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .black))
                                        .scaleEffect(0.8)
                                } else {
                                    Image(systemName: "waveform.and.magnifyingglass")
                                        .font(.system(size: 18, weight: .semibold))
                                }
                                
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(isAnalyzing ? "Analyzing..." : "Analyze 50 Songs")
                                        .font(.custom("OwnersTRIAL-Bold", size: 15))
                                        .foregroundColor(.black)
                                    Text("Quick BPM analysis batch")
                                        .font(.custom("OwnersTRIAL-Medium", size: 11))
                                        .foregroundColor(.black.opacity(0.55))
                                }
                                
                                Spacer()
                                
                                if !isAnalyzing {
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(.black.opacity(0.3))
                                }
                            }
                            .padding(16)
                            .glassButton(cornerRadius: 16)
                        }
                        .disabled(isAnalyzing)
                    }
                    .padding(20)
                    .glassCard()
                    .padding(.horizontal, 28)
                    
                    // Library Stats
                    let stats = cacheManager.getAnalysisStats()
                    
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Library Status")
                            .font(.custom("OwnersTRIAL-Bold", size: 14))
                            .foregroundColor(.pjPink)
                        
                        HStack(spacing: 20) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("\(cacheManager.cachedTracks.count)")
                                    .font(.custom("OwnersTRIAL-Bold", size: 28))
                                    .foregroundColor(.black)
                                Text("Total Songs")
                                    .font(.custom("OwnersTRIAL-Medium", size: 12))
                                    .foregroundColor(.black.opacity(0.55))
                            }
                            
                            Spacer()
                            
                            VStack(alignment: .leading, spacing: 6) {
                                Text("\(stats.analyzed)")
                                    .font(.custom("OwnersTRIAL-Bold", size: 28))
                                    .foregroundColor(.green)
                                Text("With BPM")
                                    .font(.custom("OwnersTRIAL-Medium", size: 12))
                                    .foregroundColor(.black.opacity(0.55))
                            }
                            
                            Spacer()
                            
                            VStack(alignment: .leading, spacing: 6) {
                                Text("\(stats.total - stats.analyzed)")
                                    .font(.custom("OwnersTRIAL-Bold", size: 28))
                                    .foregroundColor(.orange)
                                Text("Unanalyzed")
                                    .font(.custom("OwnersTRIAL-Medium", size: 12))
                                    .foregroundColor(.black.opacity(0.55))
                            }
                        }
                        
                        if stats.total > 0 {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text("Completion")
                                        .font(.custom("OwnersTRIAL-Medium", size: 12))
                                        .foregroundColor(.black.opacity(0.55))
                                    Spacer()
                                    Text("\(Int(stats.percentage))%")
                                        .font(.custom("OwnersTRIAL-Bold", size: 14))
                                        .foregroundColor(stats.percentage > 50 ? .green : .orange)
                                }
                                
                                GeometryReader { geo in
                                    ZStack(alignment: .leading) {
                                        RoundedRectangle(cornerRadius: 6)
                                            .fill(Color.black.opacity(0.1))
                                            .frame(height: 8)
                                        
                                        RoundedRectangle(cornerRadius: 6)
                                            .fill(stats.percentage > 50 ? Color.green : Color.orange)
                                            .frame(width: geo.size.width * stats.percentage / 100, height: 8)
                                    }
                                }
                                .frame(height: 8)
                            }
                        }
                    }
                    .padding(20)
                    .glassCard()
                    .padding(.horizontal, 28)
                    
                    // Batch Analysis
                    if stats.total - stats.analyzed > 0 {
                        VStack(alignment: .leading, spacing: 14) {
                            Text("Batch Analysis")
                                .font(.custom("OwnersTRIAL-Bold", size: 14))
                                .foregroundColor(.pjPink)
                            
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .foregroundColor(.orange)
                                        .font(.system(size: 20))
                                    
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("\(stats.total - stats.analyzed) songs need analysis")
                                            .font(.custom("OwnersTRIAL-Bold", size: 15))
                                            .foregroundColor(.black)
                                        
                                        let minutes = Int(Double(stats.total - stats.analyzed) * 0.2 / 60)
                                        Text("Estimated time: ~\(minutes) minutes")
                                            .font(.custom("OwnersTRIAL-Medium", size: 12))
                                            .foregroundColor(.black.opacity(0.55))
                                    }
                                }
                                
                                Text("Batch analysis will analyze ALL songs without BPM data. This ensures you have the best music selection during workouts.")
                                    .font(.custom("OwnersTRIAL-Medium", size: 12))
                                    .foregroundColor(.black.opacity(0.55))
                                    .fixedSize(horizontal: false, vertical: true)
                                
                                Button {
                                    showBatchAnalysis = true
                                } label: {
                                    HStack {
                                        Image(systemName: "waveform.and.magnifyingglass")
                                            .font(.system(size: 16, weight: .semibold))
                                        Text("Start Batch Analysis")
                                            .font(.custom("OwnersTRIALNarrow-Bold", size: 15))
                                    }
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(Color.orange)
                                    .clipShape(Capsule())
                                }
                            }
                        }
                        .padding(20)
                        .glassCard()
                        .padding(.horizontal, 28)
                    }
                    
                    Spacer(minLength: 40)
                }
            }
        }
        .sheet(isPresented: $showBatchAnalysis) {
            BatchAnalysisSheetView()
        }
        .onAppear {
            cacheManager.loadCacheFromDatabase()
            playlistManager.loadPlaylistsFromCache()
        }
    }
}

// MARK: - Batch Analysis Sheet

private struct BatchAnalysisSheetView: View {
    @StateObject private var cacheManager = UserLibraryCacheManager.shared
    @Environment(\.dismiss) private var dismiss
    
    @State private var batchSize: Double = 5
    @State private var isStarted = false
    
    var body: some View {
        ZStack {
            GradientBackground()
            
            VStack(spacing: 0) {
                // Header
                HStack {
                    Button("Cancel") {
                        if !cacheManager.isAnalyzing {
                            dismiss()
                        }
                    }
                    .font(.custom("OwnersTRIALNarrow-Medium", size: 15))
                    .foregroundColor(.black)
                    .disabled(cacheManager.isAnalyzing)
                    
                    Spacer()
                    
                    Text("Batch Analysis")
                        .font(.custom("OwnersTRIAL-Bold", size: 18))
                        .foregroundColor(.black)
                    
                    Spacer()
                    
                    Button("Cancel") {
                        if !cacheManager.isAnalyzing {
                            dismiss()
                        }
                    }
                    .font(.custom("OwnersTRIALNarrow-Medium", size: 15))
                    .foregroundColor(.clear)
                    .disabled(true)
                }
                .padding(.horizontal, 28)
                .padding(.vertical, 16)
                
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 24) {
                        
                        // Icon & Title
                        VStack(spacing: 16) {
                            Image(systemName: "waveform.and.magnifyingglass")
                                .font(.system(size: 60, weight: .medium))
                                .foregroundColor(.orange)
                            
                            let stats = cacheManager.getAnalysisStats()
                            let unanalyzedCount = stats.total - stats.analyzed
                            
                            Text("\(unanalyzedCount) songs to analyze")
                                .font(.custom("OwnersTRIAL-Bold", size: 24))
                                .foregroundColor(.black)
                        }
                        .padding(.top, 20)
                        
                        // Progress (if analyzing)
                        if cacheManager.isAnalyzing || isStarted {
                            VStack(spacing: 14) {
                                GeometryReader { geo in
                                    ZStack(alignment: .leading) {
                                        RoundedRectangle(cornerRadius: 8)
                                            .fill(Color.black.opacity(0.1))
                                            .frame(height: 12)
                                        
                                        RoundedRectangle(cornerRadius: 8)
                                            .fill(Color.orange)
                                            .frame(width: geo.size.width * cacheManager.analysisProgress, height: 12)
                                    }
                                }
                                .frame(height: 12)
                                
                                HStack {
                                    Text("Progress")
                                        .font(.custom("OwnersTRIAL-Medium", size: 12))
                                        .foregroundColor(.black.opacity(0.55))
                                    Spacer()
                                    Text("\(Int(cacheManager.analysisProgress * 100))%")
                                        .font(.custom("OwnersTRIAL-Bold", size: 14))
                                        .foregroundColor(.orange)
                                }
                                
                                Text(cacheManager.analysisStatus)
                                    .font(.custom("OwnersTRIAL-Medium", size: 13))
                                    .foregroundColor(.black.opacity(0.65))
                                    .multilineTextAlignment(.center)
                                    .lineLimit(2)
                            }
                            .padding(20)
                            .glassCard()
                            .padding(.horizontal, 28)
                        }
                        
                        // Settings (before starting)
                        if !isStarted && !cacheManager.isAnalyzing {
                            VStack(alignment: .leading, spacing: 16) {
                                Text("Settings")
                                    .font(.custom("OwnersTRIAL-Bold", size: 14))
                                    .foregroundColor(.pjPink)
                                
                                VStack(alignment: .leading, spacing: 12) {
                                    HStack {
                                        Text("Batch Size")
                                            .font(.custom("OwnersTRIAL-Medium", size: 13))
                                            .foregroundColor(.black)
                                        Spacer()
                                        Text("\(Int(batchSize)) songs/sec")
                                            .font(.custom("OwnersTRIAL-Bold", size: 13))
                                            .foregroundColor(.black.opacity(0.55))
                                    }
                                    
                                    Slider(value: $batchSize, in: 1...5, step: 1)
                                        .tint(.orange)
                                        .disabled(true) // Lock to 5 for API limit
                                    
                                    Text("API rate limit: 5 requests per second (fixed)")
                                        .font(.custom("OwnersTRIAL-Medium", size: 11))
                                        .foregroundColor(.black.opacity(0.55))
                                }
                            }
                            .padding(20)
                            .glassCard()
                            .padding(.horizontal, 28)
                            
                            // Time Estimate
                            let stats = cacheManager.getAnalysisStats()
                            let unanalyzedCount = stats.total - stats.analyzed
                            let estimatedMinutes = Int(Double(unanalyzedCount) / 5.0 / 60.0) // 5 songs per second
                            
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    Image(systemName: "clock.fill")
                                        .foregroundColor(.orange)
                                    Text("Estimated Time: ~\(max(1, estimatedMinutes)) minutes")
                                        .font(.custom("OwnersTRIAL-Bold", size: 14))
                                        .foregroundColor(.black)
                                }
                                
                                Text("Keep the app open and your device unlocked during analysis. You can use other apps, but don't close PaceJam.")
                                    .font(.custom("OwnersTRIAL-Medium", size: 12))
                                    .foregroundColor(.black.opacity(0.65))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(16)
                            .background(Color.orange.opacity(0.15))
                            .cornerRadius(12)
                            .padding(.horizontal, 28)
                        }
                        
                        Spacer(minLength: 40)
                    }
                }
                
                // Action Buttons
                VStack(spacing: 12) {
                    if !isStarted && !cacheManager.isAnalyzing {
                        Button {
                            isStarted = true
                            Task {
                                await cacheManager.batchAnalyzeAllSongs(batchSize: Int(batchSize))
                            }
                        } label: {
                            HStack {
                                Image(systemName: "play.fill")
                                    .font(.system(size: 16, weight: .semibold))
                                Text("Start Analysis")
                                    .font(.custom("OwnersTRIALNarrow-Bold", size: 18))
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(Color.orange)
                            .clipShape(Capsule())
                        }
                    } else if cacheManager.isAnalyzing {
                        Button {
                            cacheManager.cancelBatchAnalysis()
                            isStarted = false
                        } label: {
                            HStack {
                                Image(systemName: "stop.fill")
                                    .font(.system(size: 16, weight: .semibold))
                                Text("Stop Analysis")
                                    .font(.custom("OwnersTRIALNarrow-Bold", size: 18))
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(Color.red)
                            .clipShape(Capsule())
                        }
                    } else {
                        // Complete
                        Button {
                            dismiss()
                        } label: {
                            HStack {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 16, weight: .semibold))
                                Text("Done")
                                    .font(.custom("OwnersTRIALNarrow-Bold", size: 18))
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(Color.green)
                            .clipShape(Capsule())
                        }
                    }
                }
                .padding(.horizontal, 28)
                .padding(.bottom, 20)
            }
        }
    }
}

#Preview {
    ActivityView()
}
