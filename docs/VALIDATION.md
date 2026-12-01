# Current validation — 2026-10-18

The full Trainer app compiles and links for arm64 iPhone with xtool 1.21.0, Swift 6.4 and the iOS 27 SDK. The final unsigned IPA packaging build passed without compiler warnings. `docs/native-build-results.txt` records the final build; `dist/Trainer-unsigned.ipa` passed ZIP integrity checks and contains the expected `com.maili.trainer` bundle, version 0.1.0 (1), minimum iOS 17.0, and a Mach-O arm64 executable. It has no provisioning profile and requires signing before device installation.

30 Linux core tests pass (`docs/test-results.txt`). The backend's 25 tests passed in the preceding live-service integration verification. See [coaching validation](COACHING-VALIDATION.md) for verified Supabase policies, Gemini plan generation and Langfuse response/latency/token/cost records.

The remaining goal checks require a signed app on an iPhone and a reachable HTTPS FastAPI server: editable reps and persistence, real-user signup/signin/session renewal, cloud history upload, ML suggestions and accepting/saving an AI routine. USB pairing now validates, and Trainer was provisioned, signed, installed and verified on the iPhone using the existing primary-laptop certificate. No certificate was revoked. Automatic launch found Trainer but returned a debug-server error; Developer Mode is enabled. Manual launch/runtime interaction remains pending. See `docs/device-install-results.txt` and `docs/SIGNING-REUSE.md`.

| Area | Source | Build / service verification | iPhone verification |
|---|---|---|---|
| Core records/recovery/backup | Implemented | 30 Linux tests pass; native core compiles | Pending |
| Trainer SwiftUI app and coach | Implemented | Native arm64 build and unsigned IPA pass | Pending |
| Supabase history ownership | Implemented | Live database isolation checks pass | Real-user app round trip pending |
| ML suggestions | Implemented | Backend tests pass, including timed histories and whole-date holdout | Pending |
| Gemini plans + Langfuse | Implemented | Real validated plan and priced observation verified | Pending |

## Historical report

The following 2026-10-12 report describes the earlier local-only milestone. Its missing-SDK and build-blocked statements are superseded by the current evidence above.

# Validation report — 2026-10-12

SDK update 2026-10-18: Darwin/iOS 27 SDK installation now succeeds on this server. DeviceProbe builds and links into an unsigned arm64 iPhone app using xtool 1.21.0 + Swift 6.4. Full Trainer compilation and device validation remain unverified. See [setup evidence](SETUP.md#sdk-installation-completed--2026-10-18).

Update 2026-10-18: see [coaching and reps validation](COACHING-VALIDATION.md) for the new changes, 30 passing Swift tests, backend tests and remaining live-service/native checks. The original report below describes the earlier local-only milestone.

## Status definitions

**Implemented source** means code exists and was reviewed/tested where portable. **Build verified** requires compiling/linking that target with its real platform SDK. **iPhone validated** requires execution and recorded evidence on the physical phone. These are separate claims.

| Area | Implemented source | Build verified | iPhone validated |
|---|---|---|---|
| Portable data/recovery/guidance/backup | Yes | Linux Swift 6.4: yes | No |
| Minimal native device probe | Yes | Blocked: Apple SDK missing | No |
| SwiftUI Trainer app | Main local flows present | No; syntax parsing only | No |
| Original anatomy/icon | Yes, initial version | Browser vector review only | No |
| Optional cloud sync | No | No | No |

## Automated evidence

`docs/test-results.txt` records 25 passing Linux XCTest tests (0 failures). Tests cover cold start, monotonic exposure/sensitivity, primary/secondary isolation, warm-up/future exclusion, missing effort, edit/delete recomputation, canonical units, elapsed deadlines, durable reload, backup round trip including subsecond timestamps, failed mutation preserving disk, corrupt/newer imports, duplicate IDs, stale/delete conflict rejection, repeat identities, idempotent finish, previous values without fabricated effort, restricted routine selection, e1RM eligibility, CSV quoting/formula protection, imported active deadlines and invalid timestamps.

`swiftc -frontend -parse Sources/Trainer/*.swift` passes syntax only. `TRAINER_IOS=1 swift package dump-package` shows one Trainer library product targeting Trainer with TrainerCore dependency. This is not native module type checking, linking, signing or execution.

xtool 1.21.0 checksum matches the GitHub release. `xtool sdk status` says Not installed; `swift sdk list` says no SDKs installed. The early probe build was attempted. Non-TTY execution hit a SwiftNIO epoll error; a TTY attempt reached the Xcode archive prompt and was canceled. No unsigned .app or IPA has been produced.

## Browser/reference evidence

Playwright 1.64.0 with headless Chromium 156.0.8078.4 captured Built body/view states and sharing previews. Slider change to 28 and reset to 100 were verified through rendered DOM. Reference layout measurements are stored as JSON. App Store gallery was inspected. Original anatomy contact sheet was reviewed, with silhouette/side-arm layering revised. No browser artifact claims to render SwiftUI or verify native interaction.

## Persistence boundaries

Local store is an atomic versioned JSON snapshot in Application Support, with iOS file protection until first unlock. Each successful mutation writes the full small personal dataset before publishing success. No live database is uploaded. Portable round-trip/failed-validation tests pass; storage-full, power-loss durability, device file protection, large-history performance and force-close timing still need device testing. This is not a SQLite database or a tested automatic migration system. Unsupported schemas are rejected without writes.

## Remaining limitations

- Missing Apple SDK blocks real native build verification; there may be platform API/type issues until that build runs.
- Apple signing, free-account limits/entitlements, expiry/renewal and retained-data updates remain unverified on Kali/iPhone.
- All native visuals, Dynamic Type, VoiceOver, keyboard, haptics, notifications and lifecycle behavior are unvalidated.
- Recovery is a heuristic; no clinical validation. Illustrations are stylized, not medical diagrams. Narrow variant changes proportions only.
- Progression supports configured rep ranges/increments and explicit accept/keep-plan actions. Goal-specific programming and an acceptance audit history are not implemented. Supersets are labels/order/rest controls, not automatic alternating navigation.
- Progress charts include eligible e1RM, highest load, most reps, longest hold and least assistance, with a best-recorded value. Comparability still depends on user-consistent equipment, side and technique. History uses a list, not a calendar.
- Routine editing supports basic prescriptions. Custom definitions can be created, renamed/remapped and deleted when unreferenced; metric/equipment identity changes require a new variant. Separate RPE entry is not present; RIR is supported with an approximate RPE explanation.
- No cloud OAuth, Keychain tokens, outbox, remote conflict resolution, retry/reconnection or provider round trip exists. Import conflict tests must not be described as cloud-sync tests.
- Some live blog routes returned HTTP 500. Research notes distinguish prior brief, accessible web text and current browser observations.

This is a substantial local-app development milestone, **not completion of the end-to-end assignment**. The next required evidence is a legitimate SDK build and the early physical-device probe, followed by iterative native testing and feature/polish completion.

## Handoff checks

The allowlisted source archive was extracted into a separate temporary directory and the same 25-test suite and SwiftUI syntax checks passed there using the installed host compiler/runtime libraries. This checks source-path portability, not a clean Kali provisioning setup. Archive inspection excludes `.tools`, `.build`, `.swiftpm`, `node_modules`, Python caches, Apple SDK archives and signing files. The app icon is a 1024×1024 RGB PNG. Shell scripts pass syntax checking. No app Swift source contains hard-coded machine paths or network endpoints.
