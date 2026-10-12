# Trainer design and review

Research accessed 2026-10-12 UTC; see `RESEARCH.md` and the supplied research brief. Primary test device: iPhone 12 mini, iOS 26.2 (user-reported), 375 × 812 logical-point layout target. No native rendering has been validated.

## Tokens and structure

| Token | Value / behavior |
|---|---|
| Canvas | #0B1018 |
| Card | #172131 |
| Primary text | Native primary in forced dark appearance |
| Secondary text | #AAB8C9 approximately |
| Accent | #FF6B35; dark text on filled actions |
| Recovery | Neutral unknown; muted teal low; amber moderate; orange high, always paired with words |
| Completion | Mint tint plus Saved / undo control |
| Type | System Dynamic Type title2, headline, body, subheadline, caption |
| Insets / spacing | 16pt outer inset; 8/12/16/20pt spacing |
| Corners | Cards 18pt; buttons 12–15pt |
| Actions | 44pt minimum controls; primary action approximately 52pt |
| Sheets | Native navigation/form sheets with explicit Done/Cancel |
| Motion | No custom animation dependency; native transitions only |

Four tabs: Today, Workout, History, Settings. Today pins Start/Resume above the tab area. History and Settings show a resume strip when a session is active. Recovery map has front/side/back and a full list alternative. Broad/Narrow is an illustration preference, not a physiological category.

## Screen and state inventory

- Today: unknown history, estimated muscle load, chosen region detail, routine explanation, active workout.
- Muscle sheet: recorded load explanation, direct/indirect volume, check-in, relevant exercises and recent sessions.
- Workout hub: empty start, repeat last, editable routines.
- Active workout: previous values, editable inline sets, undo completion, warm-ups, optional RIR, side, timer, reorder, substitution, notes, superset labels, finish/discard confirmation.
- Exercise selection: name search, equipment/muscle filters, empty result, custom definition.
- History: chronological sessions, editable details, delete/repeat/save-as-routine, rolling weekly volume, exercise estimate trends.
- Settings: units, equipment, illustration, optional timer permission, JSON/CSV exports, validated import preview and conflict error, explicit Local only status.
- Storage failures: UI reports failure, does not publish a successful state before writing. Unreadable saved data locks mutations instead of resetting to empty.

## Reference fidelity and intentional differences

Built's live demo has 44px segmented buttons and 8px corners. At 375px width its anatomy starts around y=508; the large website heading consumes the top half of the viewport. Trainer removes that marketing gap. The native App Store images use almost-black surfaces, dense set rows, and green completion. These informed the palette and workout hierarchy; web DOM values are not native specifications.

Trainer uses original vector paths, not Built assets. `anatomy-preview.png` renders the same path strings as SVG to inspect proportions and overlaps. It is an asset review, not a SwiftUI mockup or an iPhone screenshot. Initial review found side-view arm/hip overlap and disconnected joint gaps; layering and a neutral silhouette were revised. Artwork is stylized and needs further anatomical/phone review, particularly side-view forearm targets.

## Native review procedure

Compare reference and actual Trainer screenshots at equal logical width; retain screenshots at their original resolution. Capture Today unknown/populated, all map views, muscle detail, active workout keyboard open, picker, routine edit, history and import conflict. Use realistic long names, 8 exercises, 5 sets each, and larger text. Record build version and iOS settings with each capture.

Test VoiceOver reading order, list selection, keyboard dismissal, Reduce Motion, Increase Contrast and all accessibility text sizes. Verify that the pinned CTA doesn't cover content. Shape targets can be smaller than 44pt; the adjacent list is the precise 44pt alternative. The anatomy must not be the only way to select a muscle.

Known polish gaps: custom number keypad/increment controls, native screenshot comparison, selected-region outline, anatomy refinement, and compact row density need device review. Do not label these validated because browser screenshots exist.
