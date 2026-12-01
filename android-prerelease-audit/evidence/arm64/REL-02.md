# REL-02 follow-up

Candidate: `android/app/release/app-release.aab`

SHA-256: `32aee17f6f4141abc14ba6f4183726d6594336dc8850529eaf44cbc52dc4c32e`

| Check | Result |
| --- | --- |
| Validate candidate with bundletool 1.18.1 | Pass |
| Generate splits for a synthetic ARM64-only API 36 device | Pass |
| Inspect the ARM64 split for the AndroidX graphics-path library | Pass |
| Check split ZIP alignment with `zipalign -c -P 16 4` | Pass |
| Install and launch on ARM64 | Not tested. Windows enumerated no Android USB device. The installed emulator image is x86-64. ADB device enumeration timed out. |

The generated APK set uses local debug signing for device testing. It is derived from the release bundle. The packaging evidence resolves the missing-ARM64 issue for this candidate; the device smoke test remains open.
