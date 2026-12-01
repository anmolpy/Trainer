import SwiftUI
import UIKit
import TrainerCore
import UserNotifications

@MainActor final class AppModel: ObservableObject {
    @Published private(set) var data = TrainerData()
    @Published private(set) var nextSession: NextSession?
    @Published var error: String?
    @Published var saved = false
    @Published var loadFailed = false
    private let store: LocalStore
    init() {
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        store = LocalStore(url: folder.appendingPathComponent("Trainer/store-v1.json"))
        do { data = try store.load() } catch { self.error = "Your data could not be read. It has not been replaced. \(error.localizedDescription)"; loadFailed = true }
        nextSession = NextSessionPlanner.make(data: data)
    }
    @discardableResult func edit(_ action: (inout TrainerData) throws -> Void) -> Bool {
        guard !loadFailed else { error = "Storage is locked because the saved file could not be read. Export the original file before recovery."; return false }
        do { data = try store.transaction(data) { try action(&$0); $0.hasUserEdits = true }; saved = true; if data.active == nil { nextSession = NextSessionPlanner.make(data: data) }; return true }
        catch { self.error = error.localizedDescription; saved = false; return false }
    }
    func start(_ workout: Workout) {
        guard data.active == nil else { return }
        edit { $0.active = workout }
    }
    func refreshSuggestion() {
        if data.active == nil { nextSession = NextSessionPlanner.make(data: data) }
    }
    func startSuggested() {
        guard let nextSession else { return }
        var workout = nextSession.workout
        workout.startedAt = .now
        start(workout)
    }
    func finish() {
        if edit({ try Sessions.finish(&$0) }) { cancelNotification() }
    }

    func activeEdit(_ action: (inout Workout) -> Void) {
        edit { data in guard var workout = data.active else { return }; action(&workout); data.active = workout }
    }
    func rest(_ seconds: Int) {
        let deadline = Date.now.addingTimeInterval(Double(seconds))
        if edit({ $0.restDeadline = seconds == 0 ? nil : deadline }) { scheduleNotification(deadline: seconds == 0 ? nil : deadline) }
    }
    func cancelNotification() { UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["trainer-rest"]) }
    func scheduleNotification(deadline: Date?) {
        cancelNotification()
        guard data.preferences.notifications, let deadline, deadline > .now else { return }
        Task {
            let center = UNUserNotificationCenter.current()
            let settings = await center.notificationSettings()
            guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else { return }
            let content = UNMutableNotificationContent(); content.title = "Ready for your next set?"; content.body = "Your rest timer has finished."; content.sound = .default
            do { try await center.add(UNNotificationRequest(identifier: "trainer-rest", content: content, trigger: UNTimeIntervalNotificationTrigger(timeInterval: max(1, deadline.timeIntervalSinceNow), repeats: false))) }
            catch { self.error = "Timer saved, but the notification could not be scheduled." }
        }
    }
    func enableNotifications() {
        Task {
            do {
                let allowed = try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
                edit { $0.preferences.notifications = allowed }
                if !allowed { error = "Notifications are off. The rest timer still works; enable alerts in iPhone Settings if desired." }
            } catch { self.error = error.localizedDescription }
        }
    }
    func complete(itemID: UUID, setID: UUID) {
        guard let item = data.active?.exercises.first(where: { $0.id == itemID }), let set = item.sets.first(where: { $0.id == setID }), let exercise = data.exercise(item.exerciseID) else { return }
        if set.completedAt == nil {
            if exercise.kind == .timed && (set.seconds ?? 0) <= 0 { error = "Enter a duration before completing this set."; return }
            if exercise.kind != .timed && set.reps <= 0 { error = "Enter repetitions before completing this set."; return }
            if (exercise.kind == .weighted || exercise.kind == .assisted) && set.kg == nil { error = "Enter the load or assistance before completing this set."; return }
        }
        let completing = set.completedAt == nil
        let deadline = Date.now.addingTimeInterval(Double(item.restSeconds))
        if edit({ data in
            guard let i = data.active?.exercises.firstIndex(where: { $0.id == itemID }), let j = data.active?.exercises[i].sets.firstIndex(where: { $0.id == setID }) else { return }
            data.active?.exercises[i].sets[j].completedAt = completing ? .now : nil
            data.restDeadline = completing && item.restSeconds > 0 ? deadline : nil
        }) {
            scheduleNotification(deadline: data.restDeadline)
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
    }
    func backupBytes() throws -> Data {
        if loadFailed { return try Data(contentsOf: store.url) }
        return try Backup.encode(data)
    }
    func restore(_ incoming: TrainerData) {
        let restored = edit { current in
            if !current.hasUserEdits {
                // Empty-store restore is explicit in the import confirmation.
                current = incoming
            } else { current = try Backup.merge(incoming, into: current) }
        }
        if restored { scheduleNotification(deadline: data.restDeadline) }
    }
}
