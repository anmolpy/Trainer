# Coaching and reps validation — 2026-10-18

Generative routine requests, provider configuration and generation tracing were removed on 2026-10-29. Machine learning predictions and history-based suggestions remain. Earlier native build and device results below predate that removal.

The connection page and its Workout/Settings entry points were also removed on 2026-10-29. The backend and portable machine learning support remain for future development. Descriptions of the coach UI below document the earlier implementation.

Implemented source:

- Active sets use a text draft for reps/duration. Clearing a number is allowed, valid edits persist immediately, and completion rejects zero reps/duration. Routine/history steppers already allow rep edits.
- SwiftUI Workout coach supports Supabase email/password signup/signin, Keychain token-pair storage, session refresh/retry, explicit history upload, history-based prediction requests, recovery review, starting suggested workouts and saving routines. Sessions are bound to the selected Supabase project and Trainer server.
- Python/FastAPI owns personalized workout suggestions. Scikit-learn Ridge fits each user's exercise history after eight working sets across three dates, predicting reps or timed-exercise seconds. An entire training date is held out for error measurement. Sparse history is labeled as a starter or last-session estimate; real-world predictive accuracy has not been established.
- Recovery uses decayed training exposure and recent check-ins. High exposure excludes primary muscles; check-in restrictions exclude involved primary and secondary muscles. Recovery remains a heuristic.

## Automated verification

After removal (2026-10-29): 19 backend tests and 30 Swift core tests pass; SwiftUI source syntax parses. The removed generation endpoint returns 404 and is absent from the API schema. Regression learning, whole-date holdout, timed predictions, recovery filtering and authenticated history-based suggestions remain covered. A new native device build has not been installed.

- `bash scripts/test.sh`: 30 Swift core tests passed; SwiftUI source syntax parses. Tests cover independent rep edits and durable reload, history-upload boundaries, suggested workout construction, token expiry/rotation and connection binding. The full native Trainer app now also compiles, links and packages as an unsigned arm64 IPA. A device keyboard test remains pending.
- `cd backend && .venv/bin/python -m pytest -q`: Backend tests passed (historical run), including timed history, whole-date holdout, recovery exclusions, plan validation, mocked Auth/storage.

## Live verification

Supabase project: `Trainer`, ref `ffxwtpgqcgddeiuwrnhy`.

- Applied `20261018064238_trainer_history` and `20261018064313_restrict_trainer_history_grants`. Local migration filenames match the remote migration history.
- Verified RLS is enabled and four ownership policies are present. Authenticated table grants are limited to SELECT/INSERT/UPDATE/DELETE; anonymous access and authenticated TRUNCATE are denied.
- Ran two-identity transaction tests against PostgreSQL: own-row read/insert/update/delete allowed; cross-user read/insert/update/delete and owner reassignment denied; anonymous read denied. All temporary identities and history records rolled back. A subsequent query confirmed zero history records and no leftover test identities.
- Supabase security advisors returned no lints after both migrations.

## Remaining verification

The Apple SDK is now installed on this server and the full Trainer native build and unsigned IPA packaging pass. Sign/install on an iPhone and verify reps editing (clear/type/tap complete/reopen), sign-in/session refresh, history upload, review/start/save routine and offline behavior on the iPhone. Successful email/password login with a real user and the full authenticated phone-to-FastAPI-to-Supabase round trip remain to be tested.

Cloud history is a user-triggered coaching snapshot, not automatic cross-device restore/merge. The backend must be reachable over HTTPS from the iPhone. Local workout storage remains usable without an account or network.


Native/runtime update: the complete Trainer app now compiles and packages without compiler warnings into `dist/Trainer-unsigned.ipa`. Archive integrity, arm64 Mach-O executable, expected bundle ID, iOS minimum and lack of provisioning profile were inspected. The FastAPI server is active/enabled as the `trainer-api` user service with lingering, bound to `127.0.0.1:8000`. Live loopback health/auth rejection checks pass. The remaining public/private HTTPS route and authenticated iPhone acceptance tests are still pending.


Physical installation update — 2026-10-18: Trainer provisioned, signed, installed and verified (100%) on the paired iPhone using the imported primary-laptop signing identity. The original active certificate was preserved. `docs/device-install-results.txt` records the sanitized installation log. Developer Mode is enabled. Automatic xtool launch found Trainer but returned a debug-server error, so manual launch and the device interaction checks remain pending. HTTPS access to FastAPI and a real signed-in phone-to-backend round trip also remain pending.
