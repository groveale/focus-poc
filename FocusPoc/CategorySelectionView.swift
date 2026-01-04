import SwiftUI
import FamilyControls

struct CategorySelectionView: View {
    @StateObject private var manager = ScreenTimeManager.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Choose categories to manage")
                    .font(.title2)
                    .bold()

                Text("Select the app categories you want this app to be able to block during a focus session. You can select all categories if you want full coverage.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal)
            .padding(.top)

            CustomCategoryPicker(selection: $manager.selection)
        }
        .navigationTitle("App Categories")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Done") {
                    // Persist/apply the current selection
                    manager.saveSelection()
                    // Dismiss the view
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }
}

#Preview {
    NavigationStack { CategorySelectionView() }
}
