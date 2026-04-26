//
//  ContentView.swift
//  PaceJam_Rebuild
//
//  Created by Ryan Alford on 10/13/25.
//

//Purpose: Acts as the router — shows the login screen until isAuthorized is true.

import SwiftUI
import CoreMotion

struct ContentView: View {
    @StateObject private var session = SessionManager.shared

    var body: some View {
        Group {
            if session.isLoggedIn {
                MainAppView()
            } else {
                AuthLandingView()
            }
        }
        .animation(.easeInOut, value: session.isLoggedIn)
    }
}

#Preview {
    ContentView()
}
