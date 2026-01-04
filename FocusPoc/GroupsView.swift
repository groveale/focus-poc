import SwiftUI

struct GroupsView: View {
    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Groups feature coming soon")
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding()
                } header: {
                    Text("Focus Groups")
                } footer: {
                    Text("Create custom focus groups with specific categories and time presets for different scenarios like Work, Study, or Deep Work.")
                }
            }
            .navigationTitle("Groups")
        }
    }
}

#Preview {
    GroupsView()
}
