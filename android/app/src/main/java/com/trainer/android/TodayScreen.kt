package com.trainer.android

import android.graphics.Matrix
import android.graphics.Region
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asComposePath
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import androidx.core.graphics.PathParser
import com.trainer.core.*

fun recoveryColor(e: RecoveryEstimate) = when { e.lastTrained == null -> Color(0xFF47576E); e.exposure < 1.5 -> Color(0xFF66A19C); e.exposure < 4 -> Color(0xFFE09C52); else -> Accent }

@Composable fun TodayScreen(state: AppState, model: TrainerModel, openWorkout: () -> Unit) {
    var view by rememberSaveable { mutableStateOf("Front") }; var list by rememberSaveable { mutableStateOf(false) }
    var shading by rememberSaveable { mutableStateOf(true) }; var selected by remember { mutableStateOf<Muscle?>(null) }
    Page {
        Hint(dateLabel(now()).substringBefore(" ·")); Heading("Make room for stronger.")
        if (state.locked) Hint("Saved data is locked. Export the original file from Settings.")
        Panel {
            Heading("Your recovery"); Hint("Estimated from recorded training")
            Row { TextButton(onClick = { list = !list }) { Text(if (list) "Show body map" else "Show muscle list") }
                if (!list) TextButton(onClick = { shading = !shading }) { Text(if (shading) "Hide shading" else "Show shading") } }
            if (list) Muscle.entries.forEach { muscle ->
                TextButton(onClick = { selected = muscle }, modifier = Modifier.fillMaxWidth()) {
                    Text(muscle.title, Modifier.weight(1f)); Text(Recovery.estimate(muscle, state.data).status, style = MaterialTheme.typography.labelSmall)
                }
            } else {
                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceEvenly) { listOf("Front", "Side", "Back").forEach { v -> FilterChip(selected = v == view, onClick = { view = v }, label = { Text(v) }) } }
                BodyMap(view, state.data, shading) { selected = it }
                Hint("Tap a muscle to explore. All muscles are also available in the list.")
            }
            Hint("Gray: unknown · Teal: low · Amber: moderate · Orange: high")
        }
        SuggestionPanel(state.suggestion, state.data)
        Primary(if (state.data.active == null) "Start session" else "Resume workout", !state.locked && (state.suggestion != null || state.data.active != null)) {
            if (state.data.active == null) state.suggestion?.let(model::start); openWorkout()
        }
        Hint("Recovery estimates are not measurements of tissue repair. Your symptoms and performance provide context the log cannot capture.")
    }
    selected?.let { muscle -> MuscleSheet(muscle, state.data, model) { selected = null } }
}

@Composable fun BodyMap(view: String, data: TrainerData, shading: Boolean, select: (Muscle) -> Unit) {
    val narrow = data.preferences.illustration == "Narrow"
    val paths = remember(view, narrow) { Anatomy.regions(view).flatMap { r ->
        (if (r.mirrored) listOf(false, true) else listOf(false)).map { mirror ->
            val path = PathParser.createPathFromPathData(r.path)!!
            val transform = Matrix()
            if (mirror) transform.setScale(-1f, 1f, 100f, 220f)
            path.transform(transform)
            if (narrow) { transform.setScale(.84f, 1f, 100f, 220f); path.transform(transform) }
            r.muscle to path
        }
    } }
    Canvas(Modifier.fillMaxWidth().height(340.dp).semantics { contentDescription = "$view muscle map. Use Show muscle list for accessible selection." }
        .pointerInput(paths) {
            detectTapGestures { offset ->
                val scale = minOf(size.width / 200f, size.height / 440f); val x = (offset.x - (size.width - 200 * scale) / 2) / scale; val y = offset.y / scale
                paths.asReversed().firstOrNull { (muscle, path) -> muscle != null && Region().apply { setPath(path, Region(0, 0, 200, 440)) }.contains(x.toInt(), y.toInt()) }?.first?.let(select)
            }
        }) {
        val scale = minOf(size.width / 200f, size.height / 440f)
        paths.forEach { (muscle, path) ->
            val drawn = android.graphics.Path(path)
            drawn.transform(Matrix().apply { setScale(scale, scale); postTranslate((size.width - 200 * scale) / 2, 0f) })
            val color = if (muscle == null) Color(0xFF273345) else if (shading) recoveryColor(Recovery.estimate(muscle, data)) else Muted
            drawPath(drawn.asComposePath(), color); drawPath(drawn.asComposePath(), CanvasColor, style = Stroke(1.5f))
        }
    }
}

@Composable fun SuggestionPanel(workout: Workout?, data: TrainerData) {
    Panel {
        Heading("Your next session")
        if (workout == null) Hint("No routine fits your equipment, available time and current restrictions. Edit a routine or start an empty session.")
        else {
            Text(workout.name, style = MaterialTheme.typography.titleMedium)
            Hint(workout.suggestion?.reason ?: "Your routine")
            workout.exercises.forEach { item ->
                val e = data.exercise(item.exerciseID)
                Text("${e?.name} · ${item.sets.size} sets")
                item.sets.forEach { set ->
                    val evidence = workout.suggestion?.targets?.find { it.id == set.id }
                    Hint("${if (e?.kind == LoadKind.timed) "${set.seconds} sec" else "${set.reps} reps"}${set.kg?.let { " · ${number(data.preferences.unit.fromKG(it))} ${data.preferences.unit}" } ?: ""} · ${evidence?.basis ?: "Template"}")
                }
            }
        }
    }
}

@Composable fun MuscleSheet(muscle: Muscle, data: TrainerData, model: TrainerModel, close: () -> Unit) {
    var soreness by remember { mutableIntStateOf(0) }; var readiness by remember { mutableIntStateOf(3) }
    var restricted by remember { mutableStateOf(false) }; var sleep by remember { mutableStateOf("") }
    Sheet(muscle.title, close) {
        val estimate = Recovery.estimate(muscle, data); val volume = Recovery.weeklySets(muscle, data)
        Heading(estimate.status)
        Hint(estimate.lastTrained?.let { "Last recorded work: ${dateLabel(it)}" } ?: "No recorded working sets. Recovery is unknown.")
        Hint("Model ${Recovery.modelVersion}. Primary sets contribute 1 and secondary sets 0.5, decaying over time. These are engineering assumptions, not physiological measurements.")
        Hint("Sensitivity range: ${number(estimate.lower)}–${number(estimate.upper)}. ${if (estimate.missingEffort) "Some effort values are missing." else ""}")
        Text("Last 7 days: ${volume.first} direct / ${volume.second} indirect sets")
        data.checkIns.filter { it.muscle == muscle }.maxByOrNull { it.date }?.let {
            Hint("Latest report: ${dateLabel(it.date)} · soreness ${it.soreness}/4 · readiness ${it.readiness}/5${if (it.restricted) " · restricted" else ""}")
        }
        Counter("Soreness", soreness, 0..4) { soreness = it }; Counter("Readiness", readiness, 1..5) { readiness = it }
        OutlinedTextField(sleep, { sleep = it }, label = { Text("Sleep hours (optional)") }, modifier = Modifier.fillMaxWidth())
        Row { Checkbox(restricted, { restricted = it }); Text("Avoid this region due to pain or restriction", Modifier.padding(top = 12.dp)) }
        Primary("Save check-in") {
            val hours = sleep.toDoubleOrNull()
            if (sleep.isNotBlank() && (hours == null || !hours.isFinite() || hours !in 0.0..24.0)) model.error("Enter sleep hours between 0 and 24.")
            else { model.edit { it.copy(checkIns = it.checkIns + CheckIn(muscle = muscle, soreness = soreness, readiness = readiness, restricted = restricted, sleepHours = hours)) }; close() }
        }
        Hint("Self-reports stay separate from training history. Restrictions affect suggestions for 24 hours; renew them if still relevant.")
        Heading("Relevant exercises")
        data.exercises.filter { muscle in it.primary + it.secondary }.forEach { Text(it.name); Hint(it.cue) }
    }
}
