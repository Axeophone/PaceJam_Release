//
//  RunSetupState.swift
//  PaceJam_Rebuild
//

import Foundation

enum RunMode {
    case responsive
    case target
}

enum MusicSourceType {
    case personalPlaylist
    case tempoChooses
    case genre(String)
}

@MainActor
final class RunSetupState: ObservableObject {
    static let shared = RunSetupState()

    @Published var mode: RunMode = .responsive
    @Published var selectedWorkout: WorkoutTemplate? = nil
    @Published var startingPaceMinutes: Int = 12
    @Published var startingPaceSeconds: Int = 0
    @Published var musicSource: MusicSourceType? = nil
    @Published var selectedGenre: String? = nil
    @Published var selectedPlaylist: SpotifyPlaylistItem? = nil
    @Published var splitStartPace: Double = 11.0 // min/mile, range 7–12
    @Published var splitEndPace: Double = 8.0
    @Published var splitMiles: Double = 3.0

    // Set to true from PostRunView to signal HomeView to pop to root
    @Published var popToRoot: Bool = false

    private init() {}

    func reset() {
        mode = .responsive
        selectedWorkout = nil
        startingPaceMinutes = 12
        startingPaceSeconds = 0
        musicSource = nil
        selectedGenre = nil
        selectedPlaylist = nil
        splitStartPace = 11.0
        splitEndPace = 8.0
        splitMiles = 3.0
        popToRoot = false
    }
}
