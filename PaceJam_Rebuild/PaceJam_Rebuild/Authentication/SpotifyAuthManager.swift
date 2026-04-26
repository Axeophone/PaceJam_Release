//
//  SpotifyAuthManger.swift
//  pacejam_ALPHA
//
//  Created by Ryan Alford on 9/1/25.
//

//
//  SpotifyAuthManager.swift
//
//  This class is the central controller for all Spotify authentication and token management
//  within the app. It implements the full OAuth 2.0 Authorization Code Flow with PKCE,
//  manages secure login, token refresh, and user data retrieval.
//
//  STRUCTURE OVERVIEW:
//  • Singleton: `SpotifyAuthManager.shared` ensures a single shared instance accessible app-wide.
//  • ObservableObject: Publishes authorization state (`isAuthorized`) and user profile (`userProfile`)
//    so SwiftUI views update automatically when login status changes.
//
//  MAIN COMPONENTS:
//  1. `signIn()`
//     - Builds the Spotify authorization URL with PKCE challenge and opens it in a secure browser
//       using `ASWebAuthenticationSession`.
//     - Waits for a callback containing the authorization code and validates the CSRF `state`.
//     - Passes the code to `exchangeCodeForTokens()` to obtain tokens.
//
//  2. `exchangeCodeForTokens(code:)`
//     - Exchanges the received authorization code for an access token and refresh token.
//     - Saves tokens to `TokenStore` and marks the user as authorized.
//
//  3. `withValidAccessToken(_:)`
//     - Ensures API calls always receive a valid access token.
//     - If the current token is expired, automatically calls `refreshIfNeeded()`.
//     - Supports async closures, so you can perform async network work inside it.
//
//  4. `refreshIfNeeded()`
//     - Uses the stored refresh token to get a new access token if the old one is expired.
//     - Updates the stored credentials and authorization state.
//
//  5. `fetchCurrentUserProfile()`
//     - Retrieves the current Spotify user’s profile data (`GET https://api.spotify.com/v1/me`)
//       using a valid token from `withValidAccessToken`.
//     - Decodes the JSON response into `SpotifyUserProfile` and publishes it for display.
//
//  6. `presentationAnchor(for:)` (extension)
//     - Required by `ASWebAuthenticationSession` to present the web login flow.
//     - Returns the app’s key window for display.
//
//  DATA FLOW SUMMARY:
//  • Tokens are persisted in `TokenStore` (access, refresh, expiry).
//  • Once authorized, UI updates via `@Published var isAuthorized`.
//  • `fetchCurrentUserProfile()` populates `userProfile`, used in MainAppView to show user info.
//
//  USAGE:
//  • Call `SpotifyAuthManager.shared.signIn()` from your LoginView button.
//  • After login, your SwiftUI views can react to `isAuthorized` or display `userProfile` data.
//


import Foundation
import AuthenticationServices




@MainActor
final class SpotifyAuthManager: NSObject, ObservableObject {
    
    static let shared = SpotifyAuthManager() // <<< makes auth manager accessible as a singlton
    @Published var isAuthorized = false
    @Published var userProfile: SpotifyUserProfile? // Created for User Profile Calls
    
    
    private var currentSession: ASWebAuthenticationSession?
    private var pkce: PKCE?
    // CSRF state; regenerated for each sign-in attempt
    private var state: String = ""
    
    func signIn() {
        print("🚀 signIn() called")
        
        // Clear old tokens upon sign in. 
        TokenStore.shared.clear()
        // 1) Build authorize URL
        let pkce = PKCE()
        self.pkce = pkce
        
        // regenerate state per sign-in to avoid reuse across different login attempts
        self.state = UUID().uuidString

        var comps = URLComponents(string: "https://accounts.spotify.com/authorize")!
        comps.queryItems = [
            URLQueryItem(name: "client_id", value: SpotifyAuthConfig.clientID),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "redirect_uri", value: SpotifyAuthConfig.redirectURI),
            URLQueryItem(name: "scope", value: SpotifyAuthConfig.scopes),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
            URLQueryItem(name: "code_challenge", value: pkce.challenge),
            URLQueryItem(name: "state", value: state),
            URLQueryItem(name: "show_dialog", value: "true"), // Force permission dialog every time
        ]

        guard let authURL = comps.url else { return }

        // 2) Present OAuth in a secure browser context
        let session = ASWebAuthenticationSession(
            url: authURL,
            callbackURLScheme: SpotifyAuthConfig.callbackScheme
        ) { [weak self] callbackURL, error in
            guard let self = self else { return }
            if let error = error {
                print("Auth canceled/error: \(error)")
                return
            }
            guard let callbackURL = callbackURL,
                  let items = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false)?.queryItems else {
                print("No callback URL")
                return
            }

            let code = items.first(where: { $0.name == "code" })?.value
            let returnedState = items.first(where: { $0.name == "state" })?.value
            let errorStr = items.first(where: { $0.name == "error" })?.value

            if let errorStr = errorStr {
                print("Spotify error: \(errorStr)")
                return
            }
            guard returnedState == self.state else {
                print("State mismatch (potential CSRF)")
                return
            }
            guard let code = code else {
                print("No code in callback")
                return
            }

            Task {
                await self.exchangeCodeForTokens(code: code)
            }
        }

        session.presentationContextProvider = self
        session.prefersEphemeralWebBrowserSession = true // Force re-login every time (for testing)
        self.currentSession = session
        
        print("🌐 Starting ASWebAuthenticationSession...")
        let started = session.start()
        print("📱 Session start result: \(started)")
    }

    private func formBody(_ params: [String: String]) -> Data {
        let encoded = params.map { k, v in
            let k2 = k.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? k
            let v2 = v.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? v
            return "\(k2)=\(v2)"
        }.joined(separator: "&")
        return Data(encoded.utf8)
    }

    private func tokenRequest(body: [String: String]) -> URLRequest {
        var req = URLRequest(url: URL(string: "https://accounts.spotify.com/api/token")!)
        req.httpMethod = "POST"
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        req.httpBody = formBody(body)
        return req
    }

    private func exchangeCodeForTokens(code: String) async {
        guard let pkce = pkce else { return }

        let body = [
            "client_id": SpotifyAuthConfig.clientID,
            "grant_type": "authorization_code",
            "code": code,
            "redirect_uri": SpotifyAuthConfig.redirectURI,
            "code_verifier": pkce.verifier
        ]

        do {
            let (data, resp) = try await URLSession.shared.data(for: tokenRequest(body: body))
            guard (resp as? HTTPURLResponse)?.statusCode == 200 else {
                print("Token exchange failed: \((resp as? HTTPURLResponse)?.statusCode ?? -1)")
                if let s = String(data: data, encoding: .utf8) { print(s) }
                return
            }
            let token = try JSONDecoder().decode(TokenResponse.self, from: data)
            TokenStore.shared.set(from: token)

            // ✅ Call finishLoginFlow to fetch profile and start session
            await finishLoginFlow()

        } catch {
            print("Token exchange error: \(error)")
        }
    }


    func withValidAccessToken(_ use: @escaping (String) async -> Void) async {
        if let expiry = TokenStore.shared.expiryDate,
           let access = TokenStore.shared.accessToken,
           Date() < expiry {
            await use(access)
            return
        }
        await refreshIfNeeded()
        if let access = TokenStore.shared.accessToken {
            await use(access)
        }
    }

    private func refreshIfNeeded() async {
        guard let refresh = TokenStore.shared.refreshToken else { return }
        let body = [
            "client_id": SpotifyAuthConfig.clientID,
            "grant_type": "refresh_token",
            "refresh_token": refresh
        ]
        do {
            let (data, resp) = try await URLSession.shared.data(for: tokenRequest(body: body))
            guard (resp as? HTTPURLResponse)?.statusCode == 200 else {
                print("Refresh failed: \((resp as? HTTPURLResponse)?.statusCode ?? -1)")
                if let s = String(data: data, encoding: .utf8) { print(s) }
                return
            }
            let token = try JSONDecoder().decode(TokenResponse.self, from: data)
            TokenStore.shared.set(from: token)
            isAuthorized = true
        } catch {
            print("Refresh error: \(error)")
        }
    }
    
    
    //What this does:
//    •    Uses your withValidAccessToken helper to ensure a valid token.
//    •    Calls Spotify’s /v1/me endpoint.
//    •    Decodes and publishes the result.
    
   

    func fetchCurrentUserProfile() async {
        await withValidAccessToken { accessToken in
            guard let url = URL(string: "https://api.spotify.com/v1/me") else { return }
            var request = URLRequest(url: url)
            request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")

            do {
                let (data, response) = try await URLSession.shared.data(for: request)
                guard (response as? HTTPURLResponse)?.statusCode == 200 else {
                    print("Failed to fetch user profile")
                    return
                }

                let user = try JSONDecoder().decode(SpotifyUserProfile.self, from: data)
                // SpotifyAuthManager is @MainActor — set directly, no DispatchQueue needed.
                // Using DispatchQueue.main.async here defers the assignment to the next run
                // loop, causing finishLoginFlow()'s guard to see nil and bail early.
                self.userProfile = user
            } catch {
                print("Error decoding Spotify user profile:", error)
            }
        }
    }
}

extension SpotifyAuthManager: ASWebAuthenticationPresentationContextProviding {

    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        print("🪟 presentationAnchor called")
        // Find the app's key window in a scene-safe way. This works across iOS versions.
        let anchor = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }
        
        if let anchor = anchor {
            print("✅ Found key window")
        } else {
            print("❌ No key window found!")
        }
        
        return anchor ?? ASPresentationAnchor()
    }
    
    
    // Creating functions to save login info to database
    
    private func finishLoginFlow() async {
        print("🔄 Starting login flow...")
        
        // 1️⃣ Fetch the Spotify profile
        await fetchCurrentUserProfile()
        
        // Make sure we have the profile
        guard let profile = self.userProfile else {
            print("❌ Failed to fetch Spotify profile")
            return
        }
        print("✅ Got Spotify profile: \(profile.display_name ?? "Unknown")")
        
        // 2️⃣ Save Spotify account in DB
        let accountID = DatabaseManager.shared.saveSpotifyAccount(
            spotifyUserID: profile.id,
            accessToken: TokenStore.shared.accessToken ?? "",
            refreshToken: TokenStore.shared.refreshToken ?? "",
            expiresAt: Int(TokenStore.shared.expiryDate?.timeIntervalSince1970 ?? 0)
        )
        
        guard accountID > 0 else {
            print("❌ Failed to save Spotify account to database")
            return
        }
        print("✅ Spotify account saved with ID: \(accountID)")
        
        // 3️⃣ Save or create user in DB
        let userID = DatabaseManager.shared.createOrUpdateUser(
            firstName: profile.display_name ?? "",
            lastName: "",
            spotifyAccountID: accountID
        )
        
        guard userID > 0 else {
            print("❌ Failed to create/update user")
            return
        }
        print("✅ User ID: \(userID)")
        
        guard let user = DatabaseManager.shared.getUser(userID) else {
            print("❌ Failed to get user from DB after creation")
            return
        }
        print("✅ Retrieved user: \(user.firstName)")
        
        // 4️⃣ Start the session (this triggers navigation to MainAppView)
        SessionManager.shared.login(user: user)
        print("✅ Session started")
        
        // 5️⃣ Set up music cache manager with Spotify account
        UserLibraryCacheManager.shared.setActiveAccount(accountID)
        
        // 6️⃣ Set up playlist manager with Spotify account
        SpotifyPlaylistManager.shared.setActiveAccount(accountID)
        
        // 7️⃣ Connect Spotify SDK for playback control
        if let accessToken = TokenStore.shared.accessToken {
            SpotifyRemote.shared.connect(with: accessToken)
        }
        
        // 8️⃣ Auto-sync library on first login (DISABLED - use Debug Menu instead)
        // Uncomment this to enable auto-sync on login:
        /*
        Task {
            let existingSongs = UserLibraryCacheManager.shared.cachedTracks.count
            let existingPlaylists = SpotifyPlaylistManager.shared.playlists.count
            
            if existingSongs == 0 {
                print("🔄 First login detected - syncing library...")
                await UserLibraryCacheManager.shared.syncLibraryFromSpotify()
            }
            
            if existingPlaylists == 0 {
                print("🔄 First login detected - syncing playlists...")
                await SpotifyPlaylistManager.shared.fetchPlaylists()
            }
        }
        */
        
        // @MainActor — set directly.
        self.isAuthorized = true
        print("✅ Login complete - isAuthorized = true")
    }


    



   
}
