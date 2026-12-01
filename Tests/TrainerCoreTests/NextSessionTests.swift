import XCTest
@testable import TrainerCore
final class NextSessionTests: XCTestCase {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    func history(timed: Bool = false, constant: Bool = false) -> TrainerData {
        var data = TrainerData()
        var exercise = data.exercises[0]; exercise.kind = timed ? .timed : .weighted
        data.exercises = [exercise]
        data.routines = [Routine(name:"Practice",exercises:[SessionExercise(exerciseID:exercise.id)])]
        for day in 0..<12 {
            let date = now.addingTimeInterval(Double(day-12)*3*86400)
            let sets = (0..<3).map { index -> SetRecord in
                var set = SetRecord(kg:timed ? nil : 50,reps:constant ? 8 : 6+day-index,seconds:timed ? 30+day*2-index : nil,rir:2)
                set.completedAt = date.addingTimeInterval(Double(index+1)*60)
                return set
            }
            var w = Workout(name:"Practice",startedAt:date,exercises:[SessionExercise(exerciseID:exercise.id,sets:sets)])
            w.finishedAt = date.addingTimeInterval(600); data.workouts.append(w)
        }
        return data
    }
    func testLearnerBeatsBaselineOnProgressingHistoryAndPredictsEachSet() throws {
        let next = try XCTUnwrap(NextSessionPlanner.make(data:history(),at:now))
        let targets = try XCTUnwrap(next.workout.suggestion?.targets)
        XCTAssertEqual(targets.count,3)
        XCTAssertTrue(targets.allSatisfy { $0.basis == "Learned estimate" && $0.samples == 36 && $0.evaluatedSets == 15 })
        XCTAssertLessThan(try XCTUnwrap(targets[0].learnedMAE),try XCTUnwrap(targets[0].baselineMAE))
        XCTAssertNotEqual(targets[0].target,targets[2].target)
        XCTAssertTrue(next.workout.exercises[0].sets.allSatisfy { $0.completedAt == nil && $0.rir == nil && $0.kg == 50 })
    }
    func testChangingLoadsAreNotCountedAsComparableHoldoutResults() throws {
        var data = history()
        for i in data.workouts.indices {
            for j in data.workouts[i].exercises[0].sets.indices { data.workouts[i].exercises[0].sets[j].kg = Double(50+i*5) }
        }
        let targets = try XCTUnwrap(NextSessionPlanner.make(data:data,at:now)?.workout.suggestion?.targets)
        XCTAssertTrue(targets.allSatisfy { $0.evaluatedSets == 0 && $0.basis == "Based on your last session" })
    }
    func testPerfectBaselineStaysBaseline() throws {
        let next = try XCTUnwrap(NextSessionPlanner.make(data:history(constant:true),at:now))
        XCTAssertTrue(next.workout.suggestion!.targets.allSatisfy { $0.basis == "Based on your last session" && $0.baselineMAE == 0 })
    }
    func testFutureAndWarmupRecordsCannotAffectLearning() throws {
        var data = history()
        let before = try XCTUnwrap(NextSessionPlanner.make(data:data,at:now))
        var future = data.workouts.last!; future.id = UUID(); future.startedAt = now.addingTimeInterval(1000); future.finishedAt = now.addingTimeInterval(2000)
        for j in future.exercises[0].sets.indices { future.exercises[0].sets[j].reps = 100; future.exercises[0].sets[j].completedAt = now.addingTimeInterval(1200) }
        data.workouts.append(future)
        for i in data.workouts.indices {
            var warmup = SetRecord(kg:100,reps:100,warmup:true); warmup.completedAt = data.workouts[i].startedAt
            data.workouts[i].exercises[0].sets.append(warmup)
        }
        let after = try XCTUnwrap(NextSessionPlanner.make(data:data,at:now))
        XCTAssertEqual(before.workout.suggestion?.targets.map(\.target),after.workout.suggestion?.targets.map(\.target))
        XCTAssertEqual(before.workout.suggestion?.targets.map(\.learnedMAE),after.workout.suggestion?.targets.map(\.learnedMAE))
        // A prediction generated before later workouts must match a history truncated at that time.
        let cutoff = data.workouts[7].startedAt.addingTimeInterval(-100)
        var truncated = data; truncated.workouts = data.workouts.filter { $0.finishedAt! <= cutoff }
        XCTAssertEqual(NextSessionPlanner.make(data:data,at:cutoff)?.workout.suggestion?.targets.map(\.target),NextSessionPlanner.make(data:truncated,at:cutoff)?.workout.suggestion?.targets.map(\.target))
    }
    func testTimedLearningAndSparseFallback() throws {
        var data = history(timed:true)
        let next = try XCTUnwrap(NextSessionPlanner.make(data:data,at:now))
        XCTAssertTrue(next.workout.exercises[0].sets.allSatisfy { $0.kg == nil && $0.reps == 0 && ($0.seconds ?? 0) > 0 })
        data.workouts = Array(data.workouts.prefix(1))
        XCTAssertTrue(NextSessionPlanner.make(data:data,at:now)!.workout.suggestion!.targets.allSatisfy { $0.basis == "Based on your last session" && $0.learnedMAE == nil })
        data.workouts = []
        XCTAssertTrue(NextSessionPlanner.make(data:data,at:now)!.workout.suggestion!.targets.allSatisfy { $0.basis == "Starting template" })
    }
    func testEquipmentRestrictionsAndTimeBudget() throws {
        var data = history(); data.preferences.equipment = []
        XCTAssertNil(NextSessionPlanner.make(data:data,at:now))
        data.preferences.equipment = [data.exercises[0].equipment]
        data.checkIns = [CheckIn(muscle:data.exercises[0].primary[0],soreness:0,readiness:4,restricted:true,date:now)]
        XCTAssertNil(NextSessionPlanner.make(data:data,at:now))
        data.checkIns = []; data.preferences.training = TrainingPlan(); data.preferences.training?.minutes = 15
        data.routines[0].exercises[0].sets = Array(repeating:SetRecord(),count:20)
        let next = try XCTUnwrap(NextSessionPlanner.make(data:data,at:now))
        XCTAssertLessThanOrEqual(next.workout.exercises[0].sets.count*165,900)
    }
    func testSnapshotSurvivesEditsReloadAndRepeatDoesNotReuseEvidence() throws {
        var data = history()
        data.active = try XCTUnwrap(NextSessionPlanner.make(data:data,at:now)).workout
        let original = data.active!.suggestion!
        data.active!.exercises[0].sets[0].reps = 2
        data.active!.exercises[0].sets[0].completedAt = now
        try Sessions.finish(&data,at:now.addingTimeInterval(100))
        let loaded = try Backup.decode(Backup.encode(data))
        XCTAssertEqual(loaded.workouts.last?.suggestion,original)
        XCTAssertEqual(loaded.workouts.last?.exercises[0].sets[0].reps,2)
        XCTAssertNil(loaded.workouts.last?.repeated().suggestion)
    }
    func testOldBackupsLoadWithoutNewFieldsAndPreferencesValidate() throws {
        let data = history()
        var obj = try XCTUnwrap(JSONSerialization.jsonObject(with:Backup.encode(data)) as? [String:Any])
        var preferences = obj["preferences"] as! [String:Any]; preferences.removeValue(forKey:"training"); obj["preferences"] = preferences
        XCTAssertNil(try Backup.decode(JSONSerialization.data(withJSONObject:obj)).preferences.training)
        var invalid = data; invalid.preferences.training = TrainingPlan(); invalid.preferences.training?.sessionsPerWeek = 0
        XCTAssertThrowsError(try Backup.encode(invalid))
    }
}
