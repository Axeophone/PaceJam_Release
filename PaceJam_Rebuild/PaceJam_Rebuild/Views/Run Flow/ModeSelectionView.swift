//
//  ModeSelectionView.swift
//  PaceJam_Rebuild
//

import SwiftUI

struct ModeSelectionView: View {
    @Binding var navPath: NavigationPath
    @StateObject private var setupState = RunSetupState.shared
    @Environment(\.dismiss) private var dismiss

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
                    VStack(spacing: 20) {
                        Text("Mode Selection")
                            .font(.custom("OwnersTRIAL-Bold", size: 26))
                            .foregroundColor(.black)

                        HStack(spacing: 0) {
                            ModeToggleButton(label: "Responsive", isSelected: setupState.mode == .responsive) {
                                withAnimation(.easeInOut(duration: 0.2)) { setupState.mode = .responsive }
                            }
                            ModeToggleButton(label: "Target", isSelected: setupState.mode == .target) {
                                withAnimation(.easeInOut(duration: 0.2)) { setupState.mode = .target }
                            }
                        }
                        .padding(4)
                        .glassEffect(.regular, in: Capsule())
                        .overlay(Capsule().stroke(Color.white.opacity(0.45), lineWidth: 1))

                        Text(modeDescription)
                            .font(.custom("OwnersTRIAL-Medium", size: 15))
                            .foregroundColor(.black.opacity(0.75))
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, 8)
                            .animation(.easeInOut(duration: 0.2), value: setupState.mode)

                        // Animated Tempo preview — SwiftUI music note animation
                        ModeAnimationView(notesOnLeft: setupState.mode == .target)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)

                    }
                    .padding(28)
                    .frame(height: 380)
                    .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22, style: .continuous))

                    // Button directly below — moves with the card, not pinned to screen bottom
                    Button {
                        switch setupState.mode {
                        case .target:     navPath.append("workoutSelect")
                        case .responsive: navPath.append("musicSource")
                        }
                    } label: {
                        Text(setupState.mode == .responsive ? "Select Responsive Mode" : "Select Target Mode")
                            .font(.custom("OwnersTRIALNarrow-Bold", size: 22))
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                    }
                    .buttonStyle(.glass)
                    .clipShape(Capsule())
                }
                .padding(.horizontal, 32)

                Spacer()
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarHidden(true)
        .navigationBarBackButtonHidden(true)
    }

    private var modeDescription: String {
        switch setupState.mode {
        case .responsive:
            return "Just start running and PaceJam will update your music based on your live cadence."
        case .target:
            return "Set a goal pace and follow the beat as your music guides you through each interval."
        }
    }
}

// MARK: - Music Note Animation

private struct ModeAnimationView: View {
    var notesOnLeft: Bool = false

    @State private var isCharUp = false
    @State private var isNotesUp = false
    @State private var noteY1: CGFloat = 0
    @State private var noteY2: CGFloat = 0
    @State private var noteY3: CGFloat = 0

    private var notes: some View {
        HStack(spacing: 2) {
            Image(systemName: "music.note")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.pjPink.opacity(0.45))
                .offset(y: noteY3)
            Text("♫")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(Color.pjPink.opacity(0.7))
                .offset(y: noteY2)
            Image(systemName: "music.note")
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(Color.pjPink)
                .offset(y: noteY1)
        }
    }

    private var character: some View {
        GIFImageView(name: "TempoSlow")
            .frame(width: 108, height: 108)
    }

    var body: some View {
        HStack(spacing: 0) {
            if notesOnLeft {
                notes.offset(y: isNotesUp ? -18 : 8)
                character.offset(y: isCharUp ? -18 : 8)
            } else {
                character.offset(y: isCharUp ? -18 : 8)
                notes.offset(y: isNotesUp ? -18 : 8)
            }
        }
        .task {
            while !Task.isCancelled {
                withAnimation(.easeInOut(duration: 0.55)) { noteY1 = -14 }
                try? await Task.sleep(for: .seconds(0.55))
                withAnimation(.easeInOut(duration: 0.55)) { noteY1 = 0 }
                try? await Task.sleep(for: .seconds(0.55))
            }
        }
        .task {
            try? await Task.sleep(for: .seconds(0.18))
            while !Task.isCancelled {
                withAnimation(.easeInOut(duration: 0.5)) { noteY2 = -12 }
                try? await Task.sleep(for: .seconds(0.5))
                withAnimation(.easeInOut(duration: 0.5)) { noteY2 = 0 }
                try? await Task.sleep(for: .seconds(0.5))
            }
        }
        .task {
            try? await Task.sleep(for: .seconds(0.36))
            while !Task.isCancelled {
                withAnimation(.easeInOut(duration: 0.6)) { noteY3 = -10 }
                try? await Task.sleep(for: .seconds(0.6))
                withAnimation(.easeInOut(duration: 0.6)) { noteY3 = 0 }
                try? await Task.sleep(for: .seconds(0.6))
            }
        }
        .task(id: notesOnLeft) {
            let followDelay = 0.35
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(2.5))
                if notesOnLeft {
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.58)) { isNotesUp = true }
                    try? await Task.sleep(for: .seconds(followDelay))
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.58)) { isCharUp = true }
                } else {
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.58)) { isCharUp = true }
                    try? await Task.sleep(for: .seconds(followDelay))
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.58)) { isNotesUp = true }
                }
                try? await Task.sleep(for: .seconds(2.5 - followDelay))
                if notesOnLeft {
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.58)) { isNotesUp = false }
                    try? await Task.sleep(for: .seconds(followDelay))
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.58)) { isCharUp = false }
                } else {
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.58)) { isCharUp = false }
                    try? await Task.sleep(for: .seconds(followDelay))
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.58)) { isNotesUp = false }
                }
            }
        }
    }
}

private struct ModeToggleButton: View {
    let label: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.custom("OwnersTRIALNarrow-Bold", size: 17))
                .foregroundColor(isSelected ? .white : .black.opacity(0.55))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(isSelected ? AnyView(Capsule().fill(Color.pjPink)) : AnyView(Color.clear))
                .clipShape(Capsule())
        }
    }
}

#Preview {
    ModeSelectionView(navPath: .constant(NavigationPath()))
}
