# Trainer — product, design, science, storage, and development research

**Research date:** 11 October 2026 (America/Chicago).  
**Intended reader:** the developer/Codex CLI session implementing Trainer on Linux.  
**Scope:** completed desk research and direct browser inspection; implementation recommendations and future verification gates. This is not a claim that Trainer has been built, signed, installed, or physiologically validated.

## 1. Recommended direction

Build a native SwiftUI app with a durable local database, an anatomical recovery map, fast set logging, editable routines, and useful history. Keep the visual language close to Built, but remove account onboarding, subscriptions, and social features. Use a transparent local recommendation engine; an LLM service is unnecessary for the core experience.

**Recommended cloud choice: Google Drive `appDataFolder`, subject to a small on-device OAuth/build proof.** It fits one person using an existing Google account, avoids maintaining an application server, and keeps cloud connection optional. It is file storage, so Trainer must implement synchronization deliberately. Firebase Firestore on the Spark plan is the runner-up when turnkey online/offline document synchronization outweighs dependency and backend configuration costs. CloudKit is attractive if the user already has a paid Apple developer membership, but is not the default for an entirely free setup. See section 7 for evidence, limitations, and the selection criteria.

**Most important science decision:** the map is an estimate of recent training stress and likely recovery, not a measurement of tissue repair. Keep the estimated load, self-reported soreness, and readiness separate. No reviewed source validates an exact per-muscle recovery percentage generated from an ordinary workout log.

**Most important delivery decision:** prove one native build, signing, installation, persistence, and update cycle before building the full UI. The tools exist, but the observed Linux environment currently has setup problems. See section 8.

### Evidence labels used throughout

- **Observed:** directly inspected in the public demo, screenshots, documentation, or local environment.
- **Vendor-described:** an app's own feature claim; not an independent test or physiological validation.
- **Research finding:** a published study/review, with limits on what it establishes.
- **Recommendation:** an original product/engineering choice for Trainer, not a claim about Built.
- **Verification gate:** a future implementation/device test; not unfinished desk research.

The research is a focused product evidence review, not a preregistered systematic review. Scientific findings below are generally based on publisher/PubMed abstracts; inaccessible full texts are not represented as read. Pricing and developer documentation are dated snapshots and must be rechecked before setup.

## 2. Built: what was actually inspected

### 2.1 Interactive web demo

Observed at desktop width and a **390 × 844 CSS-pixel viewport**. This was responsive browser inspection, not native iPhone testing.

| Area | Observed behavior |
|---|---|
| Anatomy | Male/Female controls; Front/Side/Back views; individually named muscle regions |
| Selection | Opens a muscle panel; exercise, stretch, and anatomy links lead to Google searches |
| Editing | Adjustment mode opens a named-muscle popup and percentage slider; changing the slider updates its value |
| Tools | Heatmap toggle, adjustment control, reset control |
| Reset | Opens confirmation asking to restore all regions to 100%; reset completion was not verified |
| Sharing | Preview exposes Overlay, Muscle Map, and Minimal templates plus Share/Save/Copy; no content was sent |

Measured styles: background **#0F172A**, main text **#F1F5F9**, orange action **#FF6B35**, selected control fill white at 15% opacity. Segmented buttons were 44 CSS pixels high with 8-pixel radii; circular map tools were 40 pixels. At phone width, the large heading and spacing pushed the anatomy card to approximately y=490. Side and back views and an alternate body illustration were inspected. Source: [Built demo](https://www.builtworkout.com/demo).

### 2.2 Native app screenshots and listing

The public screenshots show a darker, nearly black native UI, anatomical overlays, compact exercise cards, weight/repetition fields, and green completed-set rows. Thus the website's navy page background should not be mistaken for a pixel-exact native specification.

The listing describes a numeric gym keyboard with increment/decrement controls, previous values as placeholders, routines ranked by recovery, weekly muscle-set summaries, trends, and conversational coaching. These are vendor claims; the native app was not installed. Two displayed reviews requested exercise reordering and reported missing saved sessions. They are anecdotal reports, not evidence of the current version's reliability, but justify testing those workflows. Source: [Built App Store listing and screenshots](https://apps.apple.com/us/app/built-workout/id6746733696).

The homepage describes mapping exercise volume/intensity and elapsed time to individual muscles. It does not disclose a reproducible algorithm, validation dataset, or prediction-error estimate. Trainer cannot reproduce that proprietary model from public pages. Source: [Built homepage](https://www.builtworkout.com/).

### 2.3 What to carry into Trainer

**Recommendation:** preserve the anatomy-first identity, dark surfaces, restrained orange accents, clear muscle selection, and compact gym controls. Recreate the experience using original assets and native controls rather than embedding the demo.

Change the following intentionally:

1. Put the map near the top, with a persistent Start/Resume Workout action.
2. Move body illustration preference to Settings; keep front/side/back near the map.
3. Use a native muscle-detail sheet rather than stacked web popups.
4. Show Trainer's curated, equipment-filtered exercise library instead of external searches as the primary exercise action.
5. Replace casual percentage overwrites with dated readiness/soreness feedback. Keep any manual estimate override explicitly labeled and reversible.
6. Use a body-region list as an equal alternative to small anatomy hit regions.
7. Keep sharing optional and later; do not build a social backend.

### 2.4 Blog review and claims to scrutinize

| Article inspected | Useful feature implication | Evidence treatment |
|---|---|---|
| [RPE](https://www.builtworkout.com/blog/what-does-rpe-mean) | Optional effort entry, a short RIR explanation, clear scale labels | The strength-training RPE/RIR convention must not be confused with Borg cardio scales. Avoid presenting the relationship as an exact physiological identity. |
| [Progressive overload](https://www.builtworkout.com/blog/what-is-progressive-overload) | Compare comparable sessions; suggest reps before load when appropriate | Reject guaranteed results, mandatory weekly increases, and the framing of muscle damage as the objective. |
| [Recovery time chart](https://www.builtworkout.com/blog/muscle-recovery-time-chart) | Show elapsed time, training exposure, and individual feedback | Tables are rough guidance, not validation of per-muscle timers. |
| [Recovery after workouts](https://www.builtworkout.com/blog/muscle-recovery-after-workout-2) | Optional sleep check-in and short educational notes | Do not repeat claims that lactate explains next-day soreness or that active recovery invariably outperforms rest. |
| [Rest between sets](https://www.builtworkout.com/blog/rest-between-sets-for-muscle-growth) | Editable rest targets and easy timer extensions | Base defaults on independent evidence and user performance, not a universal countdown. |
| [Training frequency](https://www.builtworkout.com/blog/training-frequency-for-hypertrophy) | Flexible scheduling and weekly set distribution | The article contains differing statements about volume-equated frequency. Use the more recent review evidence below. |

The [soreness-versus-injury page](https://www.builtworkout.com/blog/muscle-soreness-vs-injury) returned a server error during retrieval; its content was not relied on. The [blog index](https://www.builtworkout.com/blog) was used to discover topics, not as scientific evidence.

## 3. Comparable products and feature priorities

The comparisons below use official feature/help pages. They are not hands-on reviews of installed competitor apps.

| Reference | Verified or vendor-described capability | Decision for Trainer |
|---|---|---|
| [Hevy features](https://www.hevyapp.com/features/) | Previous workout values, automatic timers, set types, supersets, custom exercises, weekly muscle sets, PRs | Make logging speed and exercise-level context core. Defer social features, photos, and watch extensions. |
| [Strong](https://www.strong.app/) | Notebook-style logging, custom timers, RPE, charts, supersets, CSV export | Keep the active session utilitarian. Make export available without cloud login. |
| [Fitbod overview](https://fitbod.me/) | Equipment/goal-aware workouts and progressive recommendations | Filter substitutions by equipment and movement pattern; explain changes. |
| [Fitbod recovery help](https://help.fitbod.me/hc/en-us/articles/360006269014-Muscle-Recovery) | Muscle history, editable recovery, front/back interaction, estimates from workout logs; describes a six-day recovery rule | Borrow inspectability and history. Do not adopt six days as a biological constant or treat vendor personalization claims as validation. |

### Priority definition

**P0 — necessary for a useful first release**

- Immediate local use without signup.
- Anatomy map plus accessible muscle list and useful details.
- Start, resume, finish, and edit workouts; save every completed set durably.
- Searchable exercise library, custom exercises, reordered exercises, previous values, rest timer.
- Saved routines, kg/lb, warm-up/working-set distinction, optional RIR/RPE.
- History, transparent weekly muscle-set metrics, JSON export/import.
- Documented xtool installation/update procedure.

**P1 — complete the intended personal app**

- Optional Drive sync, reconnection, conflict handling, restore.
- Supersets, substitution workflow, simple progression suggestions, equipment profiles.
- Exercise trends and appropriately labeled PR/e1RM metrics.
- Readiness/soreness check-ins, explanation of recommendation changes.
- CSV export and an honest sync status view.

**P2 — after core reliability**

- Plate calculator, richer routine scheduling, optional recovery share image.
- HealthKit import/export after entitlement and duplicate-import testing.
- Widgets/Live Activities only after extension signing and lifecycle tests.
- Licensed exercise animations or video, if assets and offline size justify them.

**Out of scope:** Trainer accounts, subscription infrastructure, social feed, chat/DM, leaderboards, transformation-video generation, calorie prescriptions, medical diagnosis, mandatory cloud AI.

## 4. Proposed iPhone UX and design specification

Everything in this section is a **Trainer recommendation**, informed by the observations above. It is not a claim that Built uses these exact dimensions or screens.

### 4.1 Navigation and screen inventory

| Screen | Primary content/action | Required secondary states |
|---|---|---|
| Today | Date, recovery map, short readiness summary, Start/Resume | No history, incomplete history, existing active workout, optional cloud issue |
| Muscle detail | Muscle name, recent relevant sets, last session, estimated state, explanation | Unknown estimate, user feedback, exercise links, historical edits |
| Workout hub | Saved routines, Repeat Last, Start Empty | Empty library, search, reorder/duplicate/edit routine |
| Active workout | Exercise cards, previous values, weight/reps, completion control, timer | Keyboard open, supersets, undo, background resume, validation error |
| Exercise picker | Search, equipment/muscle filters, recent/favorite exercises | No match, custom exercise, substitution preserving session context |
| Finish summary | Duration, completed sets, notes, saved status | Save failure/retry without losing the draft; no false success message |
| History | Session list/calendar and exercise trends | Empty history, edit/delete, imported session, timezone changes |
| Settings | Units, illustration, equipment, backup/sync, export/import | Disconnected, connecting, denied, expired auth, conflict, storage full |

Use four bottom tabs: **Today / Workout / History / Settings**. Keep one active workout visible across tabs using a compact resume bar. Do not make users navigate away from their current set to inspect a timer.

### 4.2 Visual tokens

| Token | Proposed starting value | Rationale |
|---|---|---|
| Main canvas | #0B1018 | Near-black native feel, informed by app screenshots |
| Secondary canvas | #0F172A | Continuity with the inspected web demo |
| Card surface | #172131 | Separates cards without heavy shadows |
| Main text | #F1F5F9 | Reference-aligned light text |
| Secondary text | #AAB6C8 | Starting candidate; verify contrast on every actual surface |
| Accent | #FF6B35 | Reference-aligned orange; test text contrast before choosing white labels |
| Completed set | Muted green fill plus checkmark | Communicate completion independently of recovery colors |
| Unknown recovery | Neutral outline/dash | Must differ from “low recent load” |
| Spacing | 4, 8, 12, 16, 24, 32 pt | Consistent layout rhythm |
| Screen inset | 16–20 pt | Comfortable on common iPhone widths |
| Card radius | 16 pt | Soft but compact native cards |
| Main action | 50–56 pt height | Easy thumb access |
| Typography | System font, Dynamic Type styles | Native scaling; no custom font dependency |

Use text such as “Low / Moderate / High recent load” or “Estimated recovery” next to color. Do not map gray to both unknown and recovered. For fatigue shading, keep a restrained neutral-to-warm ramp; reserve saturated red for the highest modeled exposure, not for diagnosing injury.

Apple recommends finger targets of at least 44 × 44 points and appropriate layout/contrast. Trainer should meet that minimum even where the web demo uses smaller utility controls. Source: [Apple UI design guidance](https://developer.apple.com/design/tips/).

### 4.3 Anatomy rendering and interaction

- Use original/appropriately licensed vector paths in normalized coordinates, with stable logical muscle IDs independent of sex/body style/view.
- Separate visual regions from the scientific grouping. A drawing may divide chest into several shapes without evidence for separate recovery clocks for each shape.
- Group bilateral regions unless unilateral sets or side-specific check-ins justify separate values.
- Preserve artwork aspect ratio. Draw the visible highlight and hit testing from the same geometry.
- Expand selection tolerance carefully; overlapping targets should open a short candidate picker rather than arbitrarily selecting a neighboring muscle.
- Make muscles reachable through a list and VoiceOver, with name, estimate, and last-training context.
- Keep outline/selection feedback visible without relying on hue. Reduce or remove animation when Reduce Motion is enabled.
- Body illustration is a display preference, not a basis for inferred physiology or identity.

### 4.4 Workout interaction details

Use rows with **Set / Previous / Weight / Reps / Done**. Show unit labels, explain whether dumbbell weight means each dumbbell or combined, and distinguish external load from body mass and assistance. Use a numeric keyboard and a visible Done/Next control; add +/- increments configurable to available equipment.

Previous values are suggestions, not completed work. Tapping Done records the actual displayed values atomically, starts the timer, gives restrained haptic feedback, and offers Undo. Completing unchanged suggested values should require one deliberate tap. Avoid mandatory RIR prompts after every set; allow optional effort entry and “not recorded.”

Reordering must preserve set IDs and data. Substitution should offer to retain planned sets/rest, but should not silently transfer an exercise-specific PR or old weight to a different machine.

Store timer deadlines, not just a counter updated once per second. Recompute on foregrounding; schedule a local notification if authorized, cancel it when skipped/restarted, and treat Focus/mute/notification denial gracefully. Apple's notification framework supports system delivery when the app is backgrounded; that does not guarantee an audible alert under every phone setting. Source: [Apple local notifications](https://developer.apple.com/documentation/usernotifications/scheduling-a-notification-locally-from-your-app).

### 4.5 Comfort and visual acceptance targets

- Start a saved routine within two taps from Today.
- Complete an unchanged set with one tap; editing must not require opening a separate full screen.
- Resume a session without replaying onboarding or cloud errors.
- At normal text size, show useful anatomy and the primary workout action without the demo's large marketing-heading gap.
- Test small and large iPhones, portrait, keyboard open, largest supported Dynamic Type, VoiceOver, Increase Contrast, and Reduce Motion.
- Use a concise status message for local save versus cloud sync; the user should never mistake one for the other.
- Evaluate with realistic long exercise names and populated history, not only empty mockups.

## 5. Recovery and training science: evidence review

### 5.1 Terms the app must not conflate

**Training exposure** is recorded exercise/set/load/effort. **Fatigue** is a reduction in capacity, which Trainer usually does not directly measure. **Soreness** is a subjective symptom. **Muscle damage** is a distinct physiological phenomenon. **Adaptation** is longer-term change. **Readiness** is an operational decision incorporating context, performance, and user feedback.

A phone log cannot infer all of these from elapsed hours. An estimate may still organize training, but its user-facing explanation must describe what is observed and what is assumed.

### 5.2 Evidence table

Confidence is a practical product judgment about the stated implication, not a formal GRADE rating.

| Topic and source | Finding and population | Limitations | Trainer implication / confidence |
|---|---|---|---|
| Failure and acute recovery — [Morán-Navarro et al., 2017](https://pubmed.ncbi.nlm.nih.gov/28965198/) | Ten resistance-trained men completed bench/squat protocols; failure produced larger performance declines and slower recovery than non-failure conditions, including a volume-matched comparison | Small male sample, specific protocols; no validation of individual muscle percentages | Record effort; do not treat equal tonnage as equal fatigue. Moderate confidence in direction, low in universal coefficients |
| Proximity to failure — [Robinson et al., 2024](https://link.springer.com/article/10.1007/s40279-024-02069-2) | Exploratory meta-regressions linked closer estimated RIR to greater hypertrophy; strength results differed | RIR inferred from study descriptions; modest model fit; authors caution about exact dose response | Offer goal-aware suggestions; do not require failure or assign an exact growth probability. Moderate |
| Failure versus RIR — [Refalo et al., 2024](https://pubmed.ncbi.nlm.nih.gov/38393985/), [author repository](https://dro.deakin.edu.au/articles/journal_contribution/Similar_muscle_hypertrophy_following_eight_weeks_of_resistance_training_to_momentary_muscular_failure_or_with_repetitions-in-reserve_in_resistance-trained_individuals/25538266) | Eight-week trained-person study reported similar quadriceps hypertrophy with failure or approximately 1–2 RIR | Local muscle outcome and short intervention; not all exercises/populations | Leaving repetitions in reserve can be a legitimate default; failure is optional. Moderate |
| Weekly volume/frequency — [Pelland et al., published online 2025; 2026 issue](https://pubmed.ncbi.nlm.nih.gov/41343037/) | 67 studies, 2,058 participants, predominantly male; volume associated with adaptations with diminishing returns; fractional indirect-set counting fit better than alternatives | Aggregate meta-regression, mixed studies; not a recovery equation or individual optimum | Report direct and indirect volume separately; schedule frequency around feasible volume. Moderate |
| Muscle damage/adaptation — [Damas et al., 2016](https://pubmed.ncbi.nlm.nih.gov/27219125/) | Across training, damage attenuated; integrated protein synthesis related to hypertrophy after early damage subsided | Mechanistic longitudinal evidence, not a personal recovery timer | Do not reward soreness or describe microtears as the goal. Moderate |
| RIR estimation accuracy — [Halperin et al., 2022](https://pubmed.ncbi.nlm.nih.gov/34542869/) | Scoping review/exploratory meta-analysis found roughly one-repetition average underprediction, with substantial heterogeneity | Average error does not imply a correction for every user; estimates vary with context | Treat RIR as noisy optional input; include plain-language anchors and “unsure.” Moderate |
| Rest intervals — [Singer et al., 2024](https://pubmed.ncbi.nlm.nih.gov/39205815/) | Nine studies; small possible hypertrophy benefit for rest over 60 seconds, with broad overlapping estimates; no appreciable extra benefit detected beyond 90 seconds in that analysis | Few heterogeneous studies; absence of detection is not proof all longer rests are equivalent | Permit flexible rest and easy extensions; do not enforce a universal 60-second timer. Moderate |
| Sleep restriction — [Saner et al., 2020](https://pubmed.ncbi.nlm.nih.gov/32078168/) | 24 healthy young men; five nights with four hours in bed reduced myofibrillar protein synthesis compared with normal sleep; exercise condition differed | Severe short-term restriction, small male sample, mechanistic endpoint | Offer sleep context; do not convert each lost hour into an invented recovery penalty. Moderate directional evidence, low for personalized coefficients |
| Protein and adaptation — [Morton et al., 2018](https://pubmed.ncbi.nlm.nih.gov/28698222/?otool=inlvulib) | Meta-analysis found protein supplementation can improve resistance-training adaptations | Group averages depend on intake/population; not a supplement requirement or immediate readiness measure | Optional basic education; no supplement upselling or nutrition-derived heatmap adjustments. Moderate |
| Lactate and DOMS — [Schwane et al., 1983](https://pubmed.ncbi.nlm.nih.gov/27409551/) | Level versus downhill running dissociated elevated lactate from later soreness | Older running study, not a full modern DOMS mechanism | Reject “flush lactic acid to cure next-day soreness” messaging. High confidence against that simple explanation |

**Excluded source:** [Hughes et al., PMID 33337690](https://pubmed.ncbi.nlm.nih.gov/33337690/) appeared in search results for RIR accuracy, but its PubMed record labels it a retracted publication and links a retraction. Its results are not used in this brief. This is why reading publication records matters more than collecting favorable snippets.

### 5.3 What the evidence does not establish

- Exact recovery deadlines for every muscle after every exercise.
- A clinically validated score derived from sets × reps × weight.
- That soreness means productive growth, or that no soreness means no growth.
- That a recovered muscle map proves joints/tendons are ready or pain is safe.
- That more weekly volume always improves results for a particular person.
- That a single optimal frequency, rest interval, or RIR applies to all goals.
- That sleep, nutrition, sex, age, or wearable readings can be translated into precise per-muscle multipliers without validation.

### 5.4 Practical coaching policy

**Recommendation:** begin with editable, conservative templates and progression based on comparable performance. Example: when the user reaches the upper end of their chosen rep range with acceptable reported effort across the planned sets, suggest the smallest available load increase. Otherwise retain the load, adjust reps, or ask for a short check-in. This is a transparent product rule, not a guarantee of adaptation.

Do not force progression every week. Do not compensate for a missed workout by automatically doubling volume. Do not prescribe a deload solely because a color became red. Use repeated performance changes, user feedback, and schedule context; explain the reasons and permit override.

For an initial UX default, offer editable rest presets such as 2–3 minutes for demanding compound work and 1–2 minutes for accessories. These are convenience presets, not evidence-derived universal optima. Let users extend rest immediately.

For pain, allow users to mark a movement/region unavailable and exclude it from automatic suggestions. Do not diagnose the cause or return a “safe to train” verdict. Keep any advice brief and contextual rather than adding repetitive warning screens.

## 6. Proposed recovery model and validation plan

This section is an **engineering proposal requiring calibration**, not a published or validated physiological model.

### 6.1 Recommended version 1 behavior

Display three separate layers:

1. **Recent training exposure:** completed working sets, effort if known, exercise/muscle mapping, and elapsed time.
2. **Estimated recovery state:** a coarse interpretation of decaying exposure with visible uncertainty.
3. **User feedback:** soreness/readiness/pain restriction, timestamped and not used to rewrite the workout log.

Use labels as the default; an optional percentage may serve reference familiarity but must be explicitly an estimate. Do not promise an exact “ready at 10:34” time. If showing a projection, use a broad range and explain that new training or feedback changes it.

### 6.2 Auditable computation structure

For muscle group `m`, calculate a modeled exposure index from completed set events:

```text
exposure_m(t) = sum over completed sets s:
    contribution(s,m) × effortWeight(s) × decay(t - completedAt_s)

decay(age) = exp(-ln(2) × max(age, 0) / halfLife)
```

The exponential is chosen for smooth, monotonic behavior and simple recomputation. It is **not evidence that human recovery follows one exponential**. Parameters and status thresholds must be stored in a versioned model configuration, not scattered through UI code.

Parameter policy:

- Base exposure on working sets; show warm-up exposure separately and do not silently count it as equivalent hypertrophy volume.
- Primary and secondary muscle mappings are curated estimates. An indirect-set factor of 0.5 can be offered for a weekly volume display because the reviewed meta-regression evaluated fractional counting, but this does not prove a 0.5 fatigue contribution for every exercise.
- Avoid made-up muscle-specific half-lives. Prototype with documented sensitivity scenarios, then choose conservative defaults through user testing; leave uncertain values configurable.
- Keep unknown effort distinct from high effort. If a numerical fallback is needed, document it and show reduced confidence rather than writing fabricated RIR into saved sets.
- Effort and novelty can influence explanations first. Add numerical modifiers only after documenting their rationale and checking sensitivity; do not multiply several weak assumptions into apparent precision.
- Do not normalize every user's past maximum to “fully fatigued.” An unusually hard session must not redefine all earlier history.
- Keep drawing subregions tied to broad modeled groups unless there is data supporting separation.

**Sensitivity exercise for development:** render identical histories using illustrative 18-, 30-, and 48-hour half-lives. These values are test scenarios, not recommendations. If routine selection changes radically, simplify the decision rule or communicate uncertainty rather than choosing whichever curve looks attractive.

### 6.3 Cold start and incomplete data

Before any logs, show “No training history yet.” After a gap, say “Low recorded recent load” rather than certifying full recovery. Ask optionally whether recent workouts were omitted. Mark imports lacking effort/muscle mappings as incomplete. A blank log must never override reported soreness or a movement restriction.

A manual feedback entry may alter the recommendation but should not edit the modeled history. If percentage overrides exist, store author/source, timestamp, expiration policy, and the underlying estimate; provide Clear Override.

### 6.4 Test invariants

| Test | Expected result |
|---|---|
| No new work, time advances | Modeled exposure cannot increase |
| Additional comparable set | Exposure for mapped muscles cannot decrease |
| Unmapped muscle | Unrelated exercise does not change its value |
| Edit/delete/backdate | Derived history recomputes from source events |
| kg/lb change | Same workout gives equivalent exposure and metrics |
| Duplicate sync event | No duplicate training load |
| Missing RIR | Remains unknown in source data |
| Timezone/DST change | Elapsed-time decay remains correct |
| Future timestamp | Flag or exclude; do not silently create negative-age biology |
| Restriction versus low exposure | Recommendation honors the restriction |
| Model update | Results record model version; old source data remains recoverable |

After several weeks of actual use, compare predictions with user-reported readiness and comparable exercise performance. Report disagreements and tune cautiously. This is personal usability calibration, not clinical validation or proof of injury prevention.

## 7. Free cloud storage and sync decision

### 7.1 Evaluation criteria

“Best” here means best for **one person, one primary iPhone, Linux development, no Trainer signup, no required paid plan, optional existing-provider login, small structured records, and long-term recoverability**. It does not mean the universally best backend.

| Option | Current free provision / setup | Main advantage | Main cost or limitation | Verdict |
|---|---|---|---|---|
| Google Drive private app storage | Existing Google account plus a Cloud project, Drive API, and OAuth client | No app server; narrowly scoped private app files; portable HTTP API | Must build merge/retry logic; OAuth testing-mode expiry; shares account storage; no turnkey realtime database | **Default for Trainer** |
| Firebase Spark + Firestore + Google authentication | Firestore Standard lists 1 GiB storage, 50k reads/day, 20k writes/day, 20k deletes/day and 10 GiB/month egress | Apple SDK handles offline cache/reconnection; purpose-built document sync | Firebase project/auth/rules configuration; xtool dependency proof needed; same-document changes use last-write-wins | **Best fallback for stronger multi-device emphasis** |
| Supabase Free | Lists 500 MB DB, 1 GB file storage, 5 GB egress; projects pause after one inactive week | SQL, row-level security, portable APIs | App must implement offline sync; pausing is poor for an occasional personal utility | Not simplest for this request |
| CloudKit private database | Requires eligible Apple developer capabilities plus user iCloud availability | Native Apple identity and sync integration | Free Apple account capability table does not include CloudKit; Linux provisioning needs proof | Prefer only if paid membership already exists and integration succeeds |
| Manual Files export to iCloud Drive/other provider | Uses user-selected document destination | Simple backup path and no custom backend | User-driven export/import; not automatic sync | Required fallback, not the sync solution |

Sources: [Drive app storage](https://developers.google.com/workspace/drive/api/guides/appdata), [Drive pricing/limits](https://developers.google.com/workspace/drive/api/guides/limits), [Firebase pricing](https://firebase.google.com/pricing), [Firestore offline behavior](https://firebase.google.com/docs/firestore/manage-data/enable-offline), [Supabase pricing](https://supabase.com/pricing), [Apple capability table](https://developer.apple.com/help/account/reference/supported-capabilities-ios). The Apple table's capability marks were inspected in the browser because text extraction dropped them.

The Firebase option concerns **Firestore**, not Firebase Cloud Storage buckets. The current pricing page does not offer the latter on Spark; do not accidentally introduce a billing requirement by using a bucket for backups/media.

### 7.2 Why Drive wins for this specific app

The workout library and database are small; there is no social feed, media platform, or server-side coach. A narrow Drive connection avoids maintaining a separate user system and hosted application backend. Use REST through `URLSession` where practical; use a maintained native OAuth integration after cross-build testing.

This trades less service infrastructure for some application sync code. If the user expects frequent concurrent editing from multiple devices or a web editor, Firestore may become the better choice. Do not claim Drive automatically supplies those semantics.

**Current cost qualification:** Google's current limits page says standard usage incurs no additional cost, but also announces planned charges for exceeding request quotas later in 2026. A personal text-log app should remain far below published thresholds, but this is an estimate, not a permanent-price guarantee. Do not enable billing or upgrade a plan as part of setup without explicit approval. Source: [Drive limits](https://developers.google.com/workspace/drive/api/guides/limits).

### 7.3 Drive authentication and setup plan

1. Create a Google Cloud project owned by the user; enable Drive API.
2. Configure an iOS OAuth client with the final bundle identifier and native callback configuration.
3. Request `drive.appdata`, not access to all Drive files. The documented scope is non-sensitive, and the hidden app-data folder is accessible to the creating app rather than the general Drive UI. Source: [app-data guide](https://developers.google.com/workspace/drive/api/guides/appdata).
4. Use Google's supported native sign-in flow or a maintained OAuth implementation with system-browser authorization and PKCE. Do not embed an OAuth client secret or service-account key in the app. Sources: [Google iOS integration](https://developers.google.com/identity/sign-in/ios/start-integrating), [native OAuth](https://developers.google.com/identity/protocols/oauth2/native-app).
5. The user signs in directly to Google and grants the narrow scope. Trainer remains usable if they cancel.
6. Store tokens securely in Keychain. Never include tokens in exported JSON, diagnostics, screenshots, or Git.
7. Test token refresh, revoked access, denied consent, reinstall, and account switching.

**Maintenance trap:** external OAuth apps left in Testing generally receive refresh tokens that expire after seven days when requesting scopes beyond basic identity. Drive access is outside that exception. Evaluate Google's production publishing/verification requirements for this personal app; do not describe “publish” as automatically requiring public distribution or assume verification is never needed. An interim testing setup must clearly disclose its repeated-login behavior. Source: [Google OAuth token expiration](https://developers.google.com/identity/protocols/oauth2).

Google's iOS SDK supports SwiftPM, but its official setup is written for Xcode. SwiftPM availability alone is not proof of xtool compatibility. If the SDK fails to cross-build, evaluate a documented native OAuth flow rather than forcing an embedded webview or weakening security.

### 7.4 Proposed synchronization design

**Recommendation:** use the local transactional store as the immediate source of truth and sync immutable, versioned record operations in small batches. For one user this can remain modest; avoid uploading the entire live SQLite file.

Each operation should contain an operation UUID, entity UUID, entity type, schema version, originating device ID, monotonic device sequence, parent/base revision, operation kind, payload, and timestamp. Timestamps are for display; they are not a sufficient conflict-resolution mechanism.

Algorithm:

1. Commit the workout edit and outbox operation in one local transaction.
2. Upload a batch with stable operation IDs. Retry safely; deduplicate by operation ID even if an ambiguous upload produced duplicate remote files.
3. Download unseen batches, validate schema/size/content, and apply transactionally.
4. Merge independent records automatically. If two devices changed the same entity from the same base revision, retain both versions and offer a concise choice; do not silently replace a newer workout.
5. Keep deletion tombstones so an older device cannot resurrect deleted records.
6. Acknowledge synchronization only after upload/download/apply succeeds. Keep separate local-save and cloud-sync status.
7. Begin with a simple listing strategy for small histories. If using Drive change tokens, store them durably and implement a full-rescan fallback. See [Drive changes](https://developers.google.com/workspace/drive/api/guides/manage-changes).
8. Add versioned snapshots for faster restore. Do not compact away operations/tombstones until their recovery and offline-device implications are understood. An old offline device must not be allowed to overwrite a new snapshot.

Sync on foreground, after a finished workout, after meaningful edits, and on explicit Sync Now. Background work is best effort; do not promise continuous synchronization while iOS suspends the app. Surface the last successful sync time.

Required states: Local Only, Connecting, Synced, Pending, Offline, Sign-in Needed, Conflict, Storage/Quota Error. Signing out disconnects cloud access while retaining local data unless the user explicitly chooses removal. Switching Google accounts must not automatically upload the previous account's records to the new account.

### 7.5 Privacy, backups, and free-tier limits

Use local file protection and HTTPS. Cloud-provider encryption is not the same as end-to-end encryption controlled only by the user; do not advertise E2EE unless implemented with a workable cross-device key-recovery scheme.

Keep text records and original exercise IDs in sync; avoid photos/video in v1. Export versioned JSON for full restoration and CSV for analysis. Include units, timezone context, custom exercises, routines, and check-ins. Exclude credentials and temporary caches.

Retain multiple dated backups and test restoration into an empty store. A cloud mirror can mirror accidental deletion, so it is not by itself a backup. Validate imports before committing them; support dry-run counts and reject unsupported schema versions without altering current data.

## 8. Linux and xtool feasibility

### 8.1 Official toolchain findings

[xtool](https://github.com/xtool-org/xtool) supports SwiftPM-based iOS apps, signing, device installation, and Apple Developer Services operations. Its repository documentation is the authoritative starting point, rather than similarly named third-party plugins.

The current [Linux installation guide](https://raw.githubusercontent.com/xtool-org/xtool/main/Documentation/xtool.docc/Installation-Linux.md) specifies Swift 6.4, an Xcode 27 archive supplied by the user, `usbmuxd`, and an architecture-appropriate AppImage. These are the guide's current versions, not versions verified on this machine. Pin compatible releases rather than blindly assuming the repository's moving main branch matches an older installed release. Apple download authentication and license acceptance require the user.

The [first-app tutorial](https://raw.githubusercontent.com/xtool-org/xtool/main/Documentation/xtool.docc/First-app.tutorial) uses `xtool new`, `xtool.yml`, and `xtool dev`, then USB pairing, Developer Mode, and developer trust as needed. It describes provisioning/signing/installing the app and rerunning development builds. It does not establish that every third-party Swift package, extension, entitlement, or Xcode build phase works on Linux.

### 8.2 Observed environment snapshot

Read-only checks in this research session found:

| Item | Observation |
|---|---|
| OS / CPU | Kali GNU/Linux Rolling, x86_64 |
| Swift | Executable found through swiftly; `swift --version` timed out after 15 seconds |
| xtool | Executable present; invocation failed because a suitable `fusermount` binary was unavailable |
| Device tools | `usbmuxd` and `idevice_id` present on PATH |
| Node | v22.22.1; npm present |
| Codex CLI | Not on PATH in this desktop task's shell; this does not prove it is absent from the user's separate CLI environment |
| Phone / Apple account | Not inspected or authenticated; no device installation attempted |

No software was installed and no global configuration was changed. Before development, diagnose the Swift launcher and either satisfy the AppImage's supported FUSE requirements or follow its documented extraction route. This brief does not claim those repairs have been made.

### 8.3 Signing realities

Apple documents free Personal Team limits including seven-day provisioning profiles and a maximum of three installed apps per device. That makes recurring reprovisioning part of the personal-app workflow. Source: [Apple developer account overview](https://developer.apple.com/help/account/basics/about-your-developer-account).

xtool's setup documentation distinguishes paid API-key authentication from password-based authentication using private Apple APIs. This is a maintenance dependency, not an Apple-supported guarantee that the free Linux workflow will remain unchanged. Have the user authenticate through xtool's intended flow without exposing credentials in chat or logs. Source: [xtool setup guide](https://raw.githubusercontent.com/xtool-org/xtool/main/Documentation/xtool.docc/Installation-Linux.md).

The current Apple capability table includes HealthKit and keychain sharing for the free Apple Developer column but not CloudKit or push notifications. Availability in that table still does not prove xtool successfully provisions a particular entitlement; test the actual profile. Local rest notifications do not require building a remote-push backend. Source: [Apple capability table](https://developer.apple.com/help/account/reference/supported-capabilities-ios).

### 8.4 Minimum proof before full implementation

1. Record working Swift/SDK/xtool versions and device iOS version.
2. Create the minimal SwiftUI app, assign a stable bundle ID, and install it over USB.
3. Write a local test record, relaunch, rebuild, and install an update without deleting the app. Confirm the record survives.
4. Verify a local notification and correct timer restoration after backgrounding.
5. Verify OAuth callback and secure token storage before choosing the cloud dependency stack.
6. Document renewal and recovery after signing expiration. Never recommend deleting the app as the first troubleshooting step when it contains the only copy of workout data.

The baseline should not depend on a macOS-only simulator, live SwiftUI previews, or remote macOS CI. An optional Mac can improve UI automation later, but it is not assumed available.

## 9. Codex CLI design/research tooling

The task here is research, so no plugins were installed. The following is a specific, evidence-backed setup recommendation for the eventual CLI session.

### 9.1 Recommended tools

| Tool | What it improves | Limitation / decision |
|---|---|---|
| Microsoft Playwright MCP | Reference browsing, DOM measurements, phone-sized web inspection, screenshots | Browser testing only; cannot establish native SwiftUI correctness |
| Figma remote MCP | Shared design frames, variables, assets, design context; supported write workflows | Optional; needs Figma OAuth and sufficient plan limits. Do not make a paid seat a project prerequisite |
| Official Codex skills/MCP support | Repeatable review checklists and documented tool configuration | Check installed CLI version; do not copy another agent's plugin commands |
| Native screenshots and an iPhone QA checklist | Real keyboard, Dynamic Type, safe-area, haptic and lifecycle review | Requires physical-device testing; browser mockups are insufficient |

Sources: [Playwright MCP](https://github.com/microsoft/playwright-mcp), [Figma Codex setup](https://developers.figma.com/docs/figma-mcp-server/remote-server-installation/), [Codex MCP documentation](https://learn.chatgpt.com/docs/extend/mcp?surface=cli), [OpenAI plugin packaging](https://developers.openai.com/plugins/build/plugins).

### 9.2 Documented setup examples

Check local `codex mcp --help` and installed versions first. These are configuration examples, not commands executed during research:

```sh
codex mcp add playwright -- npx @playwright/mcp@latest
codex mcp add figma --url https://mcp.figma.com/mcp
```

Use the official package and pin the verified Playwright MCP version for reproducibility after setup. Figma's remote endpoint avoids requiring its desktop application on Linux. Authenticate directly when prompted. Sources: [Playwright repository](https://github.com/microsoft/playwright-mcp), [Figma installation](https://developers.figma.com/docs/figma-mcp-server/remote-server-installation/).

Figma's current documentation lists limited read-tool access for Starter/View/Collab users, including 20 calls/month for the Starter case; higher limits depend on seat/plan, and some write tools are exempt. This makes it a useful optional tool rather than the foundation of an unrestricted free design-review loop. Source: [Figma rate limits](https://developers.figma.com/docs/figma-mcp-server/rate-limits-access/).

A project-local design-review skill should check native layout, anatomy IDs, accessible labels, realistic populated states, reference fidelity, and save/sync language. It should ask for screenshots and evidence, not merely instruct the model to “make it beautiful.” Do not install an unreviewed collection of generic UI skills just because it advertises design expertise.

### 9.3 Review workflow

1. Preserve reference URLs and a small inventory of screen states.
2. Build Trainer's core components and five populated screen states.
3. Compare at equivalent display sizes, accounting for browser pixels versus iOS points.
4. Review anatomy, active workout with keyboard, exercise search, history, and cloud error states on a physical phone.
5. Fix high-frequency interaction friction before decorative polish.
6. Record exactly which checks ran on Linux, in a browser, or on the iPhone.

No screenshot binaries are included in this Markdown deliverable. The observations above were made from live screenshots/DOM inspection, and their source pages are linked. Fresh screenshots should be captured in the implementation repository when performing visual acceptance tests.

## 10. Architecture, data, assets, and privacy recommendations

### 10.1 Architecture

Prefer a small Swift package structure separating domain logic, local persistence, sync, and SwiftUI. Keep recovery/progression calculations portable enough for Linux unit tests. Select the persistence wrapper only after proving it cross-builds; SQLite provides a practical transactional foundation. Do not make a large dependency framework or Apple-only macro/plugin a requirement before testing it.

Use migration versions from the first release. Core entities:

- Exercise definition: stable ID, names/aliases, equipment, movement pattern, metric type, muscle mappings, provenance/license.
- Routine and ordered routine items: prescribed ranges/rest, set types, supersets.
- Workout session and session exercises: timestamps, status, ordering, notes.
- Set record: stable ID, actual load/reps/duration/distance as applicable, units/semantics, side, set type, completion time, optional effort.
- Readiness check-in: region, soreness, readiness, movement restriction, timestamp.
- Preferences: equipment, units, illustration, accessibility-relevant choices.
- Sync operations/revisions, tombstones, backup metadata, schema/model versions.

Do not encode missing load as zero indiscriminately: a bodyweight exercise, unrecorded load, and zero external load are different states. Store canonical quantities plus original display semantics; never repeatedly convert and overwrite values when the user switches units.

Derived metrics should be recomputable. Keep direct sets and estimated indirect sets distinguishable. PRs must remain exercise/variant-specific. An e1RM formula needs a named method and supported rep/load domain; do not apply it to assistance weight or arbitrary timed exercises. Workout streaks should not punish rest days or pressure daily lifting.

### 10.2 Assets and exercise-library sourcing

[free-exercise-db](https://github.com/yuhonas/free-exercise-db) describes an open/public-domain JSON dataset with over 800 exercises and an Unlicense. It is a candidate seed, not a validated muscle-contribution database. Review the exact pinned dataset, media provenance, names, and technique descriptions before bundling assets. Start with a curated subset of common movements instead of importing everything uncritically.

The wger API page was blocked by an anti-bot page during this review; no license conclusion about its individual media is made here. Original anatomy vectors plus standard system icons are the preferred baseline. Record attribution and license per asset; do not copy Built's branding, anatomy art, screenshots, or exercise media into Trainer merely because they are publicly viewable.

### 10.3 Privacy boundaries

No analytics/ad SDK is needed for a personal app. Keep health/workout details out of routine diagnostic logs. Use a separate test dataset for screenshots and external design tools. Request notifications only when enabling timers/reminders and cloud access only when connecting sync. Defer HealthKit authorization until an actual feature needs specific data types.

Keep secrets out of configuration committed to Git. Public OAuth client identifiers are not equivalent to secret keys; document the difference. Do not use a service-role/admin key in an iPhone app. If choosing Firebase instead of Drive, lock access to the authenticated owner's UID and test access-denied cases; never leave public development rules enabled.

## 11. Delivery sequence and acceptance evidence

| Milestone | Deliverable | Evidence required |
|---|---|---|
| A. Toolchain proof | Minimal native app and repeatable install/update path | Working version manifest; real-phone launch; retained local test record after update |
| B. Local training | Logging, routines, history, export/import | Offline full session; crash/force-close recovery; restore into empty database |
| C. Anatomy and estimates | Original vector map, details, documented model | Consistent view mappings; unknown-data states; deterministic calculation tests |
| D. Guidance | Explainable progression/substitution | Scenario checks; no silent rewrites of completed training; user override |
| E. Cloud | One provider, authentication, sync, conflict handling | Real account round trip; revoke/reconnect; offline edits; duplicate/conflict tests |
| F. Polish | Native interaction and accessibility pass | Phone screenshots and completed manual QA checklist; keyboard and large-text checks |

### Required scenario checklist for the implementation session

- Fresh install works without signup or internet.
- First-run settings are skippable and can be edited later.
- A saved routine starts quickly; exercise order can be changed safely.
- Completing sets persists before the UI shows success.
- Force-close/reopen preserves the active session and completed data.
- Timer survives lock/background; denied notification permission does not break logging.
- Finish is idempotent; repeated taps do not create duplicate sessions.
- History edit/delete/backdate updates charts and estimated exposure.
- Unit switching does not alter equivalent measurements.
- A custom exercise can remain unmapped without false muscle estimates.
- Small muscle targets have a usable list alternative.
- Missing history and manual feedback remain visibly distinct.
- JSON restore preserves IDs, units, order, notes, routines, and check-ins.
- Corrupt or newer-version imports fail without damaging current data.
- Replayed sync operations do not duplicate sets.
- Concurrent edits and delete-versus-edit conflicts preserve recoverable data.
- Revoked authentication retains local functionality.
- Account switching does not leak old records to the new account.
- Signing renewal and an in-place update preserve the database.
- VoiceOver, large text, Reduce Motion, small screens, and numeric keyboard states work on-device.

## 12. Remaining user/device questions and research limitations

These questions do not prevent using this brief, but determine setup and defaults:

1. Which iPhone and iOS version will run Trainer?
2. Is the Apple developer account free or already paid?
3. Is an existing Google account acceptable for the proposed private sync?
4. Is sync mainly for reinstall/backup and occasional second-device use, or frequent concurrent multi-device editing?
5. What equipment, units, schedule, and primary strength/hypertrophy goals should initialize the optional preferences?

**Verified research boundaries:** Built's public demo and App Store screenshots were inspected; native Built/Hevy/Strong/Fitbod apps were not installed. No internal algorithm was reverse-engineered. Some PubMed/publisher/PMC pages intermittently returned minimal content or anti-bot responses; conclusions are limited to retrieved abstracts and accessible records. The Built soreness/injury article and wger API page were unavailable. No cloud account was created, OAuth flow completed, SDK cross-build verified, or iPhone installation performed.

**Completion of this research phase means:** the references have been studied, evidence and caveats are recorded, an actionable design and feature direction is specified, the cloud alternatives have a reasoned choice, the recovery model has explicit limits, and the implementation risks have concrete tests. It does not mean those future implementation tests have already passed.
