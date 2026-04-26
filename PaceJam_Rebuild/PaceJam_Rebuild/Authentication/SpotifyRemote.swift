//
//  SpotifyRemote.swift
//  PaceJam_Rebuild
//
//  Created by Ryan Alford on 12/2/25.
//

import Foundation
import UIKit
import SpotifyiOS
import Combine

final class SpotifyRemote: NSObject, ObservableObject {

    // MARK: - Singleton
    static let shared = SpotifyRemote()

    // MARK: - Published State
    @Published var playerState: SPTAppRemotePlayerState?
    @Published var isConnected: Bool = false
    @Published var connectionError: String?

    // MARK: - App Remote
    private let configuration: SPTConfiguration
    let appRemote: SPTAppRemote
    
    // Track current access token for reconnection
    private var currentAccessToken: String?

    private override init() {

        // IMPORTANT — must match your Spotify dashboard + app
        let redirect = URL(string: "myapp://callback")!

        self.configuration = SPTConfiguration(
            clientID: "cd5b57200a9248ed8ee569cffebaa287",
            redirectURL: redirect
        )

        // App Remote object
        self.appRemote = SPTAppRemote(
            configuration: configuration,
            logLevel: .debug
        )

        super.init()

        self.appRemote.delegate = self
    }

    // MARK: - Connect
    func connect(with accessToken: String) {
        guard !appRemote.isConnected else { 
            print("✅ Spotify SDK already connected")
            return 
        }
        
        currentAccessToken = accessToken
        appRemote.connectionParameters.accessToken = accessToken
        
        // 🆕 Open Spotify app before connecting to increase success rate
        openSpotifyApp()
        
        // 🆕 Attempt connection with timeout - don't block if Spotify app isn't running
        print("🔄 Attempting to connect Spotify SDK...")
        print("ℹ️  If connection fails, app will use Web API instead")
        
        // Wait longer for Spotify app to fully launch and initialize SDK server
        // Increased from 0.5s to 2.0s to give Spotify time to start
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
            guard let self = self else { return }
            self.appRemote.connect()
            
            // 🆕 Set a timeout - if not connected in 3 seconds, give up silently
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) { [weak self] in
                guard let self = self else { return }
                if !self.appRemote.isConnected {
                    print("⏱️ SDK connection timeout - continuing with Web API")
                    self.disconnect() // Clean up connection attempt
                }
            }
        }
    }
    
    // MARK: - Open Spotify App
    
    /// Opens the Spotify app if installed (helps SDK connection)
    private func openSpotifyApp() {
        // Spotify URL scheme
        guard let spotifyURL = URL(string: "spotify://") else { return }
        
        if UIApplication.shared.canOpenURL(spotifyURL) {
            print("📱 Opening Spotify app to improve SDK connection...")
            UIApplication.shared.open(spotifyURL, options: [:]) { success in
                if success {
                    print("✅ Spotify app opened")
                } else {
                    print("⚠️ Failed to open Spotify app")
                }
            }
        } else {
            print("⚠️ Spotify app not installed - will use Web API only")
        }
    }

    // MARK: - Disconnect
    func disconnect() {
        if appRemote.isConnected {
            appRemote.disconnect()
            print("🔌 Disconnected from Spotify SDK")
        }
    }
    
    // MARK: - Reconnect
    func reconnect() {
        guard let token = currentAccessToken else {
            print("⚠️ No access token available for reconnection")
            return
        }
        
        print("🔄 Attempting to reconnect Spotify SDK...")
        disconnect()
        
        // Small delay before reconnecting
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.connect(with: token)
        }
    }
    
    // MARK: - Playback Controls
    
    /// Play a specific track by Spotify URI
    func playTrack(uri: String, completion: ((Error?) -> Void)? = nil) {
        guard appRemote.isConnected else {
            let error = NSError(domain: "SpotifyRemote", code: -1, userInfo: [NSLocalizedDescriptionKey: "Not connected to Spotify"])
            completion?(error)
            print("⚠️ Cannot play track - SDK not connected")
            return
        }
        
        appRemote.playerAPI?.play(uri, callback: { (_, error) in
            if let error = error {
                print("❌ Error playing track: \(error.localizedDescription)")
                completion?(error)
            } else {
                print("🎵 Playing track: \(uri)")
                completion?(nil)
            }
        })
    }
    
    /// Resume playback
    func play(completion: ((Error?) -> Void)? = nil) {
        guard appRemote.isConnected else {
            let error = NSError(domain: "SpotifyRemote", code: -1, userInfo: [NSLocalizedDescriptionKey: "Not connected to Spotify"])
            completion?(error)
            print("⚠️ Cannot play - SDK not connected")
            return
        }
        
        appRemote.playerAPI?.resume({ (_, error) in
            if let error = error {
                print("❌ Error resuming playback: \(error.localizedDescription)")
                completion?(error)
            } else {
                print("▶️ Resumed playback")
                completion?(nil)
            }
        })
    }
    
    /// Pause playback
    func pause(completion: ((Error?) -> Void)? = nil) {
        guard appRemote.isConnected else {
            let error = NSError(domain: "SpotifyRemote", code: -1, userInfo: [NSLocalizedDescriptionKey: "Not connected to Spotify"])
            completion?(error)
            print("⚠️ Cannot pause - SDK not connected")
            return
        }
        
        appRemote.playerAPI?.pause({ (_, error) in
            if let error = error {
                print("❌ Error pausing playback: \(error.localizedDescription)")
                completion?(error)
            } else {
                print("⏸️ Paused playback")
                completion?(nil)
            }
        })
    }
    
    /// Skip to next track
    func skipNext(completion: ((Error?) -> Void)? = nil) {
        guard appRemote.isConnected else {
            let error = NSError(domain: "SpotifyRemote", code: -1, userInfo: [NSLocalizedDescriptionKey: "Not connected to Spotify"])
            completion?(error)
            print("⚠️ Cannot skip next - SDK not connected")
            return
        }
        
        appRemote.playerAPI?.skip(toNext: { (_, error) in
            if let error = error {
                print("❌ Error skipping to next track: \(error.localizedDescription)")
                completion?(error)
            } else {
                print("⏭️ Skipped to next track")
                completion?(nil)
            }
        })
    }
    
    /// Skip to previous track
    func skipPrevious(completion: ((Error?) -> Void)? = nil) {
        guard appRemote.isConnected else {
            let error = NSError(domain: "SpotifyRemote", code: -1, userInfo: [NSLocalizedDescriptionKey: "Not connected to Spotify"])
            completion?(error)
            print("⚠️ Cannot skip previous - SDK not connected")
            return
        }
        
        appRemote.playerAPI?.skip(toPrevious: { (_, error) in
            if let error = error {
                print("❌ Error skipping to previous track: \(error.localizedDescription)")
                completion?(error)
            } else {
                print("⏮️ Skipped to previous track")
                completion?(nil)
            }
        })
    }
    
    /// Get current player state
    func refreshPlayerState(completion: ((SPTAppRemotePlayerState?, Error?) -> Void)? = nil) {
        guard appRemote.isConnected else {
            let error = NSError(domain: "SpotifyRemote", code: -1, userInfo: [NSLocalizedDescriptionKey: "Not connected to Spotify"])
            completion?(nil, error)
            return
        }
        
        appRemote.playerAPI?.getPlayerState({ (state, error) in
            if let error = error {
                print("❌ Error getting player state: \(error.localizedDescription)")
                completion?(nil, error)
            } else if let state = state {
                DispatchQueue.main.async {
                    self.playerState = state as! any SPTAppRemotePlayerState
                }
                completion?(state as! SPTAppRemotePlayerState, nil)
            }
        })
    }
}

extension SpotifyRemote: SPTAppRemoteDelegate {
    func appRemoteDidEstablishConnection(_ appRemote: SPTAppRemote) {
        DispatchQueue.main.async {
            self.isConnected = true
            self.connectionError = nil
        }
        
        print("✅ Spotify SDK connected successfully")

        // Subscribe to player state updates
        appRemote.playerAPI?.delegate = self
        appRemote.playerAPI?.subscribe(toPlayerState: { (_, error) in
            if let error = error {
                print("⚠️ Error subscribing to player state: \(error.localizedDescription)")
            } else {
                print("✅ Subscribed to player state updates")
            }
        })
        
        // Get initial player state
        refreshPlayerState()
    }

    func appRemote(_ appRemote: SPTAppRemote, didDisconnectWithError error: Error?) {
        DispatchQueue.main.async {
            self.isConnected = false
            if let error = error {
                self.connectionError = error.localizedDescription
            }
        }
        
        if let error = error {
            print("❌ Disconnected from Spotify SDK: \(error.localizedDescription)")
        } else {
            print("🔌 Disconnected from Spotify SDK")
        }
    }

    func appRemote(_ appRemote: SPTAppRemote,
                   didFailConnectionAttemptWithError error: Error?) {
        DispatchQueue.main.async {
            self.isConnected = false
            if let error = error {
                self.connectionError = error.localizedDescription
            }
        }
        
        print("❌ Failed to connect to Spotify SDK: \(error?.localizedDescription ?? "Unknown error")")
    }
}

extension SpotifyRemote: SPTAppRemotePlayerStateDelegate {
    func playerStateDidChange(_ playerState: SPTAppRemotePlayerState) {
        DispatchQueue.main.async {
            self.playerState = playerState
        }
        
        let trackName = playerState.track.name
        let artistName = playerState.track.artist.name
        let isPlaying = !playerState.isPaused
        
        print("🎵 Player state updated: \(trackName) by \(artistName) - \(isPlaying ? "Playing" : "Paused")")
    }
}
