# Physical iPhone test record

Target: iPhone 12 mini, iOS 26.2; primary host Kali; free Apple account. All boxes initially unchecked. Record actual Swift/xtool/SDK versions, app build, effective application identifier, Team ID (privately), iOS version and results. Attach screenshots without credentials. Browser images do not satisfy any native checkbox.

## Current goal acceptance

Native compile and unsigned IPA packaging passed on this server. Device runtime checks below remain pending. Use the existing signing identity/bundle ID when installing over your current app, and keep a backup.

- [ ] Reps: clear the default 8 and enter 12 on set 1, 6 on set 2, and 15 on another exercise. Tap complete while the keyboard is open. Reopen the workout and verify each value persists independently; blank/zero reps must not complete a set. Verify timed seconds too.
- [ ] Account/storage: with FastAPI reachable over HTTPS, create/sign in to a real Supabase account. Request a history suggestion, verify the completed history appears in your own account, then test sign-out/sign-in and session renewal. Offline workout logging must continue to work.
- [ ] ML: confirm the suggestion shows its method/sample count; sufficient history uses ridge predictions and whole-date holdout error, sparse history is labeled. Check timed-history duration predictions and equipment/recovery exclusions.
- [ ] AI: request a Gemini routine, inspect muscle recovery estimates, review sets/load, save a routine and start a suggested workout. Confirm suggestions do not overwrite an active workout. Check its Langfuse observation for response, latency, tokens and cost.

## Early probe, before real workout data

- [ ] `scripts/device-probe.sh build` succeeds with the legitimate installed SDK.
- [ ] Authenticate directly on Kali, pair/trust iPhone and enable Developer Mode.
- [ ] `scripts/device-probe.sh` installs and the phone launches it.
- [ ] Tap Save five times. Force-close/reopen; counter remains five.
- [ ] Start 20s rest, lock for 30s, reopen; timer is zero. Test allowed and denied alerts.
- [ ] Change probe's visible build label to 2, reinstall over existing app; counter remains five.
- [ ] Record profile expiry and entitlement availability. No CloudKit assumption.

## Trainer acceptance

1. [ ] Fresh install: airplane mode, no registration, Today shows unknown history, 26 offline exercises present.
2. [ ] Create routine with three exercises, reorder, add warm-up/working sets, set rest and superset labels; start and log it offline.
3. [ ] Complete a set, immediately force-close, relaunch and resume. Values, IDs, notes and completion survive.
4. [ ] Start rest, background/lock longer than its duration, reopen. Test extend/skip/restart, notification denial and Focus. No stale second notification after Undo.
5. [ ] Finish: one history record, active session removed, map changes only for mapped working sets. Double-tap finish doesn't duplicate.
6. [ ] Edit/backdate history and change warm-up designation; check estimates and weekly volume recalculate. Delete with confirmation and check recalculation again.
7. [ ] Tap corresponding regions in front/side/back; identity and detail agree. Test both illustration widths, heatmap off, every region through list. Review anatomy alignment and side-view layering.
8. [ ] Largest accessibility text, VoiceOver, Increase Contrast, Reduce Motion. Use long names. Ensure controls/keyboard don't overlap, sheets dismiss, fields announce labels, list is reachable and Start/Resume stays accessible.
9. [ ] Export JSON/CSV through Files. Preserve a dated export outside the app. Restore into empty test installation only after saving the original backup. Verify IDs, routines, custom definitions, notes, check-ins, settings and active draft. Re-import same file: no duplicate records. Edit locally then import stale file: conflict, no data loss. Corrupt/newer schema: rejection.
10. [ ] Cloud reconnection: **not testable; feature unimplemented.** Future acceptance must cover revoke/reconnect, interrupted uploads, replay, offline edits, tombstones, concurrent edits and account switching.
11. [ ] With real-looking test history and active draft, export first, increment app build and run `scripts/install.sh` without uninstalling. Verify both survive. Repeat after free profile renewal.

## Gym comfort and metrics

- [ ] Start routine from Today within two taps; prefilled previous set completes in one deliberate tap.
- [ ] Invalid blank load/reps/duration gets an understandable error and no false completion.
- [ ] Undo completion works and cancels timer alert. Edit after completion persists.
- [ ] Substitute after some completed sets: original sets remain under original exercise; replacement starts without borrowed load/PR.
- [ ] kg/lb switching doesn't change canonical load; dumbbell cue clarifies per-dumbbell convention. Bodyweight versus assistance is obvious.
- [ ] Timed and unilateral sets preserve seconds/side. RIR missing stays unknown and isn't copied as performed effort into a new session.
- [ ] Estimated 1RM labels/eligibility match documentation; direct/indirect weekly sets are separate.
- [ ] Local save error is distinct from cloud status; offline never blocks logging.
- [ ] Take screenshots: Today empty/populated, three body views, muscle sheet, keyboard-open workout, picker, routine, history, large-text settings and import error.

## Feedback template

Build / iOS:
Scenario:
Expected / actual:
Steps to reproduce:
Screenshot filename:
Data preserved? yes/no/unknown:
Severity: blocks use / uncomfortable / cosmetic:

Return the first probe result before relying on full-app behavior. Trainer remains a development build until native compilation, real-device reliability and visual review are complete.
