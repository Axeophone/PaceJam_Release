//
//  SessionManager.swift
//  PaceJam_Rebuild
//
//  Created by Ryan Alford on 2/9/26.
//

import Foundation

class SessionManager: ObservableObject {

    static let shared = SessionManager()

    @Published var currentUser: User?
    @Published var isLoggedIn = false

    private init() {
        restoreSession()
    }

    private func restoreSession() {
        // Check if we have an active user in database
        guard let user = DatabaseManager.shared.getActiveUser() else {
            print("ℹ️ No active session found")
            return
        }
        
        // Check if we have valid tokens
        guard TokenStore.shared.accessToken != nil,
              let expiryDate = TokenStore.shared.expiryDate else {
            print("⚠️ Session exists but no valid tokens - need to re-login")
            // Clear the invalid session
            DatabaseManager.shared.clearActiveUser(user.userID)
            return
        }
        
        // Check if token is expired
        if Date() >= expiryDate {
            print("⚠️ Token expired - attempting refresh...")
            // Token refresh will be handled by SpotifyAuthManager.refreshIfNeeded()
        }
        
        // Restore session
        currentUser = user
        isLoggedIn = true
        print("✅ Session restored for user: \(user.firstName)")
        
        // Restore SDK and cache managers
        Task { @MainActor in
            await restoreSpotifyServices(for: user)
        }
    }
    
    @MainActor
    private func restoreSpotifyServices(for user: User) async {
        guard let spotifyAccountID = user.spotifyAccountID else {
            print("⚠️ User has no linked Spotify account")
            return
        }
        
        print("🔄 Restoring Spotify services...")
        
        // 1. Set up cache managers
        UserLibraryCacheManager.shared.setActiveAccount(spotifyAccountID)
        SpotifyPlaylistManager.shared.setActiveAccount(spotifyAccountID)
        
        // 2. Connect SDK if we have a valid token
        if let accessToken = TokenStore.shared.accessToken {
            SpotifyRemote.shared.connect(with: accessToken)
        }
        
        // 3. Mark SpotifyAuthManager as authorized
        SpotifyAuthManager.shared.isAuthorized = true
        
        print("✅ Spotify services restored")
    }

    func login(user: User) {
        DatabaseManager.shared.setActiveUser(user.userID)
        currentUser = user
        isLoggedIn = true
    }

    func logout() {
        if let id = currentUser?.userID {
            DatabaseManager.shared.clearActiveUser(id)
        }
        
        // Disconnect SDK
        SpotifyRemote.shared.disconnect()
        
        // Clear tokens
        TokenStore.shared.clear()
        
        // Reset auth manager
        Task { @MainActor in
            SpotifyAuthManager.shared.isAuthorized = false
            SpotifyAuthManager.shared.userProfile = nil
        }
        
        currentUser = nil
        isLoggedIn = false
        
        print("✅ Logged out successfully")
    }
}
