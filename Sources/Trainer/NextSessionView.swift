import SwiftUI
import TrainerCore

struct NextSessionCard: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        Card {
            Text("YOUR NEXT SESSION").font(.caption.bold()).foregroundStyle(Theme.orange)
            if let active = model.data.active {
                Text(active.name).font(.title2.bold())
                Text("Session in progress. Open Workout to continue logging.").font(.subheadline)
            } else if let next = model.nextSession {
                Text(next.workout.name).font(.title2.bold())
                Text(next.reason).font(.subheadline).foregroundStyle(Theme.muted)
                NavigationLink("Review suggested session") { NextSessionReview() }
            } else {
                Text("No routine fits your current equipment, restrictions and time budget. Edit your routines or training preferences.")
            }
        }
    }
}
struct NextSessionReview: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        List {
            if let next = model.nextSession {
                Section(next.workout.name) { Text(next.reason) }
                ForEach(next.workout.exercises) { item in
                    Section(model.data.exercise(item.exerciseID)?.name ?? "Exercise") {
                        ForEach(Array(item.sets.enumerated()), id: \.element.id) { index, set in
                            VStack(alignment: .leading, spacing: 5) {
                                Text("Set \(index+1): \(targetText(set, exercise: model.data.exercise(item.exerciseID), unit: model.data.preferences.unit))")
                                if let evidence = next.workout.suggestion?.targets.first(where: { $0.id == set.id }) {
                                    Text("\(evidence.basis) · \(evidence.samples) recorded working sets").font(.caption)
                                    if let learned = evidence.learnedMAE, let baseline = evidence.baselineMAE {
                                        Text(String(format: "Earlier-session testing: learned error %.1f, last-session error %.1f (%d sets). Lower is better.", learned,baseline,evidence.evaluatedSets)).font(.caption).foregroundStyle(Theme.muted)
                                    } else { Text("Not enough history to compare learned predictions yet.").font(.caption).foregroundStyle(Theme.muted) }
                                }
                            }
                        }
                    }
                }
                Section {
                    Text("Targets are editable after starting. Your original suggestion is saved with the workout for comparison with completed sets.")
                    Button("Start suggested session") { model.startSuggested() }.disabled(model.data.active != nil)
                    if model.data.active != nil { Text("Session started. Open the Workout tab to log your sets.") }
                }
            } else { Text("No suggestion is available. Check your routines and training preferences.") }
        }.navigationTitle("Suggested session")
    }
}
func targetText(_ set: SetRecord, exercise: Exercise?, unit: WeightUnit) -> String {
    if exercise?.kind == .timed { return "\(set.seconds ?? 0) seconds" }
    let load = set.kg.map { String(format:"%.1f %@",unit.fromKG($0),unit.rawValue) + (exercise?.kind == .assisted ? " assistance · " : " · ") } ?? ""
    return "\(load)\(set.reps) reps"
}

struct SuggestionResults: View {
    var workout: Workout
    var data: TrainerData
    var body: some View {
        if let record = workout.suggestion {
            Section("Suggested targets and results") {
                Text("Original suggestion: \(record.createdAt.formatted())").font(.caption)
                ForEach(record.targets) { target in
                    let set = workout.exercises.flatMap(\.sets).first { $0.id == target.id }
                    let timed = data.exercise(target.exerciseID)?.kind == .timed
                    VStack(alignment:.leading) {
                        Text(data.exercise(target.exerciseID)?.name ?? "Exercise").font(.headline)
                        Text("\(target.basis): \(target.target) \(timed ? "seconds" : "reps")" + (target.kg.map { String(format:" at %.1f %@",data.preferences.unit.fromKG($0),data.preferences.unit.rawValue) } ?? ""))
                        if let set {
                            Text("\(set.completedAt == nil ? "Edited target (not completed)" : "Completed"): \(targetText(set,exercise:data.exercise(target.exerciseID),unit:data.preferences.unit))")
                        } else { Text("Set removed from session") }
                    }.font(.caption)
                }
            }
        }
    }
}
