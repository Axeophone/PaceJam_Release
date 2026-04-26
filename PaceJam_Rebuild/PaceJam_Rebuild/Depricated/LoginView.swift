//
//  LoginView.swift
//  PaceJam_Rebuild
//
//  Created by Ryan Alford on 10/13/25.
//

import SwiftUI

struct LoginView: View {
    var body: some View {
        VStack(spacing: 30) {
            Spacer()
            
            Image(systemName: "music.note.list")
                .resizable()
                .scaledToFit()
                .frame(width: 100, height: 100)
                .foregroundColor(.green)
            
            Text("Welcome to PaceJam")
                .font(.largeTitle)
                .fontWeight(.bold)
            
            Text("Connect your Spotify account to continue")
                .font(.headline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            
            Spacer()
            
            Button(action: {
                print("🔘 Login button tapped")
                SpotifyAuthManager.shared.signIn()
            }) {
                HStack {
                    Image(systemName: "spotify")
                    Text("Sign in with Spotify")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .foregroundColor(.white)
                .background(Color.green)
                .cornerRadius(8)
            }
            .padding(.horizontal, 40)
            
            Spacer()
        }
        .padding()
    }
}
#Preview {
    LoginView()
}
