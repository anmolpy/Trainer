package com.trainer.core

import kotlin.test.*

class CoreTest {
    @get:org.junit.Rule val temporary = org.junit.rules.TemporaryFolder()
    private val date = 800000000.0
    private val bench = Library.exercises.first()
    private fun finished(reps: Int = 8, rir: Double? = 2.0, at: Double = date, load: Double = 40.0): Workout = Workout(startedAt = at - 1800, finishedAt = at,
        exercises = listOf(SessionExercise(exerciseID = bench.id, sets = List(3) { SetRecord(kg = load, reps = reps, rir = rir, completedAt = at) })))

    @Test fun libraryAndStableIdentity() {
        assertEquals(26, Library.exercises.size); assertEquals(2, Library.routines.size)
        assertEquals("00000000-0000-4000-8000-000000000001", bench.id)
        Backup.validate(TrainerData())
    }
    @Test fun atomicStoreReplacesExistingDataAndPreservesItOnValidationFailure() {
        val store = LocalStore(java.io.File(temporary.newFolder(), "store.json"))
        val first = TrainerData(active = Workout())
        store.save(first); assertEquals(first, store.load())
        val second = TrainerData(workouts = listOf(finished()), hasUserEdits = true)
        store.save(second); assertEquals(second, LocalStore(store.file).load())
        assertFailsWith<IllegalArgumentException> { store.save(second.copy(schemaVersion = 2)) }
        assertEquals(second, store.load())
    }
    @Test fun corruptStoreIsNotReplacedOnReadAndOriginalBytesRemainAvailable() {
        val store = LocalStore(temporary.newFile())
        store.file.writeText("broken")
        assertFails { store.load() }
        assertEquals("broken", store.originalBytes().toString(Charsets.UTF_8))
    }
    @Test fun unknownIsNotRecovered() { assertEquals("Unknown", Recovery.estimate(Muscle.chest, TrainerData(), date).status) }
    @Test fun recoveryContributionsDecayAndExcludeWarmups() {
        val data = TrainerData(workouts = listOf(finished()))
        assertEquals(3.0, Recovery.estimate(Muscle.chest, data, date).exposure, 1e-9)
        assertEquals(1.5, Recovery.estimate(Muscle.triceps, data, date).exposure, 1e-9)
        assertEquals(1.5, Recovery.estimate(Muscle.chest, data, date + 30 * 3600).exposure, 1e-9)
        assertEquals(0.0, Recovery.estimate(Muscle.chest, data, date - 1).exposure)
        val warm = data.copy(workouts = data.workouts.map { w -> w.copy(exercises = w.exercises.map { it.copy(sets = it.sets.map { it.copy(warmup = true) }) }) })
        assertEquals("Unknown", Recovery.estimate(Muscle.chest, warm, date).status)
    }
    @Test fun weeklyVolumeExcludesDraftAndOldSets() {
        val data = TrainerData(workouts = listOf(finished(), finished(at = date - 604800)), active = finished().copy(id = uid(), finishedAt = null))
        assertEquals(3 to 0, Recovery.weeklySets(Muscle.chest, data, date))
        assertEquals(0 to 3, Recovery.weeklySets(Muscle.triceps, data, date))
    }
    @Test fun finishIsIdempotentAndRequiresSets() {
        assertFailsWith<IllegalArgumentException> { Sessions.finish(TrainerData(active = Workout()), date) }
        val data = Sessions.finish(TrainerData(active = finished().copy(finishedAt = null)), date)
        assertEquals(1, Sessions.finish(data, date).workouts.size); assertNull(data.active); assertNull(data.restDeadline)
    }
    @Test fun completionRequiresLoadOrTimeAndSupportsUndo() {
        val item = SessionExercise(exerciseID = bench.id)
        assertFailsWith<IllegalArgumentException> { Sessions.toggle(item, SetRecord(), bench, date) }
        val done = Sessions.toggle(item, SetRecord(kg = 20.0), bench, date)
        assertEquals(date, done.completedAt); assertNull(Sessions.toggle(item, done, bench, date).completedAt)
        assertFailsWith<IllegalArgumentException> { Sessions.toggle(item, SetRecord(), Library.exercises[24], date) }
    }
    @Test fun repeatClearsEffortAndCompletionAndChangesIDs() {
        val original = finished(); val next = original.repeated(date + 1)
        assertNotEquals(original.id, next.id); assertNull(next.finishedAt)
        next.exercises.flatMap { it.sets }.forEach { assertNull(it.rir); assertNull(it.completedAt); assertEquals(40.0, it.kg) }
    }
    @Test fun progressionRequiresRecordedEffortAndNoRestriction() {
        val item = SessionExercise(exerciseID = bench.id)
        val data = TrainerData(workouts = listOf(finished(reps = 12)))
        assertEquals(42.5, Guidance.proposal(item, data, date))
        assertNull(Guidance.proposal(item, data.copy(workouts = listOf(finished(reps = 12, rir = null))), date))
        assertNull(Guidance.proposal(item, data.copy(checkIns = listOf(CheckIn(date = date, muscle = Muscle.triceps, soreness = 0, readiness = 3, restricted = true))), date))
    }
    @Test fun backupRoundTripAndSwiftDateEpoch() {
        val data = TrainerData(workouts = listOf(finished()), active = Workout())
        assertEquals(data, Backup.decode(Backup.encode(data).toByteArray()))
        assertEquals(978307200000L, unixMillis(0.0))
        val swift = """{"schemaVersion":1,"hasUserEdits":false,"revision":"00000000-0000-4000-8000-000000000099","exercises":[],"routines":[],"workouts":[],"checkIns":[],"preferences":{"unit":"kg","equipment":[],"illustration":"Broad","notifications":false},"deletedWorkoutIDs":[],"restDeadline":0}"""
        assertEquals(0.0, Backup.decode(swift.toByteArray()).restDeadline)
    }
    @Test fun mergeRejectsConflictsAndTombstones() {
        val w = finished(); val local = TrainerData(workouts = listOf(w))
        assertEquals(1, Backup.merge(local, local).workouts.size)
        assertFailsWith<IllegalArgumentException> { Backup.merge(local.copy(workouts = listOf(w.copy(name = "Changed"))), local) }
        assertFailsWith<IllegalArgumentException> { Backup.merge(local, Sessions.delete(w.id, local)) }
        assertFailsWith<IllegalArgumentException> { Backup.merge(TrainerData(active = Workout()), TrainerData(active = Workout())) }
    }
    @Test fun validationRejectsBadSetsAndReferences() {
        assertFailsWith<IllegalArgumentException> { Backup.decode("{}".toByteArray()) }
        assertFailsWith<IllegalArgumentException> { Backup.validate(TrainerData(schemaVersion = 2)) }
        assertFailsWith<IllegalArgumentException> { Backup.validate(TrainerData(active = Workout(exercises = listOf(SessionExercise(exerciseID = uid()))))) }
        assertFailsWith<IllegalArgumentException> { Backup.validate(TrainerData(workouts = listOf(finished(load = Double.NaN)))) }
        assertFailsWith<IllegalArgumentException> { Backup.validate(TrainerData(exercises = listOf(bench, bench))) }
    }
    @Test fun csvProtectsSpreadsheetFormulas() {
        val text = Backup.csv(TrainerData(workouts = listOf(finished().copy(name = "=SUM(1,2)"))))
        assertTrue(text.contains("\"'=SUM(1,2)\"")); assertTrue(text.contains("workout_id,started_at"))
    }
    @Test fun timerUsesAbsoluteDeadline() {
        assertEquals(2, Metrics.remaining(date + 1.1, date)); assertEquals(0, Metrics.remaining(date - 1, date))
    }
    @Test fun backdatingShiftsFinishAndCompletedSetsTogether() {
        val original = finished(); val shifted = Sessions.shift(original, original.startedAt - 86400)
        assertEquals(original.finishedAt!! - 86400, shifted.finishedAt)
        assertEquals(original.exercises[0].sets[0].completedAt!! - 86400, shifted.exercises[0].sets[0].completedAt)
    }
    @Test fun metricsExcludeAssistanceAndWarmup() {
        val s = SetRecord(kg = 60.0, reps = 10, completedAt = date)
        assertEquals(80.0, Metrics.e1RM(s, bench)); assertNull(Metrics.e1RM(s, Library.exercises[9])); assertNull(Metrics.e1RM(s.copy(warmup = true), bench))
        assertEquals(1.0, WeightUnit.lb.toKG(WeightUnit.lb.fromKG(1.0)), 1e-9)
    }
    @Test fun suggestionRespectsEquipmentRestrictionsAndBudget() {
        assertNull(NextSessionPlanner.make(TrainerData(preferences = Preferences(equipment = emptyList())), date))
        val data = TrainerData(preferences = Preferences(training = TrainingPlan(minutes = 15)))
        val next = NextSessionPlanner.make(data, date)!!
        assertTrue(next.exercises.sumOf { it.sets.size * maxOf(60, it.restSeconds + 45) } <= 900)
        val restrictions = Muscle.entries.map { CheckIn(date = date, muscle = it, soreness = 0, readiness = 3, restricted = true) }
        assertNull(NextSessionPlanner.make(data.copy(checkIns = restrictions), date))
        assertNotNull(NextSessionPlanner.make(data.copy(checkIns = restrictions), date + 86401))
    }
    @Test fun suggestionRepeatsLastLoadAndDoesNotInventEffort() {
        val data = TrainerData(routines = listOf(Routine(name = "Bench", exercises = listOf(SessionExercise(exerciseID = bench.id)))), workouts = listOf(finished(reps = 11)))
        val w = NextSessionPlanner.make(data, date + 100)!!
        assertTrue(w.exercises[0].sets.all { it.kg == 40.0 && it.reps == 11 && it.rir == null && it.completedAt == null })
        assertTrue(w.suggestion!!.targets.all { it.basis == "Based on your last session" })
    }
    @Test fun chronologicalLearningOnlyActivatesAfterEvaluation() {
        val history = (0..11).map { finished(reps = 8 + it, at = date + it * 86400.0) }
        val data = TrainerData(routines = listOf(Routine(name = "Bench", exercises = listOf(SessionExercise(exerciseID = bench.id)))), workouts = history)
        val w = NextSessionPlanner.make(data, date + 12 * 86400)!!
        assertTrue(w.suggestion!!.targets.all { it.evaluatedSets >= 6 })
        assertTrue(w.suggestion.targets.all { it.basis == "Learned estimate" })
        assertTrue(w.exercises[0].sets.all { it.reps in 17..21 && it.kg == 40.0 })
        val future = data.copy(workouts = history + finished(reps = 100, at = date + 30 * 86400))
        assertEquals(w.suggestion.targets.map { it.target }, NextSessionPlanner.make(future, date + 12 * 86400)!!.suggestion!!.targets.map { it.target })
    }
    @Test fun originalAnatomyContainsEveryMuscleAndThreeViews() {
        assertEquals(Muscle.entries.toSet(), listOf("Front", "Side", "Back").flatMap { Anatomy.regions(it) }.mapNotNull { it.muscle }.toSet())
        assertTrue(Anatomy.regions("Side").last().id == "hand")
    }
}
