# Local next-session suggestions — 2026-10-29

Today and Workout use one AppModel suggestion and link to the same review screen. No account, backend, API keys or network requests are involved. Start session uses that proposed workout. The separate Python backend prototype remains available for later research; it does not power this screen.

## Planning policy

Settings → Training preferences exposes goal, time budget and desired sessions per week. Available equipment remains under Settings → Available equipment. The planner selects among saved routines (including the built-in templates). It excludes routines involving a muscle restricted by the latest check-in within 24 hours, and routines that cannot fit any set into the time budget. It ranks candidates by mean muscle exposure, weekly direct sets, soreness and a repeat-spacing penalty derived from desired frequency. UUID breaks ties consistently. Recovery remains the existing workload heuristic, not a learned physiological measurement.

Time limits the planned sets using each exercise's rest target plus 45 seconds per set; actual duration can differ. Sets are retained in routine order, so short budgets may omit later exercises. Goal changes starter reps (6 strength, 8/default template general, 12 endurance); recorded performance takes precedence. This is a simple planning policy, not a goal-optimized training program or a calendar scheduler. No eligible routine produces an explanation instead of an unrestricted generated workout.

## Learning policy

`Sources/TrainerCore/NextSession.swift` implements standardized ridge regression in Foundation, with an unpenalized intercept and ridge penalty 10. It learns a correction to the corresponding working set from the previous session, separately per exercise. There is no downloaded model.

Features: corresponding previous-set reps/duration, previous-session mean performance, working-set index, target weight, days since the previous session (capped at 30), completed working sets across all exercises in the preceding seven days, previous-set RIR and an indicator that RIR was recorded. Missing effort is represented explicitly. Warm-ups, unfinished sets and sessions finishing after the prediction time are excluded. Only sessions that finished before a training example started supply its previous-session/workload context. Models consider the latest 60 completed workouts to bound local computation.

Evaluation expands chronologically over up to five recent exercise sessions. Each fold trains on entire earlier sessions, with scaling fitted only to that fold. At least 12 training examples across three sessions are required per fold. Evaluation compares rounded, bounded learned targets against copying the corresponding previous working set. Only equal-load pairs are scored (duration exercises do not use load). This avoids claiming improvement when the comparison changes the load. Learned targets are used only with at least six evaluated sets across two held-out sessions and lower pooled mean absolute error than the baseline. Otherwise the UI explicitly uses the last-session baseline or a starter template. The final model refits all eligible examples after evaluation. Predictions stay within two reps or ten seconds of baseline and within 1–30 reps/1–600 seconds. Weights repeat prior recorded values; this learner does not prescribe load increases.

The review shows each set's target, source, sample count and historical error in reps or seconds. The sample count is recorded working sets; some earliest sets supply context rather than a supervised example. Historical testing estimates error; it is not confidence, a guarantee of improvement, or proof of training benefit. The code tests include synthetic histories, not a clinical or real-user study.

## Saved evidence and compatibility

Starting a suggestion atomically saves its original per-set targets, weights, source, sample counts, error metrics and creation time with the active workout before any sets are completed. Set IDs link targets to later edits/completion. History → select session → Suggested targets and results compares originals with completed values, edited incomplete targets or removed sets. Changed weights are shown so a rep comparison is not mistaken for performance at an unchanged load. Repeating a workout starts fresh and does not copy the earlier prediction evidence.

Optional Codable fields preserve reading existing schema-1 stores and backups. New training preferences and prediction evidence are validated on save/import; evidence survives JSON backup/reload. Older app binaries may omit these new optional fields when rewriting a backup, so use the updated app for continued logging.

## Verification

- 38 Swift tests pass, including learned improvement on progressing data, perfect-baseline fallback, sparse/timed history, changed-load evaluation exclusion, future/warm-up filtering, chronological cutoff equivalence, equipment/restrictions, time budget, evidence persistence, repeat semantics and older backups.
- SwiftUI source syntax parsing passes.
- 19 existing Python backend tests pass; the backend remains separate from local predictions.
- Native arm64 compilation and unsigned IPA packaging pass without compiler warnings. Archive integrity passes. Phone interaction, accessibility review and latency with a large real history remain unverified.

Device acceptance: install an in-place update; confirm old history remains; compare Today and Workout previews; change time/equipment preferences; review/start/edit/complete a suggestion; relaunch; inspect the saved targets in History; export/reimport a JSON backup. With little history, expect the explicitly labelled fallback rather than learned targets.
