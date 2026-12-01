import Foundation
public enum DataError: Error, LocalizedError {
    case invalid(String), conflict(String)
    public var errorDescription: String? { switch self { case .invalid(let text), .conflict(let text): return text } }
}
public enum Backup {
    public static func encode(_ data: TrainerData) throws -> Data {
        try validate(data)
        let encoder = JSONEncoder(); encoder.outputFormatting = [.prettyPrinted, .sortedKeys]; encoder.dateEncodingStrategy = .deferredToDate
        return try encoder.encode(data)
    }
    public static func decode(_ bytes: Data) throws -> TrainerData {
        guard bytes.count <= 25_000_000 else { throw DataError.invalid("Backup exceeds the 25 MB import limit.") }
        let decoder = JSONDecoder(); decoder.dateDecodingStrategy = .deferredToDate
        let data = try decoder.decode(TrainerData.self, from: bytes); try validate(data); return data
    }
    public static func validate(_ data: TrainerData) throws {
        guard data.schemaVersion == 1 else { throw DataError.invalid("Unsupported backup schema. Update Trainer before importing.") }
        func unique<T: Hashable>(_ values: [T], _ name: String) throws { if Set(values).count != values.count { throw DataError.invalid("Duplicate \(name) IDs.") } }
        try unique(data.exercises.map(\.id), "exercise"); try unique(data.routines.map(\.id), "routine"); try unique(data.workouts.map(\.id), "workout"); try unique(data.checkIns.map(\.id), "check-in")
        func date(_ value: Date) throws {
            guard value.timeIntervalSince1970.isFinite, (0...4_102_444_800).contains(value.timeIntervalSince1970) else { throw DataError.invalid("Timestamp is outside the supported 1970–2100 range.") }
        }
        if let deadline = data.restDeadline { try date(deadline) }
        if let plan = data.preferences.training {
            guard ["General fitness", "Strength", "Endurance"].contains(plan.goal), (15...120).contains(plan.minutes), (1...7).contains(plan.sessionsPerWeek) else { throw DataError.invalid("Invalid training preferences.") }
        }
        let exerciseIDs = Set(data.exercises.map(\.id))
        for e in data.exercises { guard !e.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, e.name.count <= 200, Set(e.primary).isDisjoint(with: e.secondary) else { throw DataError.invalid("Invalid exercise definition.") } }
        func items(_ items: [SessionExercise]) throws {
            try unique(items.map(\.id), "session exercise")
            for item in items {
                guard exerciseIDs.contains(item.exerciseID), (0...3600).contains(item.restSeconds), (1...100).contains(item.minReps), (item.minReps...100).contains(item.maxReps), item.incrementKG.isFinite, (0.1...100).contains(item.incrementKG) else { throw DataError.invalid("Missing exercise or invalid rest target.") }
                try unique(item.sets.map(\.id), "set")
                for set in item.sets {
                    if let completed = set.completedAt { try date(completed) }
                    guard (0...10000).contains(set.reps), set.kg.map({ $0.isFinite && (0...10000).contains($0) }) ?? true, set.rir.map({ $0.isFinite && (0...10).contains($0) }) ?? true, set.seconds.map({ (0...86400).contains($0) }) ?? true else { throw DataError.invalid("Set values must be finite and within supported ranges.") }
                }
            }
        }
        for routine in data.routines { try items(routine.exercises) }
        for workout in data.workouts + (data.active.map { [$0] } ?? []) {
            try date(workout.startedAt)
            if let end = workout.finishedAt { try date(end); guard end >= workout.startedAt else { throw DataError.invalid("Workout ends before it starts.") } }
            try items(workout.exercises)
            if let suggestion = workout.suggestion {
                try date(suggestion.createdAt)
                try unique(suggestion.targets.map(\.id), "suggested set")
                for target in suggestion.targets {
                    guard exerciseIDs.contains(target.exerciseID), (1...10000).contains(target.target), target.samples >= 0, target.evaluatedSets >= 0,
                          target.kg.map({ $0.isFinite && (0...10000).contains($0) }) ?? true,
                          target.learnedMAE.map({ $0.isFinite && $0 >= 0 }) ?? true,
                          target.baselineMAE.map({ $0.isFinite && $0 >= 0 }) ?? true else { throw DataError.invalid("Invalid saved prediction.") }
                }
            }
        }
        guard data.workouts.allSatisfy({ $0.finishedAt != nil && !data.deletedWorkoutIDs.contains($0.id) }), data.active?.finishedAt == nil, !data.workouts.contains(where: { $0.id == data.active?.id }) else { throw DataError.invalid("Conflicting active, finished, or deleted workout state.") }
        for check in data.checkIns { try date(check.date); guard (0...4).contains(check.soreness), (1...5).contains(check.readiness), check.sleepHours.map({ $0.isFinite && (0...24).contains($0) }) ?? true else { throw DataError.invalid("Invalid check-in values.") } }
    }
    // Imports merge independent records. A differing existing ID requires user resolution;
    // timestamps alone never authorize overwriting local work.
    public static func merge(_ incoming: TrainerData, into local: TrainerData) throws -> TrainerData {
        try validate(incoming); try validate(local)
        var result = local
        func union<T: Identifiable & Equatable>(_ old: [T], _ new: [T]) throws -> [T] where T.ID: Hashable {
            var result = old
            for value in new {
                if let existing = result.first(where: { $0.id == value.id }) {
                    if existing != value { throw DataError.conflict("Backup contains a different version of an existing record. Local data was kept. Restore into an empty installation or retain both exports for resolution.") }
                } else { result.append(value) }
            }
            return result
        }
        let deleted = local.deletedWorkoutIDs.union(incoming.deletedWorkoutIDs)
        if incoming.workouts.contains(where: { local.deletedWorkoutIDs.contains($0.id) }) || local.workouts.contains(where: { incoming.deletedWorkoutIDs.contains($0.id) }) { throw DataError.conflict("Backup conflicts with a deleted workout. Nothing was replaced.") }
        result.exercises = try union(local.exercises, incoming.exercises)
        result.routines = try union(local.routines, incoming.routines)
        result.workouts = try union(local.workouts, incoming.workouts)
        result.checkIns = try union(local.checkIns, incoming.checkIns)
        if let active = incoming.active {
            if let current = local.active, current != active { throw DataError.conflict("Finish or export your current session before restoring a different active session.") }
            if local.active == nil { result.restDeadline = incoming.restDeadline }
            result.active = active
        }
        result.deletedWorkoutIDs = deleted; result.revision = UUID()
        try validate(result); return result
    }
    public static func csv(_ data: TrainerData) -> String {
        func cell(_ text: String) -> String {
            let safe = ["=", "+", "-", "@", "\t", "\r"].contains(where: { text.hasPrefix($0) }) ? "'" + text : text
            return "\"" + safe.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        let iso = ISO8601DateFormatter()
        var rows = ["workout_id,started_at,workout,exercise_id,exercise,kind,set_id,kg,reps,seconds,rir,warmup,side,completed_at"]
        for w in data.workouts { for item in w.exercises { for set in item.sets where set.completedAt != nil {
            let e = data.exercise(item.exerciseID)
            rows.append([w.id.uuidString,iso.string(from:w.startedAt),w.name,item.exerciseID.uuidString,e?.name ?? "Unknown",e?.kind.rawValue ?? "",set.id.uuidString,set.kg.map(String.init(describing:)) ?? "",String(set.reps),set.seconds.map(String.init) ?? "",set.rir.map(String.init(describing:)) ?? "",String(set.warmup),set.side,set.completedAt.map(iso.string) ?? ""].map(cell).joined(separator:","))
        } } }
        return rows.joined(separator:"\r\n")
    }
}
public final class LocalStore {
    public let url: URL
    public init(url: URL) { self.url = url }
    public func load() throws -> TrainerData {
        guard FileManager.default.fileExists(atPath: url.path) else { return TrainerData() }
        return try Backup.decode(Data(contentsOf: url))
    }
    public func save(_ data: TrainerData) throws {
        let bytes = try Backup.encode(data)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        #if os(iOS)
        try bytes.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        #else
        try bytes.write(to: url, options: .atomic)
        #endif
    }
    public func transaction(_ current: TrainerData, edit: (inout TrainerData) throws -> Void) throws -> TrainerData {
        var next = current; try edit(&next); next.revision = UUID(); try save(next); return next
    }
}
