//
//  FocusPocApp.swift
//  FocusPoc
//
//  Created by Alex Grover on 04/01/2026.
//

import SwiftUI

@main
struct FocusPocApp: App {
    init() {
        // Configure MSAL Native Auth with your Entra External ID (CIAM) credentials
        // Only two values needed: clientId and tenantSubdomain
        
        
    }
    
    var body: some Scene {
        WindowGroup {
            MainTabView()
        }
    }
}
