import SwiftUI
import Charts
import TrainerCore
struct HistoryView: View {
    @EnvironmentObject var model: AppModel
    @State private var editing: Workout?
    var sorted: [Workout] { model.data.workouts.sorted { $0.startedAt > $1.startedAt } }
    var body: some View {
        List {
            if sorted.isEmpty { ContentUnavailableView("Your story starts here", systemImage: "dumbbell", description: Text("Finish your first workout to see sessions, trends and weekly volume.")) }
            else {
                Section("Last 7 days") {
                    let count = sorted.filter { $0.startedAt <= .now && Date.now.timeIntervalSince($0.startedAt) < 7 * 86400 }.count
                    LabeledContent("Finished sessions", value: "\(count)")
                    NavigationLink("Muscle volume") { VolumeView() }
                    NavigationLink("Exercise progress") { ProgressViewScreen() }
                }
                Section("Sessions") {
                    ForEach(sorted) { w in
                        Button { editing = w } label: { HStack { VStack(alignment: .leading, spacing: 6) { Text(w.name).font(.headline).foregroundStyle(.primary); Text(w.startedAt, format: .dateTime.month().day().year()).font(.caption).foregroundStyle(.secondary) }; Spacer(); Text("\(w.completedSets) sets").foregroundStyle(.secondary) }.frame(minHeight: 50) }
                    }
                }
            }
        }.scrollContentBackground(.hidden).background(Theme.canvas).navigationTitle("History").sheet(item: $editing) { HistoryEditor(workout: $0) }
    }
}
struct HistoryEditor: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) var dismiss
    @State var workout: Workout
    @State private var deleting = false
    @State private var backdate = false
    var body: some View {
        NavigationStack {
            Form {
                Section("Session") {
                    TextField("Workout name", text: $workout.name)
                    DatePicker("Started", selection: $workout.startedAt, in: ...Date.now)
                    TextField("Notes", text: $workout.notes, axis: .vertical)
                    Text("Changing the start date shifts completed-set timestamps by the same interval when saved.").font(.footnote)
                }
                SuggestionResults(workout: workout, data: model.data)
                ForEach($workout.exercises) { $item in
                    Section(model.data.exercise(item.exerciseID)?.name ?? "Exercise") {
                        ForEach($item.sets) { $set in
                            VStack(alignment: .leading) {
                                if model.data.exercise(item.exerciseID)?.kind == .timed {
                                    TextField("Seconds", value: $set.seconds, format: .number).keyboardType(.numberPad)
                                } else {
                                    TextField("Load (kg)", value: $set.kg, format: .number).keyboardType(.decimalPad)
                                    Stepper("\(set.reps) reps", value: $set.reps, in: 0...1000)
                                }
                                Toggle("Warm-up", isOn: $set.warmup)
                                Toggle("Completed", isOn: Binding(get: { set.completedAt != nil }, set: { set.completedAt = $0 ? workout.startedAt : nil }))
                            }
                        }.onDelete { item.sets.remove(atOffsets: $0) }
                    }
                }
                Section {
                    Button("Repeat workout") { guard model.data.active == nil else { model.error = "Resume or finish the current workout first."; return }; model.start(workout.repeated()); dismiss() }
                    Button("Save as routine") { if model.edit({ $0.routines.append(Routine(name: workout.name, exercises: workout.repeated().exercises)) }) { dismiss() } }
                    Button("Delete workout", role: .destructive) { deleting = true }
                }
            }.navigationTitle("Session details").toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") {
                    if model.edit({ data in
                        guard let i = data.workouts.firstIndex(where: { $0.id == workout.id }) else { throw DataError.invalid("This workout no longer exists.") }
                        let shift = workout.startedAt.timeIntervalSince(data.workouts[i].startedAt)
                        var updated = workout
                        updated.finishedAt = updated.finishedAt?.addingTimeInterval(shift)
                        for ei in updated.exercises.indices { for si in updated.exercises[ei].sets.indices { updated.exercises[ei].sets[si].completedAt = updated.exercises[ei].sets[si].completedAt?.addingTimeInterval(shift) } }
                        data.workouts[i] = updated
                    }) { dismiss() }
                } }
            }
            .confirmationDialog("Delete this workout? Recovery and progress will be recalculated.", isPresented: $deleting, titleVisibility: .visible) { Button("Delete workout", role: .destructive) { if model.edit({ $0.workouts.removeAll { $0.id == workout.id }; $0.deletedWorkoutIDs.insert(workout.id) }) { dismiss() } } }
        }
    }
}
struct VolumeView: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        List {
            Section { Text("Completed working sets in the rolling last 7 days. Direct = primary muscle; indirect = secondary. Warm-ups are excluded. Indirect sets are shown separately, not treated as identical stimulus.").font(.footnote) }
            ForEach(Muscle.allCases) { muscle in let count = Recovery.weeklySets(muscle, data: model.data); LabeledContent(muscle.name, value: "\(count.direct) direct · \(count.indirect) indirect") }
        }.navigationTitle("Weekly volume")
    }
}
struct ProgressViewScreen: View {
    @EnvironmentObject var model: AppModel
    @State private var selected: UUID = Library.exercises[0].id
    @State private var metric: TrendMetric = .e1RM
    struct Point: Identifiable { var id: UUID; var date: Date; var value: Double }
    var points: [Point] {
        guard let e = model.data.exercise(selected) else { return [] }
        return model.data.workouts.sorted { $0.startedAt < $1.startedAt }.compactMap { w in
            let estimates = w.exercises.filter { $0.exerciseID == selected }.flatMap(\.sets).compactMap { metric.value($0, exercise: e, unit: model.data.preferences.unit) }
            guard let best = metric.best(estimates) else { return nil }
            return Point(id: w.id, date: w.startedAt, value: best)
        }
    }
    var body: some View {
        List {
            Picker("Exercise", selection: $selected) { ForEach(model.data.exercises) { Text($0.name).tag($0.id) } }
            Picker("Metric", selection: $metric) { ForEach(TrendMetric.allCases) { Text($0.rawValue).tag($0) } }
            Section("\(metric.rawValue) • \(metric == .reps ? "reps" : metric == .seconds ? "seconds" : model.data.preferences.unit.rawValue)") {
                if points.isEmpty { Text("No eligible sets for this metric yet. Choose a metric matching this exercise type.").foregroundStyle(.secondary) }
                else {
                    Chart(points) { point in LineMark(x: .value("Date", point.date), y: .value(metric.rawValue, point.value)); PointMark(x: .value("Date", point.date), y: .value(metric.rawValue, point.value)) }.frame(height: 200).foregroundStyle(Theme.orange)
                    if let best = metric.best(points.map(\.value)) { LabeledContent("Best recorded value", value: best.formatted(.number.precision(.fractionLength(1)))) }
                    ForEach(points.reversed()) { p in LabeledContent(p.date.formatted(date: .abbreviated, time: .omitted), value: p.value.formatted(.number.precision(.fractionLength(1)))) }
                }
                Text("Each point is the best eligible working set in that session. Reps and load records do not imply identical effort or range of motion. Less assistance is harder. Epley estimate: load × (1 + reps ÷ 30), with actual load for one rep. This is an estimate, not a tested maximum. Warm-ups, bodyweight, assistance and timed work are excluded. Compare only this exercise and equipment variant.").font(.footnote)
            }
        }.navigationTitle("Exercise progress")
    }
}
