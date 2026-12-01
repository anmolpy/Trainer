package com.trainer.core

import kotlin.math.*

internal class LocalRidge private constructor(val means: DoubleArray, val scales: DoubleArray, val coefficients: DoubleArray) {
    fun predict(x: List<Double>) = coefficients[0] + x.indices.sumOf { coefficients[it + 1] * (x[it] - means[it]) / scales[it] }
    companion object {
        fun fit(x: List<List<Double>>, y: List<Double>): LocalRidge? {
            if (x.isEmpty() || x.size != y.size) return null
            val n = x[0].size
            val means = DoubleArray(n) { j -> x.map { it[j] }.average() }
            val scales = DoubleArray(n) { j -> max(1e-6, sqrt(x.map { (it[j] - means[j]).pow(2) }.average())) }
            val rows = x.map { row -> doubleArrayOf(1.0) + DoubleArray(n) { (row[it] - means[it]) / scales[it] } }
            val a = Array(n + 1) { DoubleArray(n + 2) }
            for (i in 0..n) {
                for (j in 0..n) a[i][j] = rows.sumOf { it[i] * it[j] } + if (i == j && i > 0) 10.0 else 0.0
                a[i][n + 1] = rows.indices.sumOf { rows[it][i] * y[it] }
            }
            for (i in 0..n) {
                val pivot = (i..n).maxBy { abs(a[it][i]) }; val swap = a[i]; a[i] = a[pivot]; a[pivot] = swap
                if (abs(a[i][i]) < 1e-9) return null
                val divisor = a[i][i]
                for (j in i..n + 1) a[i][j] /= divisor
                for (k in 0..n) if (k != i) { val factor = a[k][i]; for (j in i..n + 1) a[k][j] -= factor * a[i][j] }
            }
            return LocalRidge(means, scales, DoubleArray(n + 1) { a[it][n + 1] })
        }
    }
}
object NextSessionPlanner {
    private data class Sample(val workout: String, val x: List<Double>, val y: Double, val baseline: Double, val comparable: Boolean)
    private fun value(s: SetRecord, timed: Boolean) = (if (timed) s.seconds ?: 0 else s.reps).toDouble()
    private fun features(previous: List<SetRecord>, index: Int, kg: Double?, days: Double, workload: Int, timed: Boolean): List<Double> {
        val last = previous[min(index, previous.lastIndex)]
        return listOf(value(last, timed), previous.map { value(it, timed) }.average(), index.toDouble(), if (timed) 0.0 else kg ?: 0.0,
            days.coerceIn(0.0, 30.0), workload.toDouble(), last.rir ?: 0.0, if (last.rir == null) 0.0 else 1.0)
    }
    private fun bounded(prediction: Double, baseline: Double, timed: Boolean): Int {
        val margin = if (timed) 10 else 2
        return prediction.coerceIn(baseline - margin, baseline + margin).coerceIn(1.0, if (timed) 600.0 else 30.0).roundToInt()
    }
    fun make(data: TrainerData, at: Double = now()): Workout? {
        val settings = data.preferences.training ?: TrainingPlan(); val checks = data.latestChecks(at)
        val history = data.workouts.filter { it.finishedAt?.let { end -> end <= at } == true }.sortedBy { it.startedAt }
        val eligible = data.routines.filter { r -> r.exercises.any { it.sets.isNotEmpty() && max(60, it.restSeconds + 45) <= settings.minutes * 60 } && r.exercises.all { item ->
            data.exercise(item.exerciseID)?.let { e -> e.equipment in data.preferences.equipment && (e.primary + e.secondary).none { checks[it]?.restricted == true } } == true
        } }
        fun score(r: Routine): Double {
            val muscles = r.exercises.flatMap { data.exercise(it.exerciseID)?.primary.orEmpty() }.toSet()
            val exposure = muscles.sumOf { Recovery.estimate(it, data, at).exposure + (checks[it]?.soreness ?: 0) }
            val weekly = muscles.sumOf { Recovery.weeklySets(it, data, at).first }
            val last = history.lastOrNull { w -> w.exercises.map { it.exerciseID }.toSet() == r.exercises.map { it.exerciseID }.toSet() }
            val penalty = last?.let { max(0.0, 7.0 / settings.sessionsPerWeek - (at - it.startedAt) / 86400) } ?: 0.0
            return exposure / max(1, muscles.size) + weekly.toDouble() / max(1, muscles.size) * 0.1 + penalty
        }
        val routine = eligible.minWithOrNull(compareBy<Routine> { score(it) }.thenBy { it.id }) ?: return null
        var remaining = max(1, settings.minutes * 60)
        var workout = routine.start(at)
        workout = workout.copy(exercises = workout.exercises.mapNotNull { item ->
            val cost = max(60, item.restSeconds + 45); val count = min(item.sets.size, remaining / cost)
            if (count <= 0) null else { remaining -= count * cost; item.copy(sets = item.sets.take(count)) }
        })
        if (workout.exercises.isEmpty()) return null
        val evidence = mutableListOf<TargetEvidence>()
        workout = workout.copy(exercises = workout.exercises.map { item ->
            val exercise = data.exercise(item.exerciseID) ?: return@map item
            val timed = exercise.kind == LoadKind.timed
            val sessions = history.takeLast(60).mapNotNull { w ->
                val sets = w.exercises.filter { it.exerciseID == exercise.id }.flatMap { it.sets }.filter {
                    !it.warmup && it.completedAt?.let { date -> date in w.startedAt..(w.finishedAt ?: at) } == true && value(it, timed) > 0
                }
                if (sets.isEmpty()) null else w to sets
            }
            val samples = mutableListOf<Sample>()
            for (s in 1 until sessions.size) {
                val (w, sets) = sessions[s]
                val prior = sessions.take(s).lastOrNull { (it.first.finishedAt ?: at) < w.startedAt } ?: continue
                val workload = history.filter { (it.finishedAt ?: at) < w.startedAt && w.startedAt - it.startedAt < 604800 }.flatMap { it.exercises }.flatMap { it.sets }.count { !it.warmup && it.completedAt != null }
                sets.forEachIndexed { j, set ->
                    val last = prior.second[min(j, prior.second.lastIndex)]
                    samples += Sample(w.id, features(prior.second, j, set.kg, (w.startedAt - prior.first.startedAt) / 86400, workload, timed), value(set, timed), value(last, timed), timed || set.kg == last.kg)
                }
            }
            var learnedError = 0.0; var baselineError = 0.0; var evaluated = 0; val evaluatedWorkouts = mutableSetOf<String>()
            for (group in sessions.map { it.first.id }.takeLast(5)) {
                val boundary = samples.indexOfFirst { it.workout == group }; if (boundary < 0) continue
                val train = samples.take(boundary)
                if (train.size < 12 || train.map { it.workout }.toSet().size < 3) continue
                val model = LocalRidge.fit(train.map { it.x }, train.map { it.y - it.baseline }) ?: continue
                for (row in samples.filter { it.workout == group && it.comparable }) {
                    evaluatedWorkouts += group
                    learnedError += abs(bounded(row.baseline + model.predict(row.x), row.baseline, timed) - row.y)
                    baselineError += abs(row.baseline - row.y); evaluated++
                }
            }
            val model = if (evaluatedWorkouts.size >= 2 && evaluated >= 6 && learnedError < baselineError)
                LocalRidge.fit(samples.map { it.x }, samples.map { it.y - it.baseline }) else null
            val workload = history.filter { at - it.startedAt < 604800 }.flatMap { it.exercises }.flatMap { it.sets }.count { !it.warmup && it.completedAt != null }
            val previous = sessions.lastOrNull(); var workingIndex = 0
            item.copy(sets = item.sets.map setMap@ { set ->
                if (set.warmup) return@setMap set
                val index = workingIndex++; val prior = previous?.second?.let { it[min(index, it.lastIndex)] }
                val kg = if (timed) null else prior?.kg ?: set.kg
                var target = prior?.let { value(it, timed).toInt() } ?: if (timed) set.seconds ?: 30 else when (settings.goal) { "Strength" -> 6; "Endurance" -> 12; else -> set.reps }
                if (model != null && previous != null) target = bounded(target + model.predict(features(previous.second, index, kg, (at - previous.first.startedAt) / 86400, workload, timed)), target.toDouble(), timed)
                target = max(1, target)
                evidence += TargetEvidence(set.id, exercise.id, target, kg, if (model != null) "Learned estimate" else if (prior != null) "Based on your last session" else "Starting template",
                    sessions.sumOf { it.second.size }, if (evaluated > 0) learnedError / evaluated else null, if (evaluated > 0) baselineError / evaluated else null, evaluated)
                set.copy(kg = kg, reps = if (timed) 0 else target, seconds = if (timed) target else set.seconds, completedAt = null, rir = null)
            })
        })
        val reason = "${settings.goal} · up to ${settings.minutes} minutes · ${settings.sessionsPerWeek} sessions/week. Selected using equipment, workload, soreness and restrictions. Loads repeat recorded values; targets are editable estimates."
        return workout.copy(suggestion = SuggestionRecord(at, reason, evidence))
    }
}
