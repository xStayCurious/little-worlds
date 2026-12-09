#!/usr/bin/env bash
# Verify the local toolchain matches the project's pins.
# Usage: tools/verify_env.sh [--core | --android | --release]
#   --core     Godot editor + exact version only (used by tools/check.sh and CI)
#   --android  core + export templates, Java 17, Android SDK (default)
#   --release  android + release-signing environment variables
# Exit code: 0 if every check passed, else 1 (the failure count is printed).
set -uo pipefail
# Check the environment exactly as Godot will see it: sandboxed XDG dirs, seeded Java and Android SDK.
# shellcheck source=tools/godot_env.sh
source "$(dirname "${BASH_SOURCE[0]}")/godot_env.sh"

GODOT_VERSION="4.7.2.stable"
GODOT_BUILD="4.7.2.stable.official.ed1daf0bf"
JDK_MAJOR="17"
MIN_BUILD_TOOLS_MAJOR="34"

mode="${1:---android}"
case "$mode" in --core|--android|--release) ;; *) echo "usage: $0 [--core|--android|--release]" >&2; exit 2 ;; esac

failures=0
ok()   { printf '  ok    %s\n' "$1"; }
bad()  { printf '  FAIL  %s\n' "$1"; failures=$((failures + 1)); }
warn() { printf '  warn  %s\n' "$1"; }

echo "Godot"
godot_bin="$GODOT"
if command -v "$godot_bin" >/dev/null; then
	v="$(timeout 60 "$godot_bin" --headless --version 2>/dev/null | tail -n1)"
	[[ "$v" == "$GODOT_BUILD" ]] && ok "editor $v ($godot_bin)" || bad "editor reports '$v', need exactly ${GODOT_BUILD} (set \$GODOT or run tools/setup_godot.sh)"
else
	bad "no '$godot_bin' on PATH (run tools/setup_godot.sh)"
fi

if [[ "$mode" != "--core" ]]; then
	tpl="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/${GODOT_VERSION}"
	if [[ "$(cat "$tpl/version.txt" 2>/dev/null)" == "$GODOT_VERSION" && -f "$tpl/android_release.apk" ]]; then
		ok "export templates $tpl"
	else
		bad "export templates missing or wrong version at $tpl"
	fi

	echo "Java (Android export; a JRE is sufficient, no Gradle)"
	java_home="${JAVA_HOME:-}"
	if [[ -z "$java_home" ]]; then
		setting="$(grep -h '^export/android/java_sdk_path' "${XDG_CONFIG_HOME:-$HOME/.config}"/godot/editor_settings-4.*.tres 2>/dev/null | head -n1 | sed -E 's/.*= *"(.*)"/\1/')"
		java_home="$setting"
	fi
	if [[ -z "$java_home" ]]; then
		bad "neither JAVA_HOME nor the Godot setting export/android/java_sdk_path is set (export fails with 'A valid Java SDK path is required'); e.g. export JAVA_HOME=/usr/lib/jvm/java-${JDK_MAJOR}-openjdk"
	elif [[ -x "$java_home/bin/java" ]] && "$java_home/bin/java" -version 2>&1 | grep -q "version \"${JDK_MAJOR}\."; then
		ok "Java ${JDK_MAJOR} at $java_home"
	else
		bad "$java_home is not a Java ${JDK_MAJOR} installation"
	fi

	echo "Android SDK"
	sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Android/Sdk}}"
	[[ -d "$sdk/platform-tools" ]] && ok "platform-tools in $sdk" || bad "platform-tools missing in $sdk"
	bt="$(ls -1 "$sdk/build-tools" 2>/dev/null | sort -V | tail -n1)"
	if [[ -n "$bt" && "${bt%%.*}" -ge "$MIN_BUILD_TOOLS_MAJOR" && -x "$sdk/build-tools/$bt/apksigner" ]]; then
		ok "build-tools $bt (apksigner present)"
	else
		bad "build-tools >= ${MIN_BUILD_TOOLS_MAJOR} with apksigner not found in $sdk/build-tools"
	fi
fi

if [[ "$mode" == "--release" ]]; then
	echo "Release signing (see RELEASING.md)"
	ks="${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:-}"
	[[ -n "$ks" && -f "$ks" ]] && ok "release keystore present" || bad "GODOT_ANDROID_KEYSTORE_RELEASE_PATH unset or file missing"
	[[ "${GODOT_ANDROID_KEYSTORE_RELEASE_USER:-}" == "littleworlds" ]] && ok "key alias littleworlds" || bad "GODOT_ANDROID_KEYSTORE_RELEASE_USER must be 'littleworlds'"
	[[ -n "${GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD:-}" ]] && ok "keystore password provided via env" || bad "GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD unset"
	root="$(git rev-parse --show-toplevel 2>/dev/null || true)"
	if [[ -n "$root" && -n "$ks" && "$(realpath -m "$ks")" == "$root"/* ]]; then bad "release keystore is inside the repository; move it out"; fi
fi

echo
if (( failures == 0 )); then echo "environment OK"; exit 0; fi
echo "$failures check(s) failed"
exit 1
