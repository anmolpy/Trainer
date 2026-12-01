package com.trainer.android

import androidx.compose.ui.test.*
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.semantics.SemanticsActions
import androidx.lifecycle.ViewModelProvider
import com.trainer.core.*
import org.junit.Assert.*
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
class WorkoutFlowTest {
    @get:Rule val compose = createAndroidComposeRule<MainActivity>()
    private val model get() = ViewModelProvider(compose.activity)[TrainerModel::class.java]
    private fun saved(condition: (TrainerData) -> Boolean) {
        try {
            compose.waitUntil(15000) { model.state.value.error != null || (!model.state.value.loading && !model.state.value.busy && condition(model.state.value.data)) }
        } catch (e: Exception) {
            println("State at timeout: ${model.state.value}")
            println(compose.onRoot(useUnmergedTree = true).printToString())
            throw e
        }
        assertNull(model.state.value.error)
    }
    @Test fun logUndoFinishAndReloadOfflineWorkout() {
        saved { true }
        compose.onNodeWithText("Make room for stronger.").assertIsDisplayed()
        compose.onNodeWithText("Workout", useUnmergedTree = false).performClick()
        compose.onNodeWithText("Start empty workout").performScrollTo().performClick()
        saved { it.active != null }
        compose.onNodeWithText("Add exercise").performScrollTo().performClick()
        // Invoke the accessibility action: Robolectric does not faithfully route touch into Dialog windows.
        compose.onNodeWithText("Bench press", substring = false).performScrollTo().performSemanticsAction(SemanticsActions.OnClick) { it() }
        saved { it.active?.exercises?.size == 1 }
        compose.onAllNodes(hasText("— kg × 8", substring = true))[0].performScrollTo().performClick()
        compose.onNodeWithText("Load (kg)").performTextInput("40")
        compose.onNodeWithText("Save set").performScrollTo().performSemanticsAction(SemanticsActions.OnClick) { it() }
        saved { it.active?.exercises?.first()?.sets?.first()?.kg == 40.0 }
        compose.onAllNodesWithText("Log")[0].performScrollTo().performClick()
        saved { it.active?.completedSets == 1 }
        compose.onNodeWithText("Undo").performScrollTo().performClick()
        saved { it.active?.completedSets == 0 }
        compose.onAllNodesWithText("Log")[0].performScrollTo().performClick()
        saved { it.active?.completedSets == 1 }
        compose.onNodeWithText("Finish workout · 1 sets").performScrollTo().performClick()
        compose.onNodeWithText("Confirm").performClick()
        saved { it.active == null && it.workouts.size == 1 }
        assertEquals(40.0, model.state.value.data.workouts[0].exercises[0].sets[0].kg!!, 0.0)
        val file = java.io.File(compose.activity.filesDir, "trainer/store-v1.json")
        val restored = Backup.decode(file.readBytes())
        assertEquals(model.state.value.data, restored)
        assertNull(restored.restDeadline)
        compose.onNodeWithText("History").performClick()
        compose.onNodeWithText("Your training, over time").assertIsDisplayed()
    }
}
