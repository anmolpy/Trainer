# Reuse the primary Linux laptop signing identity

The user selected reuse of the existing development certificate. Do not approve xtool's certificate-revocation prompt.

For this account, xtool stores the signing identity at:

```text
~/.config/xtool/data/CJYB3AP9ZW
```

This file contains the existing certificate and its private key. Transfer it using SCP from the primary laptop to the prepared private staging directory on this server:

```bash
scp ~/.config/xtool/data/CJYB3AP9ZW maili@SERVER_ADDRESS:/home/maili/.config/xtool/signing-import/CJYB3AP9ZW
```

Replace `SERVER_ADDRESS` with the same server address used for SSH/Xcode transfer. Do not paste the file into chat, commit it, or transfer `XTLAuthToken`. The server already has its own valid Apple login. The staging directory is owner-only.

After transfer, validate that the certificate matches the active developer certificate and that its private key matches. Then install the record with mode 600 at `~/.config/xtool/data/CJYB3AP9ZW` and retry `scripts/install.sh`. No certificate should be revoked.

The storage location and team-ID filename are verified against xtool 1.22.2 source: DirectoryProvider, DirectoryStorage, KeyValueSigningInfoManager and DeveloperAPIAuthData.identityID. The CLI exposes certificate listing, but no certificate/private-key import command.


## Completed — 2026-10-18

The transferred record's certificate matched the active Apple certificate, and its PEM private key matched the certificate public key. Imported the record with mode 600 into an owner-only xtool data directory. The redundant staging copy was removed after success. Provisioning, signing, installing and verifying all completed at 100% using the existing identity. A post-install certificate query confirmed the original certificate remains active and the active certificate count is still one. No certificate was revoked.

The effective installed bundle ID is `XTL-CJYB3AP9ZW.com.maili.trainer`, per xtool's signing prefix. xtool found the installed Trainer app under that ID, but automatic launch returned `DebugserverClient.Error.unknown`. Developer Mode was queried and is enabled. Manual opening and interaction on the iPhone remain pending.
