//
//  LibraryCacheView.swift
//  PaceJam_Rebuild
//
//  Created by Ryan Alford on 11/9/25.
//

import SwiftUI

struct LibraryCacheView: View {
    @State private var cachedTracks: [Song] = []
    @State private var isRefreshing = false
    @State private var spotifyAccountID: Int = 0 // Replace with actual account ID as needed
    
    var body: some View {
        NavigationView {
            VStack {
                if cachedTracks.isEmpty {
                    Text("No cached tracks available.")
                        .padding()
                } else {
                    List(cachedTracks) { track in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(track.title)
                                .font(.headline)
                            Text(track.artist)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            HStack {
                                if let bpmString = track.bpm, let bpm = Int(bpmString) {
                                    Text("Tempo: \(bpm) BPM")
                                }
                                if let genre = track.genre {
                                    Text("Genre: \(genre)")
                                }
                            }
                            .font(.caption)
                            .foregroundColor(.gray)
                        }
                        .padding(.vertical, 4)
                    }
                }
                
                Button(action: {
                    Task {
                        isRefreshing = true
                        await DatabaseManager.shared.cacheSpotifyLibrary(forSpotifyAccountID: spotifyAccountID)
                        await loadCachedTracks()
                        isRefreshing = false
                    }
                }) {
                    HStack {
                        if isRefreshing {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle())
                        }
                        Text(isRefreshing ? "Refreshing..." : "Refresh Cache")
                            .bold()
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(10)
                    .padding(.horizontal)
                }
                .disabled(isRefreshing)
                .padding(.bottom)
            }
            .navigationTitle("Library Cache")
            .task {
                await loadCachedTracks()
            }
        }
    }
    
    private func loadCachedTracks() async {
        let songs = await DatabaseManager.shared.getAllSongs(forAccountID: spotifyAccountID)
        await MainActor.run {
            self.cachedTracks = songs
        }
    }
}

struct LibraryCacheView_Previews: PreviewProvider {
    static var previews: some View {
        LibraryCacheView()
    }
}
