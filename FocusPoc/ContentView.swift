import SwiftUI

struct ContentView: View {
    @StateObject private var manager = ScreenTimeManager.shared

    @State private var lastErrorMessage: String?
    @State private var showingGrantedNotice = false
    @State private var showingCategoryPicker = false

    @State private var selectedMinutes = 15
    @State private var showingSessionSheet = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Button("Request Permission & Select Categories") {
                    Task {
                        await requestPermission()
                    }
                }
                .buttonStyle(.borderedProminent)

                Picker("Duration", selection: $selectedMinutes) {
                    Text("15").tag(15)
                    Text("25").tag(25)
                    Text("45").tag(45)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                HStack(spacing: 12) {
                    Button("Start Session") {
                        Task { await startSession(minutes: selectedMinutes) }
                    }
                    .buttonStyle(.bordered)
                }

                if !manager.activeSessions.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Active Sessions")
                            .font(.headline)

                        ForEach(manager.activeSessions) { session in
                            Button(action: {
                                // Reopen the session sheet without ending the session
                                showingSessionSheet = true
                            }) {
                                HStack {
                                    VStack(alignment: .leading) {
                                        Text("Ends: \(session.endDate, style: .time)")
                                            .font(.subheadline)
                                            .foregroundStyle(.secondary)
                                        Text(formattedTime(session.remainingSeconds))
                                            .font(.body)
                                            .monospacedDigit()
                                    }
                                    Spacer()
                                    ProgressView(value: Double(session.totalSeconds - session.remainingSeconds), total: Double(max(session.totalSeconds, 1)))
                                        .frame(width: 120)
                                }
                                .padding(8)
                                .background(Color(UIColor.secondarySystemBackground))
                                .cornerRadius(8)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal)
                }

                if let lastErrorMessage {
                    Text(lastErrorMessage)
                        .foregroundStyle(.red)
                        .font(.footnote)
                        .multilineTextAlignment(.center)
                        .padding(.top, 8)
                }

                Spacer()
            }
            .padding()
            .navigationTitle("Screen Time")
            .alert("Permission Granted", isPresented: $showingGrantedNotice) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("You can now start a session.")
            }
            .sheet(isPresented: $showingCategoryPicker) {
                NavigationStack { CategorySelectionView() }
            }
            .sheet(isPresented: $showingSessionSheet) {
                NavigationStack { FocusSessionView() }
            }
            .onChange(of: manager.isSessionActive) { active in
                // Open the session sheet when a session becomes active.
                if active {
                    showingSessionSheet = true
                }
            }
        }
    }
}

// MARK: - Helpers
private extension ContentView {
    func formattedTime(_ seconds: Int) -> String {
        let mins = seconds / 60
        let secs = seconds % 60
        return String(format: "%02d:%02d", mins, secs)
    }

    func requestPermission() async {
        do {
            try await manager.requestAuthorization()
            lastErrorMessage = nil
            showingCategoryPicker = true
        } catch {
            lastErrorMessage = "Permission request failed: \(error.localizedDescription)"
        }
    }

    func startSession(minutes: Int) async {
        await manager.startSession(minutes: minutes)
        lastErrorMessage = nil
    }
}
