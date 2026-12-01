package com.trainer.android

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import com.trainer.core.*

@Composable fun WorkoutScreen(state: AppState, model: TrainerModel) {
    val data = state.data
    val active = data.active
    var confirm by remember { mutableStateOf<String?>(null) }
    var routine by remember { mutableStateOf<Routine?>(null) }
    Page {
        if (active == null) {
            Heading("Choose your session")
            SuggestionPanel(state.suggestion, data)
            Primary("Start suggested session", !state.locked && state.suggestion != null) { state.suggestion?.let(model::start) }
            OutlinedButton(onClick = { model.start(Workout()) }, enabled = !state.locked) { Text("Start empty workout") }
            data.workouts.maxByOrNull { it.startedAt }?.let { previous -> OutlinedButton(onClick = { model.start(previous.repeated()) }) { Text("Repeat ${previous.name}") } }
            Heading("Your routines")
            data.routines.forEach { r -> Panel {
                Text(r.name, style = MaterialTheme.typography.titleMedium); Hint("${r.exercises.size} exercises")
                Row { TextButton(onClick = { model.start(Sessions.start(r, data)) }) { Text("Start") }; TextButton(onClick = { routine = r }) { Text("Edit") } }
            } }
            OutlinedButton(onClick = { routine = Routine(name = "New routine", exercises = emptyList()) }) { Text("Create routine") }
        } else {
            RestTimer(data, model)
            WorkoutEditor(active, data, { action -> model.activeEdit(action) }, model::complete, model::error)
            Primary("Finish workout · ${active.completedSets} sets", !state.busy) { confirm = "finish" }
            TextButton(onClick = { confirm = "discard" }) { Text("Discard workout") }
        }
    }
    confirm?.let { action -> Confirm(if (action == "finish") "Finish workout?" else "Discard workout?",
        if (action == "finish") "Save completed sets to your history." else "The active workout and its sets will be removed.", { confirm = null }) {
        if (action == "finish") model.finish() else model.edit { it.copy(active = null, restDeadline = null) }
    } }
    routine?.let { r -> RoutineSheet(r, data, model) { routine = null } }
}

@Composable fun WorkoutEditor(workout: Workout, data: TrainerData, edit: ((Workout) -> Workout) -> Unit,
    complete: ((String, String) -> Unit)? = null, error: (String) -> Unit) {
    var add by remember { mutableStateOf(false) }; var replace by remember { mutableStateOf<SessionExercise?>(null) }
    var setEdit by remember { mutableStateOf<Pair<SessionExercise, SetRecord>?>(null) }
    var itemEdit by remember { mutableStateOf<SessionExercise?>(null) }; var metadata by remember { mutableStateOf(false) }
    Heading(workout.name)
    if (workout.notes.isNotBlank()) Hint(workout.notes)
    TextButton(onClick = { metadata = true }) { Text("Edit name & notes") }
    workout.exercises.forEachIndexed { index, item ->
        val exercise = data.exercise(item.exerciseID) ?: return@forEachIndexed
        Panel {
            Text(exercise.name, style = MaterialTheme.typography.titleMedium)
            Hint(exercise.cue)
            data.previous(exercise.id)?.let { previous -> Hint("Previous: " + previous.sets.filter { it.completedAt != null }.joinToString(" / ") { if (exercise.kind == LoadKind.timed) "${it.seconds}s" else "${number(it.kg?.let(data.preferences.unit::fromKG))} × ${it.reps}" }) }
            if (item.notes.isNotBlank() || item.superset.isNotBlank()) Hint("${item.notes} ${if (item.superset.isNotBlank()) "· Superset ${item.superset}" else ""}")
            Hint("Rest ${item.restSeconds}s · Range ${item.minReps}–${item.maxReps} reps")
            item.sets.forEachIndexed { i, set ->
                val evidence = workout.suggestion?.targets?.find { it.id == set.id }
                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                    OutlinedButton(onClick = { setEdit = item to set }, modifier = Modifier.weight(1f)) {
                        Text("${i + 1}${if (set.warmup) " W" else ""}  " +
                            (if (exercise.kind == LoadKind.timed) "${set.seconds ?: 0} sec" else "${number(set.kg?.let(data.preferences.unit::fromKG)).ifBlank { "—" }} ${data.preferences.unit} × ${set.reps}") +
                            (set.rir?.let { " · ${number(it)} RIR" } ?: "") + (if (exercise.unilateral) " · ${set.side}" else ""))
                    }
                    if (complete != null) TextButton(onClick = { complete(item.id, set.id) }) { Text(if (set.completedAt == null) "Log" else "Undo") }
                    else if (set.completedAt != null) Text("Saved", Modifier.padding(top = 16.dp), color = MaterialTheme.colorScheme.secondary)
                }
                if (evidence != null) Hint("Target ${evidence.target}${if (exercise.kind == LoadKind.timed) "s" else " reps"} · ${evidence.basis}" +
                    (if (set.completedAt != null) " · Actual ${if (exercise.kind == LoadKind.timed) set.seconds else set.reps}" else ""))
            }
            Row {
                TextButton(onClick = { edit { w -> w.copy(exercises = w.exercises.map { if (it.id == item.id) it.copy(sets = it.sets + SetRecord(seconds = if (exercise.kind == LoadKind.timed) 30 else null)) else it }) } }) { Text("Add set") }
                TextButton(onClick = { itemEdit = item }) { Text("Options") }
                TextButton(onClick = { replace = item }) { Text("Swap") }
            }
            Row {
                TextButton(onClick = { edit { w -> val items = w.exercises.toMutableList(); java.util.Collections.swap(items, index, index - 1); w.copy(exercises = items) } }, enabled = index > 0) { Text("Move up") }
                TextButton(onClick = { edit { w -> val items = w.exercises.toMutableList(); java.util.Collections.swap(items, index, index + 1); w.copy(exercises = items) } }, enabled = index < workout.exercises.lastIndex) { Text("Move down") }
            }
            if (complete != null) Guidance.proposal(item, data)?.let { load ->
                TextButton(onClick = { edit { w -> w.copy(exercises = w.exercises.map { if (it.id == item.id) it.copy(sets = it.sets.map { if (it.completedAt == null && !it.warmup) it.copy(kg = load, reps = item.minReps) else it }) else it }) } }) { Text("Apply progression: ${number(data.preferences.unit.fromKG(load))} ${data.preferences.unit}") }
                Hint("Previous working sets reached the upper rep target with at least 2 RIR. Apply only if your warm-up feels comfortable.")
            }
        }
    }
    OutlinedButton(onClick = { add = true }, modifier = Modifier.fillMaxWidth()) { Text("Add exercise") }
    if (add || replace != null) ExercisePicker(data, replace?.let { data.exercise(it.exerciseID) }, { add = false; replace = null }, error) { exercise ->
        val replacement = replace
        edit { w ->
            val previous = data.previous(exercise.id)
            val item = SessionExercise(exerciseID = exercise.id, restSeconds = previous?.restSeconds ?: 120,
                sets = previous?.sets?.map { it.copy(id = uid(), completedAt = null, rir = null) }
                    ?: if (exercise.kind == LoadKind.timed) listOf(SetRecord(reps = 0, seconds = 30)) else List(3) { SetRecord() })
            w.copy(exercises = if (replacement == null) w.exercises + item else w.exercises.map { if (it.id == replacement.id) item else it })
        }
        add = false; replace = null
    }
    setEdit?.let { (item, set) -> SetSheet(set, data.exercise(item.exerciseID)!!, data.preferences.unit, { setEdit = null }, error,
        save = { updated -> edit { w -> w.copy(exercises = w.exercises.map { if (it.id == item.id) it.copy(sets = it.sets.map { if (it.id == set.id) updated else it }) else it }) } },
        delete = { edit { w -> w.copy(exercises = w.exercises.map { if (it.id == item.id) it.copy(sets = it.sets.filterNot { it.id == set.id }) else it }) } }) }
    itemEdit?.let { item -> ItemSheet(item, { itemEdit = null }, error,
        save = { updated -> edit { w -> w.copy(exercises = w.exercises.map { if (it.id == item.id) updated else it }) } },
        delete = { edit { w -> w.copy(exercises = w.exercises.filterNot { it.id == item.id }) } }) }
    if (metadata) {
        var name by remember { mutableStateOf(workout.name) }; var notes by remember { mutableStateOf(workout.notes) }
        val dateFormat = remember { java.time.format.DateTimeFormatter.ofPattern("uuuu-MM-dd HH:mm").withResolverStyle(java.time.format.ResolverStyle.STRICT) }
        var start by remember { mutableStateOf(java.time.Instant.ofEpochMilli(unixMillis(workout.startedAt)).atZone(java.time.ZoneId.systemDefault()).format(dateFormat)) }
        Sheet("Session details", { metadata = false }) {
            OutlinedTextField(name, { name = it }, label = { Text("Name") }, modifier = Modifier.fillMaxWidth())
            OutlinedTextField(notes, { notes = it }, label = { Text("Notes") }, modifier = Modifier.fillMaxWidth())
            if (workout.finishedAt != null) {
                OutlinedTextField(start, { start = it }, label = { Text("Started (yyyy-MM-dd HH:mm)") }, modifier = Modifier.fillMaxWidth())
                Hint("Local time. Changing the start shifts the finish and completed-set times by the same interval.")
            }
            Primary("Save", name.isNotBlank()) {
                try {
                    val originalText = java.time.Instant.ofEpochMilli(unixMillis(workout.startedAt)).atZone(java.time.ZoneId.systemDefault()).format(dateFormat)
                    val changed = workout.finishedAt != null && start != originalText
                    val at = if (changed) java.time.LocalDateTime.parse(start, dateFormat).atZone(java.time.ZoneId.systemDefault()).toEpochSecond() - 978307200.0 else workout.startedAt
                    require(at <= now()) { "Start time cannot be in the future." }
                    edit { (if (changed) Sessions.shift(it, at) else it).copy(name = name.trim(), notes = notes) }; metadata = false
                } catch (e: Exception) { error(e.message ?: "Enter a valid local date and time.") }
            }
        }
    }
}

@Composable fun SetSheet(set: SetRecord, exercise: Exercise, unit: WeightUnit, close: () -> Unit, error: (String) -> Unit,
    save: (SetRecord) -> Unit, delete: () -> Unit) {
    var kg by remember { mutableStateOf(number(set.kg?.let(unit::fromKG))) }; var reps by remember { mutableStateOf(set.reps.toString()) }
    var seconds by remember { mutableStateOf(set.seconds?.toString() ?: "") }; var rir by remember { mutableStateOf(number(set.rir)) }
    var warmup by remember { mutableStateOf(set.warmup) }; var side by remember { mutableStateOf(set.side) }; var deleting by remember { mutableStateOf(false) }
    Sheet("Edit set", close) {
        if (exercise.kind != LoadKind.timed) {
            NumericField(if (exercise.kind == LoadKind.assisted) "Assistance ($unit)" else "Load ($unit)", kg) { kg = it }
            NumericField("Repetitions", reps) { reps = it }
        } else NumericField("Seconds", seconds) { seconds = it }
        NumericField("Reps in reserve (optional, 0–10)", rir) { rir = it }
        Row { Checkbox(warmup, { warmup = it }); Text("Warm-up set", Modifier.padding(top = 12.dp)) }
        if (exercise.unilateral) Choice("Side", listOf("Both", "Left", "Right"), side) { side = it }
        Primary("Save set") {
            val load = kg.toDoubleOrNull(); val effort = rir.toDoubleOrNull(); val repetitions = reps.toIntOrNull(); val duration = seconds.toIntOrNull()
            if ((kg.isNotBlank() && (load == null || !load.isFinite() || unit.toKG(load) !in 0.0..10000.0)) ||
                (rir.isNotBlank() && (effort == null || !effort.isFinite() || effort !in 0.0..10.0)) ||
                (exercise.kind != LoadKind.timed && (repetitions == null || repetitions !in 1..10000)) ||
                (exercise.kind == LoadKind.timed && (duration == null || duration !in 1..86400)) ||
                (set.completedAt != null && exercise.kind in listOf(LoadKind.weighted, LoadKind.assisted) && load == null)) error("Enter valid load, repetitions / seconds, and optional RIR (0–10).")
            else { save(set.copy(kg = load?.let(unit::toKG), reps = if (exercise.kind == LoadKind.timed) 0 else repetitions!!, seconds = duration, rir = effort, warmup = warmup, side = side)); close() }
        }
        TextButton(onClick = { deleting = true }) { Text("Delete set") }
    }
    if (deleting) Confirm("Delete set?", "Remove this set from the session.", { deleting = false }) { delete(); close() }
}

@Composable fun NumericField(label: String, value: String, change: (String) -> Unit) {
    OutlinedTextField(value, change, label = { Text(label) }, modifier = Modifier.fillMaxWidth(), singleLine = true, keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal))
}
@Composable fun ItemSheet(item: SessionExercise, close: () -> Unit, error: (String) -> Unit, save: (SessionExercise) -> Unit, delete: () -> Unit) {
    var rest by remember { mutableStateOf(item.restSeconds.toString()) }; var notes by remember { mutableStateOf(item.notes) }; var superset by remember { mutableStateOf(item.superset) }
    var min by remember { mutableStateOf(item.minReps.toString()) }; var max by remember { mutableStateOf(item.maxReps.toString()) }; var increment by remember { mutableStateOf(number(item.incrementKG)) }
    var deleting by remember { mutableStateOf(false) }
    Sheet("Exercise options", close) {
        NumericField("Rest seconds", rest) { rest = it }; NumericField("Minimum reps", min) { min = it }; NumericField("Maximum reps", max) { max = it }
        NumericField("Load increment (kg)", increment) { increment = it }
        OutlinedTextField(notes, { notes = it }, label = { Text("Notes") }, modifier = Modifier.fillMaxWidth())
        OutlinedTextField(superset, { superset = it }, label = { Text("Superset label") }, modifier = Modifier.fillMaxWidth())
        Primary("Save options") {
            val r = rest.toIntOrNull(); val lo = min.toIntOrNull(); val hi = max.toIntOrNull(); val step = increment.toDoubleOrNull()
            if (r == null || r !in 0..3600 || lo == null || lo !in 1..100 || hi == null || hi !in lo..100 || step == null || !step.isFinite() || step !in 0.1..100.0) error("Check rest, rep range and increment values.")
            else { save(item.copy(restSeconds = r, notes = notes, superset = superset, minReps = lo, maxReps = hi, incrementKG = step)); close() }
        }
        TextButton(onClick = { deleting = true }) { Text("Remove exercise") }
    }
    if (deleting) Confirm("Remove exercise?", "All sets for this exercise will be removed from this session.", { deleting = false }) { delete(); close() }
}

@Composable fun ExercisePicker(data: TrainerData, replacing: Exercise?, close: () -> Unit, error: (String) -> Unit, select: (Exercise) -> Unit) {
    var query by remember { mutableStateOf("") }; var equipment by remember { mutableStateOf("All") }; var muscle by remember { mutableStateOf("All") }
    Sheet(if (replacing == null) "Add exercise" else "Substitute ${replacing.name}", close) {
        if (replacing != null) Hint("Substitutions share the movement pattern. Replacing clears the old exercise's sets.")
        OutlinedTextField(query, { query = it }, label = { Text("Search exercises") }, modifier = Modifier.fillMaxWidth())
        Choice("Equipment", listOf("All") + data.exercises.map { it.equipment }.distinct(), equipment) { equipment = it }
        Choice("Muscle", listOf("All") + Muscle.entries.map { it.title }, muscle) { muscle = it }
        val all = if (replacing == null) data.exercises else Guidance.substitutions(replacing, data)
        val results = all.filter { it.name.contains(query, true) && (equipment == "All" || it.equipment == equipment) && (muscle == "All" || (it.primary + it.secondary).any { it.title == muscle }) }
        if (results.isEmpty()) Hint("No matching exercises. Custom exercises can be created in Settings.")
        results.forEach { e -> OutlinedButton(onClick = { select(e) }, modifier = Modifier.fillMaxWidth()) { Column { Text(e.name); Hint("${e.equipment} · ${e.primary.joinToString { it.title }}") } } }
    }
}

@Composable fun RoutineSheet(initial: Routine, data: TrainerData, model: TrainerModel, close: () -> Unit) {
    var draft by remember { mutableStateOf(Workout(name = initial.name, exercises = initial.exercises)) }; var deleting by remember { mutableStateOf(false) }
    Sheet("Edit routine", close) {
        WorkoutEditor(draft, data, { draft = it(draft) }, error = model::error)
        Primary("Save routine", draft.name.isNotBlank() && draft.exercises.isNotEmpty()) {
            val updated = initial.copy(name = draft.name, exercises = draft.exercises)
            model.edit { d -> d.copy(routines = if (d.routines.any { it.id == initial.id }) d.routines.map { if (it.id == initial.id) updated else it } else d.routines + updated) }; close()
        }
        if (data.routines.any { it.id == initial.id }) TextButton(onClick = { deleting = true }) { Text("Delete routine") }
    }
    if (deleting) Confirm("Delete routine?", "Workout history will be kept.", { deleting = false }) { model.edit { it.copy(routines = it.routines.filterNot { it.id == initial.id }) }; close() }
}
