//
//  PaceJam_RebuildApp.swift
//  PaceJam_Rebuild
//
//  Created by Ryan Alford on 10/13/25.
//

import SwiftUI

@main
struct PaceJam_RebuildApp: App {
    
    // Initializes Database on Launch
    
    init() {
        _ = DatabaseManager.shared
    }
    
    // Initiatlizes the rest of the app
    
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
