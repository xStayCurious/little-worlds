# Releasing

Little Worlds ships as **sideloadable, release-signed APKs attached to GitHub Releases** (D-017). There's no Play Store, no AAB and no update checker (the app has no network access). Parents update by downloading the new APK and installing it over the old one.

## The one rule that protects children's worlds

Android keeps an app's private data (`user://`, where the world save lives) across an update **only if**:

1. the **package ID is identical**: `com.xstaycurious.littleworlds`, forever (D-016);
2. the APK is **signed with the same certificate** as the installed one (D-018);
3. the new **versionCode is higher**.

If any of these breaks, Android refuses the update. The only way forward is uninstalling, which **deletes the child's world**. Everything below exists to make that impossible.

## Signing strategy (D-018)

| Build | Export preset | Package ID | Signed with | Distributed |
|---|---|---|---|---|
| Release | `Android Release` | `com.xstaycurious.littleworlds` | **Release key** (alias `littleworlds`) | GitHub Releases |
| Dev/QA | `Android Dev` | `com.xstaycurious.littleworlds.dev` | Godot's per-machine debug keystore | Never; local devices only |

- The dev build has a **different package ID** ("Little Worlds Dev"). It installs side by side with the real app and can never collide with it or overwrite its data. A debug-signed build of the release package ID is never produced.
- **One release key, created once, kept forever.** `tools/make_release_keystore.sh` creates a PKCS12 keystore with an RSA-4096 key valid for 50 years, outside the repo at `~/.local/share/little-worlds/signing/littleworlds-release.keystore`. The script refuses to overwrite an existing key or to write inside the repo.
- **Credentials never touch the repo or `export_presets.cfg`.** Godot reads them from environment variables at export time:
  ```bash
  export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$HOME/.local/share/little-worlds/signing/littleworlds-release.keystore"
  export GODOT_ANDROID_KEYSTORE_RELEASE_USER="littleworlds"
  export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="…"   # from your password manager; don't put it in shell history or dotfiles
  ```
- **Backups (mandatory before the first release):** two offline copies of the keystore, for example an encrypted USB drive plus an encrypted cloud or offline archive, and the password in a password manager. A lost key means no future update can preserve existing players' saves.
- **Process arguments:** Godot passes the keystore password to `apksigner` as a command-line argument (redacted in its log), so it's briefly visible to other local users. Export releases only on a single-user machine.
- **ABIs:** release builds include `arm64-v8a` and `armeabi-v7a`.
- **Signature schemes:** v2 and v3 (Godot defaults). If the key is ever compromised, rotate using APK Signature Scheme v3 key rotation (`apksigner rotate` to build a lineage, then sign with `--lineage`). That keeps updates installable on Android 9+. On Android 8.x devices, rotation forces a reinstall, which is one more reason to protect the key.
- **Published fingerprint:** after creating the key, record its certificate SHA-256 below. Every release is checked against it, and parents can verify downloads with it.

Release certificate SHA-256: `NOT YET CREATED, run tools/make_release_keystore.sh before the first release`

## Versioning

- `version/name` = SemVer `MAJOR.MINOR.PATCH` (matches the git tag `vMAJOR.MINOR.PATCH`).
- `version/code` = `MAJOR*10000 + MINOR*100 + PATCH` (e.g. 0.1.0 is 100, 1.2.3 is 10203). It's strictly increasing and never reused, even for a withdrawn release.
- Save compatibility is handled by the save schema and its migrations (ARCHITECTURE §4.9), not by the app version.

## Data and backup settings

- Android auto-backup (`user_data_backup/allow`) stays **off**. Turning it on would let the OS upload children's save data to a cloud account, which conflicts with the privacy promise. The consequence is that uninstalling deletes the world. The parent-gate screen and the release notes say so plainly.
- No permissions beyond what Godot strictly requires. `INTERNET` is explicitly disabled, and TM-SAF-01 checks this on the built APK.

## Release procedure

```bash
tools/verify_env.sh --release
tools/check.sh
git switch main && git pull --ff-only
# bump version/name and version/code in export_presets.cfg ("Android Release"), commit "Release vX.Y.Z"
git tag -a vX.Y.Z -m "Little Worlds vX.Y.Z"
mkdir -p build
godot --headless --path . --export-release "Android Release" "build/little-worlds-vX.Y.Z.apk"

# verify signature + certificate + permissions
"$ANDROID_HOME"/build-tools/<ver>/apksigner verify --print-certs "build/little-worlds-vX.Y.Z.apk" | grep 'SHA-256'   # must equal the fingerprint above
"$ANDROID_HOME"/build-tools/<ver>/aapt dump permissions "build/little-worlds-vX.Y.Z.apk"                         # no INTERNET
(cd build && sha256sum "little-worlds-vX.Y.Z.apk" > "little-worlds-vX.Y.Z.apk.sha256")

# upgrade test on a device that has the previous release with a populated world (TM-PER-04)
adb install -r "build/little-worlds-vX.Y.Z.apk"

git push origin vX.Y.Z
gh release create vX.Y.Z build/little-worlds-vX.Y.Z.apk build/little-worlds-vX.Y.Z.apk.sha256 \
  --title "Little Worlds vX.Y.Z" --notes-file <release-notes.md>
```

Release notes always include: what's new, the certificate fingerprint, the SHA-256 of the APK, "install over the previous version, don't uninstall first (uninstalling deletes your child's world)", and Android 8.0+ only.

## Never

- Commit a keystore, password, `export_credentials.cfg`, or signed builds.
- Attach a debug-signed or `Android Dev` APK to a GitHub Release.
- Change the package ID, or regenerate the release key.
