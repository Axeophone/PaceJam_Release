//
//  WorkoutView.swift
//  PaceJam_Rebuild
//
//  Created by Ryan Alford on 10/13/25.
//

import SwiftUI
import CoreMotion //Supporting cadence object


struct WorkoutView: View {
    // Placeholder state for visuals
//    @State private var isPlaying = false
//    @State private var currentSong = "Song Title"
//    @State private var currentArtist = "Artist Name"
    
    
    
    @StateObject private var workoutManager = WorkoutManager.shared
    
    @StateObject private var playbackManager = SpotifyPlaybackManager.shared
    
    var body: some View {
        ZStack {
            Image("Gradient")
                   .resizable()
                   .scaledToFill()
                   .ignoresSafeArea()
           
            
            
            
            VStack(spacing: 20) {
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
                
                Button("Refresh Song Info") {
                    Task {
                        await playbackManager.refreshPlaybackState()
                    }
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 18)
                        .fill(.ultraThinMaterial)
                        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 18))
                )
                .shadow(color: Color.black.opacity(0.2), radius: 8, x: 0, y: 6)
                
                // Automatically match music when cadence changes significantly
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
                // MARK: - Music Player Card
                VStack(spacing: 16) {
                    Text("Now Playing")
                        .font(.custom("OwnersTRIALNarrow-Medium", size: 25))
                        .foregroundColor(.white)
                        .shadow(color: Color.black.opacity(0.2), radius: 8, x: 0, y: 6)
                    
                    VStack(spacing: 2) {
                        Text(playbackManager.currentTrack)
                            .font(.custom("OwnersTRIAL-Bold", size: 35))
                            .fontWeight(.bold)
                            .foregroundColor(.black)
                            .lineLimit(1)
                            .truncationMode(.tail)
                        Text(playbackManager.currentArtist)
                            .font(.custom("OwnersTRIAL-Medium", size: 25))
                            .foregroundColor(.gray.opacity(0.7))
                            .lineLimit(1)
                            .truncationMode(.tail)
                        if let tempo = playbackManager.tempo {
                            Text("Tempo: \(tempo, specifier: "%.1f") BPM")
                                .font(.custom("OwnersTRIALNarrow-Bold", size: 25))
                                .foregroundColor(.white.opacity(0.8))
                        }
                    }
                    
                    HStack(spacing: 48) {
                        Button(action: {
                            Task { await playbackManager.previousTrack() }
                        }) {
                            Image(systemName: "backward.fill")
                                .resizable()
                                .frame(width: 42, height: 32)
                                .foregroundColor(.white)
                                .shadow(color: Color.black.opacity(0.2), radius: 8, x: 0, y: 6)
                        }
                        
                        Button(action: {
                            Task {
                                if playbackManager.isPlaying {
                                    await playbackManager.pause()
                                } else {
                                    await playbackManager.play()
                                }
                            }
                        }) {
                            ZStack {
                                // Solid fill with custom color #FF1E54
                                Circle()
                                    .fill(Color(red: 1.0, green: 30/255, blue: 84/255))
                                    .frame(width: 74, height: 74)
                                    .shadow(color: Color.black.opacity(0.2), radius: 8, x: 0, y: 6)
                                Image(systemName: playbackManager.isPlaying ? "pause.fill" : "play.fill")
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 32, height: 32)
                                    .padding(.leading, 5)
                                    .foregroundColor(.white)
                            }
                        }
                        
                        Button(action: {
                            Task { await playbackManager.nextTrack() }
                        }) {
                            Image(systemName: "forward.fill")
                                .resizable()
                                .frame(width: 42, height: 32)
                                .foregroundColor(.white)
                                .shadow(color: Color.black.opacity(0.2), radius: 8, x: 0, y: 6)
                        }
                        
                        
                    }
                }
                .padding(.vertical, 26)
                .padding(.horizontal, 24)
                .frame(maxWidth: .infinity)
                .background(
                  
                        RoundedRectangle(cornerRadius: 22)
                            .fill(.ultraThinMaterial)
                            .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22))
                )
                .cornerRadius(28)
                .shadow(color: Color.black.opacity(0.18), radius: 12, x: 0, y: 8)
                
            
                
                
                // MARK: - Cadence Circular Display
                HStack(alignment: .top, spacing: 45) {
                        VStack(spacing: -10) {
                            
                            Text("Cadence")
                                .font(.custom("OwnersTRIALNarrow-Medium", size: 25))
                                .foregroundColor(.white.opacity(0.7))
                                .padding(.top, 8)
                                .shadow(color: Color.black.opacity(0.2), radius: 8, x: 0, y: 6)
                            
                            Text("\( workoutManager.currentSPM)")
                              .font(.custom("OwnersTRIALNarrow-Bold", size: 75))
                                .foregroundColor(.black)
                            
                        }
                    
                    VStack(spacing: -5) {
                        Text("Time")
                            .font(.custom("OwnersTRIALNarrow-Medium", size: 25))
                            .foregroundColor(.white.opacity(0.7))
                            .padding(.top, 8)
                            .shadow(color: Color.black.opacity(0.2), radius: 8, x: 0, y: 6)
                        
                        Text(timeString(from: workoutManager.workoutTime))
                            .font(.custom("OwnersTRIALNarrow-Bold", size: 45))
                            .foregroundColor(.black)
                        
                       
                    }
                    
                }
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity)
                .background(
                    ZStack {
                        RoundedRectangle(cornerRadius: 22)
                            .fill(.ultraThinMaterial)
                            .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22))
                    }
                )
               
                
                // MARK: - Timer Circular Display
                VStack {
                    ZStack {
                        
                        
                        VStack(spacing: 8) {
                            
                            Button(action: {
                                if !workoutManager.isRunning {
                                    workoutManager.startWorkout()
                                } else {
                                    workoutManager.stopWorkout()
                                }
                            }) {
                                ZStack {
                                    if workoutManager.isRunning {
                                       
                                        Circle()
                                            
                                            .fill(Color(red: 1.0, green: 30/255, blue: 84/255))
                                            .frame(width: 80, height: 80)
                                            .shadow(color: Color.red.opacity(0.3), radius: 6, x: 0, y: 3)
                                    } else {
                        
                                        Circle()
                                            .fill(.ultraThinMaterial)
                                            .glassEffect(.regular, in: Circle())
                                            .frame(width: 80, height: 80)
                                            .shadow(color: Color.blue.opacity(0.25), radius: 6, x: 0, y: 3)
                                    }

                                    // ICON (same in both states)
                                    Image(systemName: workoutManager.isRunning ? "stop.fill" : "play.fill")
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 30, height: 30)
                                        .foregroundColor(.white)
                                }

                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                   
                }
               
               
                    
//              TODO ^^ Replace the above with liquid glass when the time comes.
//
                
                Spacer()
            }
            .padding(.horizontal, 40)
            .padding(.top, 60)
            .padding(.bottom, 10)
        }.onAppear {
            Task { await playbackManager.refreshPlaybackState() }
        }
    }
    
    // Helper to format time as mm:ss
    private func timeString(from time: TimeInterval) -> String {
        let minutes = Int(time) / 60
        let seconds = Int(time) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}

struct WorkoutView_Previews: PreviewProvider {
    static var previews: some View {
        WorkoutView()
    }
}

#Preview {
    WorkoutView()
}
