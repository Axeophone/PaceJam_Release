//
//  PKCE.swift
//  pacejam_ALPHA
//
//  Created by Ryan Alford on 9/1/25.
//

import Foundation
import CryptoKit  // Used for generating the SHA256 hash



// MARK: - PKCE (Proof Key for Code Exchange)
// PKCE is a security mechanism used in OAuth 2.0 flows (like Spotify’s) to protect against
// interception attacks during authorization. It replaces the need for a client secret in public clients
// (like iOS apps) by using a dynamically generated code verifier and challenge.
struct PKCE {
    let verifier: String  // A random, high-entropy string (used to prove app identity later)
    let challenge: String // A SHA256-based transformation of the verifier (sent to Spotify initially)

    // MARK: - Initializer
        // Automatically generates both the verifier and its corresponding challenge when a PKCE instance is created.
    
    init() {
        self.verifier = PKCE.randomURLSafe(length: 64)
        self.challenge = PKCE.codeChallenge(for: verifier)
    }

    
    // MARK: - Random Verifier Generator
    // Generates a random string using characters allowed by RFC 7636:
    // letters, digits, and the unreserved characters "-", ".", "_", "~".
    // The verifier must be between 43 and 128 characters in length.
    
    private static func randomURLSafe(length: Int) -> String {
        // RFC 7636 allows letters, digits, "-", ".", "_", "~"
        let charset = Array("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~")
        var result = ""
        result.reserveCapacity(length)
        for _ in 0..<length {
            result.append(charset.randomElement()!)
        }
        return result
    }

    // MARK: - Code Challenge Generator
        // Converts the verifier into a challenge using SHA256, then Base64 URL-safe encodes it.
        // This is what’s sent to Spotify’s (or any OAuth provider’s) auth endpoint.
    
    private static func codeChallenge(for verifier: String) -> String {
        let data = Data(verifier.utf8)  // Convert the verifier string into bytes
        let hash = SHA256.hash(data: data)  // Compute SHA256 hash
        return Data(hash).base64URLEncodedString() // Convert to Base64 URL-safe string
    }
}

// MARK: - Base64 URL Encoding Extension
// Normal Base64 strings can contain '+' and '/', which aren’t URL-safe.
// OAuth PKCE requires these to be replaced with '-' and '_', and to remove '=' padding.

extension Data {
    func base64URLEncodedString() -> String {
        return self.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}
