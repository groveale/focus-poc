import SwiftUI
import FamilyControls
import ManagedSettings

struct CustomCategoryPicker: View {
    @Binding var selection: FamilyActivitySelection
    @State private var showFamilyPicker = false
    
    // Apple provides approximately 13 main categories
    private let expectedCategoryCount = 13
    
    private var categoryCount: Int {
        selection.categoryTokens.count
    }
    
    private var hasAllCategories: Bool {
        categoryCount >= expectedCategoryCount
    }
    
    private var selectionStatus: SelectionStatus {
        if categoryCount == 0 {
            return .none
        } else if hasAllCategories {
            return .complete
        } else {
            return .incomplete
        }
    }
    
    var body: some View {
        List {
            // Status section
            Section {
                HStack(spacing: 12) {
                    Image(systemName: selectionStatus.iconName)
                        .foregroundStyle(selectionStatus.color)
                        .imageScale(.large)
                        .font(.title2)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(selectionStatus.title)
                            .font(.body)
                            .fontWeight(.semibold)
                            .foregroundStyle(.primary)
                        
                        Text(selectionStatus.message(count: categoryCount))
                            .font(.caption)
                            .foregroundStyle(selectionStatus.messageColor)
                    }
                    
                    Spacer()
                }
                .padding(.vertical, 4)
            }
            
            // Action button
            Section {
                Button(action: { showFamilyPicker = true }) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(hasAllCategories ? "Modify Categories" : "Select All Categories")
                                .font(.body)
                                .fontWeight(.semibold)
                                .foregroundStyle(.primary)
                            
                            Text("Choose from Apple's category picker")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        
                        Spacer()
                        
                        Image(systemName: "chevron.right")
                            .foregroundStyle(.secondary)
                            .imageScale(.small)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            } footer: {
                if !hasAllCategories {
                    Text("⚠️ For best results, select all 13 categories in the picker. This ensures maximum focus by blocking Social Media, Games, Entertainment, and all other distracting categories.")
                        .foregroundStyle(.orange)
                } else {
                    Text("Perfect! All categories selected. Your focus sessions will block all distracting apps.")
                        .foregroundStyle(.green)
                }
            }
        }
        .listStyle(.insetGrouped)
        .sheet(isPresented: $showFamilyPicker) {
            NavigationStack {
                FamilyActivityPicker(selection: $selection)
                    .navigationTitle("Select All Categories")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") {
                                showFamilyPicker = false
                            }
                        }
                    }
            }
        }
    }
    
    enum SelectionStatus {
        case none, incomplete, complete
        
        var iconName: String {
            switch self {
            case .none: return "exclamationmark.circle.fill"
            case .incomplete: return "exclamationmark.triangle.fill"
            case .complete: return "checkmark.circle.fill"
            }
        }
        
        var color: Color {
            switch self {
            case .none: return .red
            case .incomplete: return .orange
            case .complete: return .green
            }
        }
        
        var messageColor: Color {
            switch self {
            case .none: return .red
            case .incomplete: return .orange
            case .complete: return .green
            }
        }
        
        var title: String {
            switch self {
            case .none: return "No Categories Selected"
            case .incomplete: return "Incomplete Selection"
            case .complete: return "Ready for Focus"
            }
        }
        
        func message(count: Int) -> String {
            switch self {
            case .none: return "Tap below to select categories"
            case .incomplete: return "\(count) of 13 categories selected"
            case .complete: return "All \(count) categories selected"
            }
        }
    }
}

#Preview {
    NavigationStack {
        CustomCategoryPicker(selection: .constant(FamilyActivitySelection()))
            .navigationTitle("App Categories")
    }
}
