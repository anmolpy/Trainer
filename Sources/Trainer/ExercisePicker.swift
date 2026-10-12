import SwiftUI
import TrainerCore
struct ExercisePicker: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) var dismiss
    var candidates: [Exercise]?
    var choose: (Exercise) -> Void
    @State private var query = ""
    @State private var equipment = "All"
    @State private var muscle = "All"
    @State private var custom = false
    var results: [Exercise] { (candidates ?? model.data.exercises).filter { (query.isEmpty || $0.name.localizedCaseInsensitiveContains(query)) && (equipment == "All" || $0.equipment == equipment) && (muscle == "All" || $0.primary.contains { $0.name == muscle }) } }
    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("Equipment", selection: $equipment) { Text("All").tag("All"); ForEach(["Barbell", "Dumbbell", "Cable", "Machine", "Bodyweight"], id: \.self) { Text($0) } }
                    Picker("Muscle", selection: $muscle) { Text("All").tag("All"); ForEach(Muscle.allCases) { Text($0.name).tag($0.name) } }
                }
                Section {
                    ForEach(results) { e in
                        Button { choose(e); dismiss() } label: { VStack(alignment: .leading, spacing: 5) { Text(e.name).foregroundStyle(.primary); Text("\(e.equipment) • \(e.primary.map(\.name).joined(separator: ", "))").font(.caption).foregroundStyle(.secondary) }.frame(minHeight: 44) }
                    }
                    if results.isEmpty { ContentUnavailableView("No matching exercises", systemImage: "magnifyingglass", description: Text("Try a different filter or add a custom exercise.")) }
                }
                if candidates == nil { Button("Create custom exercise") { custom = true } }
            }.searchable(text: $query, prompt: "Search exercises").navigationTitle(candidates == nil ? "Add exercise" : "Substitutions").toolbar { Button("Done") { dismiss() } }
                .sheet(isPresented: $custom) { CustomExerciseView { e in if model.edit({ $0.exercises.append(e) }) { choose(e); dismiss() } } }
        }
    }
}
struct CustomExerciseView: View {
    @Environment(\.dismiss) var dismiss
    var save: (Exercise) -> Void
    @State private var name = ""
    @State private var equipment = "Dumbbell"
    @State private var kind: LoadKind = .weighted
    @State private var muscle: Muscle = .chest
    @State private var mapped = true
    @State private var unilateral = false
    var body: some View {
        NavigationStack { Form {
            TextField("Exercise name", text: $name)
            Picker("Equipment", selection: $equipment) { ForEach(["Barbell", "Dumbbell", "Cable", "Machine", "Bodyweight"], id: \.self) { Text($0) } }
            Picker("Measurement", selection: $kind) { ForEach(LoadKind.allCases, id: \.self) { Text($0.rawValue.capitalized) } }
            Toggle("Map primary muscle", isOn: $mapped)
            if mapped { Picker("Primary muscle", selection: $muscle) { ForEach(Muscle.allCases) { Text($0.name).tag($0) } } }
            Toggle("Unilateral / per-side logging", isOn: $unilateral)
            Text("Unmapped exercises still appear in history but do not contribute to the recovery map.").font(.footnote)
        }.navigationTitle("Custom exercise").toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }; ToolbarItem(placement: .confirmationAction) { Button("Save") { save(Exercise(name: name.trimmingCharacters(in: .whitespacesAndNewlines), equipment: equipment, pattern: "Custom", kind: kind, primary: mapped ? [muscle] : [], unilateral: unilateral, custom: true)); dismiss() }.disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) } } }
    }
}
struct RoutineEditor: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) var dismiss
    @State var routine: Routine
    @State private var picker = false
    @State private var deleting = false
    var body: some View {
        NavigationStack { List {
            TextField("Routine name", text: $routine.name)
            Section("Exercises • drag to reorder") {
                ForEach($routine.exercises) { $item in
                    VStack(alignment: .leading, spacing: 10) {
                        Text(model.data.exercise(item.exerciseID)?.name ?? "Unknown").font(.headline)
                        Stepper("\(item.sets.count) sets", onIncrement: { item.sets.append(SetRecord()) }, onDecrement: { if item.sets.count > 1 { item.sets.removeLast() } })
                        Stepper("Rest: \(item.restSeconds)s", value: $item.restSeconds, in: 0...600, step: 15)
                        TextField("Superset group", text: $item.superset)
                        Stepper("Range starts at \(item.minReps)", value: $item.minReps, in: 1...item.maxReps)
                        Stepper("Range ends at \(item.maxReps)", value: $item.maxReps, in: item.minReps...100)
                        TextField("Progression increment (kg)", value: $item.incrementKG, format: .number).keyboardType(.decimalPad)
                        DisclosureGroup("Planned sets") {
                            ForEach($item.sets) { $set in
                                VStack(alignment: .leading) {
                                    if model.data.exercise(item.exerciseID)?.kind == .timed {
                                        TextField("Seconds", value: $set.seconds, format: .number).keyboardType(.numberPad)
                                    } else {
                                        Stepper("\(set.reps) reps", value: $set.reps, in: 1...100)
                                        TextField("Starting load (kg)", value: $set.kg, format: .number).keyboardType(.decimalPad)
                                    }
                                    Toggle("Warm-up", isOn: $set.warmup)
                                }
                            }
                        }
                    }
                }.onMove { routine.exercises.move(fromOffsets: $0, toOffset: $1) }.onDelete { routine.exercises.remove(atOffsets: $0) }
            }
            Button("Add exercise") { picker = true }
            if model.data.routines.contains(where: { $0.id == routine.id }) { Button("Delete routine", role: .destructive) { deleting = true } }
        }.navigationTitle("Edit routine").toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            ToolbarItem(placement: .confirmationAction) { Button("Save") { if model.edit({ data in if let i = data.routines.firstIndex(where: { $0.id == routine.id }) { data.routines[i] = routine } else { data.routines.append(routine) } }) { dismiss() } }.disabled(routine.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || routine.exercises.isEmpty) }
            ToolbarItem(placement: .bottomBar) { EditButton() }
        }.sheet(isPresented: $picker) { ExercisePicker { routine.exercises.append(SessionExercise(exerciseID: $0.id)) } }
        .confirmationDialog("Delete this routine?", isPresented: $deleting, titleVisibility: .visible) { Button("Delete", role: .destructive) { if model.edit({ $0.routines.removeAll { $0.id == routine.id } }) { dismiss() } } }
        }
    }
}
struct CustomLibraryView: View {
    @EnvironmentObject var model: AppModel
    @State private var selected: Exercise?
    @State private var deleting: Exercise?
    var body: some View {
        List {
            if !model.data.exercises.contains(where: \.custom) { Text("Create custom exercises from the workout exercise picker.").foregroundStyle(.secondary) }
            ForEach(model.data.exercises.filter(\.custom)) { exercise in
                HStack { Button(exercise.name) { selected = exercise }; Spacer(); Button(role: .destructive) { deleting = exercise } label: { Image(systemName: "trash").frame(width: 44, height: 44) }.accessibilityLabel("Delete \(exercise.name)") }
            }
        }.navigationTitle("Custom exercises")
            .sheet(item: $selected) { exercise in CustomDefinitionEditor(exercise: exercise) }
            .confirmationDialog("Delete this custom exercise? Referenced exercises must be kept for history.", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }), titleVisibility: .visible) {
                Button("Delete", role: .destructive) {
                    guard let deleting else { return }
                    let referenced = model.data.workouts.flatMap(\.exercises) + model.data.routines.flatMap(\.exercises) + (model.data.active?.exercises ?? [])
                    if referenced.contains(where: { $0.exerciseID == deleting.id }) { model.error = "This exercise is used by a workout or routine and cannot be deleted. Its history remains intact." }
                    else { model.edit { $0.exercises.removeAll { $0.id == deleting.id } } }
                    self.deleting = nil
                }
            }
    }
}
struct CustomDefinitionEditor: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) var dismiss
    @State var exercise: Exercise
    var body: some View {
        NavigationStack { Form {
            TextField("Name", text: $exercise.name)
            TextField("Technique notes", text: $exercise.cue, axis: .vertical)
            Section("Primary muscles") { ForEach(Muscle.allCases) { muscle in Toggle(muscle.name, isOn: Binding(get: { exercise.primary.contains(muscle) }, set: { value in if value { exercise.primary.append(muscle); exercise.secondary.removeAll { $0 == muscle } } else { exercise.primary.removeAll { $0 == muscle } } })) } }
            Section("Secondary muscles") { ForEach(Muscle.allCases.filter { !exercise.primary.contains($0) }) { muscle in Toggle(muscle.name, isOn: Binding(get: { exercise.secondary.contains(muscle) }, set: { value in if value { exercise.secondary.append(muscle) } else { exercise.secondary.removeAll { $0 == muscle } } })) } }
            Text("Changing muscle mappings recalculates historical estimates. Measurement type and equipment identity are kept stable; create a new variant to change them.").font(.footnote)
        }.navigationTitle("Edit custom exercise").toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            ToolbarItem(placement: .confirmationAction) { Button("Save") { if model.edit({ data in if let i = data.exercises.firstIndex(where: { $0.id == exercise.id }) { data.exercises[i] = exercise } }) { dismiss() } }.disabled(exercise.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) }
        } }
    }
}
