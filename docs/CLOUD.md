# Optional cloud: feasibility decision, not a shipped feature

Accessed 2026-10-12. **Current app is local-only. No provider is authenticated; no tokens are stored; no automatic sync is implemented or verified.** Manual Files export is backup, not synchronization.

| Option | Setup / user effort | Free-service and maintenance considerations | Decision |
|---|---|---|---|
| CloudKit | Apple capability, provisioning and iCloud account | User has free Apple account; brief's capability review excludes CloudKit for this tier. Today's capability-table retrieval timed out; actual entitlement unverified | Do not add an entitlement we cannot provision |
| Drive appDataFolder | Google project, Drive API and iOS OAuth client; one system-browser consent | Narrow `drive.appdata` scope, private app storage; refresh, retries and conflict handling are app responsibilities; account storage/quotas apply | Preferred candidate after native OAuth proof |
| Firestore Spark | Firebase project, authentication, security rules, Apple SDK | More infrastructure and dependency surface; SDK's Linux cross-build unproven | Not selected |
| Files JSON | No cloud client configuration | Manual, user-owned destination, no background syncing | Implemented fallback |

[Drive app data](https://developers.google.com/workspace/drive/api/guides/appdata), [native OAuth](https://developers.google.com/identity/protocols/oauth2/native-app), [token expiry](https://developers.google.com/identity/protocols/oauth2), [Drive limits](https://developers.google.com/workspace/drive/api/guides/limits), [Apple capability table](https://developer.apple.com/help/account/reference/supported-capabilities-ios), [Firebase pricing](https://firebase.google.com/pricing).

Do not enable billing as part of setup. Published free quotas/pricing are snapshots, not permanent promises. Google External Testing refresh tokens can expire after seven days when scopes extend beyond basic identity. Resolve the personal app's production/consent requirements before calling setup dependable.

Blocking feasibility gates: missing Apple SDK, unverified native callback and Keychain behavior, no user-owned Google OAuth client, no authenticated test account. Choosing a final provider before those tests would claim evidence we do not have. No fake Connect button is shown.

After the native milestone, test Google's maintained iOS sign-in SDK with xtool before committing it. Request only the app-data scope and necessary identity scopes, use the normal system sign-in UI, and keep tokens in Keychain. Workout/routine/exercise/settings/check-in text records would be stored remotely; no media or credentials belong in exported records. User authentication happens directly with Google, never through chat.

Planned transport-independent protocol: immutable operation UUIDs, entity IDs, schema, parent revisions, per-device sequences, atomic local outbox, retries, deduplication, explicit delete tombstones, conflict copies and account isolation. Upload batches, not a live database. Same-record divergent edits must be shown for resolution, not decided by wall-clock timestamps. Sync status must distinguish Local only, Pending, Offline, Sign-in needed, Conflict, Error and Synced, with last successful round trip. The current JSON merge tests cover import conflicts only; they are not sync tests.
