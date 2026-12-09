#!/usr/bin/env bash
# Install the pinned Godot editor and export templates into user-local paths.
# Downloads only from the official godotengine/godot GitHub release and verifies SHA-512.
# Usage: tools/setup_godot.sh [--no-templates]
set -euo pipefail

VERSION="4.7.2"
TAG="${VERSION}-stable"
BASE_URL="https://github.com/godotengine/godot/releases/download/${TAG}"
EDITOR_ZIP="Godot_v${TAG}_linux.x86_64.zip"
EDITOR_BIN="Godot_v${TAG}_linux.x86_64"
TEMPLATES_TPZ="Godot_v${TAG}_export_templates.tpz"

PREFIX="${GODOT_PREFIX:-$HOME/.local/opt/godot/$TAG}"
BIN_DIR="${GODOT_BIN_DIR:-$HOME/.local/bin}"
TEMPLATES_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/${VERSION}.stable"

want_templates=1
[[ "${1:-}" == "--no-templates" ]] && want_templates=0

for tool in curl unzip sha512sum; do
	command -v "$tool" >/dev/null || { echo "missing required tool: $tool" >&2; exit 1; }
done

mkdir -p "$PREFIX" "$BIN_DIR"
download_dir="$PREFIX/.download"
mkdir -p "$download_dir"

fetch() {
	local name="$1"
	if [[ ! -s "$download_dir/$name" ]]; then
		echo "downloading $name"
		curl -fL --retry 3 --proto '=https' -o "$download_dir/$name.part" "$BASE_URL/$name"
		mv "$download_dir/$name.part" "$download_dir/$name"
	fi
}

fetch SHA512-SUMS.txt
files=("$EDITOR_ZIP")
(( want_templates )) && files+=("$TEMPLATES_TPZ")
for f in "${files[@]}"; do fetch "$f"; done

echo "verifying SHA-512"
(cd "$download_dir" && for f in "${files[@]}"; do grep -E "  ${f}\$" SHA512-SUMS.txt; done | sha512sum -c -)

if [[ ! -x "$PREFIX/$EDITOR_BIN" ]]; then
	unzip -oq "$download_dir/$EDITOR_ZIP" -d "$PREFIX"
	chmod +x "$PREFIX/$EDITOR_BIN"
fi

reported="$("$PREFIX/$EDITOR_BIN" --headless --version 2>/dev/null | tail -n1)"
[[ "$reported" == "${VERSION}.stable."* ]] || { echo "unexpected editor version: $reported" >&2; exit 1; }

ln -sfn "$PREFIX/$EDITOR_BIN" "$BIN_DIR/godot-${VERSION}"
if [[ ! -e "$BIN_DIR/godot" || -L "$BIN_DIR/godot" ]]; then
	ln -sfn "$BIN_DIR/godot-${VERSION}" "$BIN_DIR/godot"
else
	echo "note: $BIN_DIR/godot exists and is not a symlink; left untouched (use godot-${VERSION} or \$GODOT)"
fi

if (( want_templates )); then
	if [[ "$(cat "$TEMPLATES_DIR/version.txt" 2>/dev/null)" != "${VERSION}.stable" ]]; then
		staging="$download_dir/templates-extract"
		rm -rf "$staging" && mkdir -p "$staging"
		unzip -q "$download_dir/$TEMPLATES_TPZ" -d "$staging"
		[[ "$(cat "$staging/templates/version.txt")" == "${VERSION}.stable" ]] || { echo "template version mismatch" >&2; exit 1; }
		rm -rf "$TEMPLATES_DIR" && mkdir -p "$(dirname "$TEMPLATES_DIR")"
		mv "$staging/templates" "$TEMPLATES_DIR"
		rm -rf "$staging"
	fi
	echo "templates: $TEMPLATES_DIR ($(cat "$TEMPLATES_DIR/version.txt"))"
fi

echo "editor:    $BIN_DIR/godot-${VERSION} -> $PREFIX/$EDITOR_BIN"
echo "version:   $reported"
echo "Downloads are cached in $download_dir; delete it to reclaim space."
