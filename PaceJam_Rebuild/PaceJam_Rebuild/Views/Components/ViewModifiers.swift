//
//  ViewModifiers.swift
//  PaceJam_Rebuild
//
//  Shared design tokens and reusable view modifiers.
//  Glass effects use the iOS 26 .glassEffect() API directly — no fake material fills.
//

import SwiftUI

// MARK: - Design Tokens

extension Color {
    /// Primary — Racing Raspberry #FF1E54
    static let pjPink     = Color(red: 255/255, green: 30/255,  blue: 84/255)
    /// Secondary — Peachy Pace #FFD557
    static let pjYellow   = Color(red: 255/255, green: 213/255, blue: 87/255)
    /// Secondary — Velocity Violet #645AFF
    static let pjViolet   = Color(red: 100/255, green: 90/255,  blue: 255/255)
    /// Tertiary — Indigo-Go-Go #220634
    static let pjIndigo   = Color(red: 34/255,  green: 6/255,   blue: 52/255)
    /// Tertiary — Lavender Laps #F0E8FD
    static let pjLavender = Color(red: 240/255, green: 232/255, blue: 253/255)
}

// MARK: - Glass Card Modifier
//
// Uses Apple's native .glassEffect() — the correct iOS 26 liquid glass API.
// Do not combine with .ultraThinMaterial fills; glassEffect handles its own background.

struct GlassCard: ViewModifier {
    var cornerRadius: CGFloat = 22

    func body(content: Content) -> some View {
        content
            .glassEffect(.regular, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }
}

extension View {
    func glassCard(cornerRadius: CGFloat = 22) -> some View {
        modifier(GlassCard(cornerRadius: cornerRadius))
    }
}

// MARK: - Back Button

struct PJBackButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "chevron.left")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.black)
                .frame(width: 40, height: 40)
                .glassEffect(.regular, in: Circle())
        }
    }
}

// MARK: - Gradient Background

struct GradientBackground: View {
    var body: some View {
        // MeshGradient recreation of the Gradient asset:
        // yellow top-left → orange top-right → hot pink center → blue-purple bottom-left
        // Left column x is pushed off-screen (negative) in rows 3-5 so the
        // violet bleeds in from outside rather than sitting hard at the edge.
        // Bridge colors in rows 3-4 are warm magenta-purple (not cold blue)
        // so violet→raspberry transitions through purple, not a harsh jump.
        // Reconstructed from the original Illustrator freeform gradient.
        // Three Illustrator control points:
        //   • Yellow  — (25%, 0%)  top-left area
        //   • Raspberry — (62%, 37%)  right-center upper third
        //   • Blue/Violet — (20%, 77%)  left side, lower area
        // Corners: top-left=yellow, top-right=coral-red, bottom-left=blue, bottom-right=magenta
        MeshGradient(
            width: 3,
            height: 6,
            points: [
                // Row 0 — left pushed slightly off-screen to close top-left gap
                [-0.05, 0.00], [0.30, 0.00], [1.00, 0.00],
                // Row 1 — yellow-amber left, orange center, red right
                [-0.05, 0.18], [0.45, 0.20], [1.00, 0.18],
                // Row 2 — raspberry control point sits at ~(0.62, 0.37)
                [-0.05, 0.37], [0.62, 0.37], [1.00, 0.37],
                // Row 3 — purple bridge left (off-screen), pink-purple center, magenta right
                [-0.20, 0.55], [0.50, 0.57], [1.00, 0.55],
                // Row 4 — blue control point at ~(0.20, 0.77); left anchor off-screen
                [-0.20, 0.75], [0.20, 0.77], [1.00, 0.77],
                // Row 5 — bottom
                [-0.10, 1.00], [0.50, 1.00], [1.00, 1.00],
            ],
            colors: [
                // Row 0 — yellow holds across top; warm orange only at far right
                Color(red: 255/255, green: 213/255, blue: 87/255),  // Peachy Pace #FFD557
                Color(red: 255/255, green: 210/255, blue: 80/255),  // Peachy Pace
                Color(red: 248/255, green: 130/255, blue: 72/255),  // warm orange (muted)

                // Row 1 — yellow-amber, amber, coral
                Color(red: 252/255, green: 198/255, blue: 68/255),  // yellow-amber
                Color(red: 250/255, green: 160/255, blue: 48/255),  // amber-orange
                Color(red: 242/255, green: 72/255,  blue: 50/255),  // coral red

                // Row 2 — raspberry peak; warm purple bridge left
                Color(red: 178/255, green: 62/255,  blue: 158/255), // warm purple bridge
                Color(red: 240/255, green: 40/255,  blue: 88/255),  // Raspberry
                Color(red: 236/255, green: 36/255,  blue: 90/255),  // deep raspberry

                // Row 3 — purple left, pink-purple center, magenta right
                Color(red: 128/255, green: 60/255,  blue: 198/255), // warm purple
                Color(red: 204/255, green: 50/255,  blue: 130/255), // pink-purple
                Color(red: 218/255, green: 50/255,  blue: 144/255), // magenta

                // Row 4 — blue nudged back up; magenta
                Color(red: 106/255, green: 97/255,  blue: 238/255), // Violet
                Color(red: 106/255, green: 97/255,  blue: 238/255), // Violet at point
                Color(red: 207/255, green: 56/255,  blue: 152/255), // magenta

                // Row 5 — bottom
                Color(red: 94/255,  green: 84/255,  blue: 214/255), // blue-violet
                Color(red: 139/255, green: 67/255,  blue: 196/255), // violet-purple
                Color(red: 200/255, green: 56/255,  blue: 158/255), // magenta
            ]
        )
        .ignoresSafeArea()
    }
}

// MARK: - Music Player Card

struct MusicPlayerCard: View {
    let trackName: String
    let artistName: String
    let bpm: Double?
    let isPlaying: Bool
    let onPrevious: () -> Void
    let onPlayPause: () -> Void
    let onNext: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            // Track info row
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(trackName)
                        .font(.custom("OwnersTRIAL-Bold", size: 22))
                        .foregroundColor(.black)
                        .lineLimit(1)
                    Text(artistName)
                        .font(.custom("OwnersTRIAL-Medium", size: 15))
                        .foregroundColor(.black.opacity(0.55))
                        .lineLimit(1)
                }
                Spacer()
                if let bpm {
                    Text(String(format: "%.0f BPM", bpm))
                        .font(.custom("OwnersTRIAL-Bold", size: 18))
                        .foregroundColor(.black)
                }
            }

            // Animated waveform replaces static progress bar
            AnimatedWaveform(isPlaying: isPlaying)
                .frame(height: 32)

            // Controls
            HStack(spacing: 44) {
                Button(action: onPrevious) {
                    Image(systemName: "backward.fill")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 28, height: 22)
                        .foregroundColor(.white)
                }

                Button(action: onPlayPause) {
                    ZStack {
                        Circle()
                            .fill(Color.pjPink)
                            .frame(width: 60, height: 60)
                        Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 22, height: 22)
                            .foregroundColor(.white)
                            .offset(x: isPlaying ? 0 : 2)
                    }
                }

                Button(action: onNext) {
                    Image(systemName: "forward.fill")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 28, height: 22)
                        .foregroundColor(.white)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 18)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

// MARK: - Animated Waveform
//
// Each bar independently animates between a flat line and its target height
// while isPlaying is true, creating an organic music-visualization look.

struct AnimatedWaveform: View {
    let isPlaying: Bool

    private static let targets: [CGFloat] = [
        14, 24, 10, 20,  8, 22, 16, 11,
        21,  9, 19, 13, 25, 10, 17, 23,
         8, 20, 14, 24, 11, 18, 15, 20
    ]

    var body: some View {
        HStack(alignment: .center, spacing: 3) {
            ForEach(0..<Self.targets.count, id: \.self) { i in
                WaveBar(
                    index: i,
                    isPlaying: isPlaying,
                    targetHeight: Self.targets[i]
                )
            }
        }
    }
}

private struct WaveBar: View {
    let index: Int
    let isPlaying: Bool
    let targetHeight: CGFloat

    private let minH: CGFloat = 3

    @State private var height: CGFloat = 3

    var body: some View {
        Capsule()
            .fill(Color.white.opacity(0.75))
            .frame(width: 3, height: height)
            .onAppear { update(playing: isPlaying) }
            .onChange(of: isPlaying) { _, playing in update(playing: playing) }
    }

    private func update(playing: Bool) {
        if playing {
            withAnimation(
                .easeInOut(duration: 0.32 + Double(index % 5) * 0.06)
                .repeatForever(autoreverses: true)
                .delay(Double(index) * 0.035)
            ) {
                height = targetHeight
            }
        } else {
            withAnimation(.easeOut(duration: 0.25)) {
                height = minH
            }
        }
    }
}

// MARK: - Progress Bar (kept for reference — waveform is used in the music card now)

struct ProgressBarView: View {
    var progress: Double = 0.45

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.white.opacity(0.3))
                    .frame(height: 3)

                Capsule()
                    .fill(Color.white.opacity(0.7))
                    .frame(width: geo.size.width * progress, height: 3)

                Circle()
                    .fill(Color.pjPink)
                    .frame(width: 10, height: 10)
                    .offset(x: geo.size.width * progress - 5)
            }
        }
        .frame(height: 10)
    }
}

// MARK: - BPM Range Bar (Target mode)

struct BPMRangeBar: View {
    let current: Int
    let targetMin: Int
    let targetMax: Int

    private var rangeWidth: Int { targetMax - targetMin }
    private var lowerBound: Int { targetMin - rangeWidth }
    private var upperBound: Int { targetMax + rangeWidth }

    private var markerPosition: Double {
        let clamped = max(lowerBound, min(current, upperBound))
        return Double(clamped - lowerBound) / Double(upperBound - lowerBound)
    }

    var body: some View {
        VStack(spacing: 6) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.pjPink.opacity(0.85))
                        .frame(height: 14)

                    let totalSpan = Double(upperBound - lowerBound)
                    let greenStart = Double(targetMin - lowerBound) / totalSpan
                    let greenWidth = Double(rangeWidth) / totalSpan

                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.green)
                        .frame(width: geo.size.width * greenWidth, height: 14)
                        .offset(x: geo.size.width * greenStart)

                    Image(systemName: "arrowtriangle.down.fill")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 14, height: 10)
                        .foregroundColor(.white)
                        .offset(x: geo.size.width * markerPosition - 7, y: -12)
                }
            }
            .frame(height: 14)

            Text("\(targetMin)-\(targetMax) BPM")
                .font(.custom("OwnersTRIALNarrow-Medium", size: 13))
                .foregroundColor(.black.opacity(0.55))
        }
    }
}

// MARK: - Glass Button Modifier (for buttons inside glass containers)
//
// Adds a white stroke so buttons are visually distinct from the glass
// background they sit on. Use this instead of glassCard() for buttons
// nested inside another glass surface.

extension View {
    func glassButton(cornerRadius: CGFloat = 14) -> some View {
        self
            .glassEffect(.regular, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(Color.white.opacity(0.45), lineWidth: 1)
            )
    }

    func glassCapsuleButton() -> some View {
        self
            .glassEffect(.regular, in: Capsule())
            .overlay(Capsule().stroke(Color.white.opacity(0.45), lineWidth: 1))
    }
}

// MARK: - Run Setup Option Button
//
// Used in ModeSelection, WorkoutSelection, MusicSource.
// Inactive: glass + white stroke so it reads as a button against the card.
// Selected: pjPink tint with pink stroke.

struct SetupOptionButton: View {
    let label: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.custom("OwnersTRIAL-Medium", size: 16))
                .foregroundColor(.black)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .padding(.horizontal, 16)
                .background(
                    isSelected
                        ? Capsule().fill(Color.pjPink.opacity(0.15))
                        : Capsule().fill(Color.clear)
                )
                .overlay(
                    Capsule()
                        .stroke(isSelected ? Color.pjPink : Color.white.opacity(0.45), lineWidth: isSelected ? 2 : 1)
                )
                .glassEffect(.regular, in: Capsule())
        }
    }
}
