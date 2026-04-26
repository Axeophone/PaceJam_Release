//
//  LibrarySyncView.swift
//  PaceJam_Rebuild
//
//  Helper view for syncing and analyzing Spotify library
//

import SwiftUI

struct LibrarySyncView: View {
    @StateObject private var cacheManager = UserLibraryCacheManager.shared
    
    @State private var isSyncing = false
    @State private var isAnalyzing = false
    @State private var showingStats = false
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Library Management")
                .font(.custom("OwnersTRIAL-Bold", size: 28))
                .foregroundColor(.black)
            
            // Stats card
            if !cacheManager.cachedTracks.isEmpty {
                statsCard
            }
            
            VStack(spacing: 12) {
                // Sync library button
                Button {
                    Task {
                        isSyncing = true
                        await cacheManager.syncLibraryFromSpotify()
                        isSyncing = false
                    }
                } label: {
                    HStack {
                        if isSyncing {
                            ProgressView()
                                .tint(.black)
                        } else {
                            Image(systemName: "arrow.triangle.2.circlepath")
                        }
                        Text(isSyncing ? "Syncing..." : "Sync Library from Spotify")
                            .font(.custom("OwnersTRIALNarrow-Bold", size: 18))
                    }
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                }
                .buttonStyle(.glass)
                .disabled(isSyncing)
                
                // Analyze unanalyzed songs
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
                                .tint(.black)
                        } else {
                            Image(systemName: "chart.bar.fill")
                        }
                        Text(isAnalyzing ? "Analyzing..." : "Analyze BPM (Next 50)")
                            .font(.custom("OwnersTRIALNarrow-Bold", size: 18))
                    }
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                }
                .buttonStyle(.glass)
                .disabled(isAnalyzing)
                
                // Full refresh button
                Button {
                    Task {
                        isSyncing = true
                        isAnalyzing = true
                        await cacheManager.fullRefresh()
                        isSyncing = false
                        isAnalyzing = false
                    }
                } label: {
                    HStack {
                        if isSyncing || isAnalyzing {
                            ProgressView()
                                .tint(.pjPink)
                        } else {
                            Image(systemName: "sparkles")
                        }
                        Text(isSyncing || isAnalyzing ? "Refreshing..." : "Full Refresh")
                            .font(.custom("OwnersTRIALNarrow-Bold", size: 18))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Color.pjPink)
                    .clipShape(Capsule())
                }
                .disabled(isSyncing || isAnalyzing)
            }
            .padding(.horizontal, 32)
            
            Spacer()
        }
        .padding(.top, 40)
        .onAppear {
            showingStats = true
        }
    }
    
    @ViewBuilder
    private var statsCard: some View {
        let stats = cacheManager.getAnalysisStats()
        
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Total Songs")
                        .font(.custom("OwnersTRIALNarrow-Medium", size: 13))
                        .foregroundColor(.black.opacity(0.6))
                    Text("\(stats.total)")
                        .font(.custom("OwnersTRIAL-Bold", size: 32))
                        .foregroundColor(.black)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text("Analyzed")
                        .font(.custom("OwnersTRIALNarrow-Medium", size: 13))
                        .foregroundColor(.black.opacity(0.6))
                    Text("\(stats.analyzed)")
                        .font(.custom("OwnersTRIAL-Bold", size: 32))
                        .foregroundColor(.pjPink)
                }
            }
            
            // Progress bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.black.opacity(0.1))
                    
                    Capsule()
                        .fill(Color.pjPink)
                        .frame(width: geo.size.width * (stats.percentage / 100))
                }
            }
            .frame(height: 8)
            
            Text(String(format: "%.1f%% analyzed with BPM data", stats.percentage))
                .font(.custom("OwnersTRIALNarrow-Medium", size: 13))
                .foregroundColor(.black.opacity(0.6))
        }
        .padding(20)
        .glassCard()
        .padding(.horizontal, 32)
    }
}

#Preview {
    LibrarySyncView()
        .background(GradientBackground())
}
