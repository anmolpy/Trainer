import Foundation
public enum Sessions {
    public static func start(_ routine: Routine, data: TrainerData, at date: Date = .now) -> Workout {
        var workout = routine.start(at: date)
        for i in workout.exercises.indices {
            let id = workout.exercises[i].exerciseID
            let previous = data.previous(id)?.sets.filter { $0.completedAt != nil }
            for j in workout.exercises[i].sets.indices {
                if let previous, j < previous.count {
                    workout.exercises[i].sets[j].kg = previous[j].kg
                    workout.exercises[i].sets[j].reps = previous[j].reps
                    workout.exercises[i].sets[j].seconds = previous[j].seconds
                    // Effort belongs to the performed set; do not prefill it.
                } else if data.exercise(id)?.kind == .timed {
                    workout.exercises[i].sets[j].seconds = 30
                }
            }
        }
        return workout
    }
    public static func finish(_ data: inout TrainerData, at date: Date = .now) throws {
        guard var workout = data.active else { return } // idempotent finish
        guard workout.completedSets > 0 else { throw DataError.invalid("Complete a set before finishing, or discard this empty session.") }
        workout.finishedAt = date
        data.workouts.append(workout); data.active = nil; data.restDeadline = nil
    }
    public static func delete(_ id: UUID, data: inout TrainerData) {
        data.workouts.removeAll { $0.id == id }; data.deletedWorkoutIDs.insert(id)
    }
}
