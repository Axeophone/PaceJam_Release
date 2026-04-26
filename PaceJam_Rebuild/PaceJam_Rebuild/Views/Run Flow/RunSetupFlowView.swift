//
//  RunSetupFlowView.swift
//  PaceJam_Rebuild
//
//  Single persistent screen for the full run setup flow.
//  Background + back button stay static; only the card + button slide between steps.
//

import SwiftUI
import Charts

struct RunSetupFlowView: View {
    @Binding var navPath: NavigationPath
    @StateObject private var setupState = RunSetupState.shared
    @StateObject private var playlistManager = SpotifyPlaylistManager.shared
    @Environment(\.dismiss) private var dismiss

    enum Step { case mode, workout, pace, music }
    enum WorkoutChoice { case loadWorkout, negativeSplits, positiveSplits }

    @State private var step: Step = .mode
    @State private var forward = true
    @State private var workoutChoice: WorkoutChoice? = nil

    // Sheets
    @State private var showWorkoutPicker = false
    @State private var showPlaylistPicker = false
    @State private var showGenrePicker = false
    @State private var showTempoInfo = false

    // MARK: - Step order

    private var orderedSteps: [Step] {
        let skipPace = workoutChoice == .negativeSplits || workoutChoice == .positiveSplits
        switch setupState.mode {
        case .responsive: return [.mode, .music]
        case .target:     return skipPace ? [.mode, .workout, .music] : [.mode, .workout, .pace, .music]
        }
    }

    private func advance() {
        let steps = orderedSteps
        guard let idx = steps.firstIndex(of: step), idx + 1 < steps.count else { return }
        forward = true
        withAnimation(.easeInOut(duration: 0.32)) { step = steps[idx + 1] }
    }

    private func goBack() {
        let steps = orderedSteps
        guard let idx = steps.firstIndex(of: step), idx > 0 else { dismiss(); return }
        forward = false
        withAnimation(.easeInOut(duration: 0.32)) { step = steps[idx - 1] }
    }

    private var cardTransition: AnyTransition {
        .asymmetric(
            insertion: .move(edge: forward ? .trailing : .leading).combined(with: .opacity),
            removal:   .move(edge: forward ? .leading  : .trailing).combined(with: .opacity)
        )
    }

    // MARK: - Body

    var body: some View {
        ZStack {
            GradientBackground()

            VStack(spacing: 0) {
                // Back button — always in place
                HStack {
                    PJBackButton { goBack() }
                    Spacer()
                }
                .padding(.horizontal, 32)
                .padding(.top, 12)

                // Step indicator — centered
                progressDots
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 6)

                Spacer()

                // Animating card + button
                ZStack {
                    cardContent
                        .id(step)
                        .transition(cardTransition)
                }
                .padding(.horizontal, 32)

                Spacer()
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarHidden(true)
        .navigationBarBackButtonHidden(true)
        .sheet(isPresented: $showWorkoutPicker) {
            WorkoutPickerSheet { workout in
                setupState.selectedWorkout = workout
                showWorkoutPicker = false
            }
        }
        .sheet(isPresented: $showPlaylistPicker) {
            PlaylistPickerSheet { playlist in
                setupState.selectedPlaylist = playlist
                showPlaylistPicker = false
            }
        }
        .sheet(isPresented: $showGenrePicker) {
            GenreSelectionView { genre in
                setupState.musicSource = .genre(genre)
                setupState.selectedGenre = genre
                showGenrePicker = false
            }
        }
    }

    // MARK: - Card content per step

    @ViewBuilder
    private var cardContent: some View {
        switch step {
        case .mode:    modeCard
        case .workout: workoutCard
        case .pace:    paceCard
        case .music:   musicCard
        }
    }

    // MARK: - Mode Card

    private var modeCard: some View {
        VStack(spacing: 16) {
            VStack(spacing: 20) {
                Text("Mode Selection")
                    .font(.custom("OwnersTRIAL-Bold", size: 26))
                    .foregroundColor(.black)

                HStack(spacing: 0) {
                    ModeToggleButton(label: "Responsive", isSelected: setupState.mode == .responsive) {
                        withAnimation(.easeInOut(duration: 0.2)) { setupState.mode = .responsive }
                    }
                    ModeToggleButton(label: "Target", isSelected: setupState.mode == .target) {
                        withAnimation(.easeInOut(duration: 0.2)) { setupState.mode = .target }
                    }
                }
                .padding(4)
                .glassEffect(.regular, in: Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.45), lineWidth: 1))

                Text(setupState.mode == .responsive
                     ? "Just start running and PaceJam will update your music based on your live cadence."
                     : "Set a goal pace and follow the beat as your music guides you through each interval.")
                    .font(.custom("OwnersTRIAL-Medium", size: 15))
                    .foregroundColor(.black.opacity(0.75))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 8)
                    .animation(.easeInOut(duration: 0.2), value: setupState.mode)

                TempoAnimationView(notesOnLeft: setupState.mode == .target)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .padding(28)
            .frame(height: 380)
            .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22, style: .continuous))

            Button { advance() } label: {
                Text(setupState.mode == .responsive ? "Select Responsive Mode" : "Select Target Mode")
                    .font(.custom("OwnersTRIALNarrow-Bold", size: 22))
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.glass)
            .clipShape(Capsule())
        }
    }

    // MARK: - Workout Card

    private var workoutCard: some View {
        VStack(spacing: 16) {
            VStack(spacing: 14) {
                Text("Select Workout")
                    .font(.custom("OwnersTRIAL-Bold", size: 22))
                    .foregroundColor(.black)

                SetupOptionButton(label: "Choose Guided Run", isSelected: workoutChoice == .loadWorkout) {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        workoutChoice = .loadWorkout
                        showWorkoutPicker = true
                    }
                }
                SetupOptionButton(label: "Negative Splits", isSelected: workoutChoice == .negativeSplits) {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        workoutChoice = .negativeSplits
                        setupState.selectedWorkout = nil
                        setupState.splitStartPace = 11.0
                        setupState.splitEndPace = 8.0
                    }
                }
                SetupOptionButton(label: "Positive Splits", isSelected: workoutChoice == .positiveSplits) {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        workoutChoice = .positiveSplits
                        setupState.selectedWorkout = nil
                        setupState.splitStartPace = 8.0
                        setupState.splitEndPace = 11.0
                    }
                }

                if workoutChoice == .loadWorkout, let workout = setupState.selectedWorkout {
                    workoutPreview(workout)
                        .transition(.opacity.combined(with: .scale(scale: 0.97, anchor: .top)))
                } else if workoutChoice == .negativeSplits || workoutChoice == .positiveSplits {
                    workoutSplitsChartSection
                        .transition(.opacity.combined(with: .scale(scale: 0.97, anchor: .top)))
                }

                Spacer(minLength: 0)
            }
            .padding(24)
            .frame(minHeight: 380)
            .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22, style: .continuous))

            Button { advance() } label: {
                Text(workoutButtonLabel)
                    .font(.custom("OwnersTRIALNarrow-Bold", size: 22))
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.glass)
            .clipShape(Capsule())
            .opacity(workoutCanContinue ? 1 : 0.4)
            .disabled(!workoutCanContinue)
        }
    }

    // MARK: - Pace Card

    private var paceCard: some View {
        VStack(spacing: 16) {
            VStack(spacing: 12) {
                if let workout = setupState.selectedWorkout {
                    VStack(spacing: 2) {
                        Text("Selected Workout")
                            .font(.custom("OwnersTRIAL-Medium", size: 13))
                            .foregroundColor(.black.opacity(0.55))
                        Text(workout.name)
                            .font(.custom("OwnersTRIAL-Bold", size: 24))
                            .foregroundColor(.black)
                            .multilineTextAlignment(.center)
                        Text("\(workout.milesLabel)  •  \(workout.timeLabel)")
                            .font(.custom("OwnersTRIAL-Medium", size: 13))
                            .foregroundColor(.black.opacity(0.55))
                    }
                    Divider()
                }

                VStack(spacing: 4) {
                    Text("Starting Pace")
                        .font(.custom("OwnersTRIAL-Medium", size: 15))
                        .foregroundColor(.black.opacity(0.55))
                    Text(formattedStartingPace)
                        .font(.custom("OwnersTRIAL-Bold", size: 52))
                        .foregroundColor(.black)
                        .monospacedDigit()
                        .animation(.none, value: paceSliderBinding.wrappedValue)
                    Text("min / mile")
                        .font(.custom("OwnersTRIALNarrow-Medium", size: 13))
                        .foregroundColor(.black.opacity(0.45))
                }

                VStack(spacing: 6) {
                    Slider(value: paceSliderBinding, in: 7.0...12.0, step: 0.25)
                        .tint(Color.pjPink)
                    HStack {
                        Text("7:00  (fast)")
                            .font(.custom("OwnersTRIALNarrow-Medium", size: 10))
                            .foregroundColor(.black.opacity(0.4))
                        Spacer()
                        Text("12:00  (easy)")
                            .font(.custom("OwnersTRIALNarrow-Medium", size: 10))
                            .foregroundColor(.black.opacity(0.4))
                    }
                }

                Text("This is Tempo's starting point. It will adapt in real time as your cadence changes.")
                    .font(.custom("OwnersTRIAL-Medium", size: 12))
                    .foregroundColor(.black.opacity(0.45))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)

                Spacer(minLength: 0)
            }
            .padding(28)
            .frame(height: 380)
            .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22, style: .continuous))

            Button { advance() } label: {
                Text(paceButtonLabel)
                    .font(.custom("OwnersTRIALNarrow-Bold", size: 22))
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.glass)
            .clipShape(Capsule())
        }
    }

    // MARK: - Music Card

    private var musicCard: some View {
        VStack(spacing: 16) {
            VStack(spacing: 14) {
                Text("Select Music Source")
                    .font(.custom("OwnersTRIAL-Bold", size: 22))
                    .foregroundColor(.black)

                SetupOptionButton(label: "Personal Playlist", isSelected: isPersonalPlaylistSelected) {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        setupState.musicSource = .personalPlaylist
                        showPlaylistPicker = true
                    }
                }

                ZStack(alignment: .trailing) {
                    SetupOptionButton(label: "Auto-Select Music", isSelected: isTempoChooseSelected) {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            setupState.musicSource = .tempoChooses
                            setupState.selectedPlaylist = nil
                        }
                    }
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) { showTempoInfo.toggle() }
                    } label: {
                        Image(systemName: "info.circle")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundColor(.black.opacity(0.45))
                            .frame(width: 36, height: 36)
                    }
                    .padding(.trailing, 6)
                }
                .overlay(alignment: .topTrailing) {
                    if showTempoInfo {
                        Text("Tempo scans popular Spotify running and energy playlists — not your personal library — and picks tracks that match your current BPM.")
                            .font(.custom("OwnersTRIAL-Regular", size: 13))
                            .foregroundColor(.black.opacity(0.85))
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(12)
                            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Color.white.opacity(0.4), lineWidth: 1))
                            .shadow(color: .black.opacity(0.12), radius: 8, y: 4)
                            .padding(.trailing, 6)
                            .offset(y: 52)
                            .transition(.opacity.combined(with: .scale(scale: 0.95, anchor: .topTrailing)))
                            .zIndex(10)
                    }
                }
                .zIndex(showTempoInfo ? 1 : 0)

                SetupOptionButton(label: "Genre", isSelected: isGenreSelected) {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        setupState.musicSource = .genre(setupState.selectedGenre ?? "Hip Hop")
                        showGenrePicker = true
                    }
                }

                ZStack(alignment: .top) {
                    if isPersonalPlaylistSelected, let playlist = setupState.selectedPlaylist {
                        playlistPreview(playlist)
                    } else if isGenreSelected, let genre = setupState.selectedGenre {
                        genrePreview(genre)
                    }
                }
                .frame(height: 72)
                .animation(.easeInOut(duration: 0.15), value: isPersonalPlaylistSelected)
                .animation(.easeInOut(duration: 0.15), value: isGenreSelected)

                Spacer(minLength: 0)
            }
            .padding(28)
            .frame(height: 380)
            .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22, style: .continuous))

            Button { navPath.append("activeRun") } label: {
                Text(musicStartButtonLabel)
                    .font(.custom("OwnersTRIALNarrow-Bold", size: 22))
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.glass)
            .clipShape(Capsule())
            .opacity(setupState.musicSource != nil ? 1 : 0.4)
            .disabled(setupState.musicSource == nil)
        }
    }

    // MARK: - Splits chart section (shown in workout card)

    @ViewBuilder
    private var workoutSplitsChartSection: some View {
        VStack(spacing: 14) {
            // Distance slider
            VStack(spacing: 5) {
                HStack {
                    Text("Distance")
                        .font(.custom("OwnersTRIALNarrow-Medium", size: 12))
                        .foregroundColor(.black.opacity(0.55))
                    Spacer()
                    Text(String(format: "%.1f mi", setupState.splitMiles))
                        .font(.custom("OwnersTRIAL-Bold", size: 14))
                        .foregroundColor(.black)
                }
                Slider(value: $setupState.splitMiles, in: 1.0...13.1, step: 0.5)
                    .tint(Color.pjPink)
            }

            // Start / End pace steppers
            HStack {
                FlowPaceStepperView(pace: $setupState.splitStartPace, label: "Start Pace")
                Spacer()
                FlowPaceStepperView(pace: $setupState.splitEndPace, label: "End Pace")
            }
            .padding(.horizontal, 4)

            // Live chart
            workoutSplitsChart
                .frame(height: 130)
                .animation(.easeInOut(duration: 0.25), value: setupState.splitStartPace)
                .animation(.easeInOut(duration: 0.25), value: setupState.splitEndPace)
                .animation(.easeInOut(duration: 0.25), value: setupState.splitMiles)
        }
        .padding(.top, 4)
    }

    private var workoutSplitsChart: some View {
        let start = setupState.splitStartPace
        let end   = setupState.splitEndPace
        let miles = setupState.splitMiles
        let yLow  = -max(start, end) - 0.3
        let yHigh = -min(start, end) + 0.3

        let margin = max(miles * 0.08, 0.3)
        return Chart {
            LineMark(x: .value("Miles", 0),     y: .value("Pace", -start))
                .foregroundStyle(Color.pjPink)
            LineMark(x: .value("Miles", miles), y: .value("Pace", -end))
                .foregroundStyle(Color.pjPink)
            ForEach(Array(stride(from: 0.0, through: miles, by: 1.0)), id: \.self) { mile in
                let t    = miles > 0 ? mile / miles : 0
                let pace = start + t * (end - start)
                PointMark(x: .value("Miles", mile), y: .value("Pace", -pace))
                    .foregroundStyle(Color.pjPink)
                    .symbolSize(28)
                    .annotation(position: .top, spacing: 3) {
                        Text(formatPace(pace))
                            .font(.custom("OwnersTRIALNarrow-Medium", size: 8))
                            .foregroundColor(.black.opacity(0.45))
                    }
            }
        }
        .chartXScale(domain: -margin...(miles + margin))
        .chartYScale(domain: yLow...yHigh)
        .chartXAxis {
            AxisMarks(values: .stride(by: 1.0)) { value in
                AxisGridLine().foregroundStyle(Color.black.opacity(0.08))
                AxisValueLabel {
                    if let d = value.as(Double.self) {
                        Text(d == 0 ? "0 mi" : String(format: "%.0f", d))
                            .font(.custom("OwnersTRIALNarrow-Medium", size: 9))
                            .foregroundColor(.black.opacity(0.4))
                    }
                }
            }
        }
        .chartYAxis {
            AxisMarks(values: .stride(by: 0.5)) { value in
                AxisGridLine().foregroundStyle(Color.black.opacity(0.08))
                AxisValueLabel {
                    if let d = value.as(Double.self) {
                        Text(formatPace(-d))
                            .font(.custom("OwnersTRIALNarrow-Medium", size: 9))
                            .foregroundColor(.black.opacity(0.4))
                    }
                }
            }
        }
        .chartPlotStyle { plot in
            plot.background(Color.black.opacity(0.04))
                .cornerRadius(8)
        }
    }

    // MARK: - Workout preview

    @ViewBuilder
    private func workoutPreview(_ workout: WorkoutTemplate) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 6).fill(Color.pjPink.opacity(0.85)).frame(width: 44, height: 44)
                Image(systemName: "figure.run").font(.system(size: 18)).foregroundColor(.white)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(workout.name).font(.custom("OwnersTRIAL-Bold", size: 14)).foregroundColor(.white).lineLimit(1)
                Text("\(workout.milesLabel)  •  \(workout.timeLabel)").font(.custom("OwnersTRIAL-Medium", size: 11)).foregroundColor(.white.opacity(0.7))
                Text(workout.type).font(.custom("OwnersTRIAL-Medium", size: 11)).foregroundColor(.white.opacity(0.5))
            }
            Spacer()
            Button { showWorkoutPicker = true } label: {
                Text("Change").font(.custom("OwnersTRIALNarrow-Medium", size: 12)).foregroundColor(.white.opacity(0.8))
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.opacity(0.8))
        .cornerRadius(10)
    }

    // MARK: - Splits preview

    private var splitsPreview: some View {
        VStack(spacing: 8) {
            HStack {
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text("Start").font(.custom("OwnersTRIALNarrow-Medium", size: 11)).foregroundColor(.white.opacity(0.6))
                    Text(formatPace(setupState.splitStartPace)).font(.custom("OwnersTRIALNarrow-Bold", size: 18)).foregroundColor(.white)
                }
                Spacer()
                Image(systemName: "arrow.right").font(.system(size: 11)).foregroundColor(.white.opacity(0.4))
                Spacer()
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text(formatPace(setupState.splitEndPace)).font(.custom("OwnersTRIALNarrow-Bold", size: 18)).foregroundColor(.white)
                    Text("End").font(.custom("OwnersTRIALNarrow-Medium", size: 11)).foregroundColor(.white.opacity(0.6))
                }
            }
            DualPaceSlider(
                startPace: $setupState.splitStartPace,
                endPace: $setupState.splitEndPace,
                slowOnLeft: workoutChoice == .negativeSplits
            )
            .frame(height: 22)
            HStack {
                // Negative splits: slow(12:00) on left. Positive splits: fast(7:00) on left.
                let leftLabel  = workoutChoice == .negativeSplits ? "12:00" : "7:00"
                let rightLabel = workoutChoice == .negativeSplits ? "7:00"  : "12:00"
                Text(leftLabel).font(.custom("OwnersTRIALNarrow-Medium", size: 9)).foregroundColor(.white.opacity(0.4))
                Spacer()
                Text("min/mile").font(.custom("OwnersTRIALNarrow-Medium", size: 9)).foregroundColor(.white.opacity(0.4))
                Spacer()
                Text(rightLabel).font(.custom("OwnersTRIALNarrow-Medium", size: 9)).foregroundColor(.white.opacity(0.4))
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.opacity(0.8))
        .cornerRadius(10)
    }

    // MARK: - Playlist / Genre previews

    @ViewBuilder
    private func playlistPreview(_ playlist: SpotifyPlaylistItem) -> some View {
        HStack(spacing: 12) {
            Group {
                if let url = playlist.coverURL {
                    AsyncImage(url: url) { phase in
                        if case .success(let img) = phase { img.resizable().scaledToFill() }
                        else { Color.gray.opacity(0.4) }
                    }
                } else {
                    Color.gray.opacity(0.4).overlay(Image(systemName: "music.note").foregroundColor(.white))
                }
            }
            .frame(width: 44, height: 44).cornerRadius(6).clipped()

            VStack(alignment: .leading, spacing: 2) {
                Text(playlist.name).font(.custom("OwnersTRIAL-Bold", size: 14)).foregroundColor(.white).lineLimit(1)
                if let owner = playlist.owner.display_name {
                    Text(owner).font(.custom("OwnersTRIAL-Medium", size: 11)).foregroundColor(.white.opacity(0.7))
                }
                Text("\(playlist.tracks.total) songs").font(.custom("OwnersTRIAL-Medium", size: 11)).foregroundColor(.white.opacity(0.5))
            }
            Spacer()
            Button { showPlaylistPicker = true } label: {
                Text("Change").font(.custom("OwnersTRIALNarrow-Medium", size: 12)).foregroundColor(.white.opacity(0.8))
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.opacity(0.8))
        .cornerRadius(10)
    }

    @ViewBuilder
    private func genrePreview(_ genre: String) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 6).fill(Color.pjPink.opacity(0.85)).frame(width: 44, height: 44)
                Image(systemName: "music.note.list").font(.system(size: 18)).foregroundColor(.white)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(genre).font(.custom("OwnersTRIAL-Bold", size: 14)).foregroundColor(.white)
                Text("From your library").font(.custom("OwnersTRIAL-Medium", size: 11)).foregroundColor(.white.opacity(0.65))
            }
            Spacer()
            Button { showGenrePicker = true } label: {
                Text("Change").font(.custom("OwnersTRIALNarrow-Medium", size: 12)).foregroundColor(.white.opacity(0.8))
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.opacity(0.8))
        .cornerRadius(10)
    }

    // MARK: - Helpers

    private var isPersonalPlaylistSelected: Bool {
        if case .personalPlaylist? = setupState.musicSource { return true }; return false
    }
    private var isTempoChooseSelected: Bool {
        if case .tempoChooses? = setupState.musicSource { return true }; return false
    }
    private var isGenreSelected: Bool {
        if case .genre? = setupState.musicSource { return true }; return false
    }

    private func formatPace(_ pace: Double) -> String {
        let m = Int(pace); let s = Int((pace - Double(m)) * 60)
        return String(format: "%d:%02d", m, s)
    }

    // MARK: - Progress dots

    private var progressDots: some View {
        let steps = orderedSteps
        let currentIdx = steps.firstIndex(of: step) ?? 0
        return HStack(spacing: 6) {
            ForEach(steps.indices, id: \.self) { i in
                Circle()
                    .fill(i <= currentIdx ? Color.white : Color.white.opacity(0.3))
                    .frame(width: i == currentIdx ? 8 : 5, height: i == currentIdx ? 8 : 5)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: step)
    }

    // MARK: - Dynamic button labels

    private var workoutCanContinue: Bool {
        switch workoutChoice {
        case .loadWorkout: return setupState.selectedWorkout != nil
        case .negativeSplits, .positiveSplits: return true
        case nil: return false
        }
    }

    private var workoutButtonLabel: String {
        switch workoutChoice {
        case .loadWorkout:
            if let name = setupState.selectedWorkout?.name {
                return name.count > 22 ? "Load Workout" : "Load \(name)"
            }
            return "Choose a Workout"
        case .negativeSplits: return "Select Negative Splits"
        case .positiveSplits: return "Select Positive Splits"
        case nil: return "Select and Continue"
        }
    }

    private var paceButtonLabel: String {
        String(format: "Set %d:%02d as Starting Pace",
               setupState.startingPaceMinutes,
               setupState.startingPaceSeconds)
    }

    private var formattedStartingPace: String {
        String(format: "%d:%02d",
               setupState.startingPaceMinutes,
               setupState.startingPaceSeconds)
    }

    private var paceSliderBinding: Binding<Double> {
        Binding(
            get: {
                Double(setupState.startingPaceMinutes) + Double(setupState.startingPaceSeconds) / 60.0
            },
            set: { v in
                let clamped = Swift.max(7.0, Swift.min(12.0, (v * 4).rounded() / 4))
                setupState.startingPaceMinutes = Int(clamped)
                setupState.startingPaceSeconds = Int((clamped - Double(Int(clamped))) * 60)
            }
        )
    }

    private var musicStartButtonLabel: String {
        guard let source = setupState.musicSource else { return "Start Run" }
        switch source {
        case .personalPlaylist:
            return "Start with My Playlist"
        case .tempoChooses:
            return "Start with Auto-Select"
        case .genre(let genre):
            return "Start with \(genre)"
        }
    }
}

// MARK: - Mode Toggle Button

private struct ModeToggleButton: View {
    let label: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.custom("OwnersTRIALNarrow-Bold", size: 17))
                .foregroundColor(isSelected ? .white : .black.opacity(0.55))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(isSelected ? AnyView(Capsule().fill(Color.pjPink)) : AnyView(Color.clear))
                .clipShape(Capsule())
        }
    }
}

// MARK: - Dual Pace Slider

private struct DualPaceSlider: View {
    @Binding var startPace: Double
    @Binding var endPace: Double
    /// slowOnLeft=true  → 12:00 on left, 7:00 on right  (negative splits)
    /// slowOnLeft=false → 7:00 on left,  12:00 on right (positive splits)
    var slowOnLeft: Bool = true
    private let range: ClosedRange<Double> = 7...12

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let thumbR: CGFloat = 11
            let usable = w - thumbR * 2

            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.2)).frame(height: 3).padding(.horizontal, thumbR)

                let sx = xFor(pace: startPace, usable: usable) + thumbR
                let ex = xFor(pace: endPace, usable: usable) + thumbR
                Capsule()
                    .fill(Color.pjPink.opacity(0.8))
                    .frame(width: max(0, abs(ex - sx)), height: 3)
                    .offset(x: min(sx, ex))

                // Start thumb
                Circle().fill(Color.white).frame(width: thumbR * 2, height: thumbR * 2)
                    .shadow(color: .black.opacity(0.2), radius: 2)
                    .offset(x: xFor(pace: startPace, usable: usable))
                    .gesture(DragGesture(minimumDistance: 0).onChanged { v in
                        startPace = paceFor(x: v.location.x - thumbR, usable: usable)
                    })

                // End thumb
                Circle().fill(Color.white).frame(width: thumbR * 2, height: thumbR * 2)
                    .shadow(color: .black.opacity(0.2), radius: 2)
                    .offset(x: xFor(pace: endPace, usable: usable))
                    .gesture(DragGesture(minimumDistance: 0).onChanged { v in
                        endPace = paceFor(x: v.location.x - thumbR, usable: usable)
                    })
            }
        }
    }

    /// Maps pace value → x position based on direction.
    private func xFor(pace: Double, usable: CGFloat) -> CGFloat {
        let normalized = slowOnLeft
            ? (range.upperBound - pace) / (range.upperBound - range.lowerBound)  // 12→0, 7→1
            : (pace - range.lowerBound)  / (range.upperBound - range.lowerBound) // 7→0, 12→1
        return CGFloat(normalized) * usable
    }

    /// Maps x position → pace value based on direction.
    private func paceFor(x: CGFloat, usable: CGFloat) -> Double {
        let t = Double(x / usable).clamped(to: 0...1)
        return slowOnLeft
            ? range.upperBound - t * (range.upperBound - range.lowerBound) // x=0→12, x=1→7
            : range.lowerBound + t * (range.upperBound - range.lowerBound) // x=0→7, x=1→12
    }
}

private extension Double {
    func clamped(to r: ClosedRange<Double>) -> Double { Swift.max(r.lowerBound, Swift.min(r.upperBound, self)) }
}

// MARK: - Flow Pace Stepper

private struct FlowPaceStepperView: View {
    @Binding var pace: Double
    let label: String

    var body: some View {
        VStack(spacing: 5) {
            Text(label)
                .font(.custom("OwnersTRIALNarrow-Medium", size: 10))
                .foregroundColor(.black.opacity(0.45))
            Text(formattedPace)
                .font(.custom("OwnersTRIAL-Bold", size: 22))
                .foregroundColor(.black)
                .monospacedDigit()
            HStack(spacing: 10) {
                Button {
                    withAnimation(.easeInOut(duration: 0.1)) { pace = Swift.max(7.0, pace - 0.25) }
                } label: {
                    Image(systemName: "minus")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.black.opacity(0.55))
                        .frame(width: 28, height: 28)
                        .background(Color.black.opacity(0.07))
                        .clipShape(Circle())
                }
                Button {
                    withAnimation(.easeInOut(duration: 0.1)) { pace = Swift.min(12.0, pace + 0.25) }
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.black.opacity(0.55))
                        .frame(width: 28, height: 28)
                        .background(Color.black.opacity(0.07))
                        .clipShape(Circle())
                }
            }
        }
    }

    private var formattedPace: String {
        let mins = Int(pace)
        let secs = Int((pace - Double(mins)) * 60)
        return String(format: "%d:%02d", mins, secs)
    }
}

// MARK: - Tempo Animation View

private struct TempoAnimationView: View {
    /// true = notes left, Tempo right (Target mode — music leads)
    /// false = Tempo left, notes right (Responsive — Tempo leads)
    var notesOnLeft: Bool = false

    @State private var isCharUp = false
    @State private var isNotesUp = false
    @State private var noteY1: CGFloat = 0
    @State private var noteY2: CGFloat = 0
    @State private var noteY3: CGFloat = 0

    private var notes: some View {
        HStack(spacing: 2) {
            Image(systemName: "music.note")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.pjPink.opacity(0.45))
                .offset(y: noteY3)
            Text("♫")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(Color.pjPink.opacity(0.7))
                .offset(y: noteY2)
            Image(systemName: "music.note")
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(Color.pjPink)
                .offset(y: noteY1)
        }
    }

    private var character: some View {
        GIFImageView(name: "TempoSlow")
            .frame(width: 108, height: 108)
    }

    var body: some View {
        HStack(spacing: 0) {
            if notesOnLeft {
                notes.offset(y: isNotesUp ? -18 : 8)
                character.offset(y: isCharUp ? -18 : 8)
            } else {
                character.offset(y: isCharUp ? -18 : 8)
                notes.offset(y: isNotesUp ? -18 : 8)
            }
        }
        .task {
            while !Task.isCancelled {
                withAnimation(.easeInOut(duration: 0.55)) { noteY1 = -14 }
                try? await Task.sleep(for: .seconds(0.55))
                withAnimation(.easeInOut(duration: 0.55)) { noteY1 = 0 }
                try? await Task.sleep(for: .seconds(0.55))
            }
        }
        .task {
            try? await Task.sleep(for: .seconds(0.18))
            while !Task.isCancelled {
                withAnimation(.easeInOut(duration: 0.5)) { noteY2 = -12 }
                try? await Task.sleep(for: .seconds(0.5))
                withAnimation(.easeInOut(duration: 0.5)) { noteY2 = 0 }
                try? await Task.sleep(for: .seconds(0.5))
            }
        }
        .task {
            try? await Task.sleep(for: .seconds(0.36))
            while !Task.isCancelled {
                withAnimation(.easeInOut(duration: 0.6)) { noteY3 = -10 }
                try? await Task.sleep(for: .seconds(0.6))
                withAnimation(.easeInOut(duration: 0.6)) { noteY3 = 0 }
                try? await Task.sleep(for: .seconds(0.6))
            }
        }
        .task(id: notesOnLeft) {
            let followDelay = 0.35
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(2.5))
                if notesOnLeft {
                    // Target: music leads, Tempo follows
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.58)) { isNotesUp = true }
                    try? await Task.sleep(for: .seconds(followDelay))
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.58)) { isCharUp = true }
                } else {
                    // Responsive: Tempo leads, music follows
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.58)) { isCharUp = true }
                    try? await Task.sleep(for: .seconds(followDelay))
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.58)) { isNotesUp = true }
                }
                try? await Task.sleep(for: .seconds(2.5 - followDelay))
                if notesOnLeft {
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.58)) { isNotesUp = false }
                    try? await Task.sleep(for: .seconds(followDelay))
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.58)) { isCharUp = false }
                } else {
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.58)) { isCharUp = false }
                    try? await Task.sleep(for: .seconds(followDelay))
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.58)) { isNotesUp = false }
                }
            }
        }
    }
}

#Preview {
    RunSetupFlowView(navPath: .constant(NavigationPath()))
}
