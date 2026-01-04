import SwiftUI
import FamilyControls

struct SettingsView: View {
    @StateObject private var manager = ScreenTimeManager.shared
    @State private var showingCategoryPicker = false
    
    var body: some View {
        NavigationStack {
            List {
                // Categories Section
                Section {
                    Button(action: {
                        showingCategoryPicker = true
                    }) {
                        HStack {
                            Image(systemName: "shield.fill")
                                .foregroundStyle(.blue)
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Manage Categories")
                                    .foregroundStyle(.primary)
                                
                                if manager.selection.categoryTokens.isEmpty {
                                    Text("No categories selected")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                } else {
                                    Text("\(manager.selection.categoryTokens.count) categories")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            
                            Spacer()
                            
                            Image(systemName: "chevron.right")
                                .foregroundStyle(.secondary)
                                .font(.caption)
                        }
                    }
                    .buttonStyle(.plain)
                } header: {
                    Text("Focus Settings")
                }
                
                // Notifications Section
                Section {
                    Toggle("Focus Reminders", isOn: .constant(false))
                    Toggle("Session Complete Alerts", isOn: .constant(true))
                } header: {
                    Text("Notifications")
                }
                
                // App Section
                Section {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("1.0.0")
                            .foregroundStyle(.secondary)
                    }
                    
                    Button("Request Screen Time Permission") {
                        Task {
                            try? await manager.requestAuthorization()
                        }
                    }
                } header: {
                    Text("About")
                }
                
                // Support Section
                Section {
                    Link(destination: URL(string: "https://example.com/privacy")!) {
                        HStack {
                            Text("Privacy Policy")
                            Spacer()
                            Image(systemName: "arrow.up.forward")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    
                    Link(destination: URL(string: "https://example.com/terms")!) {
                        HStack {
                            Text("Terms of Service")
                            Spacer()
                            Image(systemName: "arrow.up.forward")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                } header: {
                    Text("Support")
                }
            }
            .navigationTitle("Settings")
            .sheet(isPresented: $showingCategoryPicker) {
                NavigationStack { CategorySelectionView() }
            }
        }
    }
}

#Preview {
    SettingsView()
}
