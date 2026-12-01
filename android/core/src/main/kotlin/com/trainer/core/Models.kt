package com.trainer.core

import kotlinx.serialization.Serializable
import java.util.UUID

fun uid(): String = UUID.randomUUID().toString().uppercase()
// Swift JSONEncoder's deferredToDate uses seconds since 2001-01-01, not Unix time.
fun now(): Double = System.currentTimeMillis() / 1000.0 - 978307200.0
fun unixMillis(date: Double): Long = ((date + 978307200.0) * 1000).toLong()

@Serializable enum class Muscle {
    chest, shoulders, biceps, triceps, forearms, abs, obliques, traps, lats, lowerBack, glutes, quads, hamstrings, calves;
    val title: String get() = if (this == lowerBack) "Lower back" else name.replaceFirstChar { it.uppercase() }
}
@Serializable enum class LoadKind { weighted, bodyweight, assisted, timed }
@Serializable enum class WeightUnit {
    kg, lb;
    fun fromKG(value: Double) = if (this == kg) value else value / 0.45359237
    fun toKG(value: Double) = if (this == kg) value else value * 0.45359237
}
@Serializable data class Exercise(
    val id: String = uid(), val name: String, val equipment: String, val pattern: String,
    val kind: LoadKind = LoadKind.weighted, val primary: List<Muscle>, val secondary: List<Muscle> = emptyList(),
    val cue: String = "Use a controlled, comfortable range of motion.", val unilateral: Boolean = false, val custom: Boolean = false
)
@Serializable data class SetRecord(
    val id: String = uid(), val kg: Double? = null, val reps: Int = 8, val seconds: Int? = null,
    val rir: Double? = null, val warmup: Boolean = false, val side: String = "Both", val completedAt: Double? = null
)
@Serializable data class SessionExercise(
    val id: String = uid(), val exerciseID: String, val sets: List<SetRecord> = List(3) { SetRecord() },
    val restSeconds: Int = 120, val minReps: Int = 8, val maxReps: Int = 12, val incrementKG: Double = 2.5,
    val notes: String = "", val superset: String = ""
)
@Serializable data class Workout(
    val suggestion: SuggestionRecord? = null, val id: String = uid(), val name: String = "Workout",
    val startedAt: Double = now(), val finishedAt: Double? = null, val exercises: List<SessionExercise> = emptyList(), val notes: String = ""
) {
    val completedSets get() = exercises.sumOf { item -> item.sets.count { it.completedAt != null } }
    fun repeated(at: Double = now()) = Workout(name = name, startedAt = at, exercises = exercises.map { item ->
        item.copy(id = uid(), sets = item.sets.map { it.copy(id = uid(), completedAt = null, rir = null) })
    })
}
@Serializable data class Routine(val id: String = uid(), val name: String, val exercises: List<SessionExercise>) {
    fun start(at: Double = now()) = Workout(name = name, exercises = exercises).repeated(at)
}
@Serializable data class CheckIn(val id: String = uid(), val date: Double = now(), val muscle: Muscle,
    val soreness: Int, val readiness: Int, val restricted: Boolean, val sleepHours: Double? = null)
@Serializable data class TrainingPlan(val goal: String = "General fitness", val minutes: Int = 45, val sessionsPerWeek: Int = 3)
@Serializable data class Preferences(
    val training: TrainingPlan? = null, val unit: WeightUnit = WeightUnit.kg,
    val equipment: List<String> = listOf("Barbell", "Dumbbell", "Cable", "Machine", "Bodyweight"),
    val illustration: String = "Broad", val notifications: Boolean = false
)
@Serializable data class TargetEvidence(val id: String, val exerciseID: String, val target: Int, val kg: Double? = null,
    val basis: String, val samples: Int, val learnedMAE: Double? = null, val baselineMAE: Double? = null, val evaluatedSets: Int)
@Serializable data class SuggestionRecord(val createdAt: Double, val reason: String, val targets: List<TargetEvidence>)
@Serializable data class TrainerData(
    val schemaVersion: Int = 1, val hasUserEdits: Boolean = false, val revision: String = uid(),
    val exercises: List<Exercise> = Library.exercises, val routines: List<Routine> = Library.routines,
    val workouts: List<Workout> = emptyList(), val active: Workout? = null, val checkIns: List<CheckIn> = emptyList(),
    val preferences: Preferences = Preferences(), val restDeadline: Double? = null, val deletedWorkoutIDs: Set<String> = emptySet()
) {
    fun exercise(id: String) = exercises.find { it.id == id }
    fun previous(id: String) = workouts.sortedByDescending { it.startedAt }.firstNotNullOfOrNull { w -> w.exercises.find { it.exerciseID == id } }
    fun latestChecks(at: Double) = checkIns.filter { at - it.date in 0.0..<86400.0 }.groupBy { it.muscle }.mapValues { (_, v) -> v.maxBy { it.date } }
}
