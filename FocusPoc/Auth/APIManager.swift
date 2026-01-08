//
//  APIManager.swift
//  FocusPoc
//
//  Created by Alex Grover on 08/01/2026.
//

import Foundation
import MSAL
import Combine

@MainActor
class APIManager: ObservableObject {
    static let shared = APIManager()
    
    @Published var authenticatedResponse: String = "No response yet"
    @Published var unauthenticatedResponse: String = "No response yet"
    @Published var isLoadingAuthenticated = false
    @Published var isLoadingUnauthenticated = false
    @Published var currentAccessToken: String = "Not signed in"
    
    private var nativeAuth: MSALNativeAuthPublicClientApplication?
    
    private init() {
        do {
            let config = try MSALNativeAuthPublicClientApplicationConfig(
                clientId: Configuration.clientId,
                tenantSubdomain: Configuration.tenantSubdomain,
                challengeTypes: [.OOB]
            )
            nativeAuth = try MSALNativeAuthPublicClientApplication(nativeAuthConfiguration: config)
        } catch {
            print("Unable to initialize MSAL in APIManager: \(error)")
        }
    }
    
    // Call API without authentication token
    func callAPIWithoutToken() async {
        isLoadingUnauthenticated = true
        unauthenticatedResponse = "Loading..."
        
        guard let url = URL(string: Configuration.apiURL) else {
            unauthenticatedResponse = "Error: Invalid URL"
            isLoadingUnauthenticated = false
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            
            if let httpResponse = response as? HTTPURLResponse {
                let responseBody = String(data: data, encoding: .utf8) ?? "Unable to decode response"
                unauthenticatedResponse = """
                Status: \(httpResponse.statusCode)
                Response: \(responseBody)
                """
            }
        } catch {
            unauthenticatedResponse = "Error: \(error.localizedDescription)"
        }
        
        isLoadingUnauthenticated = false
    }
    
    // Call API with authentication token
    func callAPIWithToken() async {
        isLoadingAuthenticated = true
        authenticatedResponse = "Loading..."
        
        // Get access token from auth service
        guard let token = AuthenticationService.shared.accessToken else {
            authenticatedResponse = "Error: No access token available. Please sign in first."
            currentAccessToken = "Not signed in"
            isLoadingAuthenticated = false
            return
        }
        
        // Store the token
        currentAccessToken = token
        
        // Make API call with token
        guard let url = URL(string: Configuration.apiURL) else {
            authenticatedResponse = "Error: Invalid URL"
            isLoadingAuthenticated = false
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            
            if let httpResponse = response as? HTTPURLResponse {
                let responseBody = String(data: data, encoding: .utf8) ?? "Unable to decode response"
                authenticatedResponse = """
                Status: \(httpResponse.statusCode)
                Token: \(token.prefix(50))...
                Response: \(responseBody)
                """
            }
        } catch {
            authenticatedResponse = "Error: \(error.localizedDescription)"
        }
        
        isLoadingAuthenticated = false
    }
    
    // Retrieve just the access token without making an API call
    func getAccessToken() async {
        // Simply use the token from the auth service
        if let token = AuthenticationService.shared.accessToken {
            currentAccessToken = token
        } else {
            currentAccessToken = "Not signed in"
        }
    }
}
