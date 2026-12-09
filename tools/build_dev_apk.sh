#!/usr/bin/env bash
# Build the signed "Android Dev" debug APK into build/little-worlds-dev.apk.
# Uses the sandboxed Godot environment (tools/godot_env.sh) and a throwaway debug keystore that is
# generated into .sandbox/ (never committed). The release key is never touched.
# Usage: tools/build_dev_apk.sh
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
# shellcheck source=tools/godot_env.sh
source tools/godot_env.sh

ks="$LW_DEBUG_KEYSTORE"
if [[ ! -f "$ks" || ! -f "$ks.pass" ]]; then
	command -v keytool >/dev/null || { echo "keytool not found (needs a Java 17 runtime with keytool)" >&2; exit 1; }
	mkdir -p "$(dirname "$ks")"
	rm -f "$ks"
	(umask 077; head -c 24 /dev/urandom | base64 | tr -dc 'A-Za-z0-9' > "$ks.pass")
	keytool -genkeypair -keystore "$ks" -storetype PKCS12 -alias lwdebug -keyalg RSA -keysize 2048 \
		-validity 10000 -dname "CN=Little Worlds Debug" -storepass:file "$ks.pass" -keypass:file "$ks.pass" >/dev/null
	echo "generated throwaway debug keystore in .sandbox/keystores"
fi
# Re-source so the signing variables are exported now that the keystore exists.
source tools/godot_env.sh

tools/verify_env.sh --android

mkdir -p build
rm -f build/little-worlds-dev.apk
timeout 300 "$GODOT" --headless --path . --import
timeout 300 "$GODOT" --headless --path . --export-debug "Android Dev" build/little-worlds-dev.apk
test -s build/little-worlds-dev.apk
echo "built build/little-worlds-dev.apk"
