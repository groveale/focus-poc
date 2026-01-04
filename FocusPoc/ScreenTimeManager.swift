import Foundation
import Combine
import FamilyControls
import ManagedSettings
import DeviceActivity

@MainActor
final class ScreenTimeManager: ObservableObject {

    static let shared = ScreenTimeManager()
    private let store = ManagedSettingsStore()
    @Published var selection = FamilyActivitySelection()
    
    private let defaults = UserDefaults.standard

    // Added session state
    @Published var isSessionActive: Bool = false
    @Published var remainingSeconds: Int = 0
    @Published var sessionTotalSeconds: Int = 0

    private var countdownTask: Task<Void, Never>?
    private let focusEndDateKey = "focusEndDateKey"

    // A lightweight model representing an active session for UI listing.
    struct ActiveSession: Identifiable {
        let id: UUID
        let endDate: Date
        let remainingSeconds: Int
        let totalSeconds: Int
    }

    // Computed list of active sessions (currently returns 0 or 1)
    var activeSessions: [ActiveSession] {
        guard isSessionActive, let endDate = persistedEndDate() else { return [] }
        return [ActiveSession(id: UUID(), endDate: endDate, remainingSeconds: remainingSeconds, totalSeconds: sessionTotalSeconds)]
    }

    private func persistedEndDate() -> Date? {
        let ts = defaults.double(forKey: focusEndDateKey)
        guard ts > 0 else { return nil }
        return Date(timeIntervalSince1970: ts)
    }

        init() {
            restoreSelection()
            restoreActiveSessionIfNeeded()
        }
    
    func restoreSelection() {
        if
            let data = UserDefaults.standard.data(forKey: "familySelection"),
            let restored = try? JSONDecoder().decode(
                FamilyActivitySelection.self,
                from: data
            )
        {
            selection = restored
        }
    }

    // MARK: - Permission
    func requestAuthorization() async throws {
        // Modern async API for individual authorization
        try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
    }
    
    func saveSelection() {
        let data = try? JSONEncoder().encode(selection)
        UserDefaults.standard.set(data, forKey: "familySelection")
    }


    // MARK: - Start Session
    func startSession(minutes: Int) async {
        do {
            try await blockCategories()

            // compute and persist endDate
            let endDate = Date().addingTimeInterval(TimeInterval(minutes * 60))
            defaults.set(endDate.timeIntervalSince1970, forKey: focusEndDateKey)

            sessionTotalSeconds = minutes * 60
            remainingSeconds = sessionTotalSeconds
            isSessionActive = true

            scheduleEnd(minutes: minutes)

            startCountdown(to: endDate)
        } catch {
            print("Failed to start session: \(error)")
        }
    }

    // MARK: - End Session
    func endSession() {
        store.shield.applicationCategories = nil
        store.shield.applications = nil
        store.shield.webDomains = nil
        DeviceActivityCenter().stopMonitoring()

        // cancel countdown and reset state
        countdownTask?.cancel()
        countdownTask = nil

        isSessionActive = false
        remainingSeconds = 0
        sessionTotalSeconds = 0

        defaults.removeObject(forKey: focusEndDateKey)
    }
    
    


    // MARK: - Private: Blocking Logic
    private func blockCategories() async throws {
        // If the user has picked specific categories, use them; otherwise, shield all authorized categories.
        let tokens = selection.categoryTokens
        // write out the tokens to console
        print("[ScreenTimeManager] Selected category tokens count: \(tokens.count)")
//        print("[ScreenTimeManager] Selected category tokens: \(tokens)")
        
        
        if tokens.isEmpty {
            store.shield.applicationCategories = .all(except: [])
        } else {
            store.shield.applicationCategories = .specific(tokens)
        }
        
        //print(store.shield.applicationCategories as Any)

    }

    // MARK: - Private: Scheduling
    private func scheduleEnd(minutes: Int) {
        let calendar = Calendar.current
        let now = Date()
        let startComponents = calendar.dateComponents([.hour, .minute, .second], from: now)
        let endComponents = calendar.dateComponents([.hour, .minute, .second], from: now.addingTimeInterval(Double(minutes * 60)))

        let schedule = DeviceActivitySchedule(
            intervalStart: startComponents,
            intervalEnd: endComponents,
            repeats: false
        )

        do {
            try DeviceActivityCenter().startMonitoring(.init("FocusSession"), during: schedule)
        } catch {
            print("Failed to start DeviceActivity monitoring:", error)
        }
    }
    
    private func restoreActiveSessionIfNeeded() {
        let ts = defaults.double(forKey: focusEndDateKey)
        if ts > 0 {
            let endDate = Date(timeIntervalSince1970: ts)
            let now = Date()
            if endDate > now {
                // resume session
                let remaining = Int(endDate.timeIntervalSince(now))
                sessionTotalSeconds = remaining
                remainingSeconds = remaining
                isSessionActive = true
                startCountdown(to: endDate)
            } else {
                // expired — cleanup
                defaults.removeObject(forKey: focusEndDateKey)
            }
        }
    }

    // Countdown helper
    private func startCountdown(to endDate: Date) {
        countdownTask?.cancel()
        countdownTask = Task { [weak self] in
            guard let self = self else { return }
            while !Task.isCancelled {
                let now = Date()
                let remaining = Int(endDate.timeIntervalSince(now))
                if remaining <= 0 {
                    await MainActor.run {
                        self.remainingSeconds = 0
                    }
                    // End the session on main actor
                    await MainActor.run {
                        self.endSession()
                    }
                    break
                } else {
                    await MainActor.run {
                        self.remainingSeconds = remaining
                    }
                }
                try? await Task.sleep(nanoseconds: 1_000_000_000)
            }
        }
    }
}
