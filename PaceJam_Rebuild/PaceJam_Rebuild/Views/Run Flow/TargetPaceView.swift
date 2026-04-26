//
//  TargetPaceView.swift
//  PaceJam_Rebuild
//

import SwiftUI

struct TargetPaceView: View {
    @Binding var navPath: NavigationPath
    @StateObject private var setupState = RunSetupState.shared
    @Environment(\.dismiss) private var dismiss

    // Unified Double binding over the two Int properties the backend reads
    private var paceBinding: Binding<Double> {
        Binding(
            get: {
                Double(setupState.startingPaceMinutes) + Double(setupState.startingPaceSeconds) / 60.0
            },
            set: { v in
                let clamped = Swift.max(7.0, Swift.min(12.0, (v * 4).rounded() / 4)) // snap to :00 :15 :30 :45
                setupState.startingPaceMinutes = Int(clamped)
                setupState.startingPaceSeconds = Int((clamped - Double(Int(clamped))) * 60)
            }
        )
    }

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
                    VStack(spacing: 12) {
                        if let workout = setupState.selectedWorkout {
                            VStack(spacing: 2) {
                                Text("Selected Workout")
                                    .font(.custom("OwnersTRIAL-Medium", size: 13))
                                    .foregroundColor(.black.opacity(0.55))
                                Text(workout.name)
                                    .font(.custom("OwnersTRIAL-Bold", size: 24))
                                    .foregroundColor(.black)
                                    .multilineTextAlignment(.center)
                                Text("\(workout.milesLabel)  •  \(workout.timeLabel)")
                                    .font(.custom("OwnersTRIAL-Medium", size: 13))
                                    .foregroundColor(.black.opacity(0.55))
                            }
                            Divider()
                        }

                        VStack(spacing: 4) {
                            Text("Starting Pace")
                                .font(.custom("OwnersTRIAL-Medium", size: 15))
                                .foregroundColor(.black.opacity(0.55))

                            Text(formattedPace)
                                .font(.custom("OwnersTRIAL-Bold", size: 52))
                                .foregroundColor(.black)
                                .monospacedDigit()
                                .animation(.none, value: paceBinding.wrappedValue)

                            Text("min / mile")
                                .font(.custom("OwnersTRIALNarrow-Medium", size: 13))
                                .foregroundColor(.black.opacity(0.45))
                        }

                        VStack(spacing: 6) {
                            Slider(value: paceBinding, in: 7.0...12.0, step: 0.25)
                                .tint(Color.pjPink)

                            HStack {
                                Text("7:00  (fast)")
                                    .font(.custom("OwnersTRIALNarrow-Medium", size: 10))
                                    .foregroundColor(.black.opacity(0.4))
                                Spacer()
                                Text("12:00  (easy)")
                                    .font(.custom("OwnersTRIALNarrow-Medium", size: 10))
                                    .foregroundColor(.black.opacity(0.4))
                            }
                        }

                        Text("This is Tempo's starting point. It will adapt in real time as your cadence changes.")
                            .font(.custom("OwnersTRIAL-Medium", size: 12))
                            .foregroundColor(.black.opacity(0.45))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 8)

                        Spacer(minLength: 0)
                    }
                    .padding(28)
                    .frame(height: 380)
                    .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22, style: .continuous))

                    Button { navPath.append("musicSource") } label: {
                        Text(String(format: "Set %d:%02d as Starting Pace",
                                    setupState.startingPaceMinutes,
                                    setupState.startingPaceSeconds))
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

    private var formattedPace: String {
        let pace = paceBinding.wrappedValue
        let mins = Int(pace)
        let secs = Int((pace - Double(mins)) * 60)
        return String(format: "%d:%02d", mins, secs)
    }
}

#Preview {
    TargetPaceView(navPath: .constant(NavigationPath()))
}
