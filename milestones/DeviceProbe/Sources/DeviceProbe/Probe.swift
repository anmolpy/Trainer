import SwiftUI
import UserNotifications
@main struct DeviceProbe: App {
    @AppStorage("retainedCount") private var count = 0
    @AppStorage("deadline") private var deadline = 0.0
    @State private var status = "No notification requested"
    var body: some Scene {
        WindowGroup {
            NavigationStack {
                Form {
                    Section("Install and update proof") {
                        Text("Trainer device milestone • build 1")
                        Text("Persisted taps: \(count)")
                        Button("Save a tap") { count += 1 }
                    }
                    Section("Lock and resume proof") {
                        TimelineView(.periodic(from: .now, by: 1)) { context in
                            Text("Rest: \(max(0, Int(ceil(deadline - context.date.timeIntervalSince1970)))) seconds")
                        }
                        Button("Start 20-second rest") {
                            deadline = Date.now.addingTimeInterval(20).timeIntervalSince1970
                            Task {
                                do {
                                    let center = UNUserNotificationCenter.current()
                                    let allowed = try await center.requestAuthorization(options: [.alert, .sound])
                                    guard allowed else { status = "Denied; timer still works"; return }
                                    center.removePendingNotificationRequests(withIdentifiers: ["probe-rest"])
                                    let content = UNMutableNotificationContent()
                                    content.title = "Rest complete"; content.sound = .default
                                    try await center.add(UNNotificationRequest(identifier: "probe-rest", content: content, trigger: UNTimeIntervalNotificationTrigger(timeInterval: 20, repeats: false)))
                                    status = "Notification scheduled"
                                } catch { status = error.localizedDescription }
                            }
                        }
                        Text(status)
                    }
                }.navigationTitle("Trainer probe")
            }.preferredColorScheme(.dark).tint(.orange)
        }
    }
}
