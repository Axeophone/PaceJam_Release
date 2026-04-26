//
//  SpotifyConnectView.swift
//  PaceJam_Rebuild
//
//  Final step of the sign-up flow (and the log-in path).
//  Saves the user's first name to UserDefaults, then initiates Spotify OAuth.
//

import SwiftUI

struct SpotifyConnectView: View {
    @StateObject private var authManager = SpotifyAuthManager.shared
    @Environment(\.dismiss) private var dismiss

    let isNewUser: Bool
    var firstName: String = ""

    var body: some View {
        ZStack {
            GradientBackground()

            VStack(spacing: 0) {

                // Back
                HStack {
                    PJBackButton { dismiss() }
                    Spacer()
                }
                .padding(.horizontal, 32)
                .padding(.top, 16)

                Spacer()

                // Logo
                Image("PaceJam")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 200, height: 74)

                Spacer()

                // Copy
                VStack(spacing: 10) {
                    Text("Connect Music Streaming")
                        .font(.custom("OwnersTRIAL-Bold", size: 28))
                        .foregroundColor(.black)
                        .multilineTextAlignment(.center)

                    Text("Connect PaceJam to your\nfavorite music app to get started.")
                        .font(.custom("OwnersTRIAL-Regular", size: 16))
                        .foregroundColor(.black.opacity(0.6))
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 40)

                Spacer()

                // Spotify button
                Button {
                    if isNewUser && !firstName.isEmpty {
                        UserDefaults.standard.set(firstName, forKey: "pj_first_name")
                    }
                    authManager.signIn()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "music.note")
                            .font(.system(size: 18, weight: .semibold))
                        Text("Connect to Spotify")
                            .font(.custom("OwnersTRIALNarrow-Bold", size: 22))
                    }
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(Color(red: 0.11, green: 0.73, blue: 0.33))
                    .clipShape(Capsule())
                }
                .padding(.horizontal, 40)
                .padding(.bottom, 64)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }
}

#Preview {
    SpotifyConnectView(isNewUser: true, firstName: "Kylie")
}
