# Development Environment

A reproducible, user-local setup. No root and no distro Godot package are needed. Everything is verified against the pins below.

## Pins

| Tool | Pin | Verified by |
|---|---|---|
| Godot editor | **4.7.2-stable** (`4.7.2.stable.official.ed1daf0bf`), standard (non-.NET) build | `tools/verify_env.sh` |
| Export templates | 4.7.2.stable (standard) | `tools/verify_env.sh` |
| JDK (Android export only) | OpenJDK **17** | `tools/verify_env.sh` |
| Android SDK | platform-tools, build-tools ≥ 34 (with `apksigner`), platform matching Godot 4.7.2's target SDK | `tools/verify_env.sh` |

Source of truth for Godot binaries: the official release `https://github.com/godotengine/godot/releases/tag/4.7.2-stable`. The setup script verifies every download against that release's `SHA512-SUMS.txt`.

## 1. Install Godot and export templates

```bash
tools/setup_godot.sh            # editor + export templates (~1.4 GB download)
tools/setup_godot.sh --no-templates   # editor only (enough for tests and validator)
```

Where things go (override with env vars):

| What | Path | Override |
|---|---|---|
| Editor binary | `~/.local/opt/godot/4.7.2-stable/Godot_v4.7.2-stable_linux.x86_64` | `GODOT_PREFIX` |
| Launchers | `~/.local/bin/godot-4.7.2` and `~/.local/bin/godot` (symlinks; an existing non-symlink `godot` is never overwritten) | `GODOT_BIN_DIR` |
| Export templates | `~/.local/share/godot/export_templates/4.7.2.stable/` | `XDG_DATA_HOME` |

The script is idempotent: re-running it verifies and skips work already done. Downloads are cached in `<prefix>/.download/`, which you can delete afterwards.

If another Godot version is on your `PATH`, point the project at the pinned one with:

```bash
export GODOT="$HOME/.local/bin/godot-4.7.2"
```

## 2. Android export prerequisites (needed from T15; optional before)

1. **Java 17.** A JRE 17 is sufficient for the non-Gradle export and signing used here (verified at T00); a full JDK is only needed if Gradle is ever adopted. Don't change the system default Java. Point Godot at it: either `export JAVA_HOME=/usr/lib/jvm/java-17-openjdk` (which seeds the editor setting) or Editor Settings → Export → Android → Java SDK Path. **If this is empty, export fails** with "A valid Java SDK path is required".
2. **Android SDK.** Install command-line tools, then `sdkmanager "platform-tools" "build-tools;<≥34>" "platforms;android-<target>"`. Set Editor Settings → Export → Android → Android SDK Path (e.g. `~/Android/Sdk`).
3. **Debug keystore.** The Godot editor generates one automatically (`~/.local/share/godot/keystores/debug.keystore`). It's used only by the `Android Dev` preset (see `RELEASING.md`).

Editor settings live in `~/.config/godot/editor_settings-4.7.tres`. That's machine-specific and never committed.

## 3. Verify

```bash
tools/verify_env.sh --core     # Godot editor + exact version only (used by tools/check.sh and CI)
tools/verify_env.sh --android  # core + templates, Java 17, Android SDK
tools/verify_env.sh --release  # android + release-signing env vars
# no flag = --android
```

Exit code is 0 on success, 1 on any failure (the count is printed). Paste the output into a PR when it touches tooling.

## 4. Daily commands

```bash
godot --path .                                                    # open/run (mouse emulates touch)
tools/check.sh                                                    # the merge gate (exists from T01)
godot --headless --path . --script res://tests/run_tests.gd       # tests only
```

## 5. Upgrading the pin

Upgrades are their own task. Update `VERSION` in `tools/setup_godot.sh`, `GODOT_VERSION` in `tools/verify_env.sh`, the version check in `tools/check.sh`, the table above, and add a `DECISIONS.md` entry superseding D-001. Then re-run the full `TEST_MATRIX.md`.

## Machine-specific state that must never be committed

`.godot/` (import cache), `export_credentials.cfg`, editor settings, keystores, `build/`, `local.properties`, `.env`. `.gitignore` covers these. `tools/verify_env.sh --release` also refuses a keystore inside the repo.
