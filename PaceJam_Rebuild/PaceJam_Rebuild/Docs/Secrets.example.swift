//
//  Secrets.example.swift
//  PaceJam
//
//  ⚠️ SETUP INSTRUCTIONS:
//  1. Copy this file and rename it to "Secrets.swift"
//  2. Fill in your actual API keys (see SETUP.md for instructions)
//  3. NEVER commit Secrets.swift to version control (it's in .gitignore)
//

import Foundation

enum Secrets {
    /// Your Spotify Client ID from https://developer.spotify.com/dashboard
    /// See SETUP.md for instructions on obtaining this
    static let spotifyClientID = "YOUR_SPOTIFY_CLIENT_ID_HERE"
    
    /// Your RapidAPI Key from https://rapidapi.com
    /// See SETUP.md for instructions on obtaining this
    static let rapidAPIKey = "YOUR_RAPIDAPI_KEY_HERE"
}
