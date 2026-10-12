# Recovery estimate v1: exposure-1.0

This is an auditable training-log heuristic, not a physiological measurement. Software tests establish arithmetic and data consistency, not clinical validity. No exact recovery percentages or guaranteed recovery deadlines are displayed.

For each completed non-warm-up set at time t, a muscle receives contribution × effort × 0.5^(ageHours / halfLifeHours). Contributions are 1 for curated primary muscles and 0.5 for secondary muscles. Unmapped muscles receive nothing. Future events are excluded. Active completed sets contribute; planned/unfinished sets do not.

| Recorded RIR | Effort multiplier | Half-life |
|---|---:|---:|
| 0–1 | 1.2 | 36h |
| 2–3 | 1.0 | 30h |
| 4–10 | 0.8 | 24h |
| Missing | 1.0 | 30h, uncertainty flagged |

Every number above is an explicit engineering assumption. The model varies with accumulated exposure and effort, not an invented universal per-muscle recovery duration. It deliberately does not infer fatigue from tonnage. It does not know tempo, eccentric emphasis, novelty, training status, actual performance loss or missing workouts. A timed set contributes like another working set: this is especially uncertain and should be calibrated or revised after personal use.

No prior mapped working set means **Unknown**. Otherwise exposure below 1.5 is **Low recent load**, below 4 is **Moderate recent load**, and 4+ is **High recent load**. Low does not mean fully recovered. Source events are retained and all estimates recompute after edits/deletions. Model code also computes 18–48h half-life sensitivity bounds for diagnostics, not confidence intervals.

Check-ins preserve soreness (0–4), readiness (1–5), movement restriction and optional sleep separately. They never rewrite set history or the heatmap. Latest check-in per region in the last 24h affects suggestions; restrictions exclude routines involving that region. Soreness adds a ranking penalty. Readiness and sleep are context, without an invented conversion to tissue recovery. A missing check-in is not evidence of no pain.

Routine recommendation chooses among equipment-compatible, unrestricted routines using recorded primary-muscle exposure plus reported soreness. This can prefer shorter routines and is a convenience heuristic, not an optimized program. Cold start explicitly describes a starting template. User can always override.

Progression: at least the planned count of completed working sets must reach the configured upper rep target at a consistent load with at least 2 recorded RIR. Then suggest the configured increment and lower rep target. Otherwise keep the plan. A current movement restriction suppresses the suggestion. Accept updates only unfinished working sets; Keep my plan dismisses without changes. This transparent rule is not labeled AI. Goal-specific programming and an acceptance audit log are not implemented.

Metrics: direct/indirect completed working sets are separate, over the rolling preceding 7×24h, not calendar-week totals. Epley estimated 1RM applies only to weighted, completed, non-warm-up sets of 1–10 repetitions (actual load for one rep). Machine variants remain distinct exercises; no tonnage-based cross-exercise stimulus score exists. Date calculations use absolute time; presentation uses the phone locale/timezone.

Evidence, studied populations and limitations are in `EVIDENCE.md`. After several weeks, compare predictions with symptoms and comparable performance. Personal calibration is not clinical validation or injury prediction.

Trend points show the best eligible completed working set per session: highest canonical load, most reps, longest timed hold, least assistance, or eligible e1RM. Bodyweight load means added external load, not body mass. These records do not equate stimulus across exercises.
