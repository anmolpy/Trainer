# Trainer Android pre-release audit

**November 26, 2026 · NO-GO for Google Play**

The exact APK supplied is a test-only, debuggable, debug-signed package. Google Play requires an Android App Bundle for this first release. The APK contains only x86-64 native code, so ARM-only phones cannot install it. The audit also found no privacy policy for the workout and check-in data and could not link the package to a committed source revision. No release bundle was available for smoke testing.

## Artifact and scope

| Item | Verified value |
| --- | --- |
| Supplied file | `android/app/build/intermediates/apk/debug/app-debug.apk` |
| SHA-256 | `0d8b302b8e7739cabc8eaa214e241cc58b1e4df909ea527025ec8cf6f785ab69` |
| Size | 18,486,364 bytes |
| App ID and version | `com.trainer.android`, 1.0.0 (1) |
| SDKs | min 26, target 36, compile 36 |
| Modules | One standalone APK; source includes `:app` and JVM `:core`; no dynamic features declared |
| Native payload | One x86-64 AndroidX graphics-path library, `libandroidx.graphics.path.so`; no other ABI |
| Permissions | `POST_NOTIFICATIONS` for opt-in rest timer alerts; signature-protected `com.trainer.android.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` from AndroidX. No `INTERNET`. |
| Signing | APK v2 signature verifies; `CN=Android Debug` |
| Components | Launcher `MainActivity` exported; `RestReceiver` and AndroidX Startup provider private; two exported Compose debug/tooling activities; AndroidX ProfileInstaller receiver exported with `android.permission.DUMP` |
| Libraries | Kotlin, kotlinx.serialization JSON (source pin 1.9.0), kotlinx.coroutines 1.9.0, Compose UI 1.9.5, Material3 1.4.0, Icons 1.7.8, Activity 1.12.0, Lifecycle 2.9.4, Core 1.17.0, graphics-path 1.0.1, Startup and ProfileInstaller. Full package markers in [inventory](evidence/apk-inventory.txt). |
| Other APK | Standard debug output has SHA-256 `eca0b4c88481ccf39cf727413463f07bb8dc0792a9fffd0091c632d567881e7a`; previous documentation and emulator link refer to that path. This verdict follows the supplied intermediate. |
| Provenance | The repo HEAD is recorded in [source-head](evidence/source-head.txt). Android is untracked at that revision. Manifest metadata agrees with the current build script, which does not establish that the code is the same. |

Assumed first Play release, primarily for phones, with free offline use in all intended countries. Account type/date and missing listing inputs come from the brief and were not verified in Console. No backend hostname was authorized. The optional backend outside the Android app is outside the runtime boundary reviewed here. Source and input APK were read only. Release checks used an isolated copy. No third-party scanner received the APK or source. No device with a release package was available, so there are no runtime screenshots or crash logs.

## Findings

### REL-01 — Supplied artifact cannot be uploaded as a first release

**Blocker · Confirmed · Packaging and signing**

- **Evidence.** apk-manifest.txt shows debuggable=true and testOnly=true; apk-signature.txt shows Android Debug; input is an APK.
- **Reproduce.** Run aapt dump xmltree and apksigner verify --verbose --print-certs on the supplied APK.
- **Impact.** Play requires a release AAB for a new app, signed with the upload key. This APK also needs test-package install handling.
- **Proposed fix (small effort).** Build :app:bundleRelease using a dedicated upload key outside the repository. Enroll in Play App Signing.
- **Verify.** Validate the signed AAB with bundletool and jarsigner; inspect generated manifests for debug/test flags and compare the upload certificate to Console.

### REL-02 — Supplied APK excludes ARM phones

**High · Confirmed · Device compatibility**

- **Evidence.** apk-inventory.txt and apk-badging.txt show a single lib/x86_64/libandroidx.graphics.path.so; arm64-v8a absent.
- **Reproduce.** List lib/ entries in the APK ZIP and inspect the native-code line in badging.
- **Impact.** This artifact cannot install on ARM-only phones. The future AAB may contain additional ABIs; it must be checked separately.
- **Proposed fix (small effort).** Build an ordinary, non-device-filtered release bundle. Confirm AndroidX graphics-path is available for arm64-v8a and any intended ABI pairs.
- **Verify.** Inspect the AAB and generated ARM64 split and install through bundletool on an ARM64 phone.

### REL-03 — Android build has no commit-backed artifact provenance

**High · Confirmed · Source integrity**

- **Evidence.** tracked-android.txt is empty, android-status.txt shows untracked android/, and apk-inventory.txt shows differing hashes for the supplied intermediate and documented output APK.
- **Reproduce.** Run git ls-files -- android and SHA-256 both APK paths; compare the documented hash in android/VALIDATION.md.
- **Impact.** The reviewed source and earlier test runs cannot establish what shipped in this exact artifact. A changed module or an Android Studio device-specific build could explain the difference.
- **Proposed fix (small effort).** Before release, capture a clean source revision, locked build inputs and tool versions, commands, and hashes for the AAB and generated outputs.
- **Verify.** Check out that revision into a fresh directory, build the signed release, archive provenance and verify the hash of the artifact actually tested and submitted.

### PRIV-01 — Required privacy policy is missing

**High · Confirmed · Play policy and privacy**

- **Evidence.** The audit input supplies no public policy URL. SettingsScreen.kt:20–55 has document export/import and only a short local-use statement; local-review.txt found no policy surface. Health Content and Services requires a policy in-app and in Console.
- **Reproduce.** Review SettingsScreen and the provided store inputs against Google's health policy.
- **Impact.** Fitness history and check-ins are sensitive, even when processed locally. Play review requires a complete public policy and in-app access.
- **Proposed fix (medium effort).** Publish a public non-geofenced policy and add its link or full text in Settings. Explain records, use, retention/deletion, platform backups, exports, and contact. Complete applicable health categories and Data safety.
- **Verify.** Open the policy in the release app and from an unauthenticated browser; reconcile actual SDKs, document-provider exports and Console answers.

### SIZE-01 — Release build configuration leaves code and resource shrinking off

**Medium · Confirmed · Build optimization**

- **Evidence.** android/app/build.gradle.kts has no release optimization block. Uncompressed DEX for the supplied debug APK totals 60,679,944 bytes.
- **Reproduce.** Inspect the android block and sum APK classes*.dex uncompressed sizes.
- **Impact.** Increases size and may trigger the February 2027 25% thresholds if the actual release exceeds 10 MB DEX. Debug DEX does not establish the release threshold.
- **Proposed fix (medium effort).** Enable R8 and resource shrinking; replace the extended icon dependency if measurements warrant; add only narrowly needed keep rules.
- **Verify.** Measure release DEX and Play-reported percentages, check mapping, then smoke-test JSON import, workout history, recommendations and notifications on optimized APKs.

### PRIV-02 — Backup guidance omits what happens at the selected export destination

**Medium · Confirmed · Backup privacy**

- **Evidence.** SettingsScreen.kt:24–35 writes plaintext JSON and CSV to a document provider; line 55 says training stays on this device. TrainerModel.kt:75–77 exports full JSON or CSV.
- **Reproduce.** Review both export callbacks and Settings copy; check the provider choice on a test device after rebuilding.
- **Impact.** A user may choose a cloud-backed folder or forward an unencrypted file containing training data without understanding the destination's role.
- **Proposed fix (small effort).** Explain that exported files can leave the device and can be read by anyone who can access them. Preserve clear local vs exported data behavior.
- **Verify.** Export a synthetic backup to local and cloud-backed providers and confirm guidance appears before the picker.

### UX-01 — Short rest notifications can arrive after the intended deadline

**Medium · Confirmed · Timer behavior**

- **Evidence.** RestNotifications.kt:19–22 uses an inexact AlarmManager alarm, and android/README.md documents the delay and rescheduling limitation.
- **Reproduce.** Inspect scheduling code and measure actual delivery under screen lock, idle and repeated timers on a phone. Delay was not measured here.
- **Impact.** Users may miss the prompt to start the next set, especially with brief rest periods or under battery restrictions.
- **Proposed fix (small effort).** Explain notification timing in Settings and keep the countdown authoritative. Measure device timing before choosing any scheduling change.
- **Verify.** Compare visible timer and delivery for successive 30–120 second timers across foreground, lock screen, and idle with permission allowed and denied.

## Coverage

A **Pass** applies to the scope in that row. Static results from this APK cannot validate a future signed bundle. **Not tested** marks an applicable check with missing evidence.

| Phase | Check | Status | Evidence or limitation |
| --- | --- | --- | --- |
| 0 | Hash, metadata, components, permissions, SDK markers | Pass | [Badging](evidence/apk-badging.txt), [manifest](evidence/apk-manifest.txt), [inventory](evidence/apk-inventory.txt). |
| 0 | Source/commit linkage and intended package ID | Fail | REL-03. Package matches source; ownership/final ID and previous Console version codes remain unverified. |
| 1 | AAB validation, bundle manifest, generated APK testing, compressed download size | Fail | Required candidate absent. Google lists 500 MB compressed for the base module and 4 GB cumulative for modules/install-time packs. The 18.5 MB debug APK is below these scales, but is a different measurement. [AAB requirement](https://developer.android.com/guide/app-bundle), [size limits](https://support.google.com/googleplay/android-developer/answer/9859372). |
| 1 | API target | Pass | Target 36 meets the mobile requirement effective August 31, 2026. [Target API policy](https://support.google.com/googleplay/android-developer/answer/11926878?hl=en-en). |
| 1 | Signature and upload key; release flags; test tooling | Fail | Signature integrity verified, production signer and flags fail. Debug Compose activities/SDKs present. Upload key comparison requires Console. REL-01. |
| 1 | Version code and package reservation | Not tested | Code 1 is plausible for a first upload. Console package ownership and any existing test uploads were unavailable. |
| 1 | 32-bit counterpart rule | N/A | No 32-bit libraries in supplied APK. |
| 1 | Phone ABI coverage | Fail | No ARM native library. REL-02. |
| 1 | 16 KB LOAD/ZIP alignment for supplied APK | Pass | GNU readelf shows all LOAD alignments at 0x4000. ZIP verification passed. RELRO behavior, runtime and release splits remain open (see native notes). |
| 1 | R8/minify/resource shrink; mapping and native symbols | Fail | SIZE-01. No candidate mapping or matching symbols supplied. Keep rules, release reflection/serialization/JNI and optimization percentages remain untested. [February 2027 thresholds](https://support.google.com/googleplay/android-developer/answer/17492799). |
| 1 | Mock accounts/data, staging/payment identifiers, debug menus/logging | Not tested | Source/dependency review had no relevant indicators apart from debug tooling. No full DEX decompilation or final release artifact. |
| 2 | Fresh release lint and JVM core tests | Pass | On the copied source, Gradle ran 21 core tests, Kotlin compilation and release lint. Release lint reported no issues. This verifies the source copy, not binary provenance. [Gradle log](evidence/release-checks-cached.txt), [lint](evidence/lint-release.txt). |
| 2 | Fresh app workflow tests | Pass | One API 35 Robolectric workout workflow passed in each of debug and release source variants. These are host-side tests without a signed artifact. [Rerun log](evidence/robolectric-offline.txt), [counts](evidence/final-verification.txt). |
| 2 | Instrumented tests | Not tested | No connected device in [ADB inventory](evidence/devices.txt); release AAB unavailable. |
| 2 | detekt/ktlint, Semgrep/mobsfscan/local MobSF | Not tested | Dedicated tools unavailable. Manual source review and local pattern scans used for partial coverage. |
| 2 | jadx/apktool | Not tested | No decompiler available. Alternative AAPT/ZIP dump verifies packaging and manifest only. |
| 2 | Secret scan | Pass | Limited signature scan over Android app/core sources and raw APK entries, with no matches for the patterns used. Dedicated scanner/decompiled content untested; there is no tracked Android history. [Local review](evidence/local-review.txt). |
| 2 | Vulnerability, licenses, abandonment and SDK policy | Not tested | [Release runtime graph](evidence/release-dependencies-cached.txt) and packaged SDK markers inventoried. No current full transitive advisory, license or SDK policy scan. |
| 2 | JS/Dart/C#/OTA surface | N/A | Native Kotlin/Compose project. |
| 3 | Storage and backups, clipboard, notifications, logs | Fail | Private storage and cloud/device backup exclusions verified in source. Exports are plaintext and user-selected; PRIV-02. Notifications have generic text. Runtime logs, clipboard and screenshots untested. LocalStore uses atomic replace; at-rest encryption beyond OS protection was not verified. |
| 3 | Cryptography, keys, dynamic loading and deserialization | Pass | Scoped source review found JSON DTO decoding, size and schema checks, and no application crypto/key store, dynamic loading or Java object deserialization. Transitive SDK internals and malformed-input behavior untested. |
| 3 | Network, trust, endpoints and WebView | N/A | No Internet permission in APK, no app network or WebView path found in source. Document providers can manage user-selected export destinations independently. |
| 3 | Auth, purchases, backend rules, remote AI | N/A | No active client account, payments, backend connection or remote AI in this app. On-device regression only. No hosts probed. |
| 3 | Exported components, intent/PendingIntent, providers, links, SQL and archives | Fail | Test/tooling activities in supplied debug manifest; release manifest untested. Launcher uses MAIN/LAUNCHER; rest PendingIntents explicit and immutable. No app deep links, SQL layer, ZIP import, FileProvider or exposed data provider found. UI overlay/tapjacking behavior untested. |
| 3 | Concurrent mutations, replay and limits | Not tested | TrainerModel uses a Mutex, Backup validates input and store writes atomically; no stress/device test of repeat taps, interrupted saves or large valid imports. |
| 4 | Release install/launch, uninstall/reinstall and core workout/recovery/import flows | Not tested | No release bundle or connected device. Historical Robolectric coverage includes workout, undo, finish and history only. |
| 4 | Min API 26, API 36, newest API, ARM, 16 KB, low RAM, form factors | Not tested | No release candidate/device matrix. |
| 4 | Upgrade and migration from Play | N/A | First release assumed. Cross-platform backup migration and upgrade from debug are separate and untested on device. |
| 4 | Notifications grant/deny/permanent denial/revocation | Not tested | Source permission flow reviewed; device delivery and timing unverified. |
| 4 | Offline, flaky network, server errors, expired sessions, proxy hosts | N/A | Network-server cases do not apply to current Android runtime. Offline behavior of the signed release and document-provider failure handling still need device checks. |
| 4 | Rotation, resize, multi-window, process death, interruption, Android 15/16 UI and background behavior | Not tested | No release device run. |
| 4 | Empty/large/Unicode/malformed input, repeat taps, disk pressure, timezone/clock | Not tested | Static validation and historical unit coverage only. |
| 4 | Dark mode, font scales, TalkBack, touch targets, contrast, RTL/locales and truncation | Not tested | No device or screenshot evidence for release. |
| 4 | Startup, jank, leaks/memory, bitmaps, ANRs, battery/wakeups, data use, seeded Monkey and logcat | Not tested | No release device run or telemetry. |
| 5 | Permission necessity and restricted permission review | Pass | Only opt-in notifications and AndroidX signature permission. No restricted access declared; review release merged manifest again. January 27, 2027 location/contacts/call log changes are inapplicable to this manifest. [Policy deadlines](https://support.google.com/googleplay/android-developer/table/12921780). |
| 5 | Privacy policy and health declaration | Fail | PRIV-01. Declare Activity and Fitness; check other categories against the actual sleep and wellness inputs. Keep recovery claims aligned with the in-app estimate language. [Health policy](https://support.google.com/googleplay/android-developer/answer/16679511?rd=2), [declaration](https://support.google.com/googleplay/android-developer/answer/14738291). |
| 5 | Data safety and consent | Not tested | No draft. The source stores workout/check-in data locally and exports through the user's picker. Map user-initiated transfers against Google's exception and disclose behavior in the privacy policy. Review actual release SDK and Data safety answers before launch. [Data safety](https://support.google.com/googleplay/android-developer/answer/10787469). |
| 5 | Account deletion, billing/subscriptions, ads/Ad ID, UGC, generative AI, finance/gambling/crypto | N/A | No corresponding app features or permissions observed. Local workout predictions are calculations over workout history. |
| 5 | Families/target age, listing claims/graphics, rating, IP, gated reviewer access | Not tested | Listing and audience inputs absent. No login gate observed. App sources and repository asset inventory describe original graphics; final listing and rights review pending. |
| 6 | Console setup and release process | Not tested | No Console account evidence. See owners/statuses below. |

### Native notes

The library's GNU_RELRO starts at 0x5ec0 with memory size 0x1140, so its end is **0x7000**. This is 4 KB-aligned but not 16 KB-aligned. The presence of this layout alone does not establish a loader failure or a Google Play rejection. Treat RELRO behavior on a 16 KB device as **Not tested**. The verified checks are LOAD segment and APK ZIP alignment only. Inspect the equivalent library in the release ARM64 split and run the body-map UI on a 16 KB system. [ELF headers](evidence/elf-headers.txt), [ZIP alignment](evidence/apk-alignment.txt), [Android 16 KB guidance](https://developer.android.com/guide/practices/page-sizes).

### Build and tool notes

APK inspection used Android Build Tools 35.0.0 (AAPT, apksigner, zipalign) and GNU readelf 2.45. ADB 37.0.3 detected no devices. Source checks used JDK 21.0.6, Gradle 8.13, AGP 8.13.2, Kotlin 2.2.21 and Robolectric 4.14.1. SDK commands operated on the copied APK. Gradle first failed to load native services, then the fresh offline cache lacked AGP. Disabling native Gradle services and using the existing dependency cache read-only allowed release lint and core tests to run. The first app workflow attempt failed because the runner could not write its home-directory download lock. The rerun passed after pointing Robolectric's offline resolver at a workspace copy of the cached instrumented Android JAR. [Initial retry log](evidence/release-checks.txt), [cached build log](evidence/release-checks-cached.txt), [offline rerun](evidence/robolectric-offline.txt).

Dedicated SAST, decompilers and advisory scanners were unavailable. AAPT and readelf cover manifest, packaging and native header inspection. The bundled scripts use local pattern checks without printing candidate secret text. Their zero matches do not demonstrate complete secret or vulnerability coverage. Logs were retained with local profile paths redacted.

## Manual checklist

| Owner | Action | Status |
| --- | --- | --- |
| Account owner | Verify identity, developer registration and real-device access; create/confirm app record, package assignment and app registration. | Pending Console evidence. [Identity](https://support.google.com/googleplay/android-developer/answer/10841920), [device verification](https://support.google.com/googleplay/android-developer/answer/14316361). |
| Account owner | Declare EEA/UK trader status by February 1, 2027 and complete any required trader details. | Pending. [Trader status](https://support.google.com/googleplay/android-developer/answer/17594752). |
| Release engineer | Configure Play App Signing, secure the upload key, check unused version code, retain bundle hash and upload mapping/symbols where applicable. | Blocked on release candidate. [Play App Signing](https://support.google.com/googleplay/android-developer/answer/9842756). |
| Product/privacy owner | Add public/in-app privacy policy; complete Data safety, Health, ads, app access, target audience, content rating and any permissions forms. | Pending; PRIV-01. |
| Product owner | Verify listing screenshots, icon, original-asset rights, contact, claims and country availability. Check local authorizations. Japan-specific seller disclosure applies if charging for the app or offering in-app purchases. | Pending listing; Japanese sales condition N/A under free/no-IAP assumption. [Country requirements](https://support.google.com/googleplay/android-developer/answer/6223646). |
| QA and release engineer | Test generated APKs internally, review Play pre-launch report and rerun smoke, accessibility, storage, timer and import/restore checks. | Blocked on release candidate. |
| Account owner and QA | Run closed test with at least 12 opted-in testers for 14 continuous days, then apply for production access. | Required for supplied personal account date; opt-in status unknown. [Closed testing](https://support.google.com/googleplay/android-developer/answer/14151465). |
| Release engineer | Plan first publication scope, Android vitals/crash and ANR monitoring, and a higher-version recovery build. Use staged rollout where Play supports it for future updates. | Pending. |

## Re-audit and proposed changes

See [proposed diffs](proposed-fixes.diff) for the release optimization, export notice and timer wording changes. Upload signing, privacy policy text/URL, Console choices and the final supported ABI list require release inputs. Verify those separately. Archive the signed AAB and revision; regenerate APKs with bundletool; retest the blocker and high items, then run the first-launch, workout log/undo/save, recommendations, import/export, and rest timer flows. Issue a new verdict bound to the AAB SHA-256.

