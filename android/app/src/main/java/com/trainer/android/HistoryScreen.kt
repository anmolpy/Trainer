package com.trainer.android

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.unit.dp
import com.trainer.core.*

@Composable fun HistoryScreen(state: AppState, model: TrainerModel, openWorkout: () -> Unit) {
    var selected by remember { mutableStateOf<String?>(null) }; var deleting by remember { mutableStateOf<String?>(null) }
    var exerciseID by remember { mutableStateOf(state.data.exercises.firstOrNull()?.id) }
    var metric by remember { mutableStateOf("Estimated 1RM") }
    val data = state.data
    Page {
        Heading("Your training, over time")
        Panel {
            Heading("Last 7 days")
            Muscle.entries.forEach { muscle -> val count = Recovery.weeklySets(muscle, data)
                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) { Text(muscle.title); Text("${count.first} direct · ${count.second} indirect", color = Muted) }
            }
        }
        Panel {
            Heading("Exercise trends")
            val e = data.exercise(exerciseID ?: "")
            Choice("Exercise", data.exercises.map { it.name }, e?.name ?: "None") { name -> exerciseID = data.exercises.find { it.name == name }?.id }
            Choice("Metric", listOf("Estimated 1RM", "Highest load", "Most reps", "Longest hold", "Least assistance"), metric) { metric = it }
            fun value(s: SetRecord): Double? {
                if (s.completedAt == null || s.warmup || e == null) return null
                return when (metric) {
                    "Estimated 1RM" -> Metrics.e1RM(s, e)?.let(data.preferences.unit::fromKG)
                    "Highest load" -> if (e.kind in listOf(LoadKind.weighted, LoadKind.bodyweight)) s.kg?.let(data.preferences.unit::fromKG) else null
                    "Most reps" -> if (e.kind != LoadKind.timed) s.reps.toDouble() else null
                    "Longest hold" -> if (e.kind == LoadKind.timed) s.seconds?.toDouble() else null
                    else -> if (e.kind == LoadKind.assisted) s.kg?.let(data.preferences.unit::fromKG) else null
                }
            }
            val points = data.workouts.sortedBy { it.startedAt }.mapNotNull { w ->
                val values = w.exercises.filter { it.exerciseID == exerciseID }.flatMap { it.sets }.mapNotNull(::value)
                (if (metric == "Least assistance") values.minOrNull() else values.maxOrNull())?.let { w.startedAt to it }
            }
            if (points.isEmpty()) Hint("Complete comparable working sets to see this trend.")
            else {
                val record = if (metric == "Least assistance") points.minOf { it.second } else points.maxOf { it.second }
                val unit = when (metric) { "Most reps" -> "reps"; "Longest hold" -> "sec"; else -> data.preferences.unit.name }
                Text("Record · ${number(record)} $unit", style = MaterialTheme.typography.titleLarge)
                Canvas(Modifier.fillMaxWidth().height(120.dp)) {
                    val min = points.minOf { it.second }; val range = (points.maxOf { it.second } - min).coerceAtLeast(1.0)
                    val firstDate = points.first().first; val dateRange = (points.last().first - firstDate).coerceAtLeast(1.0)
                    val offsets = points.map { Offset(8f + ((it.first - firstDate) / dateRange).toFloat() * (size.width - 16), size.height - 8 - ((it.second - min) / range).toFloat() * (size.height - 16)) }
                    offsets.zipWithNext().forEach { (a, b) -> drawLine(Accent, a, b, strokeWidth = 3f) }
                    offsets.forEach { drawCircle(Accent, 5f, it) }
                }
                points.takeLast(10).forEach { Hint("${dateLabel(it.first)} · ${number(it.second)} $unit") }
                if (metric == "Estimated 1RM") Hint("Epley estimate for weighted working sets of 1–10 reps. This is not a measured maximum.")
            }
        }
        Heading("Sessions")
        if (data.workouts.isEmpty()) Hint("Your finished workouts will appear here.")
        data.workouts.sortedByDescending { it.startedAt }.forEach { w -> Panel {
            Text(w.name, style = MaterialTheme.typography.titleMedium); Hint("${dateLabel(w.startedAt)} · ${w.completedSets} sets")
            Row { TextButton(onClick = { selected = w.id }) { Text("View / edit") }
                TextButton(onClick = { model.start(w.repeated()); openWorkout() }, enabled = data.active == null) { Text("Repeat") }
                TextButton(onClick = { deleting = w.id }) { Text("Delete") } }
        } }
    }
    selected?.let { id -> data.workouts.find { it.id == id }?.let { w ->
        Sheet("Workout history", { selected = null }) {
            Hint(dateLabel(w.startedAt))
            WorkoutEditor(w, data, { model.updateWorkout(id, it) }, complete = { itemID, setID ->
                model.updateWorkout(id) { current -> current.copy(exercises = current.exercises.map { item ->
                    if (item.id != itemID) item else item.copy(sets = item.sets.map { set ->
                        if (set.id != setID) set else Sessions.toggle(item, set, data.exercise(item.exerciseID)!!, current.startedAt)
                    })
                }) }
            }, error = model::error)
            w.suggestion?.targets?.filter { it.evaluatedSets > 0 }?.distinctBy { it.exerciseID }?.forEach { t ->
                Hint("${data.exercise(t.exerciseID)?.name}: learned MAE ${number(t.learnedMAE)}, baseline MAE ${number(t.baselineMAE)} on ${t.evaluatedSets} chronological evaluation sets.")
            }
            Primary("Save as routine") {
                model.edit { it.copy(routines = it.routines + Routine(name = w.name, exercises = w.repeated().exercises)) }; selected = null
            }
        }
    } }
    deleting?.let { id -> Confirm("Delete workout?", "This removes the workout and records its deletion for backup conflict checks.", { deleting = null }) { model.edit { Sessions.delete(id, it) } } }
}
