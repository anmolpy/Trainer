import Foundation

public enum Muscle: String, Codable, CaseIterable, Identifiable, Sendable {
    case chest, shoulders, biceps, triceps, forearms, abs, obliques, traps, lats, lowerBack, glutes, quads, hamstrings, calves
    public var id: String { rawValue }
    public var name: String { self == .lowerBack ? "Lower back" : rawValue.capitalized }
}
public enum LoadKind: String, Codable, CaseIterable, Sendable { case weighted, bodyweight, assisted, timed }
public enum WeightUnit: String, Codable, CaseIterable, Sendable {
    case kg, lb
    public func fromKG(_ kg: Double) -> Double { self == .kg ? kg : kg / 0.45359237 }
    public func toKG(_ value: Double) -> Double { self == .kg ? value : value * 0.45359237 }
}
public struct Exercise: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var name: String
    public var equipment: String
    public var pattern: String
    public var kind: LoadKind
    public var primary: [Muscle]
    public var secondary: [Muscle]
    public var cue: String
    public var unilateral: Bool
    public var custom: Bool
    public init(id: UUID = UUID(), name: String, equipment: String, pattern: String, kind: LoadKind = .weighted, primary: [Muscle], secondary: [Muscle] = [], cue: String = "Use a controlled, comfortable range of motion.", unilateral: Bool = false, custom: Bool = false) {
        self.id = id; self.name = name; self.equipment = equipment; self.pattern = pattern; self.kind = kind; self.primary = primary; self.secondary = secondary; self.cue = cue; self.unilateral = unilateral; self.custom = custom
    }
}
public struct SetRecord: Codable, Identifiable, Equatable, Sendable {
    public var id = UUID()
    public var kg: Double?
    public var reps: Int
    public var seconds: Int?
    public var rir: Double?
    public var warmup: Bool
    public var side: String
    public var completedAt: Date?
    public init(kg: Double? = nil, reps: Int = 8, seconds: Int? = nil, rir: Double? = nil, warmup: Bool = false, side: String = "Both") {
        self.kg = kg; self.reps = reps; self.seconds = seconds; self.rir = rir; self.warmup = warmup; self.side = side
    }
}
public struct SessionExercise: Codable, Identifiable, Equatable, Sendable {
    public var id = UUID()
    public var exerciseID: UUID
    public var sets: [SetRecord]
    public var restSeconds: Int
    public var minReps = 8
    public var maxReps = 12
    public var incrementKG = 2.5
    public var notes = ""
    public var superset = ""
    public init(exerciseID: UUID, sets: [SetRecord] = [SetRecord(), SetRecord(), SetRecord()], restSeconds: Int = 120) {
        self.exerciseID = exerciseID; self.sets = sets; self.restSeconds = restSeconds
    }
}
public struct Workout: Codable, Identifiable, Equatable, Sendable {
    public var suggestion: SuggestionRecord?
    public var id = UUID()
    public var name: String
    public var startedAt: Date
    public var finishedAt: Date?
    public var exercises: [SessionExercise]
    public var notes = ""
    public init(name: String = "Workout", startedAt: Date = .now, exercises: [SessionExercise] = []) { self.name = name; self.startedAt = startedAt; self.exercises = exercises }
    public var completedSets: Int { exercises.flatMap(\.sets).filter { $0.completedAt != nil }.count }
    public func repeated(at date: Date = .now) -> Workout {
        var copy = Workout(name: name, startedAt: date)
        copy.exercises = exercises.map { item in
            var next = SessionExercise(exerciseID: item.exerciseID, restSeconds: item.restSeconds)
            next.notes = item.notes; next.superset = item.superset; next.minReps = item.minReps; next.maxReps = item.maxReps; next.incrementKG = item.incrementKG
            next.sets = item.sets.map { set in var value = set; value.id = UUID(); value.completedAt = nil; value.rir = nil; return value }
            return next
        }
        return copy
    }
}
public struct Routine: Codable, Identifiable, Equatable, Sendable {
    public var id = UUID()
    public var name: String
    public var exercises: [SessionExercise]
    public init(name: String, exercises: [SessionExercise]) { self.name = name; self.exercises = exercises }
    public func start(at date: Date = .now) -> Workout { Workout(name: name, exercises: exercises).repeated(at: date) }
}
public struct CheckIn: Codable, Identifiable, Equatable, Sendable {
    public var id = UUID()
    public var date: Date
    public var muscle: Muscle
    public var soreness: Int
    public var readiness: Int
    public var restricted: Bool
    public var sleepHours: Double?
    public init(muscle: Muscle, soreness: Int, readiness: Int, restricted: Bool, sleepHours: Double? = nil, date: Date = .now) { self.muscle = muscle; self.soreness = soreness; self.readiness = readiness; self.restricted = restricted; self.sleepHours = sleepHours; self.date = date }
}
public struct Preferences: Codable, Equatable, Sendable {
    public var training: TrainingPlan?
    public var unit: WeightUnit = .kg
    public var equipment = ["Barbell", "Dumbbell", "Cable", "Machine", "Bodyweight"]
    public var illustration = "Broad"
    public var notifications = false
    public init() {}
}
public struct TrainerData: Codable, Equatable, Sendable {
    public var schemaVersion = 1
    public var hasUserEdits = false
    public var revision = UUID()
    public var exercises: [Exercise] = Library.exercises
    public var routines: [Routine] = Library.routines
    public var workouts: [Workout] = []
    public var active: Workout?
    public var checkIns: [CheckIn] = []
    public var preferences = Preferences()
    public var restDeadline: Date?
    public var deletedWorkoutIDs: Set<UUID> = []
    public init() {}
    public func exercise(_ id: UUID) -> Exercise? { exercises.first { $0.id == id } }
    public func previous(_ exerciseID: UUID) -> SessionExercise? {
        workouts.sorted { $0.startedAt > $1.startedAt }.compactMap { $0.exercises.first { $0.exerciseID == exerciseID } }.first
    }
}
