# Resumable project checklist

Updated 2026-10-12. User: iPhone 12 mini/iOS 26.2, primary Kali, free Apple developer account. Work on secondary maili server; do not expect USB or GUI here. Read the original request and validation report before resuming.

## Completed during this session

- [x] Read provided brief; inspect machine and empty source folder.
- [x] Install verified xtool 1.21.0 and Swift 6.4.0 user-locally; work around missing Ubuntu runtime libraries without root.
- [x] Headless Playwright reference capture/measurement, body variants, selection, slider, reset, sharing previews; inspect App Store screenshot gallery.
- [x] Recheck official docs, peer-reviewed abstracts and cloud prerequisites; distinguish access failures.
- [x] Separate minimal device probe and document install/update milestone.
- [x] Portable models, curated library, persistence, backup/merge validation, recovery and guidance.
- [x] Native UI source for Today, Workout, History, Settings and original anatomy/icon.
- [x] Linux tests; native Swift syntax parsing; source-package configuration check.
- [x] Reproducible scripts, version manifest, documentation and allowlisted handoff archive.

## Next gates, in order

- [ ] User obtains legitimate Xcode 27 archive through Apple and places it on maili or primary machine. Install using verified `xtool sdk install` command. No credentials in chat.
- [ ] Compile probe, then Trainer. Fix SwiftUI API/type/link errors surfaced by real SDK; parsing did not cover those.
- [ ] User authenticates on Kali, pairs/trusts phone, checks Developer Mode and actual free provisioning profile.
- [ ] Run early probe: launch, persistence, timer/notification, in-place update, expiry/re-sign.
- [ ] Install Trainer and run offline full-workout/restore acceptance.
- [ ] Native screenshot/accessibility/keyboard/layout pass; revise based on phone feedback.
- [x] Configurable rep ranges/increments and accept/keep-plan progression, broader metric trends/records and custom definition maintenance.
- [ ] Refine goal-specific progression and automatic superset navigation after native testing.
- [ ] Refine anatomy detail, hit tolerance and illustration variants; current Narrow is a horizontal proportion change only.
- [ ] Retry inaccessible Built articles/help pages; full live-page research coverage is not claimed.
- [ ] Select/implement one cloud integration only after native OAuth/Keychain round trip. Drive is a candidate, not shipped sync.
- [ ] Verify renewal and a Linux-built update retain app identity and workouts.

## Important implementation facts

- Root `Package.swift` reads `TRAINER_IOS=1`; scripts set this for native builds. Default tests use Foundation only.
- JSON schema 1 uses Foundation Date seconds since 2001 in JSON for exact round trips; CSV dates use ISO-8601 UTC. This is documented, not a generic third-party import format.
- Store mutation validates and writes atomically before the observable state changes. Active completed sets share the same snapshot with the timer deadline.
- Import is full restore only for an untouched store; otherwise merge without replacing divergent IDs. Conflict resolution UI and network sync are not implemented.
- No SDK/auth installed on maili. No native build or iPhone test passed yet.
- `docs/reference` contains copyrighted reference captures for private research, not app assets.
