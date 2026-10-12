# Asset and dependency inventory

| Item | Origin / permission | Use |
|---|---|---|
| Anatomy paths in `Sources/TrainerCore/Anatomy.swift` | Original project-authored vector geometry | Bundled, interactive; no Built art copied |
| `Assets/AppIcon.svg`, derived `.png` | Original Trainer T/barbell design; PNG rendered from vector via Playwright | Bundled app icon |
| Exercise names/cues/mappings in `Library.swift` | Curated original descriptions; mappings are product assumptions | Offline library; no downloaded exercise media |
| SF Symbols / system type | Apple platform resources under applicable SDK terms | Runtime native UI; no font files redistributed |
| `docs/reference/*.png` | Screenshots of Built public demo and Apple listing, captured 2026-10-12 | Private research/reference only; not app assets or licensed for general redistribution |
| `docs/anatomy-preview.*` | Original vectors rendered in browser | Asset review only, not native validation |
| Playwright | Microsoft, Apache-2.0, pinned in npm lockfile | Development only |
| Swift / xtool | Swift project / xtool-org; downloaded from official sources | Development tools excluded from source archive |
| DejaVu fonts / Ubuntu libraries | Distro package licenses; installed locally for headless research | Excluded from handoff and app |

No analytics, advertising SDK, cloud SDK, paid media, Built branding or third-party anatomy artwork is included in Trainer. Reference screenshots preserve third-party copyright; omit them if publishing the source publicly without a separate rights review.
