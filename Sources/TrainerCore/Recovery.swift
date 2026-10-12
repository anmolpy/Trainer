import Foundation
public struct RecoveryEstimate: Equatable, Sendable {
    public var muscle: Muscle
    public var exposure: Double
    public var lastTrained: Date?
    public var missingEffort: Bool
    public var sensitivity: ClosedRange<Double>
    public var status: String { lastTrained == nil ? "Unknown" : exposure < 1.5 ? "Low recent load" : exposure < 4 ? "Moderate recent load" : "High recent load" }
}
public enum Recovery {
    public static let modelVersion = "exposure-1.0"
    public static func estimate(_ muscle: Muscle, data: TrainerData, at now: Date = .now) -> RecoveryEstimate {
        var exposure = 0.0, lower = 0.0, upper = 0.0
        var last: Date?; var missing = false
        let sessions = data.workouts + (data.active.map { [$0] } ?? [])
        for workout in sessions {
            for item in workout.exercises {
                guard let exercise = data.exercise(item.exerciseID) else { continue }
                let contribution = exercise.primary.contains(muscle) ? 1.0 : exercise.secondary.contains(muscle) ? 0.5 : 0
                guard contribution > 0 else { continue }
                for set in item.sets where !set.warmup {
                    guard let date = set.completedAt, date <= now else { continue }
                    last = max(last ?? date, date); missing = missing || set.rir == nil
                    let effort = set.rir.map { $0 <= 1 ? 1.2 : $0 >= 4 ? 0.8 : 1.0 } ?? 1.0
                    let age = now.timeIntervalSince(date) / 3600
                    // Explicit engineering assumptions, not measured tissue recovery.
                    let halfLife = set.rir.map { $0 <= 1 ? 36.0 : $0 >= 4 ? 24.0 : 30.0 } ?? 30.0
                    exposure += contribution * effort * pow(0.5, age / halfLife)
                    lower += contribution * effort * pow(0.5, age / 18)
                    upper += contribution * effort * pow(0.5, age / 48)
                }
            }
        }
        return RecoveryEstimate(muscle: muscle, exposure: exposure, lastTrained: last, missingEffort: missing, sensitivity: lower...upper)
    }
    public static func weeklySets(_ muscle: Muscle, data: TrainerData, at now: Date = .now) -> (direct: Int, indirect: Int) {
        var direct = 0, indirect = 0
        for item in data.workouts.flatMap(\.exercises) {
            guard let exercise = data.exercise(item.exerciseID) else { continue }
            let count = item.sets.filter { !$0.warmup && $0.completedAt.map { $0 <= now && now.timeIntervalSince($0) < 7 * 86400 } == true }.count
            if exercise.primary.contains(muscle) { direct += count }
            else if exercise.secondary.contains(muscle) { indirect += count }
        }
        return (direct, indirect)
    }
}
public enum Guidance {
    public static func substitutions(for exercise: Exercise, data: TrainerData) -> [Exercise] {
        data.exercises.filter { exercise.pattern != "Custom" && $0.id != exercise.id && $0.pattern == exercise.pattern && data.preferences.equipment.contains($0.equipment) }
    }
    public static func recommendation(data: TrainerData, at now: Date = .now) -> (routine: Routine?, reason: String) {
        let recent = data.checkIns.filter { now.timeIntervalSince($0.date) >= 0 && now.timeIntervalSince($0.date) < 86400 }
        let latest = Dictionary(grouping: recent, by: \.muscle).compactMapValues { $0.max { $0.date < $1.date } }
        let eligible = data.routines.filter { routine in
            routine.exercises.allSatisfy { item in
                guard let e = data.exercise(item.exerciseID), data.preferences.equipment.contains(e.equipment) else { return false }
                return (e.primary + e.secondary).allSatisfy { latest[$0]?.restricted != true }
            }
        }
        let ranked = eligible.sorted { a, b in
            func score(_ routine: Routine) -> Double {
                routine.exercises.reduce(0) { total, item in
                    guard let e = data.exercise(item.exerciseID) else { return total }
                    return total + e.primary.reduce(0) { $0 + Recovery.estimate($1, data: data, at: now).exposure + Double(latest[$1]?.soreness ?? 0) }
                }
            }
            return score(a) < score(b)
        }
        guard let routine = ranked.first else { return (nil, "No routine fits your equipment and current movement restrictions. Choose or edit a session yourself.") }
        return (routine, data.workouts.isEmpty ? "A starting template, not a readiness verdict: there is no completed training history yet. Adjust it to your experience." : "Lowest recorded exposure among your available routines, with recent soreness considered and restricted regions excluded. Missing workouts and individual recovery remain unknown. You can choose any routine.")
    }
}
public enum Metrics {
    public static func e1RM(_ set: SetRecord, exercise: Exercise) -> Double? {
        guard exercise.kind == .weighted, !set.warmup, set.completedAt != nil, let kg = set.kg, kg > 0, (1...10).contains(set.reps) else { return nil }
        return set.reps == 1 ? kg : kg * (1 + Double(set.reps) / 30)
    }
    public static func remaining(deadline: Date?, now: Date = .now) -> Int { max(0, Int(ceil(deadline?.timeIntervalSince(now) ?? 0))) }
}
public struct ProgressionProposal: Equatable, Sendable {
    public var kg: Double?
    public var reason: String
}
extension Guidance {
    public static func proposal(for item: SessionExercise, data: TrainerData, at now: Date = .now) -> ProgressionProposal {
        guard let exercise = data.exercise(item.exerciseID), exercise.kind == .weighted, let previous = data.previous(exercise.id) else { return .init(kg: nil, reason: "Record a comparable weighted session first.") }
        let sets = previous.sets.filter { !$0.warmup && $0.completedAt != nil }
        let plannedCount = item.sets.filter { !$0.warmup }.count
        guard plannedCount > 0, sets.count >= plannedCount, let load = sets.first?.kg, sets.allSatisfy({ $0.kg == load && $0.reps >= item.maxReps && ($0.rir ?? -1) >= 2 }) else { return .init(kg: nil, reason: "Keep your chosen load. Increase only after all planned working sets reach \(item.maxReps) reps at the same load with at least 2 recorded RIR. Missing effort does not count as meeting this rule.") }
        let recent = data.checkIns.filter { now.timeIntervalSince($0.date) >= 0 && now.timeIntervalSince($0.date) < 86400 }
        let latest = Dictionary(grouping: recent, by: \.muscle).compactMapValues { $0.max { $0.date < $1.date } }
        let restricted = (exercise.primary + exercise.secondary).contains { latest[$0]?.restricted == true }

        guard !restricted else { return .init(kg: nil, reason: "A recent movement restriction is recorded. No load increase suggested.") }
        return .init(kg: load + item.incrementKG, reason: "All recorded working sets reached \(item.maxReps)+ reps with 2+ RIR at the same load. Consider your configured smallest increment, then return to \(item.minReps) reps. Apply only if your warm-up feels comfortable.")
    }
}
public enum TrendMetric: String, CaseIterable, Identifiable, Sendable {
    case e1RM = "Estimated 1RM", load = "Highest load", reps = "Most reps", seconds = "Longest hold", assistance = "Least assistance"
    public var id: String { rawValue }
    public func value(_ set: SetRecord, exercise: Exercise, unit: WeightUnit) -> Double? {
        guard set.completedAt != nil, !set.warmup else { return nil }
        switch self {
        case .e1RM: return Metrics.e1RM(set, exercise: exercise).map(unit.fromKG)
        case .load: return exercise.kind == .weighted || exercise.kind == .bodyweight ? set.kg.map(unit.fromKG) : nil
        case .reps: return exercise.kind != .timed ? Double(set.reps) : nil
        case .seconds: return exercise.kind == .timed ? set.seconds.map(Double.init) : nil
        case .assistance: return exercise.kind == .assisted ? set.kg.map(unit.fromKG) : nil
        }
    }
    public func best(_ values: [Double]) -> Double? { self == .assistance ? values.min() : values.max() }
}
