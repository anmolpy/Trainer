# Trainer

Personal native iPhone strength-training app in SwiftUI, with a Foundation-only core tested on Linux. No Trainer account, paywall or network connection is required for local use.

**Status: development milestone, not a finished or iPhone-validated release.** The local app source is implemented; 38 Linux tests pass. Native compilation and unsigned IPA packaging pass with xtool 1.21.0, Swift 6.4 and the iOS 27 SDK. Signing/install/device validation and optional cloud sync remain incomplete. See [validation](docs/VALIDATION.md).

Today and Workout now share an on-device suggested session with per-set learned targets, chronological evaluation against last-session targets, and saved prediction/results comparisons. No connection setup is required. See [local learning and its limitations](docs/LOCAL-LEARNING.md). The separate [Python backend](backend/README.md) is retained for future development.

Implemented source includes four tabs, original selectable front/side/back muscle vectors and a list alternative, recovery explanations/check-ins, 26 offline exercises, routines/custom exercises, set logging/undo, autosaved drafts, deadline rest timers, substitutions/order/notes, history editing/deletion, weekly volume, exercise trends/records and validated JSON/CSV backup workflows.

```bash
source scripts/environment.sh
scripts/test.sh                 # Linux core tests + UI syntax parsing only
scripts/native-build.sh         # requires legitimate installed Darwin SDK
scripts/install.sh              # on primary Kali machine with iPhone/signing
```

Start with [setup/build/install instructions](docs/SETUP.md) and the [early device probe](milestones/DeviceProbe). Download Xcode 27 through your own Apple login/license acceptance; install its SDK with `scripts/xtool.sh sdk install /your/path/Xcode.xip`. Apple authentication stays on your primary computer. No signing secrets belong in this repository.

- [Device checklist](docs/DEVICE-TESTING.md)
- [Research and screenshots](docs/RESEARCH.md)
- [Design system and visual review](docs/DESIGN.md)
- [Scientific evidence](docs/EVIDENCE.md) and [model assumptions](docs/RECOVERY-MODEL.md)
- [Cloud feasibility / incomplete status](docs/CLOUD.md)
- [Toolchain versions](docs/toolchain.json) and [asset inventory](docs/ASSETS.md)
- [Resumable checklist](docs/PROGRESS.md)

`Sources/TrainerCore` owns records, persistence, validation, imports, recovery and guidance. `Sources/Trainer` owns SwiftUI and Apple notification services. `TRAINER_IOS=1` selects the native target for xtool. Browser tooling is development-only; its screenshots never establish native layout correctness.

Create a portable source archive with `scripts/handoff.sh`. It excludes SDKs, tool downloads, caches and credentials. Preserve bundle/team identity when updating; export a JSON backup before reinstall/signing changes. Do not uninstall Trainer as a normal update procedure.
