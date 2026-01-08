import SwiftUI
import FamilyControls

struct DashboardView: View {
    @StateObject private var manager = ScreenTimeManager.shared
    @StateObject private var apiManager = APIManager.shared
    @EnvironmentObject var authService: AuthenticationService
    
    @State private var selectedMinutes = 15
    @State private var showingSessionSheet = false
    @State private var showingCategoryPicker = false
    @State private var lastErrorMessage: String?
    @State private var showingAuth = false
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Authentication status banner
                    if authService.isAuthenticated {
                        authStatusBanner
                    }
                    
                    // Active session card (if any)
                    if !manager.activeSessions.isEmpty {
                        activeSessionCard
                    } else {
                        quickStartCard
                    }
                    
                    // Stats section
                    statsSection
                    
                    // Token Viewer (for POC validation)
                    tokenViewerSection
                    
                    // API Test Cards
                    apiTestSection
                    
                    Spacer(minLength: 20)
                }
                .padding()
            }
            .navigationTitle("Dashboard")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    if authService.isAuthenticated {
                        Button(action: {
                            authService.signOut()
                        }) {
                            Text("Sign Out")
                        }
                    } else {
                        Button(action: { showingAuth = true }) {
                            Text("Sign In")
                        }
                    }
                }
            }
            .sheet(isPresented: $showingCategoryPicker) {
                NavigationStack { CategorySelectionView() }
            }
            .sheet(isPresented: $showingSessionSheet) {
                NavigationStack { FocusSessionView() }
            }
            .sheet(isPresented: $showingAuth) {
                EmailAuthView()
            }
            .onChange(of: manager.isSessionActive) { _, active in
                if active {
                    showingSessionSheet = true
                }
            }
        }
    }
    
    // MARK: - Auth Status Banner
    private var authStatusBanner: some View {
        HStack {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
            
            VStack(alignment: .leading, spacing: 2) {
                Text("Signed in")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                
                if let user = authService.currentUser {
                    Text(user)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            
            Spacer()
        }
        .padding()
        .background(Color.green.opacity(0.1))
        .cornerRadius(12)
    }
    
    // MARK: - Active Session Card
    private var activeSessionCard: some View {
        VStack(spacing: 16) {
            ForEach(manager.activeSessions) { session in
                Button(action: {
                    showingSessionSheet = true
                }) {
                    VStack(spacing: 12) {
                        HStack {
                            Image(systemName: "checkmark.shield.fill")
                                .foregroundStyle(.green)
                                .font(.title2)
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Focus Session Active")
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                
                                Text("Ends at \(session.endDate, style: .time)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            
                            Spacer()
                        }
                        
                        // Time remaining
                        Text(formattedTime(session.remainingSeconds))
                            .font(.system(size: 48, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.primary)
                        
                        // Progress bar
                        ProgressView(value: Double(session.totalSeconds - session.remainingSeconds), total: Double(max(session.totalSeconds, 1)))
                            .tint(.green)
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color.green.opacity(0.1))
                    .cornerRadius(16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.green.opacity(0.3), lineWidth: 2)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }
    
    // MARK: - Quick Start Card
    private var quickStartCard: some View {
        VStack(spacing: 16) {
            HStack {
                Image(systemName: "bolt.fill")
                    .foregroundStyle(.blue)
                    .font(.title2)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Start Focus Session")
                        .font(.headline)
                        .foregroundStyle(.primary)
                    
                    Text("Block distracting apps")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
            }
            
            Picker("Duration", selection: $selectedMinutes) {
                Text("15 min").tag(15)
                Text("25 min").tag(25)
                Text("45 min").tag(45)
                Text("60 min").tag(60)
            }
            .pickerStyle(.segmented)
            
            Button(action: {
                Task { await startSession(minutes: selectedMinutes) }
            }) {
                HStack {
                    Image(systemName: "play.fill")
                    Text("Start Session")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .foregroundStyle(.white)
                .cornerRadius(12)
            }
            
            if let lastErrorMessage {
                Text(lastErrorMessage)
                    .foregroundStyle(.red)
                    .font(.caption)
                    .multilineTextAlignment(.center)
            }
        }
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(16)
    }
    
    // MARK: - Stats Section
    private var statsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Today's Stats")
                .font(.headline)
            
            HStack(spacing: 12) {
                StatCard(
                    title: "Sessions",
                    value: "0",
                    icon: "checkmark.circle.fill",
                    color: .green
                )
                
                StatCard(
                    title: "Focus Time",
                    value: "0h",
                    icon: "clock.fill",
                    color: .blue
                )
            }
            
            HStack(spacing: 12) {
                StatCard(
                    title: "Apps Blocked",
                    value: "\(manager.selection.categoryTokens.count)",
                    icon: "shield.fill",
                    color: .orange
                )
                
                StatCard(
                    title: "Streak",
                    value: "0d",
                    icon: "flame.fill",
                    color: .red
                )
            }
        }
    }
    
    // MARK: - Token Viewer Section
    private var tokenViewerSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "key.fill")
                    .foregroundStyle(.purple)
                    .font(.title3)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Access Token Viewer")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    
                    Text("View current authentication token")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
            }
            
            Button(action: {
                Task { await apiManager.getAccessToken() }
            }) {
                HStack {
                    Image(systemName: "arrow.clockwise")
                    Text("Refresh Token")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(Color.purple)
                .foregroundStyle(.white)
                .cornerRadius(8)
            }
            
            ScrollView {
                Text(apiManager.currentAccessToken)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(8)
                    .background(Color(UIColor.tertiarySystemBackground))
                    .cornerRadius(6)
                    .textSelection(.enabled)
            }
            .frame(maxHeight: 120)
            
            if apiManager.currentAccessToken != "Not signed in" && 
               apiManager.currentAccessToken != "Error: MSAL not initialized" &&
               !apiManager.currentAccessToken.contains("Error:") {
                Button(action: {
                    UIPasteboard.general.string = apiManager.currentAccessToken
                }) {
                    HStack {
                        Image(systemName: "doc.on.doc")
                        Text("Copy to Clipboard")
                            .font(.caption)
                    }
                    .foregroundStyle(.purple)
                }
            }
        }
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(12)
    }
    
    // MARK: - API Test Section
    private var apiTestSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("API Tests")
                .font(.headline)
            
            // API call without token
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: "network")
                        .foregroundStyle(.orange)
                        .font(.title3)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Unauthenticated API Call")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                        
                        Text("Call without Bearer token")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    
                    Spacer()
                }
                
                Button(action: {
                    Task { await apiManager.callAPIWithoutToken() }
                }) {
                    HStack {
                        if apiManager.isLoadingUnauthenticated {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        } else {
                            Image(systemName: "play.fill")
                            Text("Call API")
                                .fontWeight(.semibold)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(Color.orange)
                    .foregroundStyle(.white)
                    .cornerRadius(8)
                }
                .disabled(apiManager.isLoadingUnauthenticated)
                
                ScrollView {
                    Text(apiManager.unauthenticatedResponse)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(8)
                        .background(Color(UIColor.tertiarySystemBackground))
                        .cornerRadius(6)
                }
                .frame(maxHeight: 100)
            }
            .padding()
            .background(Color(UIColor.secondarySystemBackground))
            .cornerRadius(12)
            
            // API call with token
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: "lock.shield")
                        .foregroundStyle(.green)
                        .font(.title3)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Authenticated API Call")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                        
                        Text("Call with Bearer token")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    
                    Spacer()
                }
                
                Button(action: {
                    Task { await apiManager.callAPIWithToken() }
                }) {
                    HStack {
                        if apiManager.isLoadingAuthenticated {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        } else {
                            Image(systemName: "play.fill")
                            Text("Call API")
                                .fontWeight(.semibold)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(Color.green)
                    .foregroundStyle(.white)
                    .cornerRadius(8)
                }
                .disabled(apiManager.isLoadingAuthenticated)
                
                ScrollView {
                    Text(apiManager.authenticatedResponse)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(8)
                        .background(Color(UIColor.tertiarySystemBackground))
                        .cornerRadius(6)
                }
                .frame(maxHeight: 100)
            }
            .padding()
            .background(Color(UIColor.secondarySystemBackground))
            .cornerRadius(12)
        }
    }
    
    // MARK: - Helpers
    private func formattedTime(_ seconds: Int) -> String {
        let mins = seconds / 60
        let secs = seconds % 60
        return String(format: "%02d:%02d", mins, secs)
    }
    
    private func startSession(minutes: Int) async {
        // Check if categories are selected
        if manager.selection.categoryTokens.isEmpty {
            // Prompt to set up categories
            showingCategoryPicker = true
            lastErrorMessage = "Please select categories first"
            return
        }
        
        await manager.startSession(minutes: minutes)
        lastErrorMessage = nil
    }
}

// MARK: - Stat Card Component
struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(color)
                    .font(.title3)
                Spacer()
            }
            
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
            
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(12)
    }
}

#Preview {
    DashboardView()
        .environmentObject(AuthenticationService.shared)
}
