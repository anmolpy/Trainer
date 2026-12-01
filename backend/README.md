# Trainer backend

Python FastAPI service for authenticated workout history, per-user Ridge predictions and history-based workout suggestions. The backend is retained for future development; the app no longer exposes account connection or remote plan review.

Create a virtual environment, install `pip install -r requirements.lock` followed by `pip install --no-deps -e '.[test]'`, copy `.env.example` to `.env` and fill in your credentials and run `uvicorn trainer.main:app --host 127.0.0.1 --port 8000` from this folder. The backend loads `backend/.env` automatically; existing process environment variables take priority. Apply both files in `../supabase/migrations/` in filename order to your Supabase PostgreSQL project. Enable email/password authentication in Supabase.

Requests require the user's Supabase access token as a Bearer token. The backend verifies it with Supabase Auth and forwards it to PostgreSQL REST so row level security applies. Never configure a service-role key as the anonymous key. `PUT /history` replaces that user's cloud snapshot (local app remains authoritative); `GET /history` reads it. `GET /suggestions` fits a per-user, per-exercise regularized regression after eight working sets on three separate dates (reps for repetition exercises, seconds for timed exercises); sparse history uses the latest set or a labeled starter. Estimates include sample counts and error on a held-out complete training date, not a claim of measured accuracy. Recovery is a decaying recent-workload heuristic and recent check-ins, not a medical assessment.


Use HTTPS for deployment; keep the service behind your normal request size/rate limits. Run `pytest` from this directory. Real Supabase integration and native device validation require configured services.




## Server runtime

A user service is currently installed as `~/.config/systemd/user/trainer-api.service` on this server. It runs on `127.0.0.1:8000`, is enabled, and `Linger=yes` is already active. `GET /health` returns 200; unauthenticated and invalid-session suggestions requests return 401. Inspect it with `systemctl --user status trainer-api` and `journalctl --user -u trainer-api`; restart after configuration changes with `systemctl --user restart trainer-api`.

For another host, edit the absolute paths in `deploy/trainer-api.service.example`, copy it to `~/.config/systemd/user/trainer-api.service`, then run `systemctl --user daemon-reload` and `systemctl --user enable --now trainer-api`. The phone needs an HTTPS address routed to this loopback service. That external route is not configured yet; the app intentionally accepts HTTPS service URLs.

### Interactive browser demo

Open `/demo/` on the FastAPI service (locally: http://127.0.0.1:8000/demo/).
The browser adaptation follows the native SwiftUI app's dark navy/orange theme,
four-tab navigation, recovery body map, workout cards and grouped history/settings.
Desktop browsers show the app inside an iPhone-style frame on a plain background;
viewports up to 700 CSS pixels wide use the full screen without simulated hardware.
The artwork paths and 26 exercise definitions are exported from TrainerCore by
`python3 scripts/export-demo-assets.py`; rerun it after changing native definitions.

Features: 12 fictional historical sessions, front/side/back recovery shading and
muscle check-ins, equipment-aware routine selection, creating/editing routines,
empty/repeat/routine workouts, exercise search and substitution, editable weights,
reps and timed sets, warm-ups/RIR, rest timer, exercise/session notes, completion,
history editing/deletion, weekly muscle volume, progress metrics, kg/lb preferences,
JSON/CSV demo exports and resetting samples. Recovery uses the native exposure
formula; it is not a physiological measurement. Cloud coaching, account access,
iPhone notification delivery and native backup import are outside this demo.

All demo edits, active sessions and rest deadlines persist in browser localStorage
under a separate versioned key. No authentication, database connection, AI calls
or API credentials are required. Existing iPhone data is never accessed. The new
version starts with its own fictional dataset; the previous web demo's browser
storage is left untouched. JSON exports use a browser-demo format, not the native
backup format.

The demo is served as static assets from `trainer/demo/`; it never bypasses the
existing API authentication. Deploy the FastAPI service behind HTTPS to make
`/demo/` shareable. The service on this machine currently listens only on loopback.
For local access from your laptop, forward port 8000 over SSH:
`ssh -L 8000:127.0.0.1:8000 <user>@<server>`, then open the HTTP URL above.

Verification (2026-10-29): all 19 current backend tests pass, including public assets
and protected history. Playwright checks pass for anatomy, check-ins, routines,
reps/load editing, completed-set persistence, rest timer, history details, progress,
weekly volume, weight units, timed exercises, reset and responsive phone framing.
Desktop, active-workout and mobile screenshots were visually inspected.
Run `node scripts/test-browser-demo.mjs` from the repository root with the service
running; set `DEMO_URL` to target another server. On this server use:

```bash
LD_LIBRARY_PATH="$PWD/.tools/libs/usr/lib/x86_64-linux-gnu" FONTCONFIG_FILE="$PWD/.tools/fonts.conf" node scripts/test-browser-demo.mjs
```
