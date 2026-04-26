//
//  SignUpView.swift
//  PaceJam_Rebuild
//
//  Collects the user's name and email, then routes to Spotify connection.
//  First name is persisted to UserDefaults and shown on the home screen.
//

import SwiftUI

struct SignUpView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var firstName = ""
    @State private var email = ""

    private var canContinue: Bool {
        !firstName.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        ZStack {
            GradientBackground()

            VStack(alignment: .center, spacing: 0) {

                // Back
                HStack {
                    PJBackButton { dismiss() }
                    Spacer()
                }
                .padding(.horizontal, 32)
                .padding(.top, 16)

                // Title
                VStack(spacing: 4) {
                    Text("Welcome to")
                        .font(.custom("OwnersTRIAL-Bold", size: 36))
                        .foregroundColor(.black)
                    Text("PaceJam.")
                        .font(.custom("OwnersTRIAL-Bold", size: 36))
                        .foregroundColor(.pjLavender)
                }
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
                .padding(.top, 32)

                Text("Let's get you set up.")
                    .font(.custom("OwnersTRIAL-Regular", size: 17))
                    .foregroundColor(.black.opacity(0.6))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                    .padding(.top, 8)

                // Fields
                VStack(spacing: 14) {
                    PJTextField(placeholder: "First name", text: $firstName)
                    PJTextField(placeholder: "Email (optional)", text: $email)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                }
                .padding(.horizontal, 32)
                .padding(.top, 40)

                Spacer()

                NavigationLink(
                    destination: SpotifyConnectView(
                        isNewUser: true,
                        firstName: firstName.trimmingCharacters(in: .whitespaces)
                    )
                ) {
                    Text("Continue")
                        .font(.custom("OwnersTRIALNarrow-Bold", size: 22))
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .glassEffect(.regular, in: Capsule())
                }
                .disabled(!canContinue)
                .opacity(canContinue ? 1 : 0.4)
                .padding(.horizontal, 40)
                .padding(.bottom, 52)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }
}

// MARK: - Shared Text Field

struct PJTextField: View {
    let placeholder: String
    @Binding var text: String
    var isSecure: Bool = false

    var body: some View {
        Group {
            if isSecure {
                SecureField(placeholder, text: $text)
            } else {
                TextField(placeholder, text: $text)
            }
        }
        .font(.custom("OwnersTRIAL-Regular", size: 17))
        .foregroundColor(.black)
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .autocorrectionDisabled()
    }
}

#Preview {
    SignUpView()
}
