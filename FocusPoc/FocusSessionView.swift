import SwiftUI

struct FocusSessionView: View {
    @StateObject private var manager = ScreenTimeManager.shared
    @Environment(\.dismiss) private var dismiss
    @State private var showingEndConfirm = false

    private func formattedTime(_ seconds: Int) -> String {
        let mins = seconds / 60
        let secs = seconds % 60
        return String(format: "%02d:%02d", mins, secs)
    }

    var body: some View {
        VStack(spacing: 24) {
            Text("Focus Session")
                .font(.title)
                .bold()

            Text(formattedTime(manager.remainingSeconds))
                .font(.system(size: 56, weight: .semibold, design: .rounded))
                .monospacedDigit()

            ProgressView(value: Double(manager.sessionTotalSeconds - manager.remainingSeconds), total: Double(max(manager.sessionTotalSeconds, 1)))
                .progressViewStyle(.linear)
                .padding(.horizontal)

            Button("End Early") {
                showingEndConfirm = true
            }
            .buttonStyle(.borderedProminent)
            .tint(.red)

            Spacer()
        }
        .padding()
        .navigationTitle("In Session")
        .alert("End Session Early?", isPresented: $showingEndConfirm) {
            Button("End", role: .destructive) {
                manager.endSession()
                dismiss()
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Ending early will stop blocking apps immediately.")
        }
        .onChange(of: manager.isSessionActive) { active in
            // If session ends elsewhere, dismiss this view.
            if !active { dismiss() }
        }
    }
}

#Preview {
    NavigationStack { FocusSessionView() }
}
