#!/usr/bin/env bash
# Pre-push audit for a public repository: scans tracked files AND full history for credentials,
# signing material, personal data and machine-specific configuration.
# Exit code = number of findings. Usage: tools/audit_public.sh
set -uo pipefail
cd "$(git rev-parse --show-toplevel)"

findings=0
report() { printf '  FINDING  %s\n' "$1"; findings=$((findings + 1)); }

allowed_email_re='(noreply@anthropic\.com|noreply@github\.com|[0-9]+\+[A-Za-z0-9-]+@users\.noreply\.github\.com)'

echo "1. Commit identities (all refs)"
while read -r email; do
	[[ "$email" =~ ^${allowed_email_re}$ ]] || report "non-noreply identity in history: $email"
done < <(git log --all --format='%ae%n%ce' | sort -u)
while read -r email; do
	[[ "$email" =~ ^${allowed_email_re}$ ]] || report "non-noreply co-author trailer: $email"
done < <(git log --all --format='%(trailers:key=Co-Authored-By,valueonly)' | grep -oE '<[^>]+>' | tr -d '<>' | sort -u)

forbidden_re='\.(keystore|jks|p12|pem|key|apk|aab|idsig)$|(^|/)\.env$|export_credentials\.cfg$|editor_settings-.*\.tres$|local\.properties$'
echo "2. Forbidden file types ever committed"
while read -r f; do report "forbidden file in history: $f"; done < <(git log --all --name-only --format='' | sort -u | grep -Ei "$forbidden_re")

echo "3. Secret and personal-data patterns in every committed blob (text blobs; binary blobs are skipped by -I)"
patterns=(
	'-----BEGIN [A-Z ]*PRIVATE KEY-----'
	'(ghp|gho|ghs|ghu|github_pat)_[A-Za-z0-9_]{20,}'
	'sk-[A-Za-z0-9_-]{20,}'
	'AKIA[0-9A-Z]{16}'
	'(keystore|store)[_ ]?pass(word)?[[:space:]]*[=:][[:space:]]*"?[^"$[:space:]<…]{4,}'
	'keystore/(release|debug)_(password|user)[[:space:]]*=[[:space:]]*"[^"]+"'
	'(/home/[a-z_][a-z0-9_-]*/|/Users/[A-Za-z0-9_.-]+/|/root/|[A-Z]:\\Users\\)'
	'[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+\.[A-Za-z]{2,}'
)
# Allowed matches (post-filter): the public noreply identities, documentation placeholders, and keytool's
# -storepass:file / -keypass:file forms, which name a password source rather than contain one.
allow_re='((store|key)pass:(file|env)|noreply@anthropic\.com|[0-9]+\+[A-Za-z0-9-]+@users\.noreply\.github\.com|@example\.(com|org)|/home/<|/Users/<|/home/\$|\$HOME)'
mapfile -t revs < <(git rev-list --all)
for pat in "${patterns[@]}"; do
	all_hits=""
	for ((i = 0; i < ${#revs[@]}; i += 200)); do
		out="$(git grep -IinE -e "$pat" "${revs[@]:i:200}" -- . ':!tools/audit_public.sh' 2>&1)"; rc=$?
		if (( rc > 1 )); then report "git grep failed (rc=$rc) for pattern '$pat': $out"; continue; fi
		all_hits+="$out"$'\n'
	done
	hits="$(printf '%s' "$all_hits" | sed -E 's/^[0-9a-f]{40}://' | sort -u | grep -Ev "$allow_re" | grep -v '^$' || true)"
	if [[ -n "$hits" ]]; then
		while IFS= read -r h; do report "pattern '$pat': $h"; done <<< "$hits"
	fi
done

echo "4. Working tree: untracked files that .gitignore should probably cover"
git status --porcelain --ignored=no | grep -E '^\?\?' | grep -Ei "$forbidden_re" \
	&& report "sensitive-looking untracked file present"

echo "   SVG editor metadata (leaks local file paths), .svg files only"
for ((i = 0; i < ${#revs[@]}; i += 200)); do
	out="$(git grep -Iil -E 'inkscape:export-filename|sodipodi:docname' "${revs[@]:i:200}" -- '*.svg' 2>&1)"; rc=$?
	if (( rc > 1 )); then report "git grep failed (rc=$rc) for SVG metadata check"; elif (( rc == 0 )); then report "SVG editor metadata: $out"; fi
done

echo
if (( findings == 0 )); then echo "audit clean"; exit 0; fi
echo "$findings finding(s)"
exit 1
