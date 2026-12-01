package com.trainer.core

import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.jsonObject
import java.time.Instant

object Backup {
    val json = Json { prettyPrint = true; encodeDefaults = true; ignoreUnknownKeys = true; explicitNulls = false }
    fun encode(data: TrainerData): String {
        validate(data)
        return json.encodeToString(data).also { require(it.toByteArray().size <= 25_000_000) { "Data exceeds the 25 MB backup limit. Export history before adding more records." } }
    }
    fun decode(bytes: ByteArray): TrainerData {
        require(bytes.size <= 25_000_000) { "Backup exceeds the 25 MB import limit." }
        val text = bytes.toString(Charsets.UTF_8)
        val root = json.parseToJsonElement(text).jsonObject
        require(root.keys.containsAll(listOf("schemaVersion", "hasUserEdits", "revision", "exercises", "routines", "workouts", "checkIns", "preferences", "deletedWorkoutIDs"))) { "This is not a complete Trainer backup." }
        return json.decodeFromString<TrainerData>(text).also(::validate)
    }
    fun validate(data: TrainerData) {
        require(data.schemaVersion == 1) { "Unsupported backup schema." }
        fun unique(ids: List<String>) { require(ids.distinct().size == ids.size) { "Duplicate record IDs." }; ids.forEach { java.util.UUID.fromString(it) } }
        fun date(value: Double) { require(value.isFinite() && value + 978307200 in 0.0..4102444800.0) { "Timestamp outside 1970–2100." } }
        unique(data.exercises.map { it.id }); unique(data.routines.map { it.id }); unique(data.workouts.map { it.id }); unique(data.checkIns.map { it.id })
        data.restDeadline?.let(::date)
        data.preferences.training?.let { require(it.goal in listOf("General fitness", "Strength", "Endurance") && it.minutes in 15..120 && it.sessionsPerWeek in 1..7) { "Invalid training preferences." } }
        data.exercises.forEach { require(it.name.isNotBlank() && it.name.length <= 200 && it.primary.intersect(it.secondary.toSet()).isEmpty()) { "Invalid exercise definition." } }
        val ids = data.exercises.map { it.id }.toSet()
        fun items(items: List<SessionExercise>) {
            unique(items.map { it.id })
            items.forEach { item ->
                require(item.exerciseID in ids && item.restSeconds in 0..3600 && item.minReps in 1..100 && item.maxReps in item.minReps..100 && item.incrementKG.isFinite() && item.incrementKG in 0.1..100.0) { "Missing exercise or invalid rest / progression target." }
                unique(item.sets.map { it.id })
                item.sets.forEach { s ->
                    s.completedAt?.let(::date)
                    require(s.reps in 0..10000 && (s.kg == null || s.kg.isFinite() && s.kg in 0.0..10000.0) && (s.rir == null || s.rir.isFinite() && s.rir in 0.0..10.0) && (s.seconds == null || s.seconds in 0..86400)) { "Set values are outside supported ranges." }
                }
            }
        }
        data.routines.forEach { items(it.exercises) }
        (data.workouts + listOfNotNull(data.active)).forEach { w ->
            java.util.UUID.fromString(w.id); date(w.startedAt); w.finishedAt?.let { date(it); require(it >= w.startedAt) { "Workout ends before it starts." } }; items(w.exercises)
            w.suggestion?.let { s ->
                date(s.createdAt); unique(s.targets.map { it.id })
                s.targets.forEach { t -> require(t.exerciseID in ids && t.target in 1..10000 && t.samples >= 0 && t.evaluatedSets >= 0 && listOfNotNull(t.kg, t.learnedMAE, t.baselineMAE).all { it.isFinite() && it >= 0 }) { "Invalid prediction evidence." } }
            }
        }
        require(data.workouts.all { it.finishedAt != null && it.id !in data.deletedWorkoutIDs } && data.active?.finishedAt == null && data.workouts.none { it.id == data.active?.id }) { "Conflicting active, finished, or deleted workout state." }
        data.checkIns.forEach { date(it.date); require(it.soreness in 0..4 && it.readiness in 1..5 && (it.sleepHours == null || it.sleepHours.isFinite() && it.sleepHours in 0.0..24.0)) { "Invalid check-in." } }
    }
    fun merge(incoming: TrainerData, local: TrainerData): TrainerData {
        validate(incoming); validate(local)
        fun <T> union(old: List<T>, new: List<T>, id: (T) -> String): List<T> {
            val result = old.toMutableList()
            new.forEach { value ->
                val existing = result.find { id(it) == id(value) }
                require(existing == null || existing == value) { "Backup contains a different version of an existing record. Nothing was replaced. Keep both exports for resolution." }
                if (existing == null) result += value
            }
            return result
        }
        require(incoming.workouts.none { it.id in local.deletedWorkoutIDs } && local.workouts.none { it.id in incoming.deletedWorkoutIDs }) { "Backup conflicts with a deleted workout." }
        require(incoming.active == null || local.active == null || incoming.active == local.active) { "Finish or export the current session before restoring a different active session." }
        return local.copy(exercises = union(local.exercises, incoming.exercises) { it.id }, routines = union(local.routines, incoming.routines) { it.id },
            workouts = union(local.workouts, incoming.workouts) { it.id }, checkIns = union(local.checkIns, incoming.checkIns) { it.id },
            active = incoming.active ?: local.active, restDeadline = if (local.active == null && incoming.active != null) incoming.restDeadline else local.restDeadline,
            deletedWorkoutIDs = local.deletedWorkoutIDs + incoming.deletedWorkoutIDs, revision = uid()).also(::validate)
    }
    fun csv(data: TrainerData): String {
        fun cell(value: Any?): String {
            var text = value?.toString() ?: ""
            if (text.firstOrNull() in listOf('=', '+', '-', '@', '\t', '\r')) text = "'$text"
            return "\"${text.replace("\"", "\"\"")}\""
        }
        fun iso(date: Double) = Instant.ofEpochMilli(unixMillis(date)).toString()
        val rows = mutableListOf("workout_id,started_at,workout,exercise_id,exercise,kind,set_id,kg,reps,seconds,rir,warmup,side,completed_at")
        data.workouts.forEach { w -> w.exercises.forEach { item -> item.sets.filter { it.completedAt != null }.forEach { s ->
            val e = data.exercise(item.exerciseID)
            rows += listOf(w.id, iso(w.startedAt), w.name, item.exerciseID, e?.name, e?.kind?.name, s.id, s.kg, s.reps, s.seconds, s.rir, s.warmup, s.side, iso(s.completedAt!!)).joinToString(",", transform = ::cell)
        } } }
        return rows.joinToString("\r\n")
    }
}
