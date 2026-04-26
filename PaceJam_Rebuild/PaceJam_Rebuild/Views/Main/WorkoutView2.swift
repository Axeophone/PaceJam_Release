//
//  WorkoutView2.swift
//  PaceJam_Rebuild
//
//  Created by Ryan Alford on 12/2/25.
//

import SwiftUI
import CoreMotion
import SpotifyiOS

struct WorkoutView2: View {
    @StateObject private var workoutManager = WorkoutManager.shared
    @StateObject private var remote = SpotifyRemote.shared  // <-- SDK instead of PlaybackManager
    @StateObject private var playbackManager = SpotifyPlaybackManager.shared

    // 1-second timer to keep workout time updated (NOT Spotify)
    private let uiTimer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            Image("Gradient")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()

            VStack(spacing: 20) {
                MatchMyPaceButton(workoutManager: workoutManager)
                NowPlayingCard(remote: remote, playbackManager: playbackManager)
                CadenceTimeCard(workoutManager: workoutManager)
                StartStopWorkoutButton(workoutManager: workoutManager)
                Spacer()
            }
            .padding(.horizontal, 40)
            .padding(.top, 60)
        }
        .onAppear {
            // Connect App Remote if not connected
            if remote.appRemote.isConnected == false,
               let token = TokenStore.shared.accessToken {
                remote.connect(with: token)
            }
        }
       
    }
}

// MARK: - MatchMyPaceButton

struct MatchMyPaceButton: View {
    @ObservedObject var workoutManager: WorkoutManager

    var body: some View {
        Button("Match My Pace") {
            Task {
                await AdaptiveMusicSelector.shared.matchMusicToPace()
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(.ultraThinMaterial)
                .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 18))
        )
        .shadow(color: Color.black.opacity(0.2), radius: 8, x: 0, y: 6)
        .onChange(of: workoutManager.currentSPM) { _, newSPM in
            Task {
                guard let lastTempo = AdaptiveMusicSelector.shared.lastMatchedTempo else {
                    await AdaptiveMusicSelector.shared.matchMusicToPace()
                    return
                }
                if abs(Double(newSPM) - lastTempo) > 5 {
                    await AdaptiveMusicSelector.shared.matchMusicToPace()
                }
            }
        }
    }
}

// MARK: - NowPlayingCard

struct NowPlayingCard: View {
    @ObservedObject var remote: SpotifyRemote
    @ObservedObject var playbackManager: SpotifyPlaybackManager

    private var trackName: String {
        remote.playerState?.track.name ?? "No Track Playing"
    }

    private var artistName: String {
        remote.playerState?.track.artist.name ?? ""
    }

    private var tempoText: String? {
        if let tempo = playbackManager.tempo {
            return String(format: "Tempo: %.1f BPM", tempo)
        }
        return nil
    }

    private var isPaused: Bool {
        remote.playerState?.isPaused ?? true
    }

    var body: some View {
        VStack(spacing: 16) {
            Text("Now Playing")
                .font(.custom("OwnersTRIALNarrow-Medium", size: 25))
                .foregroundColor(.white)

            VStack(spacing: 2) {
                Text(trackName)
                    .font(.custom("OwnersTRIAL-Bold", size: 35))
                    .foregroundColor(.black)
                    .lineLimit(1)

                Text(artistName)
                    .font(.custom("OwnersTRIAL-Medium", size: 25))
                    .foregroundColor(.gray.opacity(0.7))
                    .lineLimit(1)

                if let tempoText = tempoText {
                    Text(tempoText)
                        .font(.custom("OwnersTRIALNarrow-Bold", size: 25))
                        .foregroundColor(.white.opacity(0.8))
                }
            }

            HStack(spacing: 48) {
                // PREVIOUS
                Button {
                    remote.appRemote.playerAPI?.skip(toPrevious: nil)
                } label: {
                    Image(systemName: "backward.fill")
                        .resizable()
                        .frame(width: 42, height: 32)
                        .foregroundColor(.white)
                }

                // PLAY / PAUSE
                Button {
                    if isPaused {
                        remote.appRemote.playerAPI?.resume()
                    } else {
                        remote.appRemote.playerAPI?.pause()
                    }
                } label: {
                    ZStack {
                        Circle()
                            .fill(Color(red: 1.0, green: 30/255, blue: 84/255))
                            .frame(width: 74, height: 74)

                        Image(systemName: isPaused ? "play.fill" : "pause.fill")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 32, height: 32)
                            .foregroundColor(.white)
                    }
                }

                // NEXT
                Button {
                    remote.appRemote.playerAPI?.skip(toNext: nil)
                } label: {
                    Image(systemName: "forward.fill")
                        .resizable()
                        .frame(width: 42, height: 32)
                        .foregroundColor(.white)
                }
            }
        }
        .padding(.vertical, 26)
        .padding(.horizontal, 24)
        .background(
            RoundedRectangle(cornerRadius: 22)
                .fill(.ultraThinMaterial)
                .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22))
        )
        .shadow(color: Color.black.opacity(0.18), radius: 12, x: 0, y: 8)
    }
}

// MARK: - CadenceTimeCard

struct CadenceTimeCard: View {
    @ObservedObject var workoutManager: WorkoutManager

    private var cadenceText: String {
        "\(workoutManager.currentSPM)"
    }

    private var timeText: String {
        timeString(from: workoutManager.workoutTime)
    }

    var body: some View {
        HStack(alignment: .top, spacing: 45) {
            VStack(spacing: -10) {
                Text("Cadence")
                    .font(.custom("OwnersTRIALNarrow-Medium", size: 25))
                    .foregroundColor(.white.opacity(0.7))

                Text(cadenceText)
                    .font(.custom("OwnersTRIALNarrow-Bold", size: 75))
                    .foregroundColor(.black)
            }

            VStack(spacing: -5) {
                Text("Time")
                    .font(.custom("OwnersTRIALNarrow-Medium", size: 25))
                    .foregroundColor(.white.opacity(0.7))

                Text(timeText)
                    .font(.custom("OwnersTRIALNarrow-Bold", size: 45))
                    .foregroundColor(.black)
            }
        }
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 22)
                .fill(.ultraThinMaterial)
                .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22))
        )
    }

    private func timeString(from time: TimeInterval) -> String {
        let minutes = Int(time) / 60
        let seconds = Int(time) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}

// MARK: - StartStopWorkoutButton

struct StartStopWorkoutButton: View {
    @ObservedObject var workoutManager: WorkoutManager

    private var isRunning: Bool {
        workoutManager.isRunning
    }

    var body: some View {
        VStack {
            Button {
                if !isRunning {
                    workoutManager.startWorkout()
                } else {
                    workoutManager.stopWorkout()
                }
            } label: {
                ZStack {
                    Circle()
                        .fill(.ultraThinMaterial)
                        .glassEffect(.regular, in: Circle())
                        .frame(width: 80, height: 80)
                        .shadow(color: Color.blue.opacity(0.25), radius: 6, x: 0, y: 3)

                    Image(systemName: isRunning ? "stop.fill" : "play.fill")
                        .resizable()
                        .frame(width: 30, height: 30)
                        .foregroundColor(.white)
                }
            }
        }
    }
}

#Preview {
    WorkoutView2()
}
