//
//  AuthLandingView.swift
//  PaceJam_Rebuild
//
//  Entry point for unauthenticated users.
//  Routes to sign-up or straight to Spotify connect (returning user).
//

import SwiftUI

struct AuthLandingView: View {
    var body: some View {
        NavigationStack {
            ZStack {
                GradientBackground()

                VStack(spacing: 0) {

                    Spacer()

                    Image("PaceJam")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 260, height: 96)

                    Spacer()

                    VStack(spacing: 14) {
                        // Primary CTA — solid fill
                        NavigationLink(destination: SignUpView()) {
                            Text("Get Started")
                                .font(.custom("OwnersTRIALNarrow-Bold", size: 22))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(Color.pjPink)
                                .clipShape(Capsule())
                        }

                        // Secondary — glass ghost
                        NavigationLink(destination: SpotifyConnectView(isNewUser: false)) {
                            Text("Log In")
                                .font(.custom("OwnersTRIALNarrow-Medium", size: 22))
                                .foregroundColor(.black)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .glassEffect(.regular, in: Capsule())
                        }
                    }
                    .padding(.horizontal, 40)
                    .padding(.bottom, 64)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}

#Preview {
    AuthLandingView()
}
