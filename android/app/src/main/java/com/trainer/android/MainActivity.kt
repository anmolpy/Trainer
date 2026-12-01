package com.trainer.android

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.SystemBarStyle
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ShowChart
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.compose.LocalLifecycleOwner
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import com.trainer.core.*
import kotlinx.coroutines.delay
import java.time.Instant
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.util.Locale

val CanvasColor = Color(0xFF0B1018)
val CardColor = Color(0xFF172131)
val Accent = Color(0xFFFF6B35)
val Muted = Color(0xFFAAB8C9)
fun number(value: Double?) = value?.let { String.format(Locale.US, "%.2f", it).trimEnd('0').trimEnd('.') } ?: ""
fun dateLabel(value: Double) = Instant.ofEpochMilli(unixMillis(value)).atZone(ZoneId.systemDefault()).format(DateTimeFormatter.ofPattern("MMM d, yyyy · HH:mm"))

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge(statusBarStyle = SystemBarStyle.dark(android.graphics.Color.TRANSPARENT),
            navigationBarStyle = SystemBarStyle.dark(android.graphics.Color.TRANSPARENT))
        setContent {
            MaterialTheme(colorScheme = darkColorScheme(primary = Accent, onPrimary = CanvasColor, background = CanvasColor,
                surface = CardColor, onSurface = Color(0xFFF5F7FA), onSurfaceVariant = Muted, secondary = Color(0xFF8BC9B7))) {
                TrainerApp()
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable fun TrainerApp(model: TrainerModel = viewModel()) {
    val state by model.state.collectAsStateWithLifecycle()
    var tab by rememberSaveable { mutableIntStateOf(0) }
    val lifecycle = LocalLifecycleOwner.current
    DisposableEffect(lifecycle) {
        val observer = LifecycleEventObserver { _, event -> if (event == Lifecycle.Event.ON_RESUME) model.refresh() }
        lifecycle.lifecycle.addObserver(observer)
        onDispose { lifecycle.lifecycle.removeObserver(observer) }
    }
    val labels = listOf("Today", "Workout", "History", "Settings")
    val icons = listOf(Icons.Default.AccessibilityNew, Icons.Default.FitnessCenter, Icons.AutoMirrored.Filled.ShowChart, Icons.Default.Tune)
    Scaffold(containerColor = CanvasColor,
        topBar = { TopAppBar(title = { Text(if (tab == 0) "Trainer" else labels[tab], fontWeight = FontWeight.Bold) },
            actions = { if (state.busy) CircularProgressIndicator(Modifier.size(22.dp), strokeWidth = 2.dp) },
            colors = TopAppBarDefaults.topAppBarColors(containerColor = CanvasColor)) },
        bottomBar = {
            Column {
                if (state.data.active != null && tab != 1) TextButton(onClick = { tab = 1 }, modifier = Modifier.fillMaxWidth()) { Text("Resume ${state.data.active!!.name} · ${state.data.active!!.completedSets} sets") }
                NavigationBar(containerColor = CanvasColor) { labels.forEachIndexed { i, label ->
                    NavigationBarItem(selected = tab == i, onClick = { tab = i }, icon = { Icon(icons[i], contentDescription = null) }, label = { Text(label) })
                } }
            }
        }) { padding ->
        Box(Modifier.padding(padding).consumeWindowInsets(padding).imePadding()) {
            if (state.loading) CircularProgressIndicator(Modifier.padding(32.dp))
            else when (tab) {
                0 -> TodayScreen(state, model) { tab = 1 }
                1 -> WorkoutScreen(state, model)
                2 -> HistoryScreen(state, model) { tab = 1 }
                3 -> SettingsScreen(state, model)
            }
        }
    }
    state.error?.let { message -> AlertDialog(onDismissRequest = { model.error(null) }, title = { Text("Trainer") }, text = { Text(message) }, confirmButton = { TextButton(onClick = { model.error(null) }) { Text("OK") } }) }
}

@Composable fun Page(content: @Composable ColumnScope.() -> Unit) {
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(16.dp), verticalArrangement = Arrangement.spacedBy(16.dp), content = content)
}
@Composable fun Panel(content: @Composable ColumnScope.() -> Unit) {
    Card(Modifier.fillMaxWidth(), colors = CardDefaults.cardColors(containerColor = CardColor)) {
        Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp), content = content)
    }
}
@Composable fun Heading(text: String) { Text(text, style = MaterialTheme.typography.titleLarge, fontWeight = FontWeight.Bold) }
@Composable fun Hint(text: String) { Text(text, style = MaterialTheme.typography.bodySmall, color = Muted) }
@Composable fun Primary(text: String, enabled: Boolean = true, onClick: () -> Unit) {
    Button(onClick, Modifier.fillMaxWidth().heightIn(min = 52.dp), enabled = enabled) { Text(text) }
}
@Composable fun Confirm(title: String, message: String, close: () -> Unit, action: () -> Unit) {
    AlertDialog(onDismissRequest = close, title = { Text(title) }, text = { Text(message) },
        confirmButton = { TextButton(onClick = { action(); close() }) { Text("Confirm") } }, dismissButton = { TextButton(onClick = close) { Text("Cancel") } })
}
@OptIn(ExperimentalMaterial3Api::class)
@Composable fun Sheet(title: String, close: () -> Unit, content: @Composable ColumnScope.() -> Unit) {
    ModalBottomSheet(onDismissRequest = close, sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true), containerColor = CanvasColor) {
        Column(Modifier.fillMaxWidth().verticalScroll(rememberScrollState()).imePadding().padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) { Text(title, Modifier.weight(1f), style = MaterialTheme.typography.titleLarge); TextButton(onClick = close) { Text("Done") } }
            content(); Spacer(Modifier.height(24.dp))
        }
    }
}
@Composable fun Choice(label: String, values: List<String>, selected: String, onSelect: (String) -> Unit) {
    var expanded by remember { mutableStateOf(false) }
    Box { OutlinedButton(onClick = { expanded = true }) { Text("$label: $selected") }
        DropdownMenu(expanded, { expanded = false }) { values.forEach { value -> DropdownMenuItem(text = { Text(value) }, onClick = { onSelect(value); expanded = false }) } }
    }
}
@Composable fun Counter(label: String, value: Int, range: IntRange, onChange: (Int) -> Unit) {
    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
        Text("$label: $value", Modifier.weight(1f).padding(top = 12.dp))
        TextButton(onClick = { onChange(value - 1) }, enabled = value > range.first) { Text("−") }
        TextButton(onClick = { onChange(value + 1) }, enabled = value < range.last) { Text("+") }
    }
}
@Composable fun RestTimer(data: TrainerData, model: TrainerModel) {
    val deadline = data.restDeadline ?: return
    var remaining by remember(deadline) { mutableIntStateOf(Metrics.remaining(deadline)) }
    LaunchedEffect(deadline) { while (true) { remaining = Metrics.remaining(deadline); delay(500) } }
    Panel {
        Heading(if (remaining > 0) "Rest · ${remaining / 60}:${(remaining % 60).toString().padStart(2, '0')}" else "Ready for your next set?")
        Row { TextButton(onClick = { model.edit { it.copy(restDeadline = maxOf(now(), deadline) + 30) } }) { Text("+30 sec") }
            TextButton(onClick = { model.edit { it.copy(restDeadline = null) } }) { Text("Dismiss") } }
    }
}
