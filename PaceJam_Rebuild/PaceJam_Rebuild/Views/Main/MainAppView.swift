//
//  MainAppView.swift
//  PaceJam_Rebuild
//
//  Root view after login. Tab bar switches between Workouts, Record (Home), and You.
//

import SwiftUI

struct MainAppView: View {
    @State private var selectedTab: PJTab = .record
    @StateObject private var sessionManager = SessionManager.shared
    @State private var hideTabBar: Bool = false // Track when to hide tab bar

    init() {
        // iOS 26 renders glass nav bars and tab bars automatically via UIKit even
        // when SwiftUI .toolbar(.hidden) is applied to child views. Kill both at
        // the UIKit appearance level so the system never draws them.
        UITabBar.appearance().isHidden = true

        let navAppearance = UINavigationBarAppearance()
        navAppearance.configureWithTransparentBackground()
        navAppearance.shadowColor = .clear
        UINavigationBar.appearance().standardAppearance = navAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = navAppearance
        UINavigationBar.appearance().compactAppearance = navAppearance
        UINavigationBar.appearance().isHidden = true
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selectedTab) {
                WorkoutsView(hideTabBar: $hideTabBar)
                    .tag(PJTab.workouts)

                HomeView(selectedTab: $selectedTab, hideTabBar: $hideTabBar)
                    .tag(PJTab.record)

                ActivityView()
                    .tag(PJTab.you)
            }
            .toolbar(.hidden, for: .tabBar)
            .toolbar(.hidden, for: .navigationBar)

            // Only show tab bar when not in a workout
            if !hideTabBar {
                PaceJamTabBar(selectedTab: $selectedTab)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            
            // Show link Spotify banner if user has no account linked
            if let user = sessionManager.currentUser, user.spotifyAccountID == nil {
                VStack {
                    Spacer()
                    LinkSpotifyBanner()
                        .padding(.bottom, 100) // Well above tab bar
                        .padding(.horizontal)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .animation(.easeInOut, value: sessionManager.currentUser?.spotifyAccountID)
            }
        }
        .ignoresSafeArea(edges: .bottom)
        .animation(.easeInOut(duration: 0.25), value: hideTabBar)
    }
}

// Banner prompting user to link Spotify account
struct LinkSpotifyBanner: View {
    @State private var showingLinkSheet = false
    
    var body: some View {
        Button(action: {
            showingLinkSheet = true
        }) {
            HStack {
                Image(systemName: "link.circle.fill")
                    .font(.title2)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("Link Spotify Account")
                        .font(.headline)
                    Text("Connect to access your music")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .foregroundColor(.secondary)
            }
            .padding()
            .background(Color(.systemBackground))
            .cornerRadius(12)
            .shadow(color: .black.opacity(0.1), radius: 10, y: 5)
        }
        .buttonStyle(.plain)
        .padding(.horizontal)
        .sheet(isPresented: $showingLinkSheet) {
            SpotifyLinkingView()
        }
    }
}

// View to actually link the Spotify account
struct SpotifyLinkingView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            VStack(spacing: 30) {
                Spacer()
                
                Image(systemName: "music.note.list")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 80, height: 80)
                    .foregroundColor(.green)
                
                Text("Link Your Spotify Account")
                    .font(.title2)
                    .fontWeight(.bold)
                
                Text("Connect Spotify to sync your music library and control playback during workouts")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                
                Spacer()
                
                Button(action: {
                    // Trigger Spotify auth flow
                    linkSpotifyAccount()
                    // Dismiss immediately - the auth sheet will appear
                    dismiss()
                }) {
                    HStack {
                        Image(systemName: "spotify")
                        Text("Connect Spotify")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .foregroundColor(.white)
                    .background(Color.green)
                    .cornerRadius(12)
                }
                .padding(.horizontal, 40)
                
                Button("Cancel") {
                    dismiss()
                }
                .foregroundColor(.secondary)
                
                Spacer()
            }
            .padding()
            .navigationBarTitleDisplayMode(.inline)
        }
    }
    
    private func linkSpotifyAccount() {
        // Sign in to Spotify (NOT async!)
        SpotifyAuthManager.shared.signIn()
        
        // After successful auth, the finishLoginFlow in SpotifyAuthManager
        // will update the user's spotifyAccountID in the database
        // and the banner will automatically disappear
    }
}

#Preview {
    MainAppView()
}
