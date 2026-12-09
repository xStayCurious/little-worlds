#!/usr/bin/env bash
# Verify the local toolchain matches the project's pins. Exit code = number of failed checks.
# Usage: tools/verify_env.sh [--release]   (--release also checks signing env vars)
set -uo pipefail

GODOT_VERSION="4.7.2.stable"
JDK_MAJOR="17"
MIN_BUILD_TOOLS_MAJOR="34"

failures=0
ok()   { printf '  ok    %s\n' "$1"; }
bad()  { printf '  FAIL  %s\n' "$1"; failures=$((failures + 1)); }
warn() { printf '  warn  %s\n' "$1"; }

echo "Godot"
godot_bin="${GODOT:-godot}"
if command -v "$godot_bin" >/dev/null; then
	v="$("$godot_bin" --headless --version 2>/dev/null | tail -n1)"
	[[ "$v" == "${GODOT_VERSION}."* ]] && ok "editor $v ($godot_bin)" || bad "editor reports '$v', need ${GODOT_VERSION} (set \$GODOT or run tools/setup_godot.sh)"
else
	bad "no '$godot_bin' on PATH (run tools/setup_godot.sh)"
fi
tpl="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/${GODOT_VERSION}"
if [[ "$(cat "$tpl/version.txt" 2>/dev/null)" == "$GODOT_VERSION" && -f "$tpl/android_release.apk" ]]; then
	ok "export templates $tpl"
else
	bad "export templates missing or wrong version at $tpl"
fi

echo "Java (Android export)"
jdk="${JAVA_HOME:-/usr/lib/jvm/java-${JDK_MAJOR}-openjdk}"
if [[ -x "$jdk/bin/javac" ]] && "$jdk/bin/javac" -version 2>&1 | grep -q "javac ${JDK_MAJOR}\."; then
	ok "JDK ${JDK_MAJOR} at $jdk"
elif [[ -x "$jdk/bin/java" ]] && "$jdk/bin/java" -version 2>&1 | grep -q "version \"${JDK_MAJOR}\."; then
	warn "only a Java ${JDK_MAJOR} runtime at $jdk; enough for apksigner, but install the full JDK ${JDK_MAJOR} before T15 (Arch: jdk17-openjdk)"
else
	bad "Java ${JDK_MAJOR} not found at $jdk (set JAVA_HOME; system default java is not used)"
fi

echo "Android SDK"
sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Android/Sdk}}"
if [[ -d "$sdk/platform-tools" ]]; then ok "platform-tools in $sdk"; else bad "platform-tools missing in $sdk"; fi
bt="$(ls -1 "$sdk/build-tools" 2>/dev/null | sort -V | tail -n1)"
if [[ -n "$bt" && "${bt%%.*}" -ge "$MIN_BUILD_TOOLS_MAJOR" && -x "$sdk/build-tools/$bt/apksigner" ]]; then
	ok "build-tools $bt (apksigner present)"
else
	bad "build-tools >= ${MIN_BUILD_TOOLS_MAJOR} with apksigner not found in $sdk/build-tools"
fi

if [[ "${1:-}" == "--release" ]]; then
	echo "Release signing (see RELEASING.md)"
	ks="${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:-}"
	[[ -n "$ks" && -f "$ks" ]] && ok "release keystore present" || bad "GODOT_ANDROID_KEYSTORE_RELEASE_PATH unset or file missing"
	[[ "${GODOT_ANDROID_KEYSTORE_RELEASE_USER:-}" == "littleworlds" ]] && ok "key alias littleworlds" || bad "GODOT_ANDROID_KEYSTORE_RELEASE_USER must be 'littleworlds'"
	[[ -n "${GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD:-}" ]] && ok "keystore password provided via env" || bad "GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD unset"
	case "$ks" in
		"$(git rev-parse --show-toplevel 2>/dev/null)"/*) bad "release keystore is inside the repository; move it out" ;;
	esac
fi

echo
(( failures == 0 )) && echo "environment OK" || echo "$failures check(s) failed"
exit "$failures"
