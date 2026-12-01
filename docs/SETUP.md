# Linux setup, build and iPhone handoff

Verified here on 2026-10-12: Ubuntu 26.04.1 x86_64, Swift 6.4.0 (Ubuntu 24.04 distribution), xtool 1.21.0 AppImage, Node 22.23.3, Playwright 1.64.0 / Chromium 156.0.8078.4, Codex CLI 0.162.1. Swift core tests run. No Darwin SDK, signing credentials or iPhone are present. The primary machine is Kali; iPhone 12 mini/iOS 26.2/free Apple account are user-reported, not queried from a device.

## 1. Compiler and xtool

Official release-specific [Linux guide](https://github.com/xtool-org/xtool/blob/1.21.0/Documentation/xtool.docc/Installation-Linux.md) requests Swift 6.4 and Xcode 27. [Swift installation](https://www.swift.org/install/linux/) supplies swiftly. `scripts/bootstrap.sh` downloads the pinned xtool release, checks its published SHA-256, and installs Swift 6.4.0 via swiftly if managed there. It installs no credentials and doesn't modify your shell profile. The Ubuntu 24.04 Swift binary was used here because Ubuntu 26.04 is newer than that distribution target. Kali compatibility still requires the commands below to pass.

```bash
bash scripts/bootstrap.sh
source scripts/environment.sh
swift --version
scripts/xtool.sh --version
bash scripts/test.sh
```

The xtool wrapper uses a system `xtool` if present, otherwise `.tools/xtool.AppImage --appimage-extract-and-run`. Verify a system xtool is 1.21.0. Extraction avoids a FUSE dependency. AppImage checksum: `e2277e59bb2fda9b487cbc77ad080ea2b0370bb740ac0f02cc42fa28a272d3a5`.

Swiftly reported missing development dependencies on this server. Rootless compatibility libraries were extracted from official Ubuntu packages under `.tools/libs`; they are not included in the handoff. See `toolchain.json` for package versions. A normal Linux setup should install the required Swift dependencies through its package manager. The Swift installer lists `unzip zip gnupg2 libcurl4-openssl-dev libgcc-13-dev libpython3-dev libstdc++-13-dev libxml2-dev libncurses-dev libz3-dev pkg-config zlib1g-dev`; Kali package names/versions may differ. `libxml2.so.2` was missing on Ubuntu 26.04 and was supplied locally by Ubuntu 24.04's libxml2 and libicu74. Do not replace system libraries or create an ABI-incompatible symlink to a newer libxml2.

For reproducing the exact headless-server workaround, run `scripts/linux-local-deps.sh` on Ubuntu 26.04. It downloads/extracts distro packages, never installs them system-wide. Kali users should use distribution packages first; the script intentionally checks the OS.

## 2. Obtain and install an Apple SDK

You must authenticate and accept Apple's license yourself at [Apple downloads](https://developer.apple.com/download/all/?q=Xcode), then download Xcode 27.x. Transfer the `.xip` to maili outside this source tree (or use it on Kali). Do not obtain an SDK from an unofficial mirror. Do not send passwords, 2FA codes or signing keys in chat.

```bash
source scripts/environment.sh
scripts/xtool.sh sdk install /path/you/chose/Xcode_27.x.xip
swift sdk list
scripts/xtool.sh sdk status
```

The path is a user-supplied argument, not a project setting. `sdk install <path> [--slim]` and `sdk build <path> <output-dir> [--arch <arch>]` were verified against installed help. SDK installation can run separately from Apple developer-service login. Keep the SDK/cache outside the handoff. Building against SDK 27 with a deployment target of iOS 17 is intended to run on iOS 26.2, but that compatibility is **not yet build/device verified**. Trainer uses iOS 17-era SwiftUI APIs and no added entitlements.

## 3. Early native milestone — run before trusting the full app

```bash
source scripts/environment.sh
scripts/device-probe.sh build
```

The probe is a separate minimal native SwiftUI package. Actual attempt here reached xtool's Xcode archive prompt and was canceled because no archive is present. A non-TTY attempt hit a SwiftNIO `epoll_ctl` crash; using an interactive terminal avoided that crash and exposed the real SDK prerequisite. Use a terminal for interactive xtool setup/signing.

On Kali, install the USB packages through its package manager:

```bash
sudo apt-get install usbmuxd libimobiledevice-utils
```

Plug in and unlock the iPhone. Trust the computer on the phone. Check `idevice_id -l` and `scripts/xtool.sh devices` locally; do not publish device identifiers. Enable Settings → Privacy & Security → Developer Mode if requested, restart and confirm. Authenticate directly in your primary-machine terminal:

```bash
scripts/xtool.sh auth login
scripts/device-probe.sh
```

`auth login` is an installed xtool subcommand. For the free account, choose the password flow; xtool documents its dependence on private Apple APIs. Credentials are managed by xtool on your primary computer, not this repository. Do not run authentication through recorded research scripts. No API-key paid membership is assumed.

If iOS shows an untrusted developer message, follow Settings → General → VPN & Device Management and trust your developer profile. Run the [device checklist](DEVICE-TESTING.md) probe section. It must save taps, survive relaunch, notify after lock when permitted, and retain the counter after an in-place build update. The probe consumes one app slot; remove it only after its test, never use deleting Trainer as routine troubleshooting.

## 4. Build and install Trainer

```bash
scripts/native-build.sh            # unsigned .app; no --sign flag
scripts/install.sh                 # build, provision, sign and install on primary machine
```

`TRAINER_IOS=1` selects the Apple UI target in `Package.swift`; the scripts set it. Without it, SwiftPM builds/tests only the portable core. xtool requires one library product. There are no external Swift dependencies, so SwiftPM produces no `Package.resolved` to preserve. Keep `package-lock.json` for the separate browser tooling.

For a signed IPA if needed: `scripts/native-build.sh --sign --ipa` (both flags verified in help). Do not use this on maili without intentionally setting up signing there; current plan keeps signing on Kali. Record the output bundle path printed by xtool rather than assuming a fixed cache path.

Before the first successful install, confirm `com.maili.trainer` is available to the account. If xtool reports a collision, choose a unique ID in `xtool.yml` **before storing real data**, and retain that ID thereafter. The probe uses `com.maili.trainer.probe`. Record the actual Team ID and application identifier privately. Apple may add a team prefix; don't assume the effective identity from the source alone.

## 5. Renew and update without losing workouts

Apple describes free Personal Team provisioning as expiring after seven days, with limited registered IDs/devices; see [account overview](https://developer.apple.com/help/account/basics/about-your-developer-account). Expect recurring re-sign/install, not permanent unattended installation. Actual provisioning limits/expiration must be inspected during the device milestone.

Keep the same Apple team, bundle ID and container identity. Export JSON from Trainer first, then rerun `scripts/install.sh` over the existing app. Verify history and an active draft afterward. Do **not** uninstall the app to update it. Deleting an app removes its local container; changing identity can install a separate app. If signing expires, try re-signing the same app before deletion. If authentication or provisioning stops working, keep your exported backup and record the exact tool error without credentials.

## 6. Research tools and portability

```bash
npm ci
npx playwright install chromium
# On a supported system, Playwright documents: npx playwright install-deps chromium
scripts/research-env.sh scripts/reference-states.mjs
scripts/research-env.sh scripts/reference-details.mjs
python3 scripts/anatomy-preview.py
scripts/research-env.sh scripts/capture-anatomy.mjs
```

Playwright is Microsoft's maintained headless browser library. It is pinned and actually used. Codex's [MCP documentation](https://learn.chatgpt.com/docs/extend/mcp?surface=cli) confirms CLI support, but no global MCP server is needed to drive this project's reproducible scripts. Figma was not added: no shared design file exists and authentication/plan limits would not help the native build gate. Apple framework docs and a physical-device checklist cover native review; browser rendering never counts as native validation.

`bash scripts/handoff.sh` creates an allowlisted source archive under `dist/`, excluding caches, downloaded SDKs, credentials, provisioning profiles, and local tool binaries. Transfer the archive, extract it, then set up tools and authentication separately on Kali. `docs/VALIDATION.md` is the authoritative status report.


## Local machine check — 2026-10-18

Verified Swift 6.4 and xtool 1.21.0. The project-local AppImage was also installed for this user at `~/.local/bin/xtool`; its runtime and isolated libxml2/ICU compatibility libraries live in `~/.local/share/xtool`. `scripts/install-xtool-user.sh` reproduces this from the project's existing tool download. `usbmuxd` is installed. `xtool devices --usb --no-wait` found no connected phone.

No Darwin SDK is installed. Searches of the home directory and the normal `/opt`, `/mnt`, and `/media` locations found no Xcode archive, `.xtoolsdk` bundle or Apple SDK metadata. Apple's archive endpoint redirects unauthenticated downloads to its sign-in page. Obtain Xcode 27 from [Apple Developer Downloads](https://developer.apple.com/download/all/?q=Xcode) using your Apple login, or copy your existing Apple-downloaded archive / built SDK from the primary Linux machine. The [official xtool Linux instructions](https://xtool.sh/documentation/xtool/installation-linux/) describe the same archive requirement; a Mac is not needed for extraction or compilation.

Then run:

```bash
scripts/install-sdk.sh /absolute/path/to/Xcode_27.xip
scripts/native-build.sh
```

The SDK installer wrapper also accepts `Xcode.app` or `darwin.xtoolsdk`. It extracts onto the home filesystem because `/tmp` here is only a 5.6 GB RAM-backed filesystem. The home filesystem currently has about 95 GB free. The script installs the SDK and checks both xtool status and Swift's SDK list; it does not perform Apple login or device signing.

Additional setup attempt, 2026-10-18: downloaded Ubuntu `libimobiledevice-utils` 1.4.0 and `unzip` 6.0 packages using `apt-get download`, then extracted them under `~/.local/share/xtool/deps` without system/root changes. Their commands are linked into `~/.local/bin`; `ideviceinfo --version` and `unzip -v` work. Device enumeration currently cannot retrieve a device list, so USB deployment has not been verified. The official Xcode 27 archive request returned HTTP 200 HTML at Apple's sign-in host rather than the required `xar!` archive header; no invalid archive was saved. SDK status remains `Not installed` until an authenticated Apple archive or existing `.xtoolsdk` bundle is provided.


## SDK installation completed — 2026-10-18

`~/Downloads/Xcode_27.xip` was supplied and its XAR header / advertised file bounds verified. `scripts/install-sdk.sh ~/Downloads/Xcode_27.xip` completed successfully. xtool reports a normal Darwin SDK at `~/.swiftpm/swift-sdks/darwin.artifactbundle`, version `epoch=3,darwinTools=1.1.0,oam=1.3.0`; Swift lists `darwin`. Installed platform SDKs include iPhoneOS27.0, iPhoneSimulator27.0 and MacOSX27.0.

An unsigned `xtool dev build` in `milestones/DeviceProbe` passed in 16.84 seconds and produced `milestones/DeviceProbe/xtool/DeviceProbe.app`. Its executable is Mach-O arm64. This verifies Linux-to-iPhone compilation and linking with SwiftUI and UserNotifications. It does not verify signing, iPhone installation or runtime behavior. The full Trainer app was not built as part of this SDK installation request; the broader app goal remains paused. Earlier missing-SDK notes above are historical.


Full-app build verification — 2026-10-18: `scripts/native-build.sh --ipa` now passes for Trainer. The first packaging attempt identified the missing `zip` command; Ubuntu `zip` 3.0 was installed rootlessly under `~/.local/share/xtool/deps` with a `~/.local/bin/zip` link. Final native compilation/packaging is warning-free. The unsigned output is copied to `dist/Trainer-unsigned.ipa` with a SHA-256 sidecar. It is not provisioned for installation. Run `scripts/install.sh` from the source tree on a Linux host with your Apple signing setup and paired iPhone to build/sign/install through xtool.


xtool authentication update — 2026-10-18: upgraded both the user-local command and project AppImage to xtool 1.22.2, the latest official release at verification time. SHA-256 matches the GitHub release asset: `e3176cdf861f58b7f135c755c7bfaec92d0568ef826027b4e5e3d82b3219ddfe`. The bootstrap pin and toolchain record now match. The existing Darwin SDK is recognized without reinstalling. Version 1.21.0 copies were retained locally for rollback. Release 1.22.2 fixes Apple ID login fingerprint/client-info issues and requires a fresh Apple ID login; run `xtool auth` interactively. See [official release notes](https://github.com/xtool-org/xtool/releases/tag/1.22.2).
