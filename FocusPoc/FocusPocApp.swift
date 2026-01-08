//
//  FocusPocApp.swift
//  FocusPoc
//
//  Created by Alex Grover on 04/01/2026.
//

import SwiftUI

@main
struct FocusPocApp: App {
    @StateObject private var authService = AuthenticationService.shared
    
    init() {
        // Configure MSAL Native Auth with your Entra External ID (CIAM) credentials
        // Only two values needed: clientId and tenantSubdomain
    }
    
    var body: some Scene {
        WindowGroup {
            MainTabView()
                .task {
                    // Attempt to refresh authentication on app startup
                    await authService.initializeAuthentication()
                }
                .environmentObject(authService)
        }
    }
}
