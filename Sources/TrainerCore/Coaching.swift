import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public struct CoachPlan: Codable, Sendable {
    public var name: String
    public var explanation: String
    public var exercises: [CoachExercise]
    public func workout(data: TrainerData) throws -> Workout {
        let items = try exercises.map { item -> SessionExercise in
            guard let exercise = data.exercise(item.exercise_id), (1...5).contains(item.sets), (1...30).contains(item.reps), (30...600).contains(item.rest_seconds), item.kg.map({ $0.isFinite && (0...10000).contains($0) }) ?? true else { throw DataError.invalid("The suggested workout contains an invalid exercise or set.") }
            if exercise.kind == .timed && !(1...600).contains(item.seconds ?? 0) { throw DataError.invalid("Suggested duration is invalid.") }
            return SessionExercise(exerciseID: exercise.id, sets: (0..<item.sets).map { _ in SetRecord(kg: item.kg, reps: exercise.kind == .timed ? 0 : item.reps, seconds: item.seconds) }, restSeconds: item.rest_seconds)
        }
        return Workout(name: name, exercises: items)
    }
}
public struct CoachExercise: Codable, Sendable {
    public var exercise_id: UUID
    public var sets: Int
    public var reps: Int
    public var kg: Double?
    public var seconds: Int?
    public var rest_seconds: Int
    public var reason: String
}
public struct CoachPrediction: Codable, Sendable {
    public var exercise_id: UUID
    public var method: String
    public var samples: Int
    public var metric: String?
    public var predicted_seconds: Int?
    public var holdout_samples: Int?
    public var predicted_reps: Int
    public var kg: Double?
    public var mae: Double?
}
public struct CoachRecovery: Codable, Sendable {
    public var exposure: Double
    public var status: String
    public var restricted: Bool
}
public struct CoachSuggestion: Codable, Sendable {
    public var plan: CoachPlan
    public var predictions: [CoachPrediction]
    public var recovery: [String: CoachRecovery]?
}
public enum CoachHistory {
    public static func encode(_ data: TrainerData) throws -> Data {
        // An explicit payload prevents drafts, unrelated preferences and unfinished
        // sets from leaving the phone. ISO dates are independent of backup dates.
        let iso = ISO8601DateFormatter()
        let exercises: [[String: Any]] = data.exercises.map { e in
            ["id": e.id.uuidString, "name": e.name, "equipment": e.equipment, "kind": e.kind.rawValue, "primary": e.primary.map(\.rawValue), "secondary": e.secondary.map(\.rawValue)]
        }
        let workouts: [[String: Any]] = data.workouts.compactMap { w in
            guard let end = w.finishedAt else { return nil }
            let items: [[String: Any]] = w.exercises.map { item in
                let sets: [[String: Any]] = item.sets.compactMap { s in
                    guard let completed = s.completedAt else { return nil }
                    var value: [String: Any] = ["reps": s.reps, "warmup": s.warmup, "completed_at": iso.string(from: completed)]
                    if let kg = s.kg { value["kg"] = kg }
                    if let seconds = s.seconds { value["seconds"] = seconds }
                    if let rir = s.rir { value["rir"] = rir }
                    return value
                }
                return ["exercise_id": item.exerciseID.uuidString, "sets": sets]
            }
            return ["id": w.id.uuidString, "name": w.name, "started_at": iso.string(from: w.startedAt), "finished_at": iso.string(from: end), "exercises": items]
        }
        let checks: [[String: Any]] = data.checkIns.map { c in ["muscle": c.muscle.rawValue, "date": iso.string(from: c.date), "soreness": c.soreness, "readiness": c.readiness, "restricted": c.restricted] }
        return try JSONSerialization.data(withJSONObject: ["exercises": exercises, "workouts": workouts, "check_ins": checks, "equipment": data.preferences.equipment])
    }
}
