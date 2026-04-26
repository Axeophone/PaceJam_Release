//
//  SpotifyTokens.swift
//  pacejam_ALPHA
//
//  Created by Ryan Alford on 9/1/25.
//


//
//  This file manages Spotify OAuth tokens for the app.
//  It defines `TokenResponse` to decode Spotify’s token response from the API,
//  and `TokenStore`, a singleton that securely stores and retrieves tokens using UserDefaults.
//
//  - `TokenResponse`: Represents the JSON structure returned by Spotify’s token endpoint.
//  - `TokenStore`: Provides a shared instance that handles saving, loading, and clearing tokens.
//       • `accessToken` stores the current access token used for API calls.
//       • `refreshToken` stores the token used to obtain new access tokens when expired.
//       • `expiryDate` tracks when the access token will expire (with a small safety buffer).
//  The `set(from:)` method updates stored tokens from a `TokenResponse`,
//  and `clear()` removes all token data from persistent storage.
//



import Foundation

struct TokenResponse: Decodable {
    let access_token: String
    let token_type: String
    let expires_in: Int
    let refresh_token: String?
    let scope: String?
}

final class TokenStore {
    static let shared = TokenStore()

    private let defaults = UserDefaults.standard
    private let accessKey = "spotify_access_token"
    private let refreshKey = "spotify_refresh_token"
    private let expiryKey = "spotify_expiry_date"

    var accessToken: String? {
        get { defaults.string(forKey: accessKey) }
        set { defaults.setValue(newValue, forKey: accessKey) }
    }

    var refreshToken: String? {
        get { defaults.string(forKey: refreshKey) }
        set { defaults.setValue(newValue, forKey: refreshKey) }
    }

    var expiryDate: Date? {
        get {
            if let t = defaults.double(forKey: expiryKey) as Double?, t > 0 {
                return Date(timeIntervalSince1970: t)
            }
            return nil
        }
        set {
            let t = newValue?.timeIntervalSince1970 ?? 0
            defaults.setValue(t, forKey: expiryKey)
        }
    }

    func set(from response: TokenResponse) {
        accessToken = response.access_token
        if let r = response.refresh_token { refreshToken = r }
        expiryDate = Date().addingTimeInterval(TimeInterval(response.expires_in - 30)) // small buffer
    }

    func clear() {
        accessToken = nil
        refreshToken = nil
        expiryDate = nil
    }
}

