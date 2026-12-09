#!/usr/bin/env bash
# Pre-push audit for a public repository: scans tracked files AND full history for credentials,
# signing material, personal data and machine-specific configuration.
# Exit code = number of findings. Usage: tools/audit_public.sh
set -uo pipefail
cd "$(git rev-parse --show-toplevel)"

findings=0
report() { printf '  FINDING  %s\n' "$1"; findings=$((findings + 1)); }

allowed_email_re='(noreply@anthropic\.com|[0-9]+\+[A-Za-z0-9-]+@users\.noreply\.github\.com)'

echo "1. Commit identities (all refs)"
while read -r email; do
	[[ "$email" =~ ^${allowed_email_re}$ ]] || report "non-noreply identity in history: $email"
done < <(git log --all --format='%ae%n%ce' | sort -u)
while read -r email; do
	[[ "$email" =~ ^${allowed_email_re}$ ]] || report "non-noreply co-author trailer: $email"
done < <(git log --all --format='%(trailers:key=Co-Authored-By,valueonly)' | grep -oE '<[^>]+>' | tr -d '<>' | sort -u)

echo "2. Forbidden file types ever committed"
git log --all --name-only --format='' | sort -u | grep -Ei '\.(keystore|jks|p12|pem|key|apk|aab)$|(^|/)\.env$|export_credentials\.cfg$|editor_settings-.*\.tres$|local\.properties$' \
	| while read -r f; do echo "  FINDING  forbidden file in history: $f"; done
forbidden_count=$(git log --all --name-only --format='' | sort -u | grep -Eic '\.(keystore|jks|p12|pem|key|apk|aab)$|(^|/)\.env$|export_credentials\.cfg$|editor_settings-.*\.tres$|local\.properties$')
findings=$((findings + forbidden_count))

echo "3. Secret and personal-data patterns in any committed blob"
patterns=(
	'-----BEGIN [A-Z ]*PRIVATE KEY-----'
	'(ghp|gho|ghs|ghu|github_pat)_[A-Za-z0-9_]{20,}'
	'sk-[A-Za-z0-9_-]{20,}'
	'AKIA[0-9A-Z]{16}'
	'(keystore|store)[_ ]?pass(word)?[[:space:]]*[=:][[:space:]]*"?[^"$[:space:]<…]{4,}'
	'/home/[a-z_][a-z0-9_-]*/'
	'[A-Za-z0-9._%+-]+@(gmail|outlook|hotmail|yahoo|icloud|proton(mail)?)\.[a-z.]+'
)
for pat in "${patterns[@]}"; do
	hits="$(git grep -IinE -e "$pat" $(git rev-list --all) -- . ':!tools/audit_public.sh' 2>/dev/null | sed -E 's/^[0-9a-f]{40}://' | sort -u)"
	if [[ -n "$hits" ]]; then
		while IFS= read -r h; do report "pattern '$pat': $h"; done <<< "$hits"
	fi
done

echo "4. Working tree: untracked files that .gitignore should probably cover"
git status --porcelain --ignored=no | grep -E '^\?\?' | grep -Ei '\.(keystore|jks|p12|pem|key|apk|aab)$|\.env$' \
	&& report "sensitive-looking untracked file present"

echo
(( findings == 0 )) && echo "audit clean" || echo "$findings finding(s)"
exit "$findings"
