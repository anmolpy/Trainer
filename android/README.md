# Trainer for Android

Native Android translation of the SwiftUI Trainer app, isolated from the iOS project.

**Stack:** Kotlin, Jetpack Compose / Material 3, lifecycle ViewModel + StateFlow, kotlinx.serialization, and atomic local JSON storage. Android 8.0 (API 26) or newer. No server, account, API key, or Internet permission is required at runtime.

Compose is Android's [recommended native UI toolkit](https://developer.android.com/compose). It maps naturally to the existing SwiftUI state-driven screens. The training algorithms live in a separate JVM module so they can be tested without an Android device. Atomic JSON storage preserves the existing iOS backup contract without introducing a second database schema.

## Open and build

Open this `android` directory in Android Studio. Install JDK 21, Android SDK Platform 36 and Build Tools 35.0.0. Configure your SDK through Android Studio, `ANDROID_HOME`, or an untracked `local.properties` containing `sdk.dir=...`.

Windows:

```powershell
.\gradlew.bat :core:test :app:assembleDebug :app:testDebugUnitTest :app:lintDebug
```

macOS / Linux:

```sh
sh gradlew :core:test :app:assembleDebug :app:testDebugUnitTest :app:lintDebug
```

The initial build downloads dependencies. The Gradle 8.13 wrapper is included with its official distribution SHA-256 pinned. AGP 8.13.2, Kotlin 2.2.21, and Compose BOM 2025.11.01 are pinned together.

APK output: `app/build/outputs/apk/debug/app-debug.apk`. Install it with `adb install -r app/build/outputs/apk/debug/app-debug.apk` or Android Studio's Run action. A debug APK is for local testing; publishing requires your own release signing identity.

On the current workspace machine, `build-local.ps1` uses the downloaded toolchain in `.toolchain/`. This directory is ignored and is not required in a source checkout. The normal Gradle wrapper works independently. `setup-sdk.ps1` is a helper for the locally downloaded command-line tools and prompts for required licenses.

## Implemented translation

- Today, Workout, History, and Settings tabs; original dark navy/orange palette.
- Original front/side/back muscle vectors, tappable regions, broad/narrow illustration, shading, and a labeled muscle list.
- The same 26 exercises and two default routines with stable identifiers and technique cues; searchable exercise selection, equipment/muscle filters, and custom exercises.
- Recovery exposure, sensitivity interval, missing-effort indication, weekly direct/indirect volume, soreness/readiness/sleep check-ins, and 24-hour restrictions.
- Suggested sessions selected by equipment, time budget, workload, and restrictions. Per-set ridge-regression corrections only activate after chronological evaluation beats the last-session baseline; evidence and predictions remain attached to saved sessions.
- Autosaved active workouts, load/reps/duration/RIR/warm-up/side editing, completion and undo, prior values, substitutions, reordering, notes, superset labels, and configurable rest/progression.
- Finish/discard confirmations; routine creation/editing/deletion; repeat workouts; history editing, timestamp shifting, completion corrections, deletion tombstones, and save-as-routine.
- Exercise trends and records, including estimated 1RM, load, reps, timed holds, and assistance.
- kg/lb preferences, equipment and training-plan settings, optional notifications, document-picker JSON/CSV exports, bounded/validated JSON imports with preview and conflict rejection.

## Data compatibility and storage

`core` uses the iOS schema-1 property names, UUID identities, kilogram storage, and **seconds since 2001-01-01** timestamps. Export JSON from Trainer on iOS, copy it to Android, and choose Settings → Import JSON backup. CSV is an export format, not a restore format.

An untouched Android installation restores the complete incoming state. An edited installation merges independent records, retains local preferences, and refuses conflicting records or deleted-workout conflicts. It does not silently overwrite existing records. Keep both exports if a conflict requires resolution.

The app writes `files/trainer/store-v1.json` using a synced sibling file and an atomic `java.nio.file.Files.move` (available from API 26), validates before saving, and publishes changes only after a successful write. Unsupported atomic moves fail without replacing the saved file. An unreadable saved file locks mutations and offers export of the original bytes. OS backup is disabled; make explicit exports before uninstalling. The 25 MB limit applies to imports and saved/exported JSON so the app never writes a file it cannot reload.

The Android UI uses native sheets, menus, and forms. It is not a pixel-for-pixel SwiftUI rendering. History changes save per action; session metadata edits explicitly shift completion timestamps when backdating.

## Validation and remaining device checks

See [VALIDATION.md](VALIDATION.md) for the actual build/test results and checks that still require a phone.

Background notifications use inexact `AlarmManager` alarms, so Android power management can delay them. The in-app countdown always uses the saved deadline, including after process recreation. Reopen the app after reboot to reschedule a pending timer. No exact-alarm special access or background service is requested.

The optional backend/cloud work in the source repository was already incomplete and is not connected here. Local learning runs entirely on the device. Recovery estimates retain the original model assumptions; they are not tissue-repair measurements.

## Layout

```text
app/src/main/java/com/trainer/android/  Compose screens, storage model, timer receiver
app/src/test/                          Android UI workflow test (Robolectric)
core/src/main/kotlin/com/trainer/core/  Records, backup validation, recovery, session planner
core/src/test/                         Algorithm and backup regression tests
generate_assets.py                    Reproduce library/vector conversion from Swift sources
```

`generate_assets.py` is a development tool only. The generated Kotlin library and vector files are included, so a standalone Android checkout does not need Python or Swift.
