//
//  PostRunView.swift
//  PaceJam_Rebuild
//
//  Post-run summary. "Done" pops the entire nav stack back to HomeView.
//

import SwiftUI
import Charts
import UIKit

struct PostRunView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var authManager = SpotifyAuthManager.shared
    @StateObject private var workoutManager = WorkoutManager.shared
    @StateObject private var playbackManager = SpotifyPlaybackManager.shared

    @State private var showShareSheet = false
    @State private var shareImage: UIImage? = nil
    @State private var runSaved = false
    @State private var showSavedToast = false

    // MARK: - Derived stats from completed run

    private var avgCadence: Int { workoutManager.calculateAverageCadence() }
    private var distance: Double { workoutManager.distanceMiles }
    private var elapsed: TimeInterval { workoutManager.workoutTime }
    private var timeString: String { formatTime(elapsed) }

    private var cadenceData: [(Double, Double)] {
        workoutManager.cadenceHistory.map { ($0.distance, Double($0.cadence)) }
    }

    var body: some View {
        ZStack {
            GradientBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {

                    // Header
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Talking about\nkeeping up\nthe pace!")
                                .font(.custom("OwnersTRIAL-Bold", size: 32))
                                .foregroundColor(.black)
                            Text("Great work, \(firstName).")
                                .font(.custom("OwnersTRIAL-Medium", size: 16))
                                .foregroundColor(.black.opacity(0.55))
                        }
                        Spacer()
                        Button {
                            renderShareCard()
                        } label: {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.black)
                                .frame(width: 38, height: 38)
                                .glassEffect(.regular, in: Circle())
                        }
                    }
                    .padding(.horizontal, 40)
                    .padding(.top, 20)

                    // Summary card
                    VStack(spacing: 14) {
                        VStack(spacing: 4) {
                            Text("Average Cadence")
                                .font(.custom("OwnersTRIALNarrow-Medium", size: 14))
                                .foregroundColor(.black.opacity(0.55))
                            HStack(alignment: .lastTextBaseline, spacing: 4) {
                                Text(avgCadence > 0 ? "\(avgCadence)" : "—")
                                    .font(.custom("OwnersTRIAL-Bold", size: 52))
                                    .foregroundColor(.pjPink)
                                if avgCadence > 0 {
                                    Text("BPM")
                                        .font(.custom("OwnersTRIAL-Bold", size: 22))
                                        .foregroundColor(.pjPink)
                                }
                            }
                        }

                        Divider()

                        HStack {
                            PostStatItem(value: distance > 0 ? String(format: "%.2f mi", distance) : "—", label: "Distance")
                            Spacer()
                            PostStatItem(value: elapsed > 0 ? timeString : "—", label: "Time")
                            Spacer()
                            PostStatItem(value: avgCadence > 0 ? "\(avgCadence) BPM" : "—", label: "Avg Cadence")
                        }
                    }
                    .padding(20)
                    .glassCard()
                    .padding(.horizontal, 40)

                    // Cadence chart
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Cadence")
                            .font(.custom("OwnersTRIAL-Bold", size: 20))
                            .foregroundColor(.black)

                        if cadenceData.isEmpty {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color.black.opacity(0.06))
                                .frame(height: 120)
                                .overlay(
                                    Text("Cadence chart will appear here")
                                        .font(.custom("OwnersTRIAL-Medium", size: 13))
                                        .foregroundColor(.black.opacity(0.3))
                                )
                        } else {
                            Chart {
                                ForEach(cadenceData, id: \.0) { minute, bpm in
                                    LineMark(x: .value("Min", minute), y: .value("BPM", bpm))
                                        .foregroundStyle(Color.pjPink)
                                        .interpolationMethod(.catmullRom)
                                }
                            }
                            .frame(height: 120)
                            .chartYAxis {
                                AxisMarks(position: .leading) { _ in
                                    AxisValueLabel().font(.custom("OwnersTRIALNarrow-Medium", size: 10))
                                    AxisGridLine()
                                }
                            }
                            .chartXAxisLabel("min")
                        }

                        HStack {
                            PostStatItem(value: avgCadence > 0 ? "\(avgCadence) BPM" : "—", label: "Average Cadence")
                            Spacer()
//                            PostStatItem(value: maxCadence > 0 ? "\(maxCadence) BPM" : "—", label: "Max Cadence")
                        }
                    }
                    .padding(20)
                    .glassCard()
                    .padding(.horizontal, 40)

                    // Listening history
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Listening History")
                            .font(.custom("OwnersTRIAL-Bold", size: 20))
                            .foregroundColor(.black)

                        if playbackManager.playedTracks.isEmpty {
                            ForEach(0..<3, id: \.self) { _ in
                                HStack(spacing: 12) {
                                    RoundedRectangle(cornerRadius: 4)
                                        .fill(Color.black.opacity(0.06))
                                        .frame(width: 36, height: 36)
                                    VStack(alignment: .leading, spacing: 4) {
                                        RoundedRectangle(cornerRadius: 4).fill(Color.black.opacity(0.08)).frame(width: 140, height: 12)
                                        RoundedRectangle(cornerRadius: 4).fill(Color.black.opacity(0.05)).frame(width: 90, height: 10)
                                    }
                                    Spacer()
                                    RoundedRectangle(cornerRadius: 4).fill(Color.black.opacity(0.06)).frame(width: 52, height: 12)
                                }
                                .padding(.vertical, 4)
                            }
                        } else {
                            ForEach(Array(playbackManager.playedTracks.enumerated()), id: \.offset) { _, track in
                                HStack {
                                    RoundedRectangle(cornerRadius: 4).fill(Color.gray.opacity(0.3))
                                        .frame(width: 36, height: 36)
                                        .overlay(Image(systemName: "music.note").foregroundColor(.white).font(.system(size: 14)))
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(track.name)
                                            .font(.custom("OwnersTRIAL-Medium", size: 15))
                                            .foregroundColor(.black)
                                            .lineLimit(1)
                                        if !track.artist.isEmpty {
                                            Text(track.artist)
                                                .font(.custom("OwnersTRIAL-Medium", size: 12))
                                                .foregroundColor(.black.opacity(0.55))
                                                .lineLimit(1)
                                        }
                                    }
                                    Spacer()
                                    if let tempo = track.tempo {
                                        Text("\(Int(tempo)) BPM")
                                            .font(.custom("OwnersTRIALNarrow-Medium", size: 13))
                                            .foregroundColor(.black.opacity(0.55))
                                    }
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    }
                    .padding(20)
                    .glassCard()
                    .padding(.horizontal, 40)

                    Color.clear.frame(height: 100) // scroll breathing room above sticky button
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button {
                RunSetupState.shared.reset()
                RunSetupState.shared.popToRoot = true
            } label: {
                Text("Done")
                    .font(.custom("OwnersTRIALNarrow-Bold", size: 22))
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
            }
            .buttonStyle(.glass)
            .clipShape(Capsule())
            .padding(.horizontal, 40)
            .padding(.bottom, 16)
        }
        .presentationDragIndicator(.visible)
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarHidden(true)
        .onAppear {
            guard !runSaved, workoutManager.workoutTime > 0 else { return }
            runSaved = true
            let run = CompletedRun(
                startDate: Date().addingTimeInterval(-workoutManager.workoutTime),
                duration: workoutManager.workoutTime,
                distanceMiles: workoutManager.distanceMiles,
                avgCadence: workoutManager.calculateAverageCadence(),
                maxCadence: workoutManager.calculateAverageCadence()
            )
            RunHistoryManager.shared.save(run: run)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                withAnimation(.easeInOut(duration: 0.3)) { showSavedToast = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
                    withAnimation(.easeInOut(duration: 0.3)) { showSavedToast = false }
                }
            }
        }
        .overlay(alignment: .top) {
            if showSavedToast {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.pjPink)
                    Text("Run saved")
                        .font(.custom("OwnersTRIAL-Medium", size: 14))
                        .foregroundColor(.black)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .glassCard(cornerRadius: 22)
                .padding(.top, 12)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .sheet(isPresented: $showShareSheet) {
            if let img = shareImage {
                ShareActivityView(image: img)
                    .presentationDetents([.large])
            }
        }
    }

    private func renderShareCard() {
        let card = RunShareCard(
            name: firstName,
            distance: distance,
            time: timeString,
            avgCadence: avgCadence
        )
        let renderer = ImageRenderer(content: card)
        renderer.scale = 3
        if let img = renderer.uiImage {
            shareImage = img
            showShareSheet = true
        }
    }

    private var firstName: String {
        let stored = UserDefaults.standard.string(forKey: "pj_first_name") ?? ""
        if !stored.isEmpty { return stored }
        guard let name = authManager.userProfile?.display_name, !name.isEmpty else { return "Athlete" }
        return String(name.split(separator: " ").first ?? Substring(name))
    }

    private func formatTime(_ time: TimeInterval) -> String {
        let hours = Int(time) / 3600
        let minutes = (Int(time) % 3600) / 60
        let seconds = Int(time) % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%d:%02d", minutes, seconds)
        }
    }
}

private struct PostStatItem: View {
    let value: String
    let label: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.custom("OwnersTRIALNarrow-Medium", size: 12))
                .foregroundColor(.black.opacity(0.55))
            Text(value)
                .font(.custom("OwnersTRIAL-Bold", size: 18))
                .foregroundColor(.black)
        }
    }
}

// MARK: - Shareable Run Summary Card

struct RunShareCard: View {
    let name: String
    let distance: Double
    let time: String
    let avgCadence: Int

    private let cardWidth: CGFloat = 390
    private let cardHeight: CGFloat = 693

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 1.0, green: 0.45, blue: 0.55),
                    Color(red: 0.55, green: 0.15, blue: 0.75),
                    Color(red: 0.1, green: 0.1, blue: 0.25)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Image("PaceJam")
                        .resizable()
                        .scaledToFit()
                        .frame(height: 36)
                    Spacer()
                    Text(formattedDate)
                        .font(.custom("OwnersTRIALNarrow-Medium", size: 13))
                        .foregroundColor(.white.opacity(0.7))
                }
                .padding(.horizontal, 32)
                .padding(.top, 52)

                Spacer()

                VStack(alignment: .leading, spacing: 4) {
                    Text(avgCadence > 0 ? "\(avgCadence)" : "—")
                        .font(.custom("OwnersTRIAL-Bold", size: 96))
                        .foregroundColor(.white)
                        .lineLimit(1)
                    Text("avg cadence (BPM)")
                        .font(.custom("OwnersTRIALNarrow-Medium", size: 18))
                        .foregroundColor(.white.opacity(0.7))
                }
                .padding(.horizontal, 32)

                Spacer()

                HStack(spacing: 0) {
                    ShareStatBlock(value: String(format: "%.2f", distance), unit: "mi")
                    Spacer()
                    ShareStatBlock(value: time, unit: "time")
                    Spacer()

//                    ShareStatBlock(value: avgBPM > 0 ? "\(avgBPM)" : "—", unit: "music BPM")

                    ShareStatBlock(value: "\(avgCadence)", unit: "avg SPM")

                }
                .padding(.horizontal, 32)
                .padding(.bottom, 40)

                Text("pacejam.app")
                    .font(.custom("OwnersTRIALNarrow-Medium", size: 13))
                    .foregroundColor(.white.opacity(0.45))
                    .padding(.horizontal, 32)
                    .padding(.bottom, 36)
            }
        }
        .frame(width: cardWidth, height: cardHeight)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    private var formattedDate: String {
        let f = DateFormatter()
        f.dateFormat = "MMM d, yyyy"
        return f.string(from: Date())
    }
}

private struct ShareStatBlock: View {
    let value: String
    let unit: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.custom("OwnersTRIAL-Bold", size: 28))
                .foregroundColor(.white)
            Text(unit)
                .font(.custom("OwnersTRIALNarrow-Medium", size: 13))
                .foregroundColor(.white.opacity(0.6))
        }
    }
}

// MARK: - System Share Sheet Wrapper

struct ShareActivityView: UIViewControllerRepresentable {
    let image: UIImage

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [image], applicationActivities: nil)
    }

    func updateUIViewController(_ uvc: UIActivityViewController, context: Context) {}
}

#Preview {
    PostRunView()
}
