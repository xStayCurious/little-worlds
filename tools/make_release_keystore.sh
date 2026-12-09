#!/usr/bin/env bash
# One-time creation of the Little Worlds release signing key. See RELEASING.md before running.
# The key must never be regenerated: every future update must be signed with this exact key,
# or Android refuses the update and players lose their saved worlds when reinstalling.
set -euo pipefail

DEST="${1:-${XDG_DATA_HOME:-$HOME/.local/share}/little-worlds/signing/littleworlds-release.keystore}"
ALIAS="littleworlds"

if [[ -e "$DEST" ]]; then
	echo "refusing: $DEST already exists. Never replace the release key." >&2
	exit 1
fi
repo_root="$(git rev-parse --show-toplevel 2>/dev/null || true)"
if [[ -n "$repo_root" && "$(realpath -m "$DEST")" == "$repo_root"/* ]]; then
	echo "refusing: keystore must live outside the repository" >&2
	exit 1
fi

keytool_bin="${JAVA_HOME:-/usr/lib/jvm/java-17-openjdk}/bin/keytool"
[[ -x "$keytool_bin" ]] || keytool_bin="keytool"

mkdir -p "$(dirname "$DEST")"
chmod 700 "$(dirname "$DEST")"

echo "keytool will prompt for a keystore password. Store it in your password manager first."
"$keytool_bin" -genkeypair -v \
	-storetype PKCS12 \
	-keystore "$DEST" \
	-alias "$ALIAS" \
	-keyalg RSA -keysize 4096 \
	-validity 18250 \
	-dname "CN=Little Worlds, O=xStayCurious"
chmod 600 "$DEST"

echo
echo "Created $DEST"
echo "Certificate SHA-256 fingerprint (publish this in RELEASING.md):"
"$keytool_bin" -list -v -keystore "$DEST" -alias "$ALIAS" | grep -E 'SHA256:' | sed 's/^[[:space:]]*//'
echo
echo "Next: make two offline backups of the keystore plus the password (see RELEASING.md)."
