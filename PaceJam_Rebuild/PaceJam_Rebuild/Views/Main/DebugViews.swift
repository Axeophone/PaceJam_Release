////
////  DebugViews.swift
////  PaceJam_Rebuild
////
////  Created by Ryan Alford on 3/20/26.
////
//
//import SwiftUI
//
//struct DebugViews: View {
//    @StateObject private var cacheManager = UserLibraryCacheManager.shared
//    @StateObject private var playlistManager = SpotifyPlaylistManager.shared
//    
//    @State private var isSyncingSongs = false
//    @State private var isSyncingPlaylists = false
//    @State private var isAnalyzing = false
//    @State private var showBatchAnalysisSheet = false
//    
//    var body: some View {
//        List {
//            Section("Quick Sync Actions") {
//                Button {
//                    Task {
//                        isSyncingSongs = true
//                        await cacheManager.syncLibraryFromSpotify()
//                        isSyncingSongs = false
//                    }
//                } label: {
//                    HStack {
//                        if isSyncingSongs {
//                            ProgressView()
//                                .progressViewStyle(CircularProgressViewStyle())
//                        }
//                        Text(isSyncingSongs ? "Syncing Songs..." : "Sync Songs from Spotify")
//                    }
//                }
//                .disabled(isSyncingSongs)
//                
//                Button {
//                    Task {
//                        isSyncingPlaylists = true
//                        await playlistManager.refreshPlaylists()
//                        isSyncingPlaylists = false
//                    }
//                } label: {
//                    HStack {
//                        if isSyncingPlaylists {
//                            ProgressView()
//                                .progressViewStyle(CircularProgressViewStyle())
//                        }
//                        Text(isSyncingPlaylists ? "Syncing Playlists..." : "Sync Playlists from Spotify")
//                    }
//                }
//                .disabled(isSyncingPlaylists)
//                
//                Button {
//                    Task {
//                        isAnalyzing = true
//                        await cacheManager.analyzeUnanalyzedSongs(limit: 50)
//                        isAnalyzing = false
//                    }
//                } label: {
//                    HStack {
//                        if isAnalyzing {
//                            ProgressView()
//                                .progressViewStyle(CircularProgressViewStyle())
//                        }
//                        Text(isAnalyzing ? "Analyzing..." : "Analyze Song BPMs (50)")
//                    }
//                }
//                .disabled(isAnalyzing)
//                
//                Button {
//                    Task {
//                        isSyncingSongs = true
//                        isAnalyzing = true
//                        await cacheManager.fullRefresh()
//                        isSyncingSongs = false
//                        isAnalyzing = false
//                    }
//                } label: {
//                    HStack {
//                        if isSyncingSongs || isAnalyzing {
//                            ProgressView()
//                                .progressViewStyle(CircularProgressViewStyle())
//                        }
//                        Text("Full Refresh (Sync + Analyze)")
//                            .foregroundColor(.blue)
//                            .bold()
//                    }
//                }
//                .disabled(isSyncingSongs || isAnalyzing)
//            }
//            
//            // 🆕 NEW: Batch Analysis Section
//            Section(header: Text("Batch Analysis"), 
//                    footer: Text("Analyze ALL songs without BPM data. This will take time but ensures complete coverage.")) {
//                
//                let stats = cacheManager.getAnalysisStats()
//                let unanalyzedCount = stats.total - stats.analyzed
//                
//                VStack(alignment: .leading, spacing: 8) {
//                    HStack {
//                        Text("Songs Needing Analysis")
//                            .font(.subheadline)
//                            .foregroundColor(.secondary)
//                        Spacer()
//                        Text("\(unanalyzedCount)")
//                            .font(.headline)
//                            .foregroundColor(unanalyzedCount > 0 ? .orange : .green)
//                    }
//                    
//                    if unanalyzedCount > 0 {
//                        Text("Estimated time: ~\(Int(Double(unanalyzedCount) * 0.2 / 60)) minutes")
//                            .font(.caption)
//                            .foregroundColor(.secondary)
//                    }
//                }
//                
//                Button {
//                    showBatchAnalysisSheet = true
//                } label: {
//                    HStack {
//                        Image(systemName: "waveform.and.magnifyingglass")
//                        Text("Batch Analyze All Songs")
//                            .bold()
//                    }
//                    .foregroundColor(unanalyzedCount > 0 ? .blue : .gray)
//                }
//                .disabled(unanalyzedCount == 0)
//            }
//            
//            Section("Cache Stats") {
//                HStack {
//                    Text("Cached Songs")
//                    Spacer()
//                    Text("\(cacheManager.cachedTracks.count)")
//                        .foregroundColor(.secondary)
//                }
//                
//                HStack {
//                    Text("Cached Playlists")
//                    Spacer()
//                    Text("\(playlistManager.playlists.count)")
//                        .foregroundColor(.secondary)
//                }
//                
//                let stats = cacheManager.getAnalysisStats()
//                HStack {
//                    Text("Songs with BPM")
//                    Spacer()
//                    Text("\(stats.analyzed)/\(stats.total) (\(String(format: "%.0f", stats.percentage))%)")
//                        .foregroundColor(stats.percentage > 50 ? .green : .orange)
//                }
//            }
//            
//            Section("Debug Views") {
//                NavigationLink("Database Debug View") {
//                    DatabaseDebugView()
//                }
//                
//                NavigationLink("Track Data View") {
//                    TrackDataView()
//                }
//                
//                NavigationLink("Library Cache View") {
//                    LibraryCacheView()
//                }
//                
//                NavigationLink("Library Sync View") {
//                    LibrarySyncView()
//                }
//            }
//        }
//        .navigationTitle("Debug Menu")
//        .sheet(isPresented: $showBatchAnalysisSheet) {
//            BatchAnalysisView()
//        }
//        .onAppear {
//            // Refresh cache stats on appear
//            cacheManager.loadCacheFromDatabase()
//            playlistManager.loadPlaylistsFromCache()
//        }
//    }
//}
//
//#Preview {
//    DebugViews()
//}
//// MARK: - Batch Analysis View
//
//struct BatchAnalysisView: View {
//    @StateObject private var cacheManager = UserLibraryCacheManager.shared
//    @Environment(\.dismiss) private var dismiss
//    
//    @State private var delayMs: Double = 200
//    @State private var isStarted = false
//    
//    var body: some View {
//        NavigationView {
//            VStack(spacing: 20) {
//                // Header
//                VStack(spacing: 8) {
//                    Image(systemName: "waveform.and.magnifyingglass")
//                        .font(.system(size: 60))
//                        .foregroundColor(.blue)
//                    
//                    Text("Batch Analysis")
//                        .font(.title.bold())
//                    
//                    let stats = cacheManager.getAnalysisStats()
//                    let unanalyzedCount = stats.total - stats.analyzed
//                    
//                    Text("\(unanalyzedCount) songs need analysis")
//                        .font(.subheadline)
//                        .foregroundColor(.secondary)
//                }
//                .padding(.top, 40)
//                
//                // Progress Section
//                if cacheManager.isAnalyzing || isStarted {
//                    VStack(spacing: 16) {
//                        ProgressView(value: cacheManager.analysisProgress) {
//                            HStack {
//                                Text("Progress")
//                                Spacer()
//                                Text("\(Int(cacheManager.analysisProgress * 100))%")
//                            }
//                            .font(.caption)
//                            .foregroundColor(.secondary)
//                        }
//                        .progressViewStyle(.linear)
//                        
//                        Text(cacheManager.analysisStatus)
//                            .font(.subheadline)
//                            .foregroundColor(.secondary)
//                            .multilineTextAlignment(.center)
//                            .lineLimit(2)
//                    }
//                    .padding(.horizontal, 40)
//                    .padding(.vertical, 20)
//                    .background(Color(.secondarySystemBackground))
//                    .cornerRadius(12)
//                    .padding(.horizontal)
//                }
//                
//                // Settings Section (only show before starting)
//                if !isStarted && !cacheManager.isAnalyzing {
//                    VStack(alignment: .leading, spacing: 16) {
//                        Text("Settings")
//                            .font(.headline)
//                        
//                        VStack(alignment: .leading, spacing: 8) {
//                            HStack {
//                                Text("API Delay")
//                                Spacer()
//                                Text("\(Int(delayMs))ms")
//                                    .foregroundColor(.secondary)
//                            }
//                            
//                            Slider(value: $delayMs, in: 100...500, step: 50)
//                            
//                            Text("Delay between API calls to respect rate limits")
//                                .font(.caption)
//                                .foregroundColor(.secondary)
//                        }
//                        
//                        let stats = cacheManager.getAnalysisStats()
//                        let unanalyzedCount = stats.total - stats.analyzed
//                        let estimatedMinutes = Int(Double(unanalyzedCount) * delayMs / 1000 / 60)
//                        
//                        VStack(alignment: .leading, spacing: 4) {
//                            HStack {
//                                Image(systemName: "clock")
//                                    .foregroundColor(.orange)
//                                Text("Estimated Time:")
//                                Spacer()
//                                Text("~\(estimatedMinutes) min")
//                                    .bold()
//                            }
//                            .font(.subheadline)
//                            
//                            Text("This is a long-running process. Keep app open and device unlocked.")
//                                .font(.caption)
//                                .foregroundColor(.secondary)
//                        }
//                        .padding()
//                        .background(Color.orange.opacity(0.1))
//                        .cornerRadius(8)
//                    }
//                    .padding(.horizontal)
//                    .padding(.vertical, 20)
//                    .background(Color(.secondarySystemBackground))
//                    .cornerRadius(12)
//                    .padding(.horizontal)
//                }
//                
//                Spacer()
//                
//                // Action Buttons
//                VStack(spacing: 12) {
//                    if !isStarted && !cacheManager.isAnalyzing {
//                        Button {
//                            isStarted = true
//                            Task {
//                                await cacheManager.batchAnalyzeAllSongs(delayMs: Int(delayMs))
//                            }
//                        } label: {
//                            HStack {
//                                Image(systemName: "play.fill")
//                                Text("Start Analysis")
//                                    .bold()
//                            }
//                            .frame(maxWidth: .infinity)
//                            .padding()
//                            .background(Color.blue)
//                            .foregroundColor(.white)
//                            .cornerRadius(12)
//                        }
//                    } else if cacheManager.isAnalyzing {
//                        Button(role: .destructive) {
//                            cacheManager.cancelBatchAnalysis()
//                            isStarted = false
//                        } label: {
//                            HStack {
//                                Image(systemName: "stop.fill")
//                                Text("Cancel")
//                                    .bold()
//                            }
//                            .frame(maxWidth: .infinity)
//                            .padding()
//                            .background(Color.red)
//                            .foregroundColor(.white)
//                            .cornerRadius(12)
//                        }
//                    } else {
//                        // Analysis complete
//                        Button {
//                            dismiss()
//                        } label: {
//                            HStack {
//                                Image(systemName: "checkmark.circle.fill")
//                                Text("Done")
//                                    .bold()
//                            }
//                            .frame(maxWidth: .infinity)
//                            .padding()
//                            .background(Color.green)
//                            .foregroundColor(.white)
//                            .cornerRadius(12)
//                        }
//                    }
//                }
//                .padding(.horizontal)
//                .padding(.bottom, 20)
//            }
//            .navigationBarTitleDisplayMode(.inline)
//            .toolbar {
//                ToolbarItem(placement: .navigationBarLeading) {
//                    Button("Close") {
//                        dismiss()
//                    }
//                    .disabled(cacheManager.isAnalyzing)
//                }
//            }
//        }
//    }
//}
//
//#Preview {
//    BatchAnalysisView()
//}
//
