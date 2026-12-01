package com.trainer.android

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.trainer.core.*
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext
import java.io.File

data class AppState(val data: TrainerData = TrainerData(), val suggestion: Workout? = null, val loading: Boolean = true,
    val locked: Boolean = false, val error: String? = null, val busy: Boolean = false)

class TrainerModel(application: Application) : AndroidViewModel(application) {
    private val store = LocalStore(File(application.filesDir, "trainer/store-v1.json"))
    private val mutex = Mutex()
    private val mutable = MutableStateFlow(AppState())
    val state = mutable.asStateFlow()
    init {
        viewModelScope.launch {
            try {
                val data = withContext(Dispatchers.IO) { store.load() }
                val suggestion = withContext(Dispatchers.Default) { NextSessionPlanner.make(data) }
                mutable.value = AppState(data, suggestion, loading = false)
                RestNotifications.schedule(application, data)
            } catch (e: Exception) { mutable.value = AppState(loading = false, locked = true, error = "Saved data could not be read. It has not been replaced. Export the original file. ${e.message}") }
        }
    }
    fun error(message: String?) { mutable.value = mutable.value.copy(error = message) }
    fun edit(action: (TrainerData) -> TrainerData) {
        viewModelScope.launch {
            mutex.withLock {
                if (mutable.value.locked || mutable.value.loading) { error("Storage is locked. Export the original file before recovery."); return@withLock }
                mutable.value = mutable.value.copy(busy = true)
                try {
                    val data = action(mutable.value.data).copy(hasUserEdits = true, revision = uid())
                    withContext(Dispatchers.IO) {
                        store.save(data)
                    }
                    val suggestion = if (data.active == null) withContext(Dispatchers.Default) { NextSessionPlanner.make(data) } else mutable.value.suggestion
                    mutable.value = mutable.value.copy(data = data, suggestion = suggestion, busy = false)
                    RestNotifications.schedule(getApplication(), data)
                } catch (e: Exception) { mutable.value = mutable.value.copy(busy = false, error = e.message ?: "Could not save changes.") }
            }
        }
    }
    fun refresh() {
        viewModelScope.launch { mutex.withLock {
            val snapshot = mutable.value
            if (!snapshot.loading && !snapshot.locked && snapshot.data.active == null) {
                val suggestion = withContext(Dispatchers.Default) { NextSessionPlanner.make(snapshot.data) }
                mutable.value = mutable.value.copy(suggestion = suggestion)
            }
        } }
    }
    fun start(workout: Workout) = edit { if (it.active == null) it.copy(active = workout.copy(startedAt = now())) else it }
    fun activeEdit(action: (Workout) -> Workout) = edit { d -> d.active?.let { d.copy(active = action(it)) } ?: d }
    fun updateWorkout(id: String, action: (Workout) -> Workout) = edit { d ->
        if (d.active?.id == id) d.copy(active = action(d.active!!)) else d.copy(workouts = d.workouts.map { if (it.id == id) action(it) else it })
    }
    fun complete(itemID: String, setID: String) = edit { data ->
        val w = data.active ?: return@edit data
        val item = w.exercises.first { it.id == itemID }; val set = item.sets.first { it.id == setID }
        val updated = Sessions.toggle(item, set, data.exercise(item.exerciseID)!!)
        data.copy(active = w.copy(exercises = w.exercises.map { if (it.id == itemID) it.copy(sets = it.sets.map { if (it.id == setID) updated else it }) else it }),
            restDeadline = if (updated.completedAt != null && item.restSeconds > 0) now() + item.restSeconds else null)
    }
    fun finish() = edit { Sessions.finish(it) }
    fun restore(incoming: TrainerData) = edit { if (!it.hasUserEdits) incoming else Backup.merge(incoming, it) }
    suspend fun export(csv: Boolean): ByteArray = mutex.withLock { withContext(Dispatchers.IO) {
        if (mutable.value.locked) { require(!csv) { "Only the original JSON file is available while storage is locked." }; store.originalBytes() }
        else (if (csv) Backup.csv(mutable.value.data) else Backup.encode(mutable.value.data)).toByteArray()
    } }
}
