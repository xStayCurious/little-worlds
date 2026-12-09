#!/usr/bin/env bash
# Source this file (never execute it) before running Godot from a script.
#
# It isolates Godot from the developer's personal environment: editor settings, user:// data and
# caches go to <repo>/.sandbox/ (gitignored), so nothing here reads or writes ~/.config/godot,
# ~/.local/share/godot/app_userdata or ~/.cache/godot. Only the pinned export templates are shared,
# by symlinking that single directory read-only into the sandbox. It also seeds the Java and
# Android SDK locations that Godot's Android export needs, and the debug-signing env vars when the
# throwaway debug keystore exists (tools/build_dev_apk.sh creates it).

LW_REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LW_GODOT_VERSION="4.7.2.stable"

# Remember the real data home once; a second source in a child script must not lose it.
: "${LW_REAL_DATA_HOME:=${XDG_DATA_HOME:-$HOME/.local/share}}"
export LW_REAL_DATA_HOME

LW_SANDBOX="$LW_REPO_ROOT/.sandbox"
export XDG_CONFIG_HOME="$LW_SANDBOX/config"
export XDG_DATA_HOME="$LW_SANDBOX/data"
export XDG_CACHE_HOME="$LW_SANDBOX/cache"
mkdir -p "$XDG_CONFIG_HOME" "$XDG_DATA_HOME" "$XDG_CACHE_HOME"

lw_tpl_src="$LW_REAL_DATA_HOME/godot/export_templates/$LW_GODOT_VERSION"
lw_tpl_dst="$XDG_DATA_HOME/godot/export_templates/$LW_GODOT_VERSION"
if [[ -d "$lw_tpl_src" && ( -L "$lw_tpl_dst" || ! -e "$lw_tpl_dst" ) ]]; then
	mkdir -p "$(dirname "$lw_tpl_dst")"
	ln -sfn "$lw_tpl_src" "$lw_tpl_dst"
fi
unset lw_tpl_src lw_tpl_dst

# Java 17 (a JRE is enough for the non-Gradle export). Keep a JAVA_HOME that is already Java 17.
lw_default_java="/usr/lib/jvm/java-17-openjdk"
if [[ -z "${JAVA_HOME:-}" ]] || ! "$JAVA_HOME/bin/java" -version 2>&1 | grep -q 'version "17\.'; then
	[[ -x "$lw_default_java/bin/java" ]] && export JAVA_HOME="$lw_default_java"
fi
unset lw_default_java

# Android SDK.
if [[ -z "${ANDROID_HOME:-}" ]]; then
	if [[ -n "${ANDROID_SDK_ROOT:-}" ]]; then
		export ANDROID_HOME="$ANDROID_SDK_ROOT"
	elif [[ -d "$HOME/Android/Sdk" ]]; then
		export ANDROID_HOME="$HOME/Android/Sdk"
	fi
fi

# Throwaway debug signing for the "Android Dev" preset. Credentials live only in the sandbox.
LW_DEBUG_KEYSTORE="$LW_SANDBOX/keystores/debug.keystore"
if [[ -f "$LW_DEBUG_KEYSTORE" && -f "$LW_DEBUG_KEYSTORE.pass" ]]; then
	export GODOT_ANDROID_KEYSTORE_DEBUG_PATH="$LW_DEBUG_KEYSTORE"
	export GODOT_ANDROID_KEYSTORE_DEBUG_USER="lwdebug"
	GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD="$(cat "$LW_DEBUG_KEYSTORE.pass")"
	export GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD
fi

export GODOT="${GODOT:-godot}"
