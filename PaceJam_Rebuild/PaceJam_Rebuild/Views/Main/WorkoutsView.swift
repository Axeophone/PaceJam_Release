//
//  WorkoutsView.swift
//  PaceJam_Rebuild
//

import SwiftUI

struct WorkoutsView: View {
    @Binding var hideTabBar: Bool
    
    @State private var selectedDetail: WorkoutTemplate? = nil
    @State private var navPath = NavigationPath()

    var body: some View {
        NavigationStack(path: $navPath) {
            ZStack {
                GradientBackground()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 24) {

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Guided Runs")
                                .font(.custom("OwnersTRIAL-Bold", size: 38))
                                .foregroundColor(.black)
                            Text("Choose from any of our pre-structured workouts, where Tempo will guide you through each segment by changing to songs of different speeds.")
                                .font(.custom("OwnersTRIAL-Medium", size: 14))
                                .foregroundColor(.black.opacity(0.55))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.horizontal, 32)
                        .padding(.top, 16)

                        ForEach(WorkoutTemplate.byCategory, id: \.0) { category, workouts in
                            VStack(alignment: .leading, spacing: 12) {
                                Text(category.rawValue)
                                    .font(.custom("OwnersTRIAL-Bold", size: 22))
                                    .foregroundColor(.black)
                                    .padding(.horizontal, 32)

                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 12) {
                                        ForEach(workouts) { workout in
                                            LibraryWorkoutCard(
                                                workout: workout,
                                                onDetails: { selectedDetail = workout },
                                                onLoad: {
                                                    RunSetupState.shared.selectedWorkout = workout
                                                    RunSetupState.shared.mode = .target
                                                    navPath.append("targetPace")
                                                }
                                            )
                                        }
                                    }
                                    .padding(.horizontal, 32)
                                    .padding(.vertical, 4)
                                }
                            }
                        }
                    }
                    .padding(.bottom, 100)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationBarHidden(true)
            .navigationDestination(for: String.self) { route in
                switch route {
                case "targetPace":
                    TargetPaceView(navPath: $navPath)
                case "musicSource":
                    MusicSourceView(navPath: $navPath)
                case "activeRun":
                    ActiveRunView()
                default:
                    EmptyView()
                }
            }
            .sheet(item: $selectedDetail) { workout in
                WorkoutDetailSheet(workout: workout, onLoad: {
                    selectedDetail = nil
                    navPath.append("targetPace")
                })
            }
        }
        .onChange(of: RunSetupState.shared.popToRoot) { _, shouldPop in
            if shouldPop { navPath = NavigationPath() }
        }
        .onChange(of: navPath.count) { _, count in
            // Hide tab bar when navigating into workout flow
            hideTabBar = count > 0
        }
    }
}

// MARK: - Library Workout Card

private struct LibraryWorkoutCard: View {
    let workout: WorkoutTemplate
    let onDetails: () -> Void
    let onLoad: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(workout.name)
                .font(.custom("OwnersTRIAL-Bold", size: 16))
                .foregroundColor(.black)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)

            Text("\(workout.milesLabel)  •  \(workout.timeLabel)")
                .font(.custom("OwnersTRIAL-Medium", size: 13))
                .foregroundColor(.black.opacity(0.55))
                .padding(.top, 6)

            Spacer(minLength: 0)

            HStack(spacing: 8) {
                Button("Details", action: onDetails)
                    .font(.custom("OwnersTRIALNarrow-Medium", size: 13))
                    .foregroundColor(.black)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .glassButton(cornerRadius: 14)

                Button("Load Workout", action: onLoad)
                    .font(.custom("OwnersTRIALNarrow-Bold", size: 13))
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.pjPink)
                    .clipShape(Capsule())
            }
        }
        .padding(16)
        .frame(width: 210, height: 148)
        .glassCard()
    }
}

#Preview {
    WorkoutsView(hideTabBar: .constant(false))
}
