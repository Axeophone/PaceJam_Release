//
//  ActiveRunView.swift
//  PaceJam_Rebuild
//
//  Live run screen.
//  Stats cards are ALWAYS visible (not gated behind pause).
//  Pause state only changes the bottom controls (pause ↔ Finish Workout + Resume).
//

import SwiftUI

struct ActiveRunView: View {
    @StateObject private var workoutManager    = WorkoutManager.shared
    @StateObject private var playbackManager   = SpotifyPlaybackManager.shared
    @StateObject private var setupState        = RunSetupState.shared
    @StateObject private var adaptiveSelector  = AdaptiveMusicSelector.shared
    @StateObject private var intervalManager   = WorkoutIntervalManager.shared
    @StateObject private var musicCoordinator  = ReactiveMusicCoordinator.shared

    @State private var showPostRun              = false
    @State private var isPaused                 = false
    @State private var showFinishConfirmation   = false

    // Music toast
    @State private var toastTrack               = ""
    @State private var showTrackToast           = false
    
    // 🆕 Spotify device check
    @State private var showSpotifyDeviceAlert   = false
    @State private var hasCheckedDevice         = false

    // Loading state — hides until music is ready or 3s elapse
    @State private var isStartingUp             = true

    // Interval transition banner
    @State private var showSegmentBanner        = false
    @State private var segmentBannerName        = ""

    // Out-of-range warning (15s outside target BPM)
    @State private var outOfRangeStart: Date?   = nil
    @State private var isOutOfRange             = false

    private var targetMin: Int { intervalManager.targetBPMMin }
    private var targetMax: Int { intervalManager.targetBPMMax }
    private var targetBPM: Int { intervalManager.targetBPM }

    var body: some View {
        ZStack(alignment: .top) {
            GradientBackground()

            VStack(spacing: 10) {
                Image("PaceJam")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 54, height: 54)
                    .padding(.top, 6)

                // Music player card
                MusicPlayerCard(
                    trackName: playbackManager.currentTrack,
                    artistName: playbackManager.currentArtist,
                    bpm: playbackManager.tempo,
                    isPlaying: playbackManager.isPlaying,
                    onPrevious: { Task { await playbackManager.previousTrack() } },
                    onPlayPause: {
                        Task {
                            if playbackManager.isPlaying { await playbackManager.pause() }
                            else { await playbackManager.play() }
                        }
                    },
                    onNext: { Task { await playbackManager.nextTrack() } }
                )
                .padding(.horizontal, 28)
                .overlay(alignment: .center) {
                    // Loading overlay while Spotify is initializing
                    if isStartingUp {
                        ZStack {
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .fill(.ultraThinMaterial)
                            VStack(spacing: 10) {
                                ProgressView()
                                    .tint(Color.pjPink)
                                Text("Starting music…")
                                    .font(.custom("OwnersTRIAL-Medium", size: 14))
                                    .foregroundColor(.black.opacity(0.55))
                            }
                        }
                        .padding(.horizontal, 28)
                        .transition(.opacity)
                    }
                }
                .animation(.easeOut(duration: 0.4), value: isStartingUp)

                // Workout progress bar
                if setupState.mode == .target, let workout = setupState.selectedWorkout {
                    WorkoutProgressBar(workout: workout, currentIndex: intervalManager.currentSegmentIndex)
                        .padding(.horizontal, 40)
                }

                // Stats card
                if setupState.mode == .target {
                    TargetStatsCard(
                        current: workoutManager.currentSPM,
                        targetMin: targetMin,
                        targetMax: targetMax,
                        targetBPM: targetBPM,
                        currentSegmentName: intervalManager.currentSegment?.name ?? "—",
                        nextSegmentName: intervalManager.nextSegment?.name,
                        distanceToNext: intervalManager.distanceToNextSegment,
                        distance: workoutManager.distanceMiles,
                        elapsed: workoutManager.workoutTime,
                        currentPace: currentPaceString(),
                        isOutOfRange: isOutOfRange
                    )
                    .padding(.horizontal, 40)
                } else {
                    ResponsiveCadenceCard(
                        cadence: workoutManager.currentSPM,
                        currentPace: currentPaceString(),
                        distance: workoutManager.distanceMiles,
                        elapsed: workoutManager.workoutTime,
                        avgPace: currentPaceString()
                    )
                    .padding(.horizontal, 40)
                }

                Spacer(minLength: 0)

                bottomControls
                    .padding(.bottom, 24)
            }

            // Segment transition banner
            if showSegmentBanner {
                VStack {
                    HStack(spacing: 10) {
                        Image(systemName: "flag.fill")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.pjPink)
                        Text("Now: \(segmentBannerName)")
                            .font(.custom("OwnersTRIAL-Bold", size: 15))
                            .foregroundColor(.black)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .glassEffect(.regular, in: Capsule())
                    .shadow(color: .black.opacity(0.1), radius: 8, y: 4)
                    .padding(.top, 60)
                    Spacer()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
                .zIndex(2)
            }

            // Music switch toast
            if showTrackToast {
                MusicSwitchToast(trackName: toastTrack)
                    .padding(.top, showSegmentBanner ? 110 : 60)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(1)
            }
        }
        .ignoresSafeArea(edges: .top)
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .navigationBarHidden(true)
        .confirmationDialog("End this run?", isPresented: $showFinishConfirmation, titleVisibility: .visible) {
            Button("Finish Workout", role: .destructive) {
                workoutManager.stopWorkout()
                saveWorkoutToDatabase()
                showPostRun = true
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Your run will be saved and you'll see your summary.")
        }
        .sheet(isPresented: $showPostRun) {
            PostRunView()
        }
        .alert("Spotify Not Ready", isPresented: $showSpotifyDeviceAlert) {
            Button("Open Spotify", role: .none) {
                // Open Spotify app
                if let spotifyURL = URL(string: "spotify://") {
                    UIApplication.shared.open(spotifyURL)
                }
            }
            Button("Continue Without Music", role: .cancel) {}
        } message: {
            Text("Please open the Spotify app and play any song, then try again. Music controls will work once Spotify is active.")
        }
        .onAppear {
            playbackManager.resetPlayHistory()
            workoutManager.startWorkout()
            if let workout = setupState.selectedWorkout {
                intervalManager.configure(with: workout)
            } else {
                intervalManager.reset()
            }
            Task {
                // 🆕 Check for available Spotify device first
                let hasDevice = await playbackManager.ensureActiveDevice()
                hasCheckedDevice = true
                
                if !hasDevice {
                    // Show alert to user
                    await MainActor.run {
                        showSpotifyDeviceAlert = true
                    }
                }
                
                await playbackManager.refreshPlaybackState()
                await musicCoordinator.startReactiveMusic()
            }
            // 🆕 Start active polling to keep track info fresh
            playbackManager.startActivePolling()
            
            // Auto-dismiss loading after 4s fallback
            DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
                withAnimation { isStartingUp = false }
            }
        }
        .onDisappear {
            workoutManager.stopWorkout()
            // 🆕 Stop polling when run ends
            playbackManager.stopActivePolling()
        }
        .onChange(of: playbackManager.currentTrack) { _, newTrack in
            guard !newTrack.isEmpty, newTrack != "—" else { return }
            // First real track — hide loading state
            withAnimation { isStartingUp = false }
            playbackManager.recordTrackPlay(name: newTrack, artist: playbackManager.currentArtist)
            toastTrack = newTrack
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { showTrackToast = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                withAnimation(.easeOut(duration: 0.3)) { showTrackToast = false }
            }
        }
        .onChange(of: workoutManager.currentSPM) { _, newSPM in
            // Responsive mode: music reacts to current pace
            if setupState.mode == .responsive && newSPM > 0 {
                Task { await musicCoordinator.reactToPaceChange(newPace: newSPM) }
            }
            // Target mode: track if user is out of range
            if setupState.mode == .target {
                trackOutOfRange(spm: newSPM)
            }
        }
        .onChange(of: workoutManager.distanceMiles) { _, newDistance in
            // Target mode: update interval manager to detect segment transitions
            if setupState.mode == .target {
                intervalManager.update(distanceMiles: newDistance)
            }
        }
        .onChange(of: intervalManager.currentSegmentIndex) { _, newIndex in
            guard setupState.mode == .target else { return }
            Task {
                let bpm = intervalManager.targetBPM
                await musicCoordinator.reactToIntervalChange(targetBPM: bpm)
            }
            // Segment transition feedback
            if let name = intervalManager.currentSegment?.name {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                segmentBannerName = name
                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { showSegmentBanner = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                    withAnimation(.easeOut(duration: 0.4)) { showSegmentBanner = false }
                }
            }
        }
    }

    // MARK: - Out-of-Range Tracking

    private func trackOutOfRange(spm: Int) {
        guard setupState.mode == .target, targetMin > 0, targetMax > 0 else { return }
        let inRange = spm >= targetMin && spm <= targetMax
        if inRange {
            outOfRangeStart = nil
            if isOutOfRange { withAnimation { isOutOfRange = false } }
        } else {
            if outOfRangeStart == nil { outOfRangeStart = Date() }
            if let start = outOfRangeStart, Date().timeIntervalSince(start) >= 15, !isOutOfRange {
                withAnimation { isOutOfRange = true }
            }
        }
    }

    // MARK: - Bottom Controls

    @ViewBuilder
    private var bottomControls: some View {
        if isPaused {
            HStack(spacing: 16) {
                Button {
                    showFinishConfirmation = true
                } label: {
                    Text("Finish Workout")
                        .font(.custom("OwnersTRIALNarrow-Bold", size: 18))
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .glassCard(cornerRadius: 30)
                }

                Button {
                    withAnimation { isPaused = false }
                    Task { workoutManager.startWorkout(); await playbackManager.play() }
                } label: {
                    ZStack {
                        Circle()
                            .glassEffect(.regular, in: Circle())
                            .frame(width: 58, height: 58)
                        Image(systemName: "play.fill")
                            .font(.system(size: 20))
                            .foregroundColor(.white)
                            .offset(x: 2)
                    }
                }
            }
            .padding(.horizontal, 40)
        } else {
            Button {
                withAnimation { isPaused = true }
                workoutManager.stopWorkout()
                Task { await playbackManager.pause() }
            } label: {
                ZStack {
                    Circle()
                        .glassEffect(.regular, in: Circle())
                        .frame(width: 70, height: 70)
                    Image(systemName: "pause.fill")
                        .font(.system(size: 24))
                        .foregroundColor(.white)
                }
            }
        }
    }

    private func currentPaceString() -> String {
        guard workoutManager.distanceMiles > 0, workoutManager.workoutTime > 0 else { return "—" }
        
        // Calculate current pace based on actual distance and time
        let secondsPerMile = workoutManager.workoutTime / workoutManager.distanceMiles
        let minutes = Int(secondsPerMile) / 60
        let seconds = Int(secondsPerMile) % 60
        
        return String(format: "%d:%02d", minutes, seconds)
    }

    private func saveWorkoutToDatabase() {
        guard let userID = SessionManager.shared.currentUser?.userID else { return }
        let workout = workoutManager.getWorkoutSummary(userID: userID)
        guard let workoutID = DatabaseManager.shared.saveWorkout(workout) else { return }
        for split in workoutManager.mileSplits {
            if let splitID = DatabaseManager.shared.saveSplit(split) {
                DatabaseManager.shared.linkSplitToWorkout(splitID: splitID, workoutID: workoutID)
            }
        }
    }
}

// MARK: - Target Stats Card

private struct TargetStatsCard: View {
    let current: Int
    let targetMin: Int
    let targetMax: Int
    let targetBPM: Int
    let currentSegmentName: String
    let nextSegmentName: String?
    let distanceToNext: Double
    let distance: Double
    let elapsed: TimeInterval
    let currentPace: String
    let isOutOfRange: Bool

    var body: some View {
        VStack(spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Current SPM")
                        .font(.custom("OwnersTRIALNarrow-Medium", size: 14))
                        .foregroundColor(.black.opacity(0.55))
                    Text("\(current)")
                        .font(.custom("OwnersTRIALNarrow-Bold", size: 64))
                        .foregroundColor(isOutOfRange ? .orange : .black)
                        .animation(.easeInOut(duration: 0.3), value: isOutOfRange)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 0) {
                    Text("Target")
                        .font(.custom("OwnersTRIALNarrow-Medium", size: 14))
                        .foregroundColor(.black.opacity(0.55))
                    Text("\(targetBPM)")
                        .font(.custom("OwnersTRIALNarrow-Bold", size: 52))
                        .foregroundColor(.black)
                    Text("\(targetMin)–\(targetMax) BPM")
                        .font(.custom("OwnersTRIALNarrow-Medium", size: 12))
                        .foregroundColor(.black.opacity(0.55))
                }
            }

            BPMRangeBar(current: current, targetMin: targetMin, targetMax: targetMax)
                .frame(height: 40)

            if isOutOfRange {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 12))
                        .foregroundColor(.orange)
                    Text("Cadence out of range — adjust your pace")
                        .font(.custom("OwnersTRIAL-Medium", size: 12))
                        .foregroundColor(.orange)
                }
                .transition(.opacity)
            }

            Divider()

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Current Segment")
                        .font(.custom("OwnersTRIALNarrow-Medium", size: 11))
                        .foregroundColor(.black.opacity(0.55))
                    Text(currentSegmentName)
                        .font(.custom("OwnersTRIAL-Bold", size: 15))
                        .foregroundColor(.black)
                }
                Spacer()
                if let next = nextSegmentName {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("Next")
                            .font(.custom("OwnersTRIALNarrow-Medium", size: 11))
                            .foregroundColor(.black.opacity(0.55))
                        Text(next)
                            .font(.custom("OwnersTRIAL-Bold", size: 15))
                            .foregroundColor(.black)
                        Text(String(format: "in %.2f mi", distanceToNext))
                            .font(.custom("OwnersTRIALNarrow-Medium", size: 11))
                            .foregroundColor(.black.opacity(0.55))
                    }
                }
            }

            Divider()

            HStack {
                RunStatItem(value: String(format: "%.2f mi", distance), label: "Distance")
                Spacer()
                RunStatItem(value: timeString(from: elapsed), label: "Elapsed Time")
                Spacer()
                RunStatItem(value: currentPace, label: "Current Pace")
            }
        }
        .padding(20)
        .glassCard()
    }
}

// MARK: - Responsive Cadence Card

private struct ResponsiveCadenceCard: View {
    let cadence: Int
    let currentPace: String
    let distance: Double
    let elapsed: TimeInterval
    let avgPace: String

    var body: some View {
        VStack(spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Cadence")
                        .font(.custom("OwnersTRIALNarrow-Medium", size: 16))
                        .foregroundColor(.black.opacity(0.55))
                    HStack(alignment: .lastTextBaseline, spacing: 4) {
                        Text("\(cadence)")
                            .font(.custom("OwnersTRIALNarrow-Bold", size: 64))
                            .foregroundColor(.pjPink)
                        Text("SPM")
                            .font(.custom("OwnersTRIALNarrow-Bold", size: 22))
                            .foregroundColor(.pjPink)
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Current Pace")
                        .font(.custom("OwnersTRIALNarrow-Medium", size: 13))
                        .foregroundColor(.black.opacity(0.55))
                    Text(currentPace)
                        .font(.custom("OwnersTRIALNarrow-Bold", size: 26))
                        .foregroundColor(.black)
                }
                .padding(.top, 20)
            }

            Divider()

            HStack {
                RunStatItem(value: String(format: "%.2f mi", distance), label: "Distance")
                Spacer()
                RunStatItem(value: timeString(from: elapsed), label: "Elapsed Time")
                Spacer()
                RunStatItem(value: avgPace, label: "Average Pace")
            }
        }
        .padding(20)
        .glassCard()
    }
}

// MARK: - Workout Progress Bar

private struct WorkoutProgressBar: View {
    let workout: WorkoutTemplate
    let currentIndex: Int

    private var expanded: [(segment: WorkoutSegment, startMile: Double)] {
        workout.expandedSegments
    }

    private var totalMiles: Double {
        expanded.last.map { $0.startMile + $0.segment.distanceMiles } ?? 1
    }

    // Distinct intensity types present in this workout, for legend
    private var legendItems: [(name: String, color: Color)] {
        var seen: [String] = []
        return expanded.compactMap { entry in
            let name = entry.segment.name
            let key = entry.segment.intensity.color.description
            if seen.contains(key) { return nil }
            seen.append(key)
            return (name: name, color: entry.segment.intensity.color)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Workout Progress")
                .font(.custom("OwnersTRIALNarrow-Medium", size: 12))
                .foregroundColor(.black.opacity(0.55))

            GeometryReader { geo in
                HStack(spacing: 2) {
                    ForEach(Array(expanded.enumerated()), id: \.offset) { idx, entry in
                        let fraction  = entry.segment.distanceMiles / totalMiles
                        let isCurrent = idx == currentIndex
                        let isPast    = idx < currentIndex

                        RoundedRectangle(cornerRadius: 3)
                            .fill(
                                isPast || isCurrent
                                    ? entry.segment.intensity.color
                                    : entry.segment.intensity.color.opacity(0.3)
                            )
                            .frame(width: max(geo.size.width * fraction - 2, 4),
                                   height: isCurrent ? 14 : 10)
                            .overlay(
                                isCurrent
                                    ? RoundedRectangle(cornerRadius: 3)
                                        .stroke(Color.white.opacity(0.7), lineWidth: 1.5)
                                    : nil
                            )
                            .animation(.easeInOut(duration: 0.3), value: currentIndex)
                    }
                }
                .frame(maxHeight: .infinity, alignment: .center)
            }
            .frame(height: 18)

            // Inline legend
            HStack(spacing: 12) {
                ForEach(legendItems, id: \.name) { item in
                    HStack(spacing: 4) {
                        Circle()
                            .fill(item.color)
                            .frame(width: 7, height: 7)
                        Text(item.name)
                            .font(.custom("OwnersTRIALNarrow-Medium", size: 10))
                            .foregroundColor(.black.opacity(0.55))
                    }
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .glassCard()
    }
}

// MARK: - Helpers

private struct RunStatItem: View {
    let value: String
    let label: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.custom("OwnersTRIALNarrow-Medium", size: 11))
                .foregroundColor(.black.opacity(0.55))
            Text(value)
                .font(.custom("OwnersTRIAL-Bold", size: 17))
                .foregroundColor(.black)
        }
    }
}

private struct MusicSwitchToast: View {
    let trackName: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "music.note")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.pjPink)
            Text(trackName)
                .font(.custom("OwnersTRIAL-Medium", size: 14))
                .foregroundColor(.black)
                .lineLimit(1)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .glassEffect(.regular, in: Capsule())
        .shadow(color: .black.opacity(0.08), radius: 8, y: 4)
    }
}

private func timeString(from time: TimeInterval) -> String {
    let minutes = Int(time) / 60
    let seconds = Int(time) % 60
    return String(format: "%02d:%02d", minutes, seconds)
}

#Preview {
    ActiveRunView()
}
