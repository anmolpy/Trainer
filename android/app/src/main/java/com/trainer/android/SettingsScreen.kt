package com.trainer.android

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import androidx.core.content.ContextCompat
import com.trainer.core.*
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

@Composable fun SettingsScreen(state: AppState, model: TrainerModel) {
    val context = LocalContext.current; val scope = rememberCoroutineScope(); val data = state.data; val prefs = data.preferences
    var incoming by remember { mutableStateOf<TrainerData?>(null) }; var custom by remember { mutableStateOf(false) }
    var status by remember { mutableStateOf<String?>(null) }
    val exportJson = rememberLauncherForActivityResult(ActivityResultContracts.CreateDocument("application/json")) { uri ->
        if (uri != null) scope.launch { try {
            val bytes = model.export(false)
            withContext(Dispatchers.IO) { context.contentResolver.openOutputStream(uri, "wt")?.use { it.write(bytes) } ?: error("Cannot open destination.") }
            status = "JSON export saved."
        } catch (e: Exception) { model.error("Export failed: ${e.message}") } }
    }
    val exportCsv = rememberLauncherForActivityResult(ActivityResultContracts.CreateDocument("text/csv")) { uri ->
        if (uri != null) scope.launch { try {
            val bytes = model.export(true)
            withContext(Dispatchers.IO) { context.contentResolver.openOutputStream(uri, "wt")?.use { it.write(bytes) } ?: error("Cannot open destination.") }
            status = "CSV export saved."
        } catch (e: Exception) { model.error("Export failed: ${e.message}") } }
    }
    val import = rememberLauncherForActivityResult(ActivityResultContracts.OpenDocument()) { uri ->
        if (uri != null) scope.launch { try {
            incoming = withContext(Dispatchers.IO) {
                context.contentResolver.openInputStream(uri)?.use { stream ->
                    // Read at most limit + 1; reject large documents before allocating unbounded memory.
                    val output = java.io.ByteArrayOutputStream(); val buffer = ByteArray(8192)
                    while (true) { val count = stream.read(buffer); if (count < 0) break; require(output.size() + count <= 25_000_000) { "Backup exceeds 25 MB." }; output.write(buffer, 0, count) }
                    Backup.decode(output.toByteArray())
                } ?: error("Cannot open backup.")
            }
        } catch (e: Exception) { model.error("Import rejected: ${e.message}") } }
    }
    val permission = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        model.edit { it.copy(preferences = it.preferences.copy(notifications = granted)) }
        if (!granted) model.error("Notifications are off. The visible rest timer still works. Enable notifications in Android Settings if desired.")
    }
    Page {
        Panel { Heading("Local only"); Hint("Your training stays on this device. No account or connection is required. Export backups before uninstalling.") }
        status?.let { Text(it, color = MaterialTheme.colorScheme.secondary) }
        Panel {
            Heading("Preferences")
            Choice("Weight unit", WeightUnit.entries.map { it.name }, prefs.unit.name) { unit -> model.edit { it.copy(preferences = it.preferences.copy(unit = WeightUnit.valueOf(unit))) } }
            Choice("Body illustration", listOf("Broad", "Narrow"), prefs.illustration) { value -> model.edit { it.copy(preferences = it.preferences.copy(illustration = value)) } }
            Text("Available equipment")
            (listOf("Barbell", "Dumbbell", "Cable", "Machine", "Bodyweight") + data.exercises.map { it.equipment }).distinct().forEach { equipment ->
                Row { Checkbox(equipment in prefs.equipment, { selected -> model.edit { d -> d.copy(preferences = d.preferences.copy(equipment = if (selected) (d.preferences.equipment + equipment).distinct() else d.preferences.equipment - equipment)) } }); Text(equipment, Modifier.padding(top = 12.dp)) }
            }
            Row {
                Switch(prefs.notifications, { enabled ->
                    if (enabled && Build.VERSION.SDK_INT >= 33 && ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) permission.launch(Manifest.permission.POST_NOTIFICATIONS)
                    else model.edit { it.copy(preferences = it.preferences.copy(notifications = enabled)) }
                }); Text("Rest timer notifications", Modifier.padding(12.dp))
            }
            Hint("The visible timer uses a saved deadline. Android may delay background alerts while idle. Open Trainer after restarting the phone to reschedule a pending timer.")
        }
        Panel {
            Heading("Training plan")
            val plan = prefs.training ?: TrainingPlan()
            Choice("Goal", listOf("General fitness", "Strength", "Endurance"), plan.goal) { value -> model.edit { d -> d.copy(preferences = d.preferences.copy(training = (d.preferences.training ?: TrainingPlan()).copy(goal = value))) } }
            Choice("Session minutes", listOf(15, 20, 30, 45, 60, 75, 90, 120).map { it.toString() }, plan.minutes.toString()) { value -> model.edit { d -> d.copy(preferences = d.preferences.copy(training = (d.preferences.training ?: TrainingPlan()).copy(minutes = value.toInt()))) } }
            Counter("Sessions per week", plan.sessionsPerWeek, 1..7) { value -> model.edit { d -> d.copy(preferences = d.preferences.copy(training = (d.preferences.training ?: TrainingPlan()).copy(sessionsPerWeek = value))) } }
        }
        Panel {
            Heading("Exercise library")
            Hint("${data.exercises.size} exercises available offline")
            OutlinedButton(onClick = { custom = true }, enabled = !state.locked) { Text("Create custom exercise") }
        }
        Panel {
            Heading("Backups & export")
            Primary(if (state.locked) "Export original saved file" else "Export JSON backup") { exportJson.launch("trainer-backup.json") }
            OutlinedButton(onClick = { exportCsv.launch("trainer-history.csv") }, enabled = !state.locked) { Text("Export history as CSV") }
            OutlinedButton(onClick = { import.launch(arrayOf("application/json", "text/plain", "application/octet-stream")) }, enabled = !state.locked) { Text("Import JSON backup") }
            Hint("Compatible with Trainer iOS schema 1. A fresh installation restores preferences and records; an edited installation merges independent records and keeps local preferences. Conflicting IDs are rejected.")
        }
    }
    incoming?.let { backup -> Confirm("Import backup?", "${backup.workouts.size} workouts, ${backup.routines.size} routines, ${backup.exercises.size} exercises${if (backup.active != null) ", and an active workout" else ""}. ${if (data.hasUserEdits) "Merge independent records; conflicts leave local data unchanged." else "Restore this backup, including preferences."}", { incoming = null }) { model.restore(backup) } }
    if (custom) CustomExerciseSheet(model) { custom = false }
}

@Composable fun CustomExerciseSheet(model: TrainerModel, close: () -> Unit) {
    var name by remember { mutableStateOf("") }; var equipment by remember { mutableStateOf("Bodyweight") }; var kind by remember { mutableStateOf(LoadKind.bodyweight) }
    var primary by remember { mutableStateOf(setOf<Muscle>()) }; var secondary by remember { mutableStateOf(setOf<Muscle>()) }
    var cue by remember { mutableStateOf("") }; var unilateral by remember { mutableStateOf(false) }
    Sheet("Custom exercise", close) {
        OutlinedTextField(name, { name = it }, label = { Text("Name") }, modifier = Modifier.fillMaxWidth())
        Choice("Equipment", listOf("Barbell", "Dumbbell", "Cable", "Machine", "Bodyweight"), equipment) { equipment = it }
        Choice("Load type", LoadKind.entries.map { it.name }, kind.name) { kind = LoadKind.valueOf(it) }
        Muscle.entries.forEach { muscle ->
            Choice(muscle.title, listOf("None", "Primary", "Secondary"), if (muscle in primary) "Primary" else if (muscle in secondary) "Secondary" else "None") {
                primary = primary - muscle; secondary = secondary - muscle
                if (it == "Primary") primary = primary + muscle else if (it == "Secondary") secondary = secondary + muscle
            }
        }
        OutlinedTextField(cue, { cue = it }, label = { Text("Technique cue") }, modifier = Modifier.fillMaxWidth())
        Row { Checkbox(unilateral, { unilateral = it }); Text("Unilateral", Modifier.padding(top = 12.dp)) }
        Primary("Save exercise", name.isNotBlank() && name.length <= 200 && primary.isNotEmpty()) {
            model.edit { it.copy(exercises = it.exercises + Exercise(name = name.trim(), equipment = equipment, pattern = "Custom", kind = kind,
                primary = primary.toList(), secondary = secondary.toList(), cue = cue.ifBlank { "Use a controlled, comfortable range of motion." }, unilateral = unilateral, custom = true)) }; close()
        }
    }
}
