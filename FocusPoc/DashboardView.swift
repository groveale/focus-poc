import SwiftUI
import FamilyControls

struct DashboardView: View {
    @StateObject private var manager = ScreenTimeManager.shared
    
    @State private var selectedMinutes = 15
    @State private var showingSessionSheet = false
    @State private var showingCategoryPicker = false
    @State private var lastErrorMessage: String?
    @State private var showingAuth = false
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Active session card (if any)
                    if !manager.activeSessions.isEmpty {
                        activeSessionCard
                    } else {
                        quickStartCard
                    }
                    
                    // Stats section
                    statsSection
                    
                    Spacer(minLength: 20)
                }
                .padding()
            }
            .navigationTitle("Dashboard")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showingAuth = true }) {
                        Text("Sign In")
                    }
                }
            }
            .sheet(isPresented: $showingCategoryPicker) {
                NavigationStack { CategorySelectionView() }
            }
            .sheet(isPresented: $showingSessionSheet) {
                NavigationStack { FocusSessionView() }
            }

            .onChange(of: manager.isSessionActive) { active in
                if active {
                    showingSessionSheet = true
                }
            }
        }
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
}
