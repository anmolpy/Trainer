# Trainer — Work Summary

**Date:** October 12, 2026  
**Status:** Substantial local-app development milestone. The end-to-end assignment is not finished: native compilation, signing, iPhone testing, further polish, and optional cloud sync remain outstanding.

## Environment and tools

- Inspected the project folder and read `Trainer-Research-Brief.md`.
- Confirmed development is on the headless **maili** server running Ubuntu 26.04.1, x86_64, without an attached iPhone.
- Installed **Swift 6.4.0** and **xtool 1.21.0** user-locally; verified xtool's release checksum and supported commands.
- Installed **Playwright 1.64.0** with headless Chromium for reference research and screenshots. Resolved missing Linux libraries locally without replacing system libraries.
- Inspected **Codex CLI 0.162.1** and its official tooling documentation. Used reproducible browser scripts rather than desktop-only integrations.
- Recorded the intended deployment environment: **iPhone 12 mini, iOS 26.2, primary Kali computer, free Apple developer account**. These details were supplied by the user, not verified through a device connection.

## Research and design

- Inspected Built Workout's live demo across male/female illustrations and front/side/back views.
- Tested muscle selection, detail links, heatmap visibility, recovery adjustment, reset, and three sharing previews without sending anything externally.
- Captured reference screenshots, interaction notes, and measured control styles/layouts.
- Inspected Built's App Store screenshot gallery and reviewed official Hevy, Strong, and Fitbod materials.
- Reviewed available Built article text and independently retrieved nine scientific abstracts covering effort, recovery, hypertrophy, volume, rest, sleep, and repeated-bout effects.
- Recorded access limitations: several live blog routes returned HTTP 500; complete live-page coverage is not claimed.
- Defined a dark native design system with orange accents, four tabs, accessible list alternatives, and a pinned Start/Resume action.
- Created original anatomy vectors and a Trainer app icon. Reviewed the vectors in a browser and revised silhouette/side-arm layering. These are asset reviews, not native iPhone validation.

## App source implemented

The project separates portable business logic in `Sources/TrainerCore` from Apple UI/services in `Sources/Trainer`.

### Today and recovery

- Front, side, and back selectable muscle maps with consistent muscle identities.
- Broad/narrow illustration preference, heatmap toggle, selection outline, and muscle-list alternative.
- Muscle detail sheets with recent training, direct/indirect weekly sets, relevant exercises, and estimate explanations.
- Optional soreness, readiness, sleep, and movement-restriction check-ins.
- Explainable local routine recommendations with user override.
- Versioned exposure-based recovery heuristic; missing history displays as unknown. Model assumptions and scientific limitations are documented.

### Workout logging and routines

- Empty workouts, repeat-session starts, and editable saved routines.
- Curated offline library of 26 exercises, search/filtering, technique notes, and equipment-aware substitutions.
- Custom exercise creation, renaming/muscle remapping, and deletion safeguards for referenced definitions.
- Sets, reps, load, timed work, unilateral side, warm-ups, optional RIR, notes, rest targets, exercise ordering, and superset labels.
- Previous-session values, set completion/undo, and autosaved active-session state.
- Deadline-based rest timing and optional Apple local-notification source.
- Finish/discard safeguards and configurable progression ranges/increments with explicit accept/keep-plan actions.

### History and data

- Session list, details, editing/backdating, deletion, repeating, and saving sessions as routines.
- Weekly direct/indirect muscle volume and exercise-specific trends/records for estimated 1RM, load, reps, duration, and assistance.
- Canonical kilogram storage with kg/lb display conversion.
- Atomic, versioned local JSON persistence; mutations are saved before success is published to the UI.
- Full JSON backup/export, validated imports, and CSV export.
- Import conflict protection: divergent records and deletion conflicts are rejected instead of silently replacing local work.
- Explicit local-only status. No cloud authentication or synchronization is implemented.

## Early device milestone

Created a separate minimal native app under `milestones/DeviceProbe` to test:

1. Installation and launch.
2. Persistent counter storage across relaunches.
3. Rest deadlines and notifications through screen locking.
4. Data retention after an in-place update.

Attempted its build. A non-interactive invocation encountered a SwiftNIO error; an interactive-terminal attempt reached the Xcode archive prompt. It was canceled because no Apple SDK archive is available. **No native `.app` or IPA has been produced, signed, installed, or tested.**

## Verification completed

- **25 Linux XCTest tests passed with zero failures.**
- Covered persistence/reload, backup round trips, subsecond timestamps, invalid imports, stale/deletion conflicts, unit stability, session identities, idempotent finishing, recovery behavior, timer deadlines, progression, restrictions, and metric semantics.
- SwiftUI source passed syntax parsing. This does **not** verify Apple API types, linking, runtime behavior, or rendering.
- Verified the Swift package selects the native target when `TRAINER_IOS=1` is set.
- Extracted the source handoff into a separate temporary directory and reran the same tests and syntax checks successfully using the installed host toolchain.
- Checked shell syntax, icon dimensions, and archive contents. The handoff excludes tool downloads, build caches, SDKs, Python caches, and signing files.

| Area | Implementation | Build verification | iPhone validation |
|---|---|---|---|
| Portable core | Implemented | Passed on Linux | Not performed |
| Trainer SwiftUI app | Main local flows implemented | Syntax only; SDK missing | Not performed |
| Device probe | Implemented | Blocked by missing SDK | Not performed |
| Anatomy/icon | Original initial assets | Browser asset review only | Not performed |
| Cloud sync | Not implemented | Not performed | Not performed |

## Deliverables

- [README](README.md)
- [Setup, build, signing, and installation guide](docs/SETUP.md)
- [Physical-device checklist](docs/DEVICE-TESTING.md)
- [Validation report](docs/VALIDATION.md) and [test output](docs/test-results.txt)
- [Research log](docs/RESEARCH.md), reference screenshots under `docs/reference`, and [design notes](docs/DESIGN.md)
- [Scientific evidence](docs/EVIDENCE.md) and [recovery-model documentation](docs/RECOVERY-MODEL.md)
- [Cloud feasibility evaluation](docs/CLOUD.md)
- [Toolchain versions](docs/toolchain.json) and [asset inventory](docs/ASSETS.md)
- [Resumable checklist](docs/PROGRESS.md)
- Setup/test/build/install/research/handoff scripts under `scripts`
- [Portable source archive](dist/Trainer-source.tar.gz) with an accompanying SHA-256 file

The archive was created before this summary; `workSummary.md` is a separate addition to the project folder.

## Remaining work and next steps

1. Obtain Xcode 27 through the user's own Apple login and license acceptance. Supply the local archive path and install its SDK using xtool.
2. Compile the probe and full app with the real Apple SDK; resolve any native compiler/linker issues.
3. Authenticate, pair, provision, sign, and install on the primary Kali machine. Keep credentials out of chat and the repository.
4. Complete the probe and full-app iPhone acceptance scenarios, including persistence, background timing, backup restore, and updates retaining data.
5. Review actual iPhone screenshots and interactions; refine anatomy, layout, keyboard behavior, Dynamic Type, VoiceOver, haptics, and gym comfort.
6. Finish remaining refinements such as goal-specific guidance and automatic superset navigation. Current history is a list rather than a calendar; effort entry uses RIR rather than a separate RPE field.
7. Evaluate native OAuth/Keychain compatibility before selecting and implementing one cloud provider. Google Drive app-data storage is the preferred candidate, not a verified integration. Manual exports are backups, not automatic sync.

**No native visual, interaction, signing, or device reliability claim has been made based on browser screenshots or Linux tests.**
