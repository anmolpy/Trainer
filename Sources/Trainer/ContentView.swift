import SwiftUI
import TrainerCore
struct ContentView: View {
    @EnvironmentObject var model: AppModel
    @State private var tab = 0
    var body: some View {
        TabView(selection: $tab) {
            NavigationStack { TodayView { tab = 1 } }.tabItem { Label("Today", systemImage: "figure.stand") }.tag(0)
            NavigationStack { WorkoutHub() }.tabItem { Label("Workout", systemImage: "dumbbell.fill") }.tag(1)
            NavigationStack { HistoryView() }.tabItem { Label("History", systemImage: "chart.xyaxis.line") }.tag(2)
            NavigationStack { SettingsView() }.tabItem { Label("Settings", systemImage: "slider.horizontal.3") }.tag(3)
        }
        .safeAreaInset(edge: .bottom) {
            if model.data.active != nil && tab > 1 {
                Button { tab = 1 } label: { HStack { Image(systemName: "play.circle.fill"); Text("Resume workout").font(.headline); Spacer(); Text("\(model.data.active?.completedSets ?? 0) sets").font(.subheadline) }.padding().background(Theme.card) }.buttonStyle(.plain)
            }
        }
        .alert("Trainer", isPresented: Binding(get: { model.error != nil }, set: { if !$0 { model.error = nil } })) { Button("OK") { model.error = nil } } message: { Text(model.error ?? "") }
    }
}
struct TodayView: View {
    @EnvironmentObject var model: AppModel
    var openWorkout: () -> Void
    @State private var view = "Front"
    @State private var list = false
    @State private var heatmap = true
    @State private var selected: Muscle?
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack { VStack(alignment: .leading, spacing: 4) { Text(Date.now, format: .dateTime.weekday(.wide).month().day()).font(.subheadline).foregroundStyle(Theme.muted); Text("Make room for stronger.").font(.title2.bold()) }; Spacer() }
                Card {
                    HStack { Text("Your recovery").font(.headline); Spacer(); Button { list.toggle() } label: { Image(systemName: list ? "figure.stand" : "list.bullet").frame(width: 44, height: 44) }.accessibilityLabel(list ? "Show body map" : "Show muscle list") }
                    Text("Estimated from recorded training").font(.caption).foregroundStyle(Theme.muted)
                    if list {
                        ForEach(Muscle.allCases) { muscle in
                            Button { selected = muscle } label: { HStack { Text(muscle.name); Spacer(); Text(Recovery.estimate(muscle, data: model.data).status).font(.caption).foregroundStyle(Theme.muted); Image(systemName: "chevron.right") }.frame(minHeight: 44) }.buttonStyle(.plain)
                        }
                    } else {
                        Picker("Body view", selection: $view) { ForEach(["Front", "Side", "Back"], id: \.self) { Text($0) } }.pickerStyle(.segmented)
                        AnatomyView(view: view, narrow: model.data.preferences.illustration == "Narrow", heatmap: heatmap, data: model.data) { selected = $0 }.frame(height: 320)
                        HStack { Text("Tap a muscle to explore").font(.caption).foregroundStyle(Theme.muted); Spacer(); Button { heatmap.toggle() } label: { Image(systemName: heatmap ? "circle.lefthalf.filled" : "circle").frame(width: 44, height: 44) }.accessibilityLabel(heatmap ? "Hide recovery shading" : "Show recovery shading") }
                    }
                    HStack(spacing: 12) { legend("Unknown", .gray); legend("Low", .teal); legend("Moderate", .yellow); legend("High", Theme.orange) }
                }
                let recommendation = Guidance.recommendation(data: model.data)
                Card {
                    Label("YOUR NEXT SESSION", systemImage: "sparkle").font(.caption.bold()).foregroundStyle(Theme.orange)
                    Text(model.data.active?.name ?? recommendation.routine?.name ?? "Your choice today").font(.title2.bold())
                    Text(recommendation.reason).font(.subheadline).foregroundStyle(Theme.muted)
                    Button("Choose another workout", action: openWorkout).frame(maxWidth: .infinity, minHeight: 44)
                }
                Text("Recovery estimates are not measurements of tissue repair. Your symptoms and performance provide context the log cannot capture.").font(.footnote).foregroundStyle(Theme.muted)
            }.padding(16)
        }.background(Theme.canvas).navigationTitle("Trainer").navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .bottom) {
                PrimaryButton(title: model.data.active != nil ? "Resume workout" : "Start session") {
                    if model.data.active == nil { let recommendation = Guidance.recommendation(data: model.data); model.start(recommendation.routine.map { Sessions.start($0, data: model.data) } ?? Workout()) }; openWorkout()
                }.padding(.horizontal, 16).padding(.vertical, 8).background(Theme.canvas)
            }
            .sheet(item: $selected) { MuscleDetail(muscle: $0) }
    }
    func legend(_ text: String, _ color: Color) -> some View { VStack(spacing: 4) { Capsule().fill(color).frame(height: 3); Text(text).font(.caption2).foregroundStyle(Theme.muted) }.frame(maxWidth: .infinity) }
}
struct MuscleDetail: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) var dismiss
    var muscle: Muscle
    @State private var soreness = 0
    @State private var readiness = 3
    @State private var restricted = false
    @State private var sleep: Double?
    var body: some View {
        NavigationStack {
            Form {
                let estimate = Recovery.estimate(muscle, data: model.data)
                Section("Estimated recovery") {
                    Text(estimate.status).font(.title2.bold())
                    if let last = estimate.lastTrained { Text("Last recorded work: \(last.formatted(date: .abbreviated, time: .shortened))") } else { Text("No recorded working sets for this muscle. Recovery is unknown.") }
                    Text("Model \(Recovery.modelVersion). Working sets contribute 1 for primary and 0.5 for secondary muscles, then decay over time. These are assumptions, not physiological measurements.").font(.footnote)
                    if estimate.missingEffort { Text("Some effort values are missing; confidence is limited.").font(.footnote) }
                    Text("Sleep, novelty, eccentric loading, training experience and individual variability are not quantified. Pain is not cleared by a low-load estimate.").font(.footnote)
                }
                Section("Last 7 days • finished workouts") {
                    let sets = Recovery.weeklySets(muscle, data: model.data)
                    LabeledContent("Direct working sets", value: "\(sets.direct)")
                    LabeledContent("Indirect working sets", value: "\(sets.indirect)")
                }
                if let check = model.data.checkIns.filter({ $0.muscle == muscle }).max(by: { $0.date < $1.date }) {
                    Section("Latest self-report") {
                        Text(check.date, format: .dateTime.month().day().hour().minute())
                        Text("Soreness \(check.soreness)/4 • readiness \(check.readiness)/5")
                        if check.restricted { Label("Movement restriction reported", systemImage: "exclamationmark.circle") }
                        if let hours = check.sleepHours { Text("Sleep: \(hours.formatted()) hours") }
                        Text("Self-report is separate from the estimate. Only reports from the last 24 hours affect routine suggestions.").font(.footnote)
                    }
                }
                Section("How does it feel today?") {
                    Stepper("Soreness: \(soreness) / 4", value: $soreness, in: 0...4)
                    Stepper("Readiness: \(readiness) / 5", value: $readiness, in: 1...5)
                    TextField("Sleep hours (optional)", value: $sleep, format: .number).keyboardType(.decimalPad)
                    Toggle("Avoid this region due to pain or restriction", isOn: $restricted)
                    Button("Save check-in") { if model.edit({ $0.checkIns.append(CheckIn(muscle: muscle, soreness: soreness, readiness: readiness, restricted: restricted, sleepHours: sleep)) }) { dismiss() } }
                    Text("Feedback stays separate from training history. Restrictions apply to recommendations for 24 hours; renew them if still relevant.").font(.footnote)
                }
                Section("Relevant exercises") {
                    ForEach(model.data.exercises.filter { $0.primary.contains(muscle) || $0.secondary.contains(muscle) }) { e in VStack(alignment: .leading) { Text(e.name); Text(e.cue).font(.caption).foregroundStyle(.secondary) } }
                }
                Section("Recent training") {
                    ForEach(model.data.workouts.sorted { $0.startedAt > $1.startedAt }.filter { w in w.exercises.contains { item in model.data.exercise(item.exerciseID).map { $0.primary.contains(muscle) || $0.secondary.contains(muscle) } ?? false } }.prefix(5)) { w in Text("\(w.name) • \(w.startedAt.formatted(date: .abbreviated, time: .omitted))") }
                }
            }.navigationTitle(muscle.name).toolbar { Button("Done") { dismiss() } }
        }
    }
}
