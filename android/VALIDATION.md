# Android validation

Verified November 19, 2026 (America/Chicago), on Windows with JDK 21.0.6, Gradle 8.13, AGP 8.13.2, Android platform 36, and Build Tools 35.0.0.

## Results

The final combined command completed with **BUILD SUCCESSFUL**:

```powershell
.\gradlew.bat :core:test :app:assembleDebug :app:testDebugUnitTest :app:lintDebug
```

This workspace used `build-local.ps1` to run the same tasks with the downloaded local SDK and Gradle installation.

| Check | Result |
| --- | --- |
| JVM core tests | 21 passed; 0 skipped/failures/errors |
| Compose + Robolectric UI workflow, API 35 | 1 passed; 0 skipped/failures/errors |
| Debug APK compilation and packaging | Passed |
| Android lint | Passed; 0 errors, 6 dependency-version advisory warnings |
| APK signature verification | Passed, APK Signature Scheme v2 |
| APK package inspection | `com.trainer.android`, version 1.0.0, min API 26, target API 36 |
| Runtime Internet permission | Absent |
| Gradle distribution SHA-256 | Matched the official checksum; pinned in wrapper properties |
| Connected phone/emulator | None available (`adb devices -l`) |

The dependency advisories indicate newer available versions of the pinned Compose BOM, Activity, Lifecycle (two libraries), Core KTX, and Robolectric. They are not correctness errors; this build uses the tested pinned versions.

## Coverage

Core tests cover stable exercise identities; unknown recovery; primary/secondary contributions, half-life decay, warm-up/future-set exclusion; weekly volume; finish validation/idempotence; required load/time and completion undo; repeated-workout identity/effort reset; progression restrictions; kg/lb and 1RM eligibility; Swift date epoch and JSON round trips; required backup fields; duplicate/invalid records; merge/tombstone conflicts; CSV formula protection; absolute rest deadlines; timestamp shifting; equipment/restriction/time-budget planning; baseline target reuse; chronological model evaluation and future-history exclusion; original vector muscle coverage; atomic replacement and validation failure preservation; and unreadable-file preservation.

The UI workflow launches the actual Compose Activity, selects Workout, starts an empty workout, selects Bench press, enters 40 kg, logs/undoes/relogs a set, finishes the session, decodes the saved file to compare it with application state, and opens History. Modal-sheet buttons use Compose accessibility actions because host-side dialog touch routing is not equivalent to a device. This verifies UI wiring and durable state, not physical touch accuracy or visual fidelity.

Reports are generated under:

- `core/build/reports/tests/test/index.html`
- `app/build/reports/tests/testDebugUnitTest/index.html`
- `app/build/reports/lint-results-debug.html`

## Deliverable

`app/build/outputs/apk/debug/app-debug.apk`

- Size: 19,013,441 bytes
- SHA-256: `eca0b4c88481ccf39cf727413463f07bb8dc0792a9fffd0091c632d567881e7a`
- Debug signed; release signing and store publication have not been performed.

## Device checks still required

These were not claimed as passed:

1. Install and inspect the native screens on small/large phones, landscape, larger fonts, and TalkBack; verify body-map hit targets and the muscle-list alternative.
2. Kill/relaunch during a workout, rotate while editing, and resume a rest timer after backgrounding. Verify notification permission denial/grant and delivery under the device's battery restrictions.
3. Use Android's document picker to export/import files, including a real iOS backup; test conflicting backups and an unreadable saved file. Schema compatibility has automated coverage, but no physical-device migration was performed.
4. Exercise routines, timed/assisted/unilateral sets, custom exercises, substitutions, backdating, and history edits on a device. The automated UI test covers the main logging flow, not every control.
5. Check Android 8 and a current Android release. SDK lint checks API availability but does not replace device testing.

The optional cloud/backend work in the source app remains unconnected. Timer alerts are inexact under Android power management; after reboot, reopen Trainer to reschedule a pending alert. The deadline-based visible countdown survives process recreation through local persistence.
