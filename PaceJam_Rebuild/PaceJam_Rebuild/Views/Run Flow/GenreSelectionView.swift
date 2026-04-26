//
//  GenreSelectionView.swift
//  PaceJam_Rebuild
//
//  Shows 5 quick-pick genres and a search that scans the user's actual
//  library, rating each genre by how well it covers a full run.
//

import SwiftUI

struct GenreSelectionView: View {
    let onSelect: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @StateObject private var cacheManager = UserLibraryCacheManager.shared

    @State private var selected: String? = nil
    @State private var searchText: String = ""

    // Curated quick-picks shown before the user searches
    private let quickPicks = ["Hip Hop", "Pop", "Rock", "R&B", "Country"]

    // Minimum thresholds for "enough to cover a run"
    // ~10 songs × 3.5 min avg = ~35 min, with ≥20 BPM spread for variety
    private let minTracks = 10
    private let minBPMSpread: Double = 20

    // MARK: - Library genre analysis

    private struct GenreInfo: Identifiable {
        var id: String { genre }
        let genre: String
        let count: Int
        let bpmSpread: Double

        var coversRun: Bool { count >= 10 && bpmSpread >= 20 }
        var limitedCoverage: Bool { count >= 5 && !coversRun }

        var coverageText: String {
            if coversRun         { return "\(count) songs · good coverage" }
            if limitedCoverage   { return "\(count) songs · limited coverage" }
            return "\(count) song\(count == 1 ? "" : "s") · may run short"
        }
        var coverageColor: Color {
            if coversRun       { return .green }
            if limitedCoverage { return .orange }
            return Color.pjPink
        }
    }

    private var libraryGenres: [GenreInfo] {
        var map: [String: [Song]] = [:]
        for track in cacheManager.cachedTracks {
            guard let raw = track.genre, !raw.isEmpty else { continue }
            // Spotify uses "hip-hop"; normalise for display as "Hip Hop"
            let display = raw
                .replacingOccurrences(of: "-", with: " ")
                .capitalized
            map[display, default: []].append(track)
        }
        return map.map { genre, tracks in
            let tempos = tracks.compactMap { $0.tempo }
            let spread = (tempos.max() ?? 0) - (tempos.min() ?? 0)
            return GenreInfo(genre: genre, count: tracks.count, bpmSpread: spread)
        }
        .sorted { $0.count > $1.count }
    }

    private var searchResults: [GenreInfo] {
        guard !searchText.isEmpty else { return [] }
        return libraryGenres.filter {
            $0.genre.localizedCaseInsensitiveContains(searchText)
        }
    }

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {

            // Header
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Pick a Genre")
                        .font(.custom("OwnersTRIAL-Bold", size: 28))
                        .foregroundColor(.black)
                    Text("Tempo picks songs from your library that match.")
                        .font(.custom("OwnersTRIAL-Regular", size: 13))
                        .foregroundColor(.black.opacity(0.55))
                }
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.black)
                        .frame(width: 30, height: 30)
                        .background(Color.black.opacity(0.08))
                        .clipShape(Circle())
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 24)
            .padding(.bottom, 20)

            // Quick picks
            Text("Popular")
                .font(.custom("OwnersTRIAL-Medium", size: 13))
                .foregroundColor(.black.opacity(0.45))
                .padding(.horizontal, 20)
                .padding(.bottom, 10)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(quickPicks, id: \.self) { genre in
                        Button {
                            selected = genre
                        } label: {
                            Text(genre)
                                .font(.custom("OwnersTRIAL-Medium", size: 15))
                                .foregroundColor(selected == genre ? .white : .black)
                                .padding(.horizontal, 18)
                                .padding(.vertical, 10)
                                .background(
                                    selected == genre
                                        ? AnyView(Capsule().fill(Color.pjPink))
                                        : AnyView(Capsule().fill(Color.black.opacity(0.08)))
                                )
                        }
                    }
                }
                .padding(.horizontal, 20)
            }

            Divider()
                .padding(.vertical, 20)

            // Search your library
            Text("Your Library")
                .font(.custom("OwnersTRIAL-Medium", size: 13))
                .foregroundColor(.black.opacity(0.45))
                .padding(.horizontal, 20)
                .padding(.bottom, 10)

            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.black.opacity(0.4))
                TextField("Search genres...", text: $searchText)
                    .font(.custom("OwnersTRIAL-Regular", size: 16))
                    .autocorrectionDisabled()
                    .autocapitalization(.none)
                if !searchText.isEmpty {
                    Button { searchText = "" } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.black.opacity(0.3))
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(Color.black.opacity(0.06))
            .cornerRadius(12)
            .padding(.horizontal, 20)
            .padding(.bottom, 12)

            // Results or empty state
            if cacheManager.cachedTracks.isEmpty {
                HStack {
                    Spacer()
                    VStack(spacing: 8) {
                        Image(systemName: "music.note.list")
                            .font(.system(size: 32))
                            .foregroundColor(.black.opacity(0.25))
                        Text("Sync your library first")
                            .font(.custom("OwnersTRIAL-Medium", size: 14))
                            .foregroundColor(.black.opacity(0.4))
                    }
                    Spacer()
                }
                .padding(.top, 24)
            } else if searchText.isEmpty {
                Text("Type to search genres in your library")
                    .font(.custom("OwnersTRIAL-Regular", size: 13))
                    .foregroundColor(.black.opacity(0.35))
                    .padding(.horizontal, 20)
            } else if searchResults.isEmpty {
                Text("No genres matching \"\(searchText)\" in your library")
                    .font(.custom("OwnersTRIAL-Regular", size: 13))
                    .foregroundColor(.black.opacity(0.4))
                    .padding(.horizontal, 20)
            } else {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        ForEach(searchResults) { info in
                            Button {
                                selected = info.genre
                                searchText = ""
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(info.genre)
                                            .font(.custom("OwnersTRIAL-Bold", size: 16))
                                            .foregroundColor(.black)
                                        Text(info.coverageText)
                                            .font(.custom("OwnersTRIAL-Regular", size: 12))
                                            .foregroundColor(info.coverageColor)
                                    }
                                    Spacer()
                                    if selected == info.genre {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 14, weight: .semibold))
                                            .foregroundColor(.pjPink)
                                    }
                                }
                                .padding(.horizontal, 20)
                                .padding(.vertical, 12)
                            }
                            Divider().padding(.leading, 20)
                        }
                    }
                }
            }

            Spacer()

            // Confirm button
            Button {
                if let genre = selected {
                    onSelect(genre)
                }
            } label: {
                Text(selected != nil ? "Select \(selected!)" : "Choose a Genre")
                    .font(.custom("OwnersTRIALNarrow-Bold", size: 22))
                    .foregroundColor(selected != nil ? .white : .black.opacity(0.35))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(selected != nil ? AnyView(Capsule().fill(Color.pjPink)) : AnyView(Capsule().fill(Color.black.opacity(0.08))))
            }
            .disabled(selected == nil)
            .padding(.horizontal, 20)
            .padding(.bottom, 32)
        }
        .presentationDetents([.large])
        .presentationBackground(.ultraThinMaterial)
        .presentationDragIndicator(.visible)
    }
}

#Preview {
    GenreSelectionView { _ in }
}
