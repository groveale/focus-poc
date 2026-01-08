//
//  AuthenticationService.swift
//  FocusPoc
//
//  Created by Alex Grover on 08/01/2026.
//

import Foundation
import MSAL
import Combine

@MainActor
class AuthenticationService: ObservableObject {
    static let shared = AuthenticationService()
    
    @Published var isAuthenticated = false
    @Published var currentUser: String?
    @Published var accessToken: String?
    
    private var nativeAuth: MSALNativeAuthPublicClientApplication?
    private var accountResult: MSALNativeAuthUserAccountResult?
    
    private init() {
        do {
            let config = try MSALNativeAuthPublicClientApplicationConfig(
                clientId: Configuration.clientId,
                tenantSubdomain: Configuration.tenantSubdomain,
                challengeTypes: [.OOB]
            )
            nativeAuth = try MSALNativeAuthPublicClientApplication(nativeAuthConfiguration: config)
        } catch {
            print("Unable to initialize MSAL in AuthenticationService: \(error)")
        }
    }
    
    /// Call this on app startup to silently refresh tokens if user was previously signed in
    func initializeAuthentication() async {
        print("AuthenticationService: Attempting to retrieve cached account...")
        
        guard let nativeAuth = nativeAuth else {
            print("AuthenticationService: MSAL not initialized")
            return
        }
        
        // Check if there's a cached account
        guard let cachedAccount = nativeAuth.getNativeAuthUserAccount() else {
            print("AuthenticationService: No cached account found")
            isAuthenticated = false
            return
        }
        
        accountResult = cachedAccount
        currentUser = cachedAccount.account.username
        
        print("✅ AuthenticationService: Found cached account: \(currentUser ?? "unknown")")
        print("🔄 AuthenticationService: Attempting to refresh access token (MSAL will auto-refresh if expired)...")
        
        // Attempt to get a fresh access token (MSAL will auto-refresh if needed)
        let parameters = MSALNativeAuthGetAccessTokenParameters()
        parameters.scopes = Configuration.scopes
        cachedAccount.getAccessToken(parameters: parameters, delegate: self)
        
        // Note: The result will be handled by the CredentialsDelegate methods below
    }
    
    /// Sign out the current user
    func signOut() {
        accountResult?.signOut()
        accountResult = nil
        isAuthenticated = false
        currentUser = nil
        accessToken = nil
        print("🚪 AuthenticationService: User signed out")
    }
    
    /// Get the current account result (for use in other parts of the app)
    func getCurrentAccount() -> MSALNativeAuthUserAccountResult? {
        return accountResult
    }
}

// MARK: - Credentials Delegate
extension AuthenticationService: CredentialsDelegate {
    func onAccessTokenRetrieveCompleted(result: MSALNativeAuthTokenResult) {
        accessToken = result.accessToken
        isAuthenticated = true
        print("✅ AuthenticationService: Successfully refreshed access token in background!")
        print("🎟️  AuthenticationService: Token preview: \(result.accessToken.prefix(50))...")
    }
    
    func onAccessTokenRetrieveError(error: MSAL.RetrieveAccessTokenError) {
        print("❌ AuthenticationService: Failed to refresh token - user needs to sign in again")
        print("❌ AuthenticationService: Error: \(error.errorDescription ?? "unknown")")
        isAuthenticated = false
        accessToken = nil
        currentUser = nil
    }
}
