# Implementation research log

Access date: **2026-10-12 UTC**. Read the supplied `Trainer-Research-Brief.md` in full; preserve it as prior research, including its explicit uncertainty labels. Its Kali environment snapshot was historical: this session is on the separate maili Ubuntu server.

## Directly observed in the browser

[Built demo](https://www.builtworkout.com/demo): headless Playwright, 375×812 CSS pixels, plus an initial 390×844 capture. Inspected Male/Female × Front/Side/Back, heatmap on/off, named chest selection, detail links, adjustment slider from 40 to 28, reset confirmation and completion, and Overlay/Muscle Map/Minimal sharing previews. Reset changed all displayed recovery attributes to 100. No external sharing or clipboard operation was invoked. Evidence: `reference/interaction-notes.json`, `reference/measurements.json` and named PNGs. Reset is a browser dialog; its text is recorded in JSON, not captured as a native OS dialog image.

Measured live: background #0F172A, action #FF6B35, segmented height 44px, radius 8px, selected fill white/15%, control font 14px. At 375px, body card begins near y=508; anatomy is small relative to the large heading. Font fallback on this minimal server uses DejaVu, so text-width measurements are approximate. Early fontless captures were superseded by the named mini/body captures.

[Built App Store listing](https://apps.apple.com/us/app/built-workout/id6746733696): screenshot gallery inspected in the browser; dark near-black native cards, anatomical overlays, set fields, green completed rows, social/share screens and stretch/video promotion visible. The listing capture is saved. App not installed. Vendor descriptions of the gym keyboard, coaching and recovery are not hands-on proof of every native interaction.

Muscle detail in the demo links to Google searches for exercises, stretches and anatomy. Trainer replaces these with curated offline exercise entries. Trainer does not reuse Built's illustration files, branding or assets.

## Reading and source limitations

The live browser fetched HTTP 500 for the blog article routes during this session. Web retrieval returned article text for the starting recovery/RPE/overload pages and the rest/frequency pages; their relevant sections and the prior full research brief were read. Soreness-versus-injury/pain remained unavailable. This is not a claim that the server's browser successfully loaded every full article. Research coverage still needs a retry for inaccessible material; it does not block implementing cautious local guidance.

| Source | Observed claim/theme | Product decision |
|---|---|---|
| [Recovery after workouts](https://www.builtworkout.com/blog/muscle-recovery-after-workout-2) | Sleep, food, activity, recovery visualization; stronger certainty than evidence supports | Contextual check-ins, not an X-ray-like readiness claim |
| [Recovery chart](https://www.builtworkout.com/blog/muscle-recovery-time-chart) | Suggested timing and split planning | No universal per-muscle deadline |
| [RPE](https://www.builtworkout.com/blog/what-does-rpe-mean) | Effort entry and RIR relationship | Optional RIR, short anchors; no claim of exact biological equivalence |
| [Overload](https://www.builtworkout.com/blog/what-is-progressive-overload) | Baselines, load/reps/volume progression and plateaus | Compare recorded performance; no mandated weekly increase or guaranteed gains |
| [Rest](https://www.builtworkout.com/blog/rest-between-sets-for-muscle-growth) | Rest length and performance | Editable deadline timer, easy +30s |
| [Frequency](https://www.builtworkout.com/blog/training-frequency-for-hypertrophy) | Split frequency and weekly volume | Flexible routines, rolling direct/indirect set counts |
| [Blog index](https://www.builtworkout.com/blog) | Topic discovery, pain/soreness articles | Pain restriction kept separate; inaccessible medical content not repeated |
| [Homepage](https://www.builtworkout.com/) | Recovery-led planning and app feature descriptions | Treat proprietary algorithm as undisclosed, not validated or reproducible |

Independent research retrieved nine abstracts through Europe PMC; see `EVIDENCE.md`. Strength, hypertrophy, damage, soreness and readiness are not interchangeable outcomes. No reviewed source validates Trainer's coefficients.

## Feature comparison and priorities

Official vendor pages, accessed today: [Hevy features](https://www.hevyapp.com/features/), [Strong](https://www.strong.app/), [Fitbod](https://fitbod.me/). These describe product capabilities; competitor native apps were not installed.

| Priority | Reference pattern | Trainer decision / state |
|---|---|---|
| P0 | Built anatomy hierarchy | Original interactive native-path source; needs phone review |
| P0 | Hevy previous values / set types / timer | Implemented source with persist-before-success and deadline timer |
| P0 | Strong notebook simplicity / export | Four tabs, inline sets, JSON/CSV without login |
| P0 | Routines and editable history | Implemented local source; no native execution evidence yet |
| P1 | Fitbod equipment-aware selection | Deterministic matching and explained routine ranking |
| P1 | Progression and trends | Configurable range/increment rule with accept/keep-plan, exercise-specific metrics; goal-specific guidance unfinished |
| P1 | Dependable sync | Drive candidate, blocked pending native OAuth proof; local export implemented |
| P2 | Social, conversational coaching, video | Excluded social/paid backend; no exercise video bundled |

## Tooling decisions

Codex CLI 0.162.1 inspected; `codex mcp --help` confirms CLI management. Official [MCP docs](https://learn.chatgpt.com/docs/extend/mcp?surface=cli) read. Chosen: project-pinned [Microsoft Playwright](https://playwright.dev/docs/intro) scripts for actual browsing, measurements and screenshot inspection, not a desktop-only plugin. No Figma setup: no supplied file, and adding authentication does not resolve native validation. No unreviewed skill bundle or additional coding agent installed. Native review uses Apple framework documentation and the device checklist.

## Decisions and unresolved work

Use original SwiftUI + Foundation core, no third-party Swift dependency. Original vectors remain stylized and require refinement against real device rendering. Choose source portability and explicit schema over a premature sync dependency. Atomic versioned JSON is adequate for a personal prototype and tested for process-level reload; large-history performance and storage-full behavior need device measurement. The app is not ready to call finished until the Apple build, signing, physical acceptance scenarios, visual/accessibility pass and remaining feature refinements are complete.

Additional official help-page review: [Hevy previous values](https://www.hevyapp.com/features/track-exercises/) describes exercise-wide versus routine-specific history, one-tap reuse and blank first-use state; Trainer currently uses exercise-wide history. [Hevy rest timers](https://www.hevyapp.com/features/workout-rest-timer/) and [supersets](https://www.hevyapp.com/features/what-are-supersets/) document timer and smart scrolling patterns; Trainer's first implementation supports rest targets and group labels but not automatic superset scrolling. [Fitbod recovery help](https://help.fitbod.me/hc/en-us/articles/360006269014-Muscle-Recovery) describes a six-day recovery rule and editable percentages; these are vendor rules, not Trainer's scientific basis. An attempted Strong help route was unavailable; its official product page remains the comparison source.
