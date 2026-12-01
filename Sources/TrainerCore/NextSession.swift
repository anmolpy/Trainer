import Foundation

public struct TrainingPlan: Codable, Equatable, Sendable {
    public var goal = "General fitness"
    public var minutes = 45
    public var sessionsPerWeek = 3
    public init() {}
}
public struct TargetEvidence: Codable, Equatable, Sendable, Identifiable {
    public var id: UUID // matches the planned set, even after the user edits it
    public var exerciseID: UUID
    public var target: Int
    public var kg: Double?
    public var basis: String
    public var samples: Int
    public var learnedMAE: Double?
    public var baselineMAE: Double?
    public var evaluatedSets: Int
}
public struct SuggestionRecord: Codable, Equatable, Sendable {
    public var createdAt: Date
    public var reason: String
    public var targets: [TargetEvidence]
}
public struct NextSession: Sendable {
    public var workout: Workout
    public var reason: String
}

// A small standardized ridge regression learns corrections to last-session targets locally. No network or model downloads.
private struct LocalRidge {
    let means: [Double]
    let scales: [Double]
    let coefficients: [Double]
    init?(x: [[Double]], y: [Double]) {
        guard let first = x.first, x.count == y.count else { return nil }
        let n = first.count
        let means = (0..<n).map { j in x.map { $0[j] }.reduce(0,+) / Double(x.count) }
        let scales = (0..<n).map { j in max(1e-6, sqrt(x.map { pow($0[j] - means[j], 2) }.reduce(0,+) / Double(x.count))) }
        let rows = x.map { row in [1.0] + (0..<n).map { (row[$0] - means[$0]) / scales[$0] } }
        var a = Array(repeating: Array(repeating: 0.0, count: n+2), count: n+1)
        for i in 0...n {
            for j in 0...n { a[i][j] = rows.reduce(0) { $0 + $1[i]*$1[j] } + (i == j && i > 0 ? 10 : 0) }
            a[i][n+1] = zip(rows,y).reduce(0) { $0 + $1.0[i]*$1.1 }
        }
        for i in 0...n {
            let pivot = (i...n).max { abs(a[$0][i]) < abs(a[$1][i]) }!
            a.swapAt(i,pivot)
            guard abs(a[i][i]) > 1e-9 else { return nil }
            let divisor = a[i][i]
            for j in i...n+1 { a[i][j] /= divisor }
            for k in 0...n where k != i {
                let factor = a[k][i]
                for j in i...n+1 { a[k][j] -= factor*a[i][j] }
            }
        }
        self.means = means; self.scales = scales
        coefficients = (0...n).map { a[$0][n+1] }
    }
    func predict(_ x: [Double]) -> Double {
        coefficients[0] + x.indices.reduce(0) { $0 + coefficients[$1+1]*(x[$1]-means[$1])/scales[$1] }
    }
}

public enum NextSessionPlanner {
    private struct Sample {
        var workout: UUID
        var x: [Double]
        var y: Double
        var baseline: Double
        var comparableLoad: Bool
    }
    private static func value(_ s: SetRecord, timed: Bool) -> Double { Double(timed ? s.seconds ?? 0 : s.reps) }
    private static func features(previous: [SetRecord], index: Int, kg: Double?, days: Double, workload: Int, timed: Bool) -> [Double] {
        let last = previous[min(index,previous.count-1)]
        return [value(last,timed: timed), previous.map { value($0,timed: timed) }.reduce(0,+)/Double(previous.count),
                Double(index), timed ? 0 : kg ?? 0, min(30,max(0,days)), Double(workload), last.rir ?? 0, last.rir == nil ? 0 : 1]
    }
    private static func bounded(_ prediction: Double, baseline: Double, timed: Bool) -> Int {
        Int(max(1,min(timed ? 600 : 30, min(baseline + (timed ? 10 : 2),max(baseline - (timed ? 10 : 2),prediction)))).rounded())
    }
    public static func make(data: TrainerData, at now: Date = .now) -> NextSession? {
        let settings = data.preferences.training ?? TrainingPlan()
        let recentChecks = data.checkIns.filter { $0.date <= now && now.timeIntervalSince($0.date) < 86400 }
        let latest = Dictionary(grouping: recentChecks, by: \.muscle).compactMapValues { $0.max { $0.date < $1.date } }
        let history = data.workouts.filter { $0.finishedAt.map { $0 <= now } ?? false }.sorted { $0.startedAt < $1.startedAt }
        let eligible = data.routines.filter { $0.exercises.contains { !$0.sets.isEmpty && max(60,$0.restSeconds+45) <= settings.minutes*60 } && $0.exercises.allSatisfy { item in
            guard let e = data.exercise(item.exerciseID) else { return false }
            return data.preferences.equipment.contains(e.equipment) && (e.primary+e.secondary).allSatisfy { latest[$0]?.restricted != true }
        } }
        func score(_ r: Routine) -> Double {
            let muscles = Set(r.exercises.flatMap { data.exercise($0.exerciseID)?.primary ?? [] })
            let exposure = muscles.reduce(0.0) { $0 + Recovery.estimate($1,data:data,at:now).exposure + Double(latest[$1]?.soreness ?? 0) }
            let weekly = muscles.reduce(0) { $0 + Recovery.weeklySets($1,data:data,at:now).direct }
            let last = history.last { w in Set(w.exercises.map(\.exerciseID)) == Set(r.exercises.map(\.exerciseID)) }
            let repeatPenalty = last.map { max(0, Double(7)/Double(settings.sessionsPerWeek) - now.timeIntervalSince($0.startedAt)/86400) } ?? 0
            return exposure/Double(max(1,muscles.count)) + Double(weekly)/Double(max(1,muscles.count))*0.1 + repeatPenalty
        }
        guard let routine = eligible.sorted(by: { score($0) == score($1) ? $0.id.uuidString < $1.id.uuidString : score($0) < score($1) }).first else { return nil }
        var workout = routine.start(at: now)
        // A deterministic duration budget and goal policy choose volume; learning only estimates performance.
        var remaining = max(1, settings.minutes*60)
        workout.exercises = workout.exercises.compactMap { item in
            var item = item
            let cost = max(60,item.restSeconds+45)
            let count = min(item.sets.count, remaining/cost)
            guard count > 0 else { return nil }
            item.sets = Array(item.sets.prefix(count)); remaining -= count*cost
            return item
        }
        guard !workout.exercises.isEmpty else { return nil }
        var evidence: [TargetEvidence] = []
        for i in workout.exercises.indices {
            let id = workout.exercises[i].exerciseID
            guard let exercise = data.exercise(id) else { continue }
            let timed = exercise.kind == .timed
            var sessions: [(Workout,[SetRecord])] = []
            for w in history.suffix(60) {
                let sets = w.exercises.filter { $0.exerciseID == id }.flatMap(\.sets).filter {
                    !$0.warmup && $0.completedAt.map { $0 >= w.startedAt && $0 <= (w.finishedAt ?? now) } == true && value($0,timed:timed) > 0
                }
                if !sets.isEmpty { sessions.append((w,sets)) }
            }
            var samples: [Sample] = []
            for s in sessions.indices.dropFirst() {
                let (w,sets) = sessions[s]
                // Only information available before this session may enter its features.
                guard let prior = sessions[..<s].last(where: { ($0.0.finishedAt ?? now) < w.startedAt }) else { continue }
                let workload = history.filter { ($0.finishedAt ?? now) < w.startedAt && w.startedAt.timeIntervalSince($0.startedAt) < 7*86400 }.flatMap(\.exercises).flatMap(\.sets).filter { !$0.warmup && $0.completedAt != nil }.count
                for (j,set) in sets.enumerated() {
                    samples.append(Sample(workout:w.id,x:features(previous:prior.1,index:j,kg:set.kg,days:w.startedAt.timeIntervalSince(prior.0.startedAt)/86400,workload:workload,timed:timed),y:value(set,timed:timed),baseline:value(prior.1[min(j,prior.1.count-1)],timed:timed),comparableLoad:timed || set.kg == prior.1[min(j,prior.1.count-1)].kg))
                }
            }
            let groups = sessions.map { $0.0.id }
            var learnedError = 0.0, baselineError = 0.0, evaluated = 0
            var evaluatedWorkouts = Set<UUID>()
            for group in groups.suffix(5) {
                guard let boundary = samples.firstIndex(where: { $0.workout == group }) else { continue }
                let train = Array(samples[..<boundary])
                guard train.count >= 12, Set(train.map(\.workout)).count >= 3, let model = LocalRidge(x:train.map(\.x),y:train.map { $0.y - $0.baseline }) else { continue }
                for row in samples where row.workout == group && row.comparableLoad {
                    evaluatedWorkouts.insert(group)
                    learnedError += abs(Double(bounded(row.baseline + model.predict(row.x),baseline:row.baseline,timed:timed))-row.y)
                    baselineError += abs(row.baseline-row.y); evaluated += 1
                }
            }
            let learnedMAE = evaluated > 0 ? learnedError/Double(evaluated) : nil
            let baselineMAE = evaluated > 0 ? baselineError/Double(evaluated) : nil
            let useLearning = evaluatedWorkouts.count >= 2 && evaluated >= 6 && learnedError < baselineError
            let model = useLearning ? LocalRidge(x:samples.map(\.x),y:samples.map { $0.y - $0.baseline }) : nil
            let workload = history.filter { now.timeIntervalSince($0.startedAt) < 7*86400 }.flatMap(\.exercises).flatMap(\.sets).filter { !$0.warmup && $0.completedAt != nil }.count
            let previous = sessions.last
            var workingIndex = 0
            for j in workout.exercises[i].sets.indices {
                var set = workout.exercises[i].sets[j]
                if set.warmup { continue }
                let index = workingIndex; workingIndex += 1
                let prior = previous.map { $0.1[min(index,$0.1.count-1)] }
                set.kg = timed ? nil : prior?.kg ?? set.kg
                var target = prior.map { Int(value($0,timed:timed)) } ?? (timed ? set.seconds ?? 30 : settings.goal == "Strength" ? 6 : settings.goal == "Endurance" ? 12 : set.reps)
                if let model, let previous {
                    let x = features(previous:previous.1,index:index,kg:set.kg,days:now.timeIntervalSince(previous.0.startedAt)/86400,workload:workload,timed:timed)
                    target = bounded(Double(target) + model.predict(x),baseline:Double(target),timed:timed)
                }
                target = max(1, target)
                if timed { set.seconds = target; set.reps = 0 } else { set.reps = target }
                set.completedAt = nil; set.rir = nil
                workout.exercises[i].sets[j] = set
                evidence.append(TargetEvidence(id:set.id,exerciseID:id,target:target,kg:set.kg,basis:model != nil ? "Learned estimate" : prior != nil ? "Based on your last session" : "Starting template",samples:sessions.reduce(0) { $0+$1.1.count },learnedMAE:learnedMAE,baselineMAE:baselineMAE,evaluatedSets:evaluated))
            }
        }
        let reason = "\(settings.goal) · up to \(settings.minutes) minutes · \(settings.sessionsPerWeek) sessions/week. Selected from your routines using equipment, recent workload, soreness and movement restrictions. Loads repeat recorded values; learned targets are estimates you can edit."
        workout.suggestion = SuggestionRecord(createdAt:now,reason:reason,targets:evidence)
        return NextSession(workout:workout,reason:reason)
    }
}
