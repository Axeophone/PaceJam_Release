//
//  HomeView.swift
//  PaceJam_Rebuild
//

import SwiftUI

struct HomeView: View {
    @Binding var selectedTab: PJTab
    @Binding var hideTabBar: Bool

    @StateObject private var authManager = SpotifyAuthManager.shared
    @StateObject private var setupState  = RunSetupState.shared
    @StateObject private var session     = SessionManager.shared

    @State private var navPath = NavigationPath()
    @State private var selectedWorkoutDetail: WorkoutTemplate? = nil

    // MARK: - Computed helpers

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12:  return "Good morning,"
        case 12..<17: return "Good afternoon,"
        default:      return "Good evening,"
        }
    }

    private var firstName: String {
        // Priority: sign-up name → DB user → Spotify display name → fallback
        let stored = UserDefaults.standard.string(forKey: "pj_first_name") ?? ""
        if !stored.isEmpty { return stored }
        if let name = session.currentUser?.firstName, !name.isEmpty { return name }
        guard let name = authManager.userProfile?.display_name, !name.isEmpty else { return "Athlete" }
        return String(name.split(separator: " ").first ?? Substring(name))
    }

    // Weekly stats from database
    private var weeklyMiles: String {
        guard let userID = session.currentUser?.userID else { return "—" }
        let stats = DatabaseManager.shared.getWeeklyStats(forUserID: userID)
        return stats.miles > 0 ? String(format: "%.1f", stats.miles) : "—"
    }
    
    private var weeklyRuns: String {
        guard let userID = session.currentUser?.userID else { return "—" }
        let stats = DatabaseManager.shared.getWeeklyStats(forUserID: userID)
        return stats.runs > 0 ? "\(stats.runs)" : "—"
    }
    
    private var currentStreak: String {
        guard let userID = session.currentUser?.userID else { return "—" }
        let streak = DatabaseManager.shared.getCurrentStreak(forUserID: userID)
        return streak > 0 ? "\(streak)" : "—"
    }

    // MARK: - Body

    var body: some View {
        NavigationStack(path: $navPath) {
            ZStack {
                GradientBackground()

                VStack(alignment: .leading, spacing: 0) {

                    // MARK: Greeting header
                    VStack(alignment: .leading, spacing: 0) {
                        Text(greeting)
                            .font(.custom("OwnersTRIAL-Medium", size: 20))
                            .foregroundColor(.black.opacity(0.55))
                        Text("\(firstName)!")
                            .font(.custom("OwnersTRIAL-Bold", size: 44))
                            .foregroundColor(.black)
                    }
                    .padding(.horizontal, 32)
                    .padding(.top, 12)

                    // MARK: Stats strip
                    VStack(alignment: .leading, spacing: 8) {
                        Text("This Week")
                            .font(.custom("OwnersTRIAL-Medium", size: 13))
                            .foregroundColor(.black.opacity(0.45))

                        if weeklyMiles == "—" && weeklyRuns == "—" && currentStreak == "—" {
                            Text("Complete your first run to see stats here.")
                                .font(.custom("OwnersTRIAL-Medium", size: 13))
                                .foregroundColor(.black.opacity(0.45))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 14)
                                .padding(.horizontal, 16)
                                .glassCard(cornerRadius: 16)
                        } else {
                            HStack(spacing: 10) {
                                StatPill(label: "Miles",  value: weeklyMiles)
                                StatPill(label: "Runs",   value: weeklyRuns)
                                StatPill(label: "Streak", value: currentStreak)
                            }
                        }
                    }
                    .padding(.horizontal, 32)
                    .padding(.top, 20)

                    // MARK: Quick Start section
                    HStack(alignment: .firstTextBaseline) {
                        Text("Quick Start")
                            .font(.custom("OwnersTRIAL-Bold", size: 18))
                            .foregroundColor(.black)
                        Spacer()
                        Button {
                            selectedTab = .workouts
                        } label: {
                            Text("See all")
                                .font(.custom("OwnersTRIAL-Medium", size: 13))
                                .foregroundColor(.black.opacity(0.55))
                        }
                    }
                    .padding(.horizontal, 32)
                    .padding(.top, 28)
                    .padding(.bottom, 10)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(WorkoutTemplate.library.prefix(5)) { workout in
                                QuickStartCard(
                                    workout: workout,
                                    onDetails: { selectedWorkoutDetail = workout },
                                    onLoad: {
                                        RunSetupState.shared.selectedWorkout = workout
                                        RunSetupState.shared.mode = .target
                                        navPath.append("modeSelect")
                                    }
                                )
                            }
                        }
                        .padding(.horizontal, 32)
                        .padding(.vertical, 4)
                    }

                    Spacer()

                    // MARK: Mascot
                    HStack {
                        Spacer()
                        Image("PaceJam")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 110, height: 110)
                            .opacity(0.8)
                        Spacer()
                    }
                    .padding(.bottom, 12)

                    // MARK: Start Run CTA
                    Button {
                        RunSetupState.shared.reset()
                        navPath.append("modeSelect")
                    } label: {
                        Text("Start Run")
                            .font(.custom("OwnersTRIALNarrow-Bold", size: 28))
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                    }
                    .buttonStyle(.glass)
                    .clipShape(Capsule())
                    .padding(.horizontal, 32)
                    .padding(.bottom, 96)

                    #if DEBUG
                    HStack {
                        Spacer()
                        Button { navPath.append("debugMenu") } label: {
                            Image(systemName: "ladybug")
                                .font(.system(size: 13))
                                .foregroundColor(.black.opacity(0.35))
                                .padding(8)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 4)
                    #endif
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: String.self) { route in
                switch route {
                case "modeSelect": RunSetupFlowView(navPath: $navPath)
                case "activeRun":  ActiveRunView()
                case "debugMenu":  LibrarySyncView()
                default:           EmptyView()
                }
            }
            .sheet(item: $selectedWorkoutDetail) { workout in
                WorkoutDetailSheet(workout: workout)
            }
        }
        .onAppear {
            Task { await authManager.fetchCurrentUserProfile() }
        }
        .onChange(of: setupState.popToRoot) { _, shouldPop in
            if shouldPop {
                navPath = NavigationPath()
                setupState.popToRoot = false
            }
        }
        .onChange(of: navPath.count) { _, count in
            // Hide tab bar when navigating into workout flow
            hideTabBar = count > 0
        }
    }
}

// MARK: - Stat Pill

private struct StatPill: View {
    let label: String
    let value: String

    var body: some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.custom("OwnersTRIAL-Bold", size: 24))
                .foregroundColor(.black)
            Text(label)
                .font(.custom("OwnersTRIAL-Medium", size: 12))
                .foregroundColor(.black.opacity(0.7))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .glassCard(cornerRadius: 16)
    }
}

// MARK: - Quick Start Card

private struct QuickStartCard: View {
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
    HomeView(selectedTab: .constant(.record), hideTabBar: .constant(false))
}
