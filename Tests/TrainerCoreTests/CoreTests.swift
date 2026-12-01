import XCTest
@testable import TrainerCore
final class CoreTests: XCTestCase {
    let now = Date(timeIntervalSince1970: 1_780_000_000)
    func fixture(rir: Double? = 2, warmup: Bool = false) -> TrainerData {
        var d = TrainerData(); var set = SetRecord(kg: 60, reps: 8, rir: rir, warmup: warmup); set.completedAt = now
        var w = Workout(name: "A", startedAt: now, exercises: [SessionExercise(exerciseID: Library.exercises[0].id, sets: [set])]); w.finishedAt = now.addingTimeInterval(60); d.workouts = [w]; return d
    }
    func testRepEditsPersistIndependentlyAcrossSetsAndResume() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = LocalStore(url: folder.appendingPathComponent("trainer.json"))
        var data = TrainerData()
        data.active = Workout(exercises: [
            SessionExercise(exerciseID: data.exercises[0].id),
            SessionExercise(exerciseID: data.exercises[1].id)
        ])
        let edited = try store.transaction(data) { next in
            next.active?.exercises[0].sets[0].reps = 12
            next.active?.exercises[0].sets[1].reps = 6
            next.active?.exercises[1].sets[2].reps = 15
        }
        let resumed = try store.load()
        XCTAssertEqual(resumed.active, edited.active)
        XCTAssertEqual(resumed.active?.exercises[0].sets.map(\.reps), [12, 6, 8])
        XCTAssertEqual(resumed.active?.exercises[1].sets.map(\.reps), [8, 8, 15])
    }
    func testCoachingPayloadExcludesDraftsAndUnfinishedSets() throws {
        var data = fixture()
        data.workouts[0].exercises[0].sets.append(SetRecord(kg: 80, reps: 12))
        data.active = Workout(name: "Private draft")
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: CoachHistory.encode(data)) as? [String: Any])
        XCTAssertNil(object["active"])
        XCTAssertNil(object["preferences"])
        let workouts = try XCTUnwrap(object["workouts"] as? [[String: Any]])
        let exercises = try XCTUnwrap(workouts[0]["exercises"] as? [[String: Any]])
        let sets = try XCTUnwrap(exercises[0]["sets"] as? [[String: Any]])
        XCTAssertEqual(sets.count, 1)
        XCTAssertEqual(sets[0]["reps"] as? Int, 8)
        XCTAssertNotNil(ISO8601DateFormatter().date(from: sets[0]["completed_at"] as? String ?? ""))
    }
    func testCoachingPlanStartsEditableUncompletedSetsAndRejectsUnknownIDs() throws {
        let data = TrainerData()
        let json = """
        {"name":"Suggested","explanation":"History","exercises":[{"exercise_id":"\(data.exercises[0].id)","sets":3,"reps":11,"kg":40,"rest_seconds":120,"reason":"Previous sets"}]}
        """
        let plan = try JSONDecoder().decode(CoachPlan.self, from: Data(json.utf8))
        let workout = try plan.workout(data: data)
        XCTAssertEqual(workout.exercises[0].sets.map(\.reps), [11,11,11])
        XCTAssertTrue(workout.exercises[0].sets.allSatisfy { $0.completedAt == nil })
        XCTAssertEqual(Set(workout.exercises[0].sets.map(\.id)).count, 3)
        var missing = data; missing.exercises = []
        XCTAssertThrowsError(try plan.workout(data: missing))
    }
    func testCoachSessionRefreshTimingAndRotatedPairPersistence() throws {
        let initial = Data("{\"access_token\":\"first\",\"refresh_token\":\"refresh-first\",\"expires_in\":3600}".utf8)
        let session = try CoachSession.decodeAuthResponse(initial, projectURL: "https://project.test", apiURL: "https://api.test", at: now)
        XCTAssertFalse(session.needsRefresh(at: now))
        XCTAssertFalse(session.needsRefresh(at: now.addingTimeInterval(3539)))
        XCTAssertTrue(session.needsRefresh(at: now.addingTimeInterval(3540)))
        XCTAssertTrue(session.matches(projectURL: "https://project.test", apiURL: "https://api.test"))
        XCTAssertFalse(session.matches(projectURL: "https://different.test", apiURL: "https://api.test"))
        XCTAssertFalse(session.matches(projectURL: "https://project.test", apiURL: "https://different.test"))
        let rotated = Data("{\"access_token\":\"second\",\"refresh_token\":\"refresh-second\",\"expires_at\":\(now.timeIntervalSince1970 + 7200)}".utf8)
        let next = try CoachSession.decodeAuthResponse(rotated, projectURL: session.projectURL, apiURL: session.apiURL, at: now)
        let persisted = try JSONDecoder().decode(CoachSession.self, from: JSONEncoder().encode(next))
        XCTAssertEqual(persisted.accessToken, "second")
        XCTAssertEqual(persisted.refreshToken, "refresh-second")
        XCTAssertEqual(persisted.expiresAt, now.addingTimeInterval(7200))
    }
    func testCoachSessionRejectsIncompleteAndExpiredResponses() throws {
        for text in [
            "{\"access_token\":\"a\",\"refresh_token\":\"\",\"expires_in\":3600}",
            "{\"access_token\":\"a\",\"refresh_token\":\"r\"}",
            "{\"access_token\":\"a\",\"refresh_token\":\"r\",\"expires_in\":-1}",
            "{\"access_token\":\"a\",\"refresh_token\":\"r\",\"expires_at\":1}"
        ] {
            XCTAssertThrowsError(try CoachSession.decodeAuthResponse(Data(text.utf8), projectURL: "https://project.test", apiURL: "https://api.test", at: now))
        }
    }
    func testColdStartIsUnknown() { XCTAssertEqual(Recovery.estimate(.chest, data: TrainerData(), at: now).status, "Unknown") }
    func testExposureMonotonicityAndSensitivity() {
        let d = fixture(); let first = Recovery.estimate(.chest, data: d, at: now); let later = Recovery.estimate(.chest, data: d, at: now.addingTimeInterval(86400))
        XCTAssertGreaterThan(first.exposure, later.exposure); XCTAssertTrue(later.sensitivity.contains(later.exposure))
        var more = d; var set = more.workouts[0].exercises[0].sets[0]; set.id = UUID(); more.workouts[0].exercises[0].sets.append(set)
        XCTAssertGreaterThan(Recovery.estimate(.chest, data: more, at: now).exposure, first.exposure)
        XCTAssertEqual(Recovery.estimate(.calves, data: d, at: now).status, "Unknown")
        XCTAssertEqual(Recovery.estimate(.triceps, data: d, at: now).exposure, first.exposure / 2)
    }
    func testWarmupsAndFutureEventsExcluded() {
        XCTAssertEqual(Recovery.estimate(.chest, data: fixture(warmup: true), at: now).status, "Unknown")
        XCTAssertEqual(Recovery.estimate(.chest, data: fixture(), at: now.addingTimeInterval(-1)).status, "Unknown")
    }
    func testMissingEffortStaysMissingAndFailureAddsExposure() {
        let missing = fixture(rir: nil)
        XCTAssertTrue(Recovery.estimate(.chest, data: missing, at: now).missingEffort)
        XCTAssertNil(missing.workouts[0].exercises[0].sets[0].rir)
        XCTAssertGreaterThan(Recovery.estimate(.chest, data: fixture(rir: 0), at: now).exposure, Recovery.estimate(.chest, data: fixture(rir: 4), at: now).exposure)
    }
    func testDeletionAndEditingRecompute() {
        var d = fixture(); d.workouts[0].exercises[0].sets[0].warmup = true
        XCTAssertEqual(Recovery.estimate(.chest, data: d, at: now).exposure, 0)
        d.workouts.removeAll(); XCTAssertNil(Recovery.estimate(.chest, data: d, at: now).lastTrained)
    }
    func testUnitSwitchNeverMutatesCanonicalLoad() {
        let d = fixture(); var switched = d
        for _ in 0..<100 { switched.preferences.unit = .lb; switched.preferences.unit = .kg }
        XCTAssertEqual(d.workouts, switched.workouts)
        XCTAssertEqual(WeightUnit.lb.toKG(WeightUnit.lb.fromKG(123.456)), 123.456, accuracy: 1e-10)
    }
    func testDeadlineSurvivesElapsedTime() {
        let end = now.addingTimeInterval(120)
        XCTAssertEqual(Metrics.remaining(deadline: end, now: now.addingTimeInterval(93)), 27)
        XCTAssertEqual(Metrics.remaining(deadline: end, now: now.addingTimeInterval(500)), 0)
    }
    func testStoreResumeAndFullBackupRestore() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = LocalStore(url: folder.appendingPathComponent("store.json"))
        var d = fixture(); d.active = d.workouts[0].repeated(at: now); d.active?.exercises[0].sets[0].completedAt = now; d.restDeadline = now.addingTimeInterval(90); d.checkIns = [CheckIn(muscle: .chest, soreness: 2, readiness: 3, restricted: true, date: now)]
        try store.save(d); XCTAssertEqual(try store.load(), d)
        let restored = try Backup.decode(Backup.encode(d)); XCTAssertEqual(restored, d)
        XCTAssertEqual(try Backup.merge(restored, into: d).workouts.count, 1)
    }
    func testFailedTransactionPreservesOriginalFile() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        let store = LocalStore(url: url); let d = fixture(); try store.save(d)
        XCTAssertThrowsError(try store.transaction(d) { $0.workouts[0].exercises[0].sets[0].kg = -.infinity })
        XCTAssertEqual(try store.load(), d)
    }
    func testCorruptAndNewerImportsRejected() throws {
        XCTAssertThrowsError(try Backup.decode(Data("{broken".utf8)))
        var d = fixture(); d.schemaVersion = 2; XCTAssertThrowsError(try Backup.validate(d))
        d = fixture(); d.workouts.append(d.workouts[0]); XCTAssertThrowsError(try Backup.validate(d))
        d = fixture(); d.workouts[0].exercises[0].exerciseID = UUID(); XCTAssertThrowsError(try Backup.validate(d))
    }
    func testStaleBackupAndDeleteConflictsDoNotOverwrite() throws {
        let old = fixture(); var newer = old; newer.workouts[0].notes = "Updated"
        XCTAssertThrowsError(try Backup.merge(old, into: newer)); XCTAssertEqual(newer.workouts[0].notes, "Updated")
        var deleted = old; deleted.deletedWorkoutIDs.insert(deleted.workouts.removeFirst().id)
        XCTAssertThrowsError(try Backup.merge(old, into: deleted))
    }
    func testRepeatResetsIDsCompletionAndPreservesLoad() {
        let original = fixture().workouts[0]; let repeated = original.repeated(at: now)
        XCTAssertNotEqual(repeated.id, original.id); XCTAssertNotEqual(repeated.exercises[0].id, original.exercises[0].id)
        XCTAssertNotEqual(repeated.exercises[0].sets[0].id, original.exercises[0].sets[0].id)
        XCTAssertNil(repeated.exercises[0].sets[0].completedAt); XCTAssertNil(repeated.finishedAt)
        XCTAssertEqual(repeated.exercises[0].sets[0].kg, 60)
    }
    func testPainRestrictionOverridesRoutineRanking() {
        var d = TrainerData(); d.checkIns = [CheckIn(muscle: .chest, soreness: 0, readiness: 5, restricted: true, date: now)]
        let choice = Guidance.recommendation(data: d, at: now)
        XCTAssertEqual(choice.routine?.name, "Full body B")
    }
    func testEMaxExcludesUnsupportedMeasures() {
        let d = fixture(); let set = d.workouts[0].exercises[0].sets[0]
        XCTAssertEqual(Metrics.e1RM(set, exercise: Library.exercises[0])!, 76, accuracy: 0.001)
        XCTAssertNil(Metrics.e1RM(set, exercise: Library.exercises[9]))
    }
    func testCSVQuotesAndFormulaSafety() {
        var d = fixture(); d.workouts[0].name = "=SUM(1,2)\""
        let csv = Backup.csv(d); XCTAssertTrue(csv.contains("\"'=SUM(1,2)\"\"\"")); XCTAssertTrue(csv.contains("kg,reps"))
    }
    func testAnatomyHasStableIdentitiesAndValidCommands() {
        for view in ["Front", "Side", "Back"] {
            let regions = Anatomy.regions(view: view)
            XCTAssertEqual(Set(regions.map(\.id)).count, regions.count)
            XCTAssertTrue(regions.contains { $0.muscle == .shoulders })
            for r in regions { XCTAssertTrue(r.path.hasPrefix("M ")); XCTAssertTrue(r.path.hasSuffix(" Z")) }
        }
    }
}
extension CoreTests {
    func testFinishIsIdempotentAndDraftSurvivesEmptyFinish() throws {
        var d = TrainerData(); d.active = Workout()
        XCTAssertThrowsError(try Sessions.finish(&d, at: now)); XCTAssertNotNil(d.active)
        d.active = fixture().workouts[0]; d.active?.finishedAt = nil
        try Sessions.finish(&d, at: now); try Sessions.finish(&d, at: now)
        XCTAssertEqual(d.workouts.count, 1); XCTAssertNil(d.active)
    }
    func testRoutineUsesPreviousLoadButNotEffort() {
        let d = fixture(); let routine = Routine(name: "Repeat", exercises: [SessionExercise(exerciseID: Library.exercises[0].id)])
        let started = Sessions.start(routine, data: d, at: now)
        XCTAssertEqual(started.exercises[0].sets.count, 3)
        XCTAssertEqual(started.exercises[0].sets[0].kg, 60)
        XCTAssertNil(started.exercises[0].sets[0].rir)
        XCTAssertNil(started.exercises[0].sets[0].completedAt)
    }
}
extension CoreTests {
    func testRestorationOfDraftAlsoRestoresDeadline() throws {
        var incoming = fixture(); incoming.active = incoming.workouts.removeFirst(); incoming.active?.finishedAt = nil; incoming.restDeadline = now.addingTimeInterval(120)
        let restored = try Backup.merge(incoming, into: TrainerData())
        XCTAssertEqual(restored.active, incoming.active); XCTAssertEqual(restored.restDeadline, incoming.restDeadline)
    }
    func testInvalidTimestampsRejectedBeforeTimerMath() {
        var d = TrainerData(); d.restDeadline = Date(timeIntervalSince1970: .infinity)
        XCTAssertThrowsError(try Backup.validate(d))
        d.restDeadline = Date(timeIntervalSince1970: 1e30); XCTAssertThrowsError(try Backup.validate(d))
    }
    func testExportPreservesSubsecondCompletionExactly() throws {
        var d = fixture(); d.workouts[0].exercises[0].sets[0].completedAt = now.addingTimeInterval(0.123456)
        let decoded = try Backup.decode(Backup.encode(d))
        XCTAssertEqual(decoded, d)
        XCTAssertNoThrow(try Backup.merge(decoded, into: d))
    }
    func testIndependentImportPreservesBothWorkouts() throws {
        let first = fixture(); var second = fixture(); second.workouts[0].name = "B"
        let merged = try Backup.merge(second, into: first)
        XCTAssertEqual(merged.workouts.count, 2)
        XCTAssertEqual(merged.routines.count, first.routines.count)
    }
}
extension CoreTests {
    func testProgressionUsesConfiguredRangeAndKnownEffort() {
        var d = fixture(); d.workouts[0].exercises[0].sets[0].reps = 10
        var item = SessionExercise(exerciseID: Library.exercises[0].id, sets: [SetRecord()]); item.maxReps = 10; item.incrementKG = 1.25
        XCTAssertEqual(Guidance.proposal(for: item, data: d, at: now).kg, 61.25)
        d.workouts[0].exercises[0].sets[0].rir = nil
        XCTAssertNil(Guidance.proposal(for: item, data: d, at: now).kg)
    }
    func testLatestCheckInCanClearEarlierRestriction() {
        var d = fixture(); d.workouts[0].exercises[0].sets[0].reps = 12
        let item = SessionExercise(exerciseID: Library.exercises[0].id, sets: [SetRecord()])
        d.checkIns = [CheckIn(muscle: .chest, soreness: 1, readiness: 2, restricted: true, date: now.addingTimeInterval(-60))]
        XCTAssertNil(Guidance.proposal(for: item, data: d, at: now).kg)
        d.checkIns.append(CheckIn(muscle: .chest, soreness: 0, readiness: 4, restricted: false, date: now))
        XCTAssertNotNil(Guidance.proposal(for: item, data: d, at: now).kg)
    }
    func testTrendMetricsRespectLoadSemantics() {
        var set = SetRecord(kg: 20, reps: 8, seconds: 45); set.completedAt = now
        XCTAssertEqual(TrendMetric.assistance.value(set, exercise: Library.exercises[9], unit: .kg), 20)
        XCTAssertEqual(TrendMetric.assistance.best([30,20,40]), 20)
        XCTAssertNil(TrendMetric.e1RM.value(set, exercise: Library.exercises[9], unit: .kg))
        XCTAssertEqual(TrendMetric.seconds.value(set, exercise: Library.exercises[24], unit: .kg), 45)
        XCTAssertNil(TrendMetric.reps.value(set, exercise: Library.exercises[24], unit: .kg))
    }
}
