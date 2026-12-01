package com.trainer.core

// Converted from the original library; stable IDs preserve iOS backups.
object Library {
    val exercises = listOf(
        Exercise("00000000-0000-4000-8000-000000000001", "Bench press", "Barbell", "Horizontal push", LoadKind.weighted, listOf(Muscle.chest), listOf(Muscle.triceps, Muscle.shoulders), "Keep your feet planted and shoulder blades supported. Lower with control; press without bouncing.", false),
        Exercise("00000000-0000-4000-8000-000000000002", "Dumbbell bench press", "Dumbbell", "Horizontal push", LoadKind.weighted, listOf(Muscle.chest), listOf(Muscle.triceps, Muscle.shoulders), "Record the weight of one dumbbell. Keep wrists stacked over elbows.", false),
        Exercise("00000000-0000-4000-8000-000000000003", "Push-up", "Bodyweight", "Horizontal push", LoadKind.bodyweight, listOf(Muscle.chest), listOf(Muscle.triceps, Muscle.abs), "Keep a straight trunk and use a comfortable depth. Record added load only if used.", false),
        Exercise("00000000-0000-4000-8000-000000000004", "Back squat", "Barbell", "Squat", LoadKind.weighted, listOf(Muscle.quads, Muscle.glutes), listOf(Muscle.lowerBack, Muscle.abs), "Brace before descending. Keep your whole foot grounded and use a controllable depth.", false),
        Exercise("00000000-0000-4000-8000-000000000005", "Goblet squat", "Dumbbell", "Squat", LoadKind.weighted, listOf(Muscle.quads, Muscle.glutes), listOf(Muscle.abs), "Hold one weight at your chest; let knees follow the direction of your toes.", false),
        Exercise("00000000-0000-4000-8000-000000000006", "Leg press", "Machine", "Squat", LoadKind.weighted, listOf(Muscle.quads, Muscle.glutes), listOf(), "Keep your pelvis supported. Record this machine's load; do not compare it with another machine.", false),
        Exercise("00000000-0000-4000-8000-000000000007", "Romanian deadlift", "Barbell", "Hinge", LoadKind.weighted, listOf(Muscle.hamstrings, Muscle.glutes), listOf(Muscle.lowerBack, Muscle.forearms), "Move hips back with softly bent knees. Keep the bar close; stop before losing trunk control.", false),
        Exercise("00000000-0000-4000-8000-000000000008", "Dumbbell Romanian deadlift", "Dumbbell", "Hinge", LoadKind.weighted, listOf(Muscle.hamstrings, Muscle.glutes), listOf(Muscle.lowerBack, Muscle.forearms), "Record one dumbbell's weight. Hinge at the hips while keeping the weights close.", false),
        Exercise("00000000-0000-4000-8000-000000000009", "Lat pulldown", "Cable", "Vertical pull", LoadKind.weighted, listOf(Muscle.lats), listOf(Muscle.biceps, Muscle.forearms), "Pull elbows toward your sides without swinging the torso.", false),
        Exercise("00000000-0000-4000-8000-000000000010", "Assisted pull-up", "Machine", "Vertical pull", LoadKind.assisted, listOf(Muscle.lats), listOf(Muscle.biceps, Muscle.forearms), "Record assistance: a larger number makes the movement easier.", false),
        Exercise("00000000-0000-4000-8000-000000000011", "Pull-up", "Bodyweight", "Vertical pull", LoadKind.bodyweight, listOf(Muscle.lats), listOf(Muscle.biceps, Muscle.forearms), "Start from a controlled hang. Record external added load separately from body mass.", false),
        Exercise("00000000-0000-4000-8000-000000000012", "Seated cable row", "Cable", "Horizontal pull", LoadKind.weighted, listOf(Muscle.lats, Muscle.traps), listOf(Muscle.biceps), "Keep your torso stable and draw elbows back without jerking.", false),
        Exercise("00000000-0000-4000-8000-000000000013", "One-arm dumbbell row", "Dumbbell", "Horizontal pull", LoadKind.weighted, listOf(Muscle.lats, Muscle.traps), listOf(Muscle.biceps), "Support your torso and pull toward the hip. Record reps for the selected side.", true),
        Exercise("00000000-0000-4000-8000-000000000014", "Overhead press", "Barbell", "Vertical push", LoadKind.weighted, listOf(Muscle.shoulders), listOf(Muscle.triceps, Muscle.abs), "Brace the trunk and press through a comfortable overhead path.", false),
        Exercise("00000000-0000-4000-8000-000000000015", "Dumbbell shoulder press", "Dumbbell", "Vertical push", LoadKind.weighted, listOf(Muscle.shoulders), listOf(Muscle.triceps), "Record one dumbbell's weight. Keep forearms under the weights.", false),
        Exercise("00000000-0000-4000-8000-000000000016", "Lateral raise", "Dumbbell", "Shoulder isolation", LoadKind.weighted, listOf(Muscle.shoulders), listOf(), "Record one dumbbell's weight. Lift with control, without shrugging or swinging.", false),
        Exercise("00000000-0000-4000-8000-000000000017", "Dumbbell curl", "Dumbbell", "Elbow flexion", LoadKind.weighted, listOf(Muscle.biceps), listOf(Muscle.forearms), "Record one dumbbell's weight. Keep elbows still and lower under control.", false),
        Exercise("00000000-0000-4000-8000-000000000018", "Cable curl", "Cable", "Elbow flexion", LoadKind.weighted, listOf(Muscle.biceps), listOf(Muscle.forearms), "Keep upper arms steady through a comfortable range.", false),
        Exercise("00000000-0000-4000-8000-000000000019", "Triceps pushdown", "Cable", "Elbow extension", LoadKind.weighted, listOf(Muscle.triceps), listOf(), "Keep upper arms near your sides; move through the elbows without leaning on the handle.", false),
        Exercise("00000000-0000-4000-8000-000000000020", "Leg curl", "Machine", "Knee flexion", LoadKind.weighted, listOf(Muscle.hamstrings), listOf(), "Align the machine with your knees and keep hips supported.", false),
        Exercise("00000000-0000-4000-8000-000000000021", "Leg extension", "Machine", "Knee extension", LoadKind.weighted, listOf(Muscle.quads), listOf(), "Align the knee pivot and move through a comfortable range without kicking.", false),
        Exercise("00000000-0000-4000-8000-000000000022", "Calf raise", "Machine", "Plantar flexion", LoadKind.weighted, listOf(Muscle.calves), listOf(), "Pause at the top and lower slowly through a comfortable range.", false),
        Exercise("00000000-0000-4000-8000-000000000023", "Split squat", "Dumbbell", "Squat", LoadKind.weighted, listOf(Muscle.quads, Muscle.glutes), listOf(Muscle.hamstrings), "Record one dumbbell's weight and reps per selected side. Keep a stable stance.", true),
        Exercise("00000000-0000-4000-8000-000000000024", "Hip thrust", "Barbell", "Hip extension", LoadKind.weighted, listOf(Muscle.glutes), listOf(Muscle.hamstrings), "Keep ribs down; extend through the hips without overextending your back.", false),
        Exercise("00000000-0000-4000-8000-000000000025", "Plank", "Bodyweight", "Trunk stability", LoadKind.timed, listOf(Muscle.abs), listOf(Muscle.obliques), "Record seconds. Breathe while keeping a comfortable, steady trunk position.", false),
        Exercise("00000000-0000-4000-8000-000000000026", "Side plank", "Bodyweight", "Trunk stability", LoadKind.timed, listOf(Muscle.obliques), listOf(Muscle.abs), "Record seconds and side. Keep shoulder and hips supported in line.", true),
    )
    val routines = listOf("Full body A" to listOf(0, 3, 11, 19), "Full body B" to listOf(6, 14, 8, 22)).mapIndexed { ri, (name, indices) ->
        fun stable(index: Int) = "00000000-0000-4000-9000-" + index.toString().padStart(12, '0')
        Routine(stable(ri + 1), name, indices.mapIndexed { ei, index ->
            SessionExercise(id = stable(1000 + ri * 100 + ei * 10), exerciseID = exercises[index].id,
                sets = List(3) { si -> SetRecord(id = stable(1001 + ri * 100 + ei * 10 + si)) })
        })
    }
}
