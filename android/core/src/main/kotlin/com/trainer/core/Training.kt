package com.trainer.core

import kotlin.math.*

data class RecoveryEstimate(val muscle: Muscle, val exposure: Double, val lastTrained: Double?,
    val missingEffort: Boolean, val lower: Double, val upper: Double) {
    val status get() = when { lastTrained == null -> "Unknown"; exposure < 1.5 -> "Low recent load"; exposure < 4 -> "Moderate recent load"; else -> "High recent load" }
}
object Recovery {
    const val modelVersion = "exposure-1.0"
    fun estimate(muscle: Muscle, data: TrainerData, at: Double = now()): RecoveryEstimate {
        var exposure = 0.0; var lower = 0.0; var upper = 0.0; var last: Double? = null; var missing = false
        for (w in data.workouts + listOfNotNull(data.active)) for (item in w.exercises) {
            val e = data.exercise(item.exerciseID) ?: continue
            val contribution = if (muscle in e.primary) 1.0 else if (muscle in e.secondary) 0.5 else 0.0
            if (contribution == 0.0) continue
            for (s in item.sets) {
                val date = s.completedAt ?: continue
                if (s.warmup || date > at) continue
                last = max(last ?: date, date); missing = missing || s.rir == null
                val effort = when { s.rir == null -> 1.0; s.rir <= 1 -> 1.2; s.rir >= 4 -> 0.8; else -> 1.0 }
                val halfLife = when { s.rir == null -> 30.0; s.rir <= 1 -> 36.0; s.rir >= 4 -> 24.0; else -> 30.0 }
                val age = (at - date) / 3600
                exposure += contribution * effort * 0.5.pow(age / halfLife)
                lower += contribution * effort * 0.5.pow(age / 18)
                upper += contribution * effort * 0.5.pow(age / 48)
            }
        }
        return RecoveryEstimate(muscle, exposure, last, missing, lower, upper)
    }
    fun weeklySets(muscle: Muscle, data: TrainerData, at: Double = now()): Pair<Int, Int> {
        var direct = 0; var indirect = 0
        for (item in data.workouts.flatMap { it.exercises }) {
            val e = data.exercise(item.exerciseID) ?: continue
            val n = item.sets.count { !it.warmup && it.completedAt?.let { date -> at - date in 0.0..<604800.0 } == true }
            if (muscle in e.primary) direct += n else if (muscle in e.secondary) indirect += n
        }
        return direct to indirect
    }
}
object Sessions {
    fun shift(workout: Workout, startedAt: Double): Workout {
        val delta = startedAt - workout.startedAt
        return workout.copy(startedAt = startedAt, finishedAt = workout.finishedAt?.plus(delta),
            exercises = workout.exercises.map { it.copy(sets = it.sets.map { it.copy(completedAt = it.completedAt?.plus(delta)) }) })
    }
    fun start(routine: Routine, data: TrainerData, at: Double = now()): Workout = routine.start(at).let { w ->
        w.copy(exercises = w.exercises.map { item ->
            val previous = data.previous(item.exerciseID)?.sets?.filter { it.completedAt != null }.orEmpty()
            item.copy(sets = item.sets.mapIndexed { index, s ->
                previous.getOrNull(index)?.let { s.copy(kg = it.kg, reps = it.reps, seconds = it.seconds) }
                    ?: if (data.exercise(item.exerciseID)?.kind == LoadKind.timed) s.copy(seconds = 30) else s
            })
        })
    }
    fun finish(data: TrainerData, at: Double = now()): TrainerData {
        val active = data.active ?: return data
        require(active.completedSets > 0) { "Complete a set before finishing, or discard the empty workout." }
        return data.copy(workouts = data.workouts + active.copy(finishedAt = at), active = null, restDeadline = null)
    }
    fun delete(id: String, data: TrainerData) = data.copy(workouts = data.workouts.filterNot { it.id == id }, deletedWorkoutIDs = data.deletedWorkoutIDs + id)
    fun toggle(item: SessionExercise, set: SetRecord, exercise: Exercise, at: Double = now()): SetRecord {
        if (set.completedAt != null) return set.copy(completedAt = null)
        require(if (exercise.kind == LoadKind.timed) (set.seconds ?: 0) > 0 else set.reps > 0) { "Enter a positive duration or repetition count." }
        require(exercise.kind !in listOf(LoadKind.weighted, LoadKind.assisted) || set.kg != null) { "Enter the load or assistance first." }
        return set.copy(completedAt = at)
    }
}
object Metrics {
    fun e1RM(set: SetRecord, exercise: Exercise): Double? {
        val kg = set.kg ?: return null
        if (exercise.kind != LoadKind.weighted || set.warmup || set.completedAt == null || kg <= 0 || set.reps !in 1..10) return null
        return if (set.reps == 1) kg else kg * (1 + set.reps / 30.0)
    }
    fun remaining(deadline: Double?, at: Double = now()) = max(0, ceil((deadline ?: at) - at).toInt())
}
object Guidance {
    fun substitutions(exercise: Exercise, data: TrainerData) = data.exercises.filter {
        exercise.pattern != "Custom" && it.id != exercise.id && it.pattern == exercise.pattern && it.equipment in data.preferences.equipment
    }
    fun proposal(item: SessionExercise, data: TrainerData, at: Double = now()): Double? {
        val e = data.exercise(item.exerciseID) ?: return null
        if (e.kind != LoadKind.weighted) return null
        val sets = data.previous(e.id)?.sets?.filter { !it.warmup && it.completedAt != null } ?: return null
        val n = item.sets.count { !it.warmup }; val load = sets.firstOrNull()?.kg ?: return null
        if (n == 0 || sets.size < n || sets.any { it.kg != load || it.reps < item.maxReps || (it.rir ?: -1.0) < 2 }) return null
        val checks = data.latestChecks(at)
        if ((e.primary + e.secondary).any { checks[it]?.restricted == true }) return null
        return load + item.incrementKG
    }
}
