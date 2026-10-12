import Foundation
public enum Library {
    public static let exercises: [Exercise] = {
        let rows: [(String, String, String, LoadKind, [Muscle], [Muscle], String, Bool)] = [
            ("Bench press", "Barbell", "Horizontal push", .weighted, [.chest], [.triceps, .shoulders], "Keep your feet planted and shoulder blades supported. Lower with control; press without bouncing.", false),
            ("Dumbbell bench press", "Dumbbell", "Horizontal push", .weighted, [.chest], [.triceps, .shoulders], "Record the weight of one dumbbell. Keep wrists stacked over elbows.", false),
            ("Push-up", "Bodyweight", "Horizontal push", .bodyweight, [.chest], [.triceps, .abs], "Keep a straight trunk and use a comfortable depth. Record added load only if used.", false),
            ("Back squat", "Barbell", "Squat", .weighted, [.quads, .glutes], [.lowerBack, .abs], "Brace before descending. Keep your whole foot grounded and use a controllable depth.", false),
            ("Goblet squat", "Dumbbell", "Squat", .weighted, [.quads, .glutes], [.abs], "Hold one weight at your chest; let knees follow the direction of your toes.", false),
            ("Leg press", "Machine", "Squat", .weighted, [.quads, .glutes], [], "Keep your pelvis supported. Record this machine's load; do not compare it with another machine.", false),
            ("Romanian deadlift", "Barbell", "Hinge", .weighted, [.hamstrings, .glutes], [.lowerBack, .forearms], "Move hips back with softly bent knees. Keep the bar close; stop before losing trunk control.", false),
            ("Dumbbell Romanian deadlift", "Dumbbell", "Hinge", .weighted, [.hamstrings, .glutes], [.lowerBack, .forearms], "Record one dumbbell's weight. Hinge at the hips while keeping the weights close.", false),
            ("Lat pulldown", "Cable", "Vertical pull", .weighted, [.lats], [.biceps, .forearms], "Pull elbows toward your sides without swinging the torso.", false),
            ("Assisted pull-up", "Machine", "Vertical pull", .assisted, [.lats], [.biceps, .forearms], "Record assistance: a larger number makes the movement easier.", false),
            ("Pull-up", "Bodyweight", "Vertical pull", .bodyweight, [.lats], [.biceps, .forearms], "Start from a controlled hang. Record external added load separately from body mass.", false),
            ("Seated cable row", "Cable", "Horizontal pull", .weighted, [.lats, .traps], [.biceps], "Keep your torso stable and draw elbows back without jerking.", false),
            ("One-arm dumbbell row", "Dumbbell", "Horizontal pull", .weighted, [.lats, .traps], [.biceps], "Support your torso and pull toward the hip. Record reps for the selected side.", true),
            ("Overhead press", "Barbell", "Vertical push", .weighted, [.shoulders], [.triceps, .abs], "Brace the trunk and press through a comfortable overhead path.", false),
            ("Dumbbell shoulder press", "Dumbbell", "Vertical push", .weighted, [.shoulders], [.triceps], "Record one dumbbell's weight. Keep forearms under the weights.", false),
            ("Lateral raise", "Dumbbell", "Shoulder isolation", .weighted, [.shoulders], [], "Record one dumbbell's weight. Lift with control, without shrugging or swinging.", false),
            ("Dumbbell curl", "Dumbbell", "Elbow flexion", .weighted, [.biceps], [.forearms], "Record one dumbbell's weight. Keep elbows still and lower under control.", false),
            ("Cable curl", "Cable", "Elbow flexion", .weighted, [.biceps], [.forearms], "Keep upper arms steady through a comfortable range.", false),
            ("Triceps pushdown", "Cable", "Elbow extension", .weighted, [.triceps], [], "Keep upper arms near your sides; move through the elbows without leaning on the handle.", false),
            ("Leg curl", "Machine", "Knee flexion", .weighted, [.hamstrings], [], "Align the machine with your knees and keep hips supported.", false),
            ("Leg extension", "Machine", "Knee extension", .weighted, [.quads], [], "Align the knee pivot and move through a comfortable range without kicking.", false),
            ("Calf raise", "Machine", "Plantar flexion", .weighted, [.calves], [], "Pause at the top and lower slowly through a comfortable range.", false),
            ("Split squat", "Dumbbell", "Squat", .weighted, [.quads, .glutes], [.hamstrings], "Record one dumbbell's weight and reps per selected side. Keep a stable stance.", true),
            ("Hip thrust", "Barbell", "Hip extension", .weighted, [.glutes], [.hamstrings], "Keep ribs down; extend through the hips without overextending your back.", false),
            ("Plank", "Bodyweight", "Trunk stability", .timed, [.abs], [.obliques], "Record seconds. Breathe while keeping a comfortable, steady trunk position.", false),
            ("Side plank", "Bodyweight", "Trunk stability", .timed, [.obliques], [.abs], "Record seconds and side. Keep shoulder and hips supported in line.", true)
        ]
        return rows.enumerated().map { index, r in
            Exercise(id: UUID(uuidString: String(format: "00000000-0000-4000-8000-%012d", index + 1))!, name: r.0, equipment: r.1, pattern: r.2, kind: r.3, primary: r.4, secondary: r.5, cue: r.6, unilateral: r.7)
        }
    }()
    public static let routines: [Routine] = {
        let plans = [("Full body A", [0, 3, 11, 19]), ("Full body B", [6, 14, 8, 22])]
        return plans.enumerated().map { ri, plan in
            func stable(_ index: Int) -> UUID { UUID(uuidString: String(format: "00000000-0000-4000-9000-%012d", index))! }
            var routine = Routine(name: plan.0, exercises: plan.1.enumerated().map { ei, index in
                var item = SessionExercise(exerciseID: exercises[index].id)
                item.id = stable(1000 + ri * 100 + ei * 10)
                for si in item.sets.indices { item.sets[si].id = stable(1001 + ri * 100 + ei * 10 + si) }
                return item
            })
            routine.id = stable(ri + 1)
            return routine
        }
    }()
}
