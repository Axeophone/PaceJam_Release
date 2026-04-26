//
//  MusicSourceView.swift
//  PaceJam_Rebuild
//

import SwiftUI

struct MusicSourceView: View {
    @Binding var navPath: NavigationPath
    @StateObject private var setupState = RunSetupState.shared
    @StateObject private var playlistManager = SpotifyPlaylistManager.shared
    @Environment(\.dismiss) private var dismiss

    @State private var showGenrePicker = false
    @State private var showPlaylistPicker = false
    @State private var showTempoInfo = false

    // Height always reserved for the preview zone — prevents card from resizing on selection
    private let previewHeight: CGFloat = 72

    var body: some View {
        ZStack {
            GradientBackground()

            VStack(spacing: 0) {
                HStack {
                    PJBackButton { dismiss() }
                    Spacer()
                }
                .padding(.horizontal, 32)
                .padding(.top, 12)

                Spacer()

                VStack(spacing: 16) {
                    // Fixed-height card
                    VStack(spacing: 14) {
                        Text("Select Music Source")
                            .font(.custom("OwnersTRIAL-Bold", size: 22))
                            .foregroundColor(.black)

                        SetupOptionButton(
                            label: "Personal Playlist",
                            isSelected: isPersonalPlaylistSelected
                        ) {
                            withAnimation(.easeInOut(duration: 0.15)) {
                                setupState.musicSource = .personalPlaylist
                                showPlaylistPicker = true
                            }
                        }

                        ZStack(alignment: .trailing) {
                            SetupOptionButton(
                                label: "Auto-Select Music",
                                isSelected: isTempoChooseSelected
                            ) {
                                withAnimation(.easeInOut(duration: 0.15)) {
                                    setupState.musicSource = .tempoChooses
                                    setupState.selectedPlaylist = nil
                                }
                            }

                            Button {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    showTempoInfo.toggle()
                                }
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

                        SetupOptionButton(
                            label: "Genre",
                            isSelected: isGenreSelected
                        ) {
                            withAnimation(.easeInOut(duration: 0.15)) {
                                setupState.musicSource = .genre(setupState.selectedGenre ?? "Hip Hop")
                                showGenrePicker = true
                            }
                        }

                        // Fixed-height preview zone — always reserves space so card height never changes
                        ZStack(alignment: .top) {
                            if isPersonalPlaylistSelected, let playlist = setupState.selectedPlaylist {
                                playlistPreview(playlist)
                            } else if isGenreSelected, let genre = setupState.selectedGenre {
                                genrePreview(genre)
                            }
                        }
                        .frame(height: previewHeight)
                        .animation(.easeInOut(duration: 0.15), value: isPersonalPlaylistSelected)
                        .animation(.easeInOut(duration: 0.15), value: isGenreSelected)

                        Spacer(minLength: 0)
                    }
                    .padding(28)
                    .frame(height: 380)
                    .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22, style: .continuous))

                    // Button directly below
                    Button { navPath.append("activeRun") } label: {
                        Text("Start Run")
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
                .padding(.horizontal, 32)

                Spacer()
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarHidden(true)
        .navigationBarBackButtonHidden(true)
        .sheet(isPresented: $showGenrePicker) {
            GenreSelectionView { genre in
                setupState.musicSource = .genre(genre)
                setupState.selectedGenre = genre
                showGenrePicker = false
            }
        }
        .sheet(isPresented: $showPlaylistPicker) {
            PlaylistPickerSheet { playlist in
                setupState.selectedPlaylist = playlist
                showPlaylistPicker = false
            }
        }
    }

    // MARK: - Preview cards

    @ViewBuilder
    private func playlistPreview(_ playlist: SpotifyPlaylistItem) -> some View {
        HStack(spacing: 12) {
            Group {
                if let url = playlist.coverURL {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let img): img.resizable().scaledToFill()
                        default: Color.gray.opacity(0.4)
                        }
                    }
                } else {
                    Color.gray.opacity(0.4)
                        .overlay(Image(systemName: "music.note").foregroundColor(.white))
                }
            }
            .frame(width: 44, height: 44)
            .cornerRadius(6)
            .clipped()

            VStack(alignment: .leading, spacing: 2) {
                Text(playlist.name)
                    .font(.custom("OwnersTRIAL-Bold", size: 14))
                    .foregroundColor(.white)
                    .lineLimit(1)
                if let owner = playlist.owner.display_name {
                    Text(owner)
                        .font(.custom("OwnersTRIAL-Medium", size: 11))
                        .foregroundColor(.white.opacity(0.7))
                }
                Text("\(playlist.tracks.total) songs")
                    .font(.custom("OwnersTRIAL-Medium", size: 11))
                    .foregroundColor(.white.opacity(0.5))
            }

            Spacer()

            Button { showPlaylistPicker = true } label: {
                Text("Change")
                    .font(.custom("OwnersTRIALNarrow-Medium", size: 12))
                    .foregroundColor(.white.opacity(0.8))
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
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.pjPink.opacity(0.85))
                    .frame(width: 44, height: 44)
                Image(systemName: "music.note.list")
                    .font(.system(size: 18))
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(genre)
                    .font(.custom("OwnersTRIAL-Bold", size: 14))
                    .foregroundColor(.white)
                Text("From your library")
                    .font(.custom("OwnersTRIAL-Medium", size: 11))
                    .foregroundColor(.white.opacity(0.65))
            }

            Spacer()

            Button { showGenrePicker = true } label: {
                Text("Change")
                    .font(.custom("OwnersTRIALNarrow-Medium", size: 12))
                    .foregroundColor(.white.opacity(0.8))
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.opacity(0.8))
        .cornerRadius(10)
    }

    private var isPersonalPlaylistSelected: Bool {
        if case .personalPlaylist? = setupState.musicSource { return true }
        return false
    }
    private var isTempoChooseSelected: Bool {
        if case .tempoChooses? = setupState.musicSource { return true }
        return false
    }
    private var isGenreSelected: Bool {
        if case .genre? = setupState.musicSource { return true }
        return false
    }
}

// MARK: - Playlist Picker Sheet

struct PlaylistPickerSheet: View {
    let onSelect: (SpotifyPlaylistItem) -> Void
    @StateObject private var playlistManager = SpotifyPlaylistManager.shared
    @Environment(\.dismiss) private var dismiss
    
    @State private var hasLoadedFromCache = false

    var body: some View {
        NavigationStack {
            Group {
                if playlistManager.isLoading {
                    ProgressView("Loading playlists…")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if playlistManager.playlists.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "music.note.list")
                            .font(.system(size: 40))
                            .foregroundColor(.gray)
                        Text("No playlists found")
                            .font(.custom("OwnersTRIAL-Medium", size: 16))
                            .foregroundColor(.gray)
                        
                        // Offer refresh if we have no cache
                        if !hasLoadedFromCache {
                            Button {
                                Task { await playlistManager.refreshPlaylists() }
                            } label: {
                                Text("Fetch from Spotify")
                                    .font(.custom("OwnersTRIALNarrow-Medium", size: 14))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 8)
                                    .background(Color.pjPink)
                                    .cornerRadius(20)
                            }
                            .padding(.top, 8)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(playlistManager.playlists) { playlist in
                        Button {
                            onSelect(playlist)
                        } label: {
                            HStack(spacing: 12) {
                                Group {
                                    if let url = playlist.coverURL {
                                        AsyncImage(url: url) { phase in
                                            if case .success(let img) = phase {
                                                img.resizable().scaledToFill()
                                            } else {
                                                Color.gray.opacity(0.3)
                                            }
                                        }
                                    } else {
                                        Color.gray.opacity(0.3)
                                            .overlay(Image(systemName: "music.note").foregroundColor(.white).font(.system(size: 14)))
                                    }
                                }
                                .frame(width: 50, height: 50)
                                .cornerRadius(6)
                                .clipped()

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(playlist.name)
                                        .font(.custom("OwnersTRIAL-Bold", size: 15))
                                        .foregroundColor(.black)
                                        .lineLimit(1)
                                    Text("\(playlist.tracks.total) songs")
                                        .font(.custom("OwnersTRIAL-Medium", size: 12))
                                        .foregroundColor(.gray)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
            }
            .navigationTitle("Your Playlists")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                
                // Add refresh button to manually sync from Spotify
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        Task { await playlistManager.refreshPlaylists() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 14, weight: .semibold))
                    }
                    .disabled(playlistManager.isLoading)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .onAppear {
            // Try to load from cache first
            if playlistManager.playlists.isEmpty {
                playlistManager.loadPlaylistsFromCache()
                hasLoadedFromCache = true
            }
            
            // If cache is empty, fetch from Spotify
            if playlistManager.playlists.isEmpty {
                Task { await playlistManager.fetchPlaylists() }
            }
        }
    }
}

#Preview {
    MusicSourceView(navPath: .constant(NavigationPath()))
}
