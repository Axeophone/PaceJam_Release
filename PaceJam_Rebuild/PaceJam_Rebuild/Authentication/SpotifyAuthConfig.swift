//
//  SpotifyAuthConfig.swift
//  pacejam_ALPHA
//
//  Created by Ryan Alford on 9/1/25.
//

import Foundation


// MARK: - SpotifyAuthConfig
// This enum is used to store all of your Spotify authentication configuration constants.
// These values are used when setting up OAuth (authorization) with Spotify’s API.
 

enum SpotifyAuthConfig {
    
    // Your app’s unique identifier registered on the Spotify Developer Dashboard.
        // It’s how Spotify recognizes your app during authentication.
    
    // The redirect URI Spotify will send users back to after they authorize your app.
        // This must exactly match the value you configured on the Spotify Developer Dashboard.
        // It’s used to “catch” the authorization response in your app.
    
    
    // The URL scheme portion of your redirect URI.
        // This lets iOS know which app should handle links beginning with "myapp://".
    
    // ⚠️ This value is loaded from Secrets.swift (not committed to Git)
    // See SETUP.md for instructions on obtaining your own Client ID
    static let clientID = Secrets.spotifyClientID
    // The redirect URI and callback scheme for OAuth flow
    // ⚠️ You can customize this - see SETUP.md for instructions
    // Must match exactly what's configured in your Spotify Developer Dashboard
    static let redirectURI = "myapp://callback" // must match dashboard exactly
    static let callbackScheme = "myapp"

    // MARK: - Scopes
       // Scopes define what permissions your app is requesting from the user.
       // Each string represents a specific level of access to a user’s Spotify account.
       // You can request additional scopes later if your app needs more functionality.
    static let scopes = [
        "user-read-email",  // Access to user’s email address
        "user-read-private", // Access to user’s subscription type and country
        "playlist-read-private", // Read access to the user’s private playlists
        "user-read-playback-state",  // Read access to current playback info (track, device, etc.)
        "user-modify-playback-state",  // Control playback (play, pause, skip, etc.)
        "user-read-currently-playing",    // Access info about the currently playing track
        "app-remote-control",
        "streaming",
        "user-library-read", // allows pulling user's library
        
    ].joined(separator: " ")
}

