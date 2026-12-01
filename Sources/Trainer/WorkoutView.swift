import SwiftUI
import UIKit
import TrainerCore
struct WorkoutHub: View {
    @EnvironmentObject var model: AppModel
    @State private var routine: Routine?
    @State private var newRoutine = false
    var body: some View {
        Group {
            if model.data.active != nil { ActiveWorkoutView() }
            else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        SectionHeading(title: "Time to train", subtitle: "Your plan. Your pace.")
                        NextSessionCard()
                        PrimaryButton(title: "Start empty workout") { model.start(Workout()) }
                        if let last = model.data.workouts.sorted(by: { $0.startedAt > $1.startedAt }).first {
                            Button { model.start(last.repeated()) } label: { Label("Repeat \(last.name)", systemImage: "arrow.clockwise").frame(maxWidth: .infinity, minHeight: 50) }.buttonStyle(.bordered)
                        }
                        HStack { Text("Your routines").font(.title2.bold()); Spacer(); Button { newRoutine = true } label: { Image(systemName: "plus").frame(width: 44, height: 44) }.accessibilityLabel("Create routine") }
                        ForEach(model.data.routines) { item in
                            Card {
                                HStack { VStack(alignment: .leading, spacing: 6) { Text(item.name).font(.headline); Text("\(item.exercises.count) exercises • \(item.exercises.reduce(0) { $0 + $1.sets.count }) planned sets").font(.caption).foregroundStyle(Theme.muted) }; Spacer(); Button { routine = item } label: { Image(systemName: "ellipsis").frame(width: 44, height: 44) }.accessibilityLabel("Edit \(item.name)") }
                                Text(item.exercises.compactMap { model.data.exercise($0.exerciseID)?.name }.joined(separator: " · ")).font(.subheadline).foregroundStyle(Theme.muted)
                                Button("Start routine") { model.start(Sessions.start(item, data: model.data)) }.frame(maxWidth: .infinity, minHeight: 44).buttonStyle(.borderedProminent).foregroundStyle(Theme.canvas)
                            }
                        }
                    }.padding(16)
                }.background(Theme.canvas).navigationTitle("Workout")
            }
        }
        .onAppear { model.refreshSuggestion() }
        .sheet(item: $routine) { RoutineEditor(routine: $0) }
        .sheet(isPresented: $newRoutine) { RoutineEditor(routine: Routine(name: "New routine", exercises: [])) }
    }
}
struct ActiveWorkoutView: View {
    @EnvironmentObject var model: AppModel
    @State private var picker = false
    @State private var discard = false
    @State private var finish = false
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let workout = model.data.active {
                    TextField("Workout name", text: Binding(get: { model.data.active?.name ?? "" }, set: { value in model.activeEdit { $0.name = value } })).font(.title2.bold())
                    HStack { Label(model.saved ? "Saved on this iPhone" : "Local session", systemImage: "checkmark.shield"); Spacer(); Text("\(workout.completedSets) sets") }.font(.caption).foregroundStyle(Theme.muted)
                    RestView()
                    ForEach(workout.exercises) { item in ExerciseCard(itemID: item.id) }
                    Button { picker = true } label: { Label("Add exercise", systemImage: "plus").frame(maxWidth: .infinity, minHeight: 50) }.buttonStyle(.bordered)
                    TextField("Session notes", text: Binding(get: { model.data.active?.notes ?? "" }, set: { value in model.activeEdit { $0.notes = value } }), axis: .vertical).padding().background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
                    PrimaryButton(title: "Finish workout", icon: "checkmark") { finish = true }
                    Button("Discard session", role: .destructive) { discard = true }.frame(maxWidth: .infinity, minHeight: 44)
                }
            }.padding(16)
        }.background(Theme.canvas).navigationTitle("In progress").navigationBarTitleDisplayMode(.inline)
            .scrollDismissesKeyboard(.interactively)
            .toolbar { ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Done") { UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil) } } }
            .sheet(isPresented: $picker) { ExercisePicker { exercise in
                var item = SessionExercise(exerciseID: exercise.id)
                if let previous = model.data.previous(exercise.id) {
                    item.sets = previous.sets.map { set in var copy = set; copy.id = UUID(); copy.completedAt = nil; copy.rir = nil; return copy }
                    item.restSeconds = previous.restSeconds
                } else if exercise.kind == .timed { item.sets = [SetRecord(reps: 0, seconds: 30)] }
                model.activeEdit { $0.exercises.append(item) }
            } }
            .confirmationDialog("Finish and save this workout?", isPresented: $finish, titleVisibility: .visible) { Button("Finish workout") { model.finish() } }
            .confirmationDialog("Discard the active workout and all its sets?", isPresented: $discard, titleVisibility: .visible) { Button("Discard workout", role: .destructive) { if model.edit({ $0.active = nil; $0.restDeadline = nil }) { model.cancelNotification() } } }
    }
}
struct RestView: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        if model.data.restDeadline != nil {
            Card {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let seconds = Metrics.remaining(deadline: model.data.restDeadline, now: context.date)
                    HStack { Image(systemName: "timer").foregroundStyle(Theme.orange); Text(seconds == 0 ? "Rest complete" : String(format: "%d:%02d", seconds / 60, seconds % 60)).font(.title2.monospacedDigit().bold()); Spacer(); Button("+30s") { model.rest(seconds + 30) }.frame(minHeight: 44); Button("Skip") { model.rest(0) }.frame(minHeight: 44) }
                }
            }
        }
    }
}
struct ExerciseCard: View {
    @EnvironmentObject var model: AppModel
    var itemID: UUID
    @State private var substitute = false
    @State private var detail = false
    @State private var remove = false
    var item: SessionExercise? { model.data.active?.exercises.first { $0.id == itemID } }
    func edit(_ action: (inout SessionExercise) -> Void) { model.activeEdit { workout in if let i = workout.exercises.firstIndex(where: { $0.id == itemID }) { action(&workout.exercises[i]) } } }
    var body: some View {
        if let item, let exercise = model.data.exercise(item.exerciseID) {
            Card {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) { Text(exercise.name).font(.headline); Text("\(exercise.equipment) • \(exercise.kind == .assisted ? "assistance" : exercise.kind.rawValue)").font(.caption).foregroundStyle(Theme.muted) }
                    Spacer()
                    Menu {
                        Button("Technique and progression") { detail = true }
                        Button("Substitute exercise") { substitute = true }
                        Button("Move up") { model.activeEdit { w in if let i = w.exercises.firstIndex(where: { $0.id == itemID }), i > 0 { w.exercises.swapAt(i, i - 1) } } }
                        Button("Move down") { model.activeEdit { w in if let i = w.exercises.firstIndex(where: { $0.id == itemID }), i + 1 < w.exercises.count { w.exercises.swapAt(i, i + 1) } } }
                        Button("Remove exercise", role: .destructive) { remove = true }
                    } label: { Image(systemName: "ellipsis").frame(width: 44, height: 44) }.accessibilityLabel("Options for \(exercise.name)")
                }
                ForEach(Array(item.sets.enumerated()), id: \.element.id) { index, set in
                    SetRow(exercise: exercise, set: set, number: index + 1, previous: model.data.previous(exercise.id)?.sets.dropFirst(index).first, onEdit: { updated in edit { if let i = $0.sets.firstIndex(where: { $0.id == set.id }) { $0.sets[i] = updated } } }, onComplete: { model.complete(itemID: itemID, setID: set.id) }, onDelete: { edit { $0.sets.removeAll { $0.id == set.id } } })
                }
                Button { edit { item in var set = item.sets.last ?? SetRecord(); set.id = UUID(); set.completedAt = nil; set.rir = nil; item.sets.append(set) } } label: { Label("Add set", systemImage: "plus").frame(maxWidth: .infinity, minHeight: 44) }.buttonStyle(.bordered)
                DisclosureGroup("Rest, superset & notes") {
                    Stepper("Rest: \(item.restSeconds)s", value: Binding(get: { item.restSeconds }, set: { value in edit { $0.restSeconds = value } }), in: 0...600, step: 15)
                    Stepper("Rep range: \(item.minReps)–\(item.maxReps)", value: Binding(get: { item.maxReps }, set: { value in edit { $0.maxReps = value } }), in: item.minReps...100)
                    Stepper("Start range: \(item.minReps) reps", value: Binding(get: { item.minReps }, set: { value in edit { $0.minReps = value } }), in: 1...item.maxReps)
                    TextField("Load increment (kg)", value: Binding(get: { item.incrementKG }, set: { value in edit { $0.incrementKG = value } }), format: .number).keyboardType(.decimalPad)
                    TextField("Superset group, e.g. A", text: Binding(get: { item.superset }, set: { value in edit { $0.superset = value } }))
                    TextField("Exercise notes", text: Binding(get: { item.notes }, set: { value in edit { $0.notes = value } }), axis: .vertical)
                    Text("Matching group letters identify a superset. Follow the listed exercise order; rest targets remain editable.").font(.caption).foregroundStyle(Theme.muted)
                }.font(.subheadline)
            }
            .sheet(isPresented: $substitute) { ExercisePicker(candidates: Guidance.substitutions(for: exercise, data: model.data)) { replacement in
                // Completed work is never relabeled. Add a fresh exercise with planned set count.
                model.activeEdit { w in
                    guard let i = w.exercises.firstIndex(where: { $0.id == itemID }) else { return }
                    let replacementItem = SessionExercise(exerciseID: replacement.id, sets: Array(repeating: SetRecord(), count: 0), restSeconds: item.restSeconds)
                    var fresh = replacementItem; fresh.sets = (0..<max(1, item.sets.count)).map { _ in SetRecord(reps: replacement.kind == .timed ? 0 : 8, seconds: replacement.kind == .timed ? 30 : nil) }
                    if item.sets.contains(where: { $0.completedAt != nil }) { w.exercises.insert(fresh, at: i + 1) } else { w.exercises[i] = fresh }
                }
            } }
            .sheet(isPresented: $detail) { NavigationStack { Form { Section("Technique") { Text(exercise.cue) }; Section("Progression suggestion") {
                let proposal = Guidance.proposal(for: item, data: model.data)
                Text(proposal.reason)
                if let kg = proposal.kg {
                    Button("Use \(model.data.preferences.unit.fromKG(kg).formatted(.number.precision(.fractionLength(0...2)))) \(model.data.preferences.unit.rawValue) for remaining working sets") {
                        edit { current in for i in current.sets.indices where current.sets[i].completedAt == nil && !current.sets[i].warmup { current.sets[i].kg = kg; current.sets[i].reps = current.minReps } }; detail = false
                    }
                    Button("Keep my plan") { detail = false }
                }
                Text("Only unfinished working sets change when you accept. Edit your rep range and load increment in the exercise options.").font(.footnote)
            } }.navigationTitle(exercise.name).toolbar { Button("Done") { detail = false } } } }
            .confirmationDialog("Remove this exercise and its sets?", isPresented: $remove, titleVisibility: .visible) { Button("Remove", role: .destructive) { model.activeEdit { $0.exercises.removeAll { $0.id == itemID } } } }
        }
    }
}
struct SetRow: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dynamicTypeSize) var textSize
    var exercise: Exercise
    var set: SetRecord
    var number: Int
    var previous: SetRecord?
    var onEdit: (SetRecord) -> Void
    var onComplete: () -> Void
    var onDelete: () -> Void
    @State private var options = false
    @State private var delete = false
    func update(_ action: (inout SetRecord) -> Void) { var copy = set; action(&copy); onEdit(copy) }
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack { Button { options.toggle() } label: { Text(set.warmup ? "W" : "\(number)").font(.subheadline.bold()).frame(width: 44, height: 44) }.accessibilityLabel("Set \(number) options"); Text(previousText).font(.caption).foregroundStyle(Theme.muted); Spacer(); if set.completedAt != nil { Text("Saved").font(.caption).foregroundStyle(.mint) } }
            let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 8))
            layout {
                if exercise.kind != .timed {
                    VStack(alignment: .leading) {
                        Text(exercise.kind == .assisted ? "Assist \(model.data.preferences.unit.rawValue)" : model.data.preferences.unit.rawValue).font(.caption2).foregroundStyle(Theme.muted)
                        TextField(exercise.kind == .bodyweight ? "BW" : "Load", value: Binding<Double?>(get: { set.kg.map { model.data.preferences.unit.fromKG($0) } }, set: { value in update { $0.kg = value.map { model.data.preferences.unit.toKG($0) } } }), format: .number.precision(.fractionLength(0...2))).keyboardType(.decimalPad).textFieldStyle(.roundedBorder).frame(minHeight: 44).accessibilityLabel("Set \(number) load in \(model.data.preferences.unit.rawValue)")
                    }
                }
                VStack(alignment: .leading) {
                    Text(exercise.kind == .timed ? "Seconds" : "Reps").font(.caption2).foregroundStyle(Theme.muted)
                    SetCountField(value: Binding(get: { exercise.kind == .timed ? set.seconds ?? 0 : set.reps }, set: { value in update { if exercise.kind == .timed { $0.seconds = value } else { $0.reps = value } } }), maximum: exercise.kind == .timed ? 86400 : 10000).keyboardType(.numberPad).textFieldStyle(.roundedBorder).frame(minHeight: 44).accessibilityLabel("Set \(number) \(exercise.kind == .timed ? "seconds" : "repetitions")")
                }
                Button(action: onComplete) { Image(systemName: set.completedAt == nil ? "checkmark" : "arrow.uturn.backward").font(.headline).frame(width: 48, height: 48).foregroundStyle(set.completedAt == nil ? Theme.canvas : Color.mint).background(set.completedAt == nil ? Theme.orange : Color.mint.opacity(0.12), in: RoundedRectangle(cornerRadius: 12)) }.accessibilityLabel(set.completedAt == nil ? "Complete set \(number)" : "Undo completion of set \(number)")
            }
            if options {
                Toggle("Warm-up set", isOn: Binding(get: { set.warmup }, set: { value in update { $0.warmup = value } }))
                Picker("Reps in reserve", selection: Binding<Int>(get: { set.rir.map(Int.init) ?? -1 }, set: { value in update { $0.rir = value < 0 ? nil : Double(value) } })) { Text("Not recorded").tag(-1); ForEach(0...10, id: \.self) { Text("\($0) RIR").tag($0) } }
                Text("RIR = reps you believe remained. 0 means no further rep; 2 is approximately RPE 8. Leave blank if unsure.").font(.caption).foregroundStyle(Theme.muted)
                if exercise.unilateral { Picker("Side", selection: Binding(get: { set.side }, set: { value in update { $0.side = value } })) { ForEach(["Both", "Left", "Right"], id: \.self) { Text($0) } } }
                Button("Delete set", role: .destructive) { delete = true }.frame(minHeight: 44)
            }
        }.padding(10).background(set.completedAt != nil ? Color.mint.opacity(0.06) : Theme.canvas.opacity(0.45), in: RoundedRectangle(cornerRadius: 12))
            .confirmationDialog("Delete this set?", isPresented: $delete, titleVisibility: .visible) { Button("Delete set", role: .destructive, action: onDelete) }
    }
    var previousText: String {
        guard let p = previous else { return "No previous set" }
        if exercise.kind == .timed { return "Previous: \(p.seconds ?? 0)s" }
        let load = p.kg.map { model.data.preferences.unit.fromKG($0).formatted(.number.precision(.fractionLength(0...1))) } ?? "BW"
        return "Previous: \(load) × \(p.reps)"
    }
}

// Keep an empty draft while typing; valid edits reach persistence immediately,
// including when the completion button is tapped before dismissing the keyboard.
struct SetCountField: View {
    @Binding var value: Int
    var maximum: Int
    @State private var draft = ""
    @FocusState private var focused: Bool
    var body: some View {
        TextField("Value", text: Binding(get: { draft }, set: { text in
            guard text.isEmpty || (text.allSatisfy { $0.isASCII && $0.isNumber } && Int(text).map { (0...maximum).contains($0) } == true) else { return }
            draft = text
            value = Int(text) ?? 0
        }))
        .focused($focused)
        .onAppear { draft = String(value) }
        .onChange(of: value) { _, newValue in
            if !focused { draft = String(newValue) }
        }
        .onChange(of: focused) { _, editing in
            if !editing { draft = String(value) }
        }
    }
}
