#!/usr/bin/env bash
# The merge gate (CONTRACTS C9): verify_env --core, --import, load every script, tests, validator.
# Every Godot invocation runs under `timeout 300` and its whole output is scanned for engine
# problems. Exit code is 0 or 1; the number of failed steps is printed.
# Usage: tools/check.sh [-- <extra args for run_tests.gd, e.g. --filter world>]
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
# shellcheck source=tools/godot_env.sh
source tools/godot_env.sh

failures=0
log_dir="$(mktemp -d)"
trap 'rm -rf "$log_dir"' EXIT

extra_args=()
if [[ "${1:-}" == "--" ]]; then shift; extra_args=("$@"); fi

# Output that makes a step fail even if Godot exits 0 (--import and script loading exit 0 on parse errors).
problem_re='SCRIPT ERROR|ERROR:|WARNING:'

step_fail() { printf 'FAIL  %s\n' "$1"; failures=$((failures + 1)); }

# run_godot <name> <args...>: run Godot under timeout, show its output, fail on exit code or problems.
run_godot() {
	local name="$1"; shift
	local out="$log_dir/$name.log" rc
	echo "== $name"
	timeout 300 "$GODOT" --headless --path . "$@" >"$out" 2>&1
	rc=$?
	cat "$out"
	if (( rc == 124 )); then
		step_fail "$name: timed out after 300 s"
	elif (( rc != 0 )); then
		step_fail "$name: Godot exited with code $rc"
	elif grep -Eq "$problem_re" "$out"; then
		step_fail "$name: engine output contains SCRIPT ERROR, ERROR: or WARNING:"
		grep -E "$problem_re" "$out" | sed 's/^/        /'
	fi
}

echo "== verify_env --core"
tools/verify_env.sh --core || step_fail "verify_env --core"

run_godot import --import
run_godot tests --script res://tests/run_tests.gd -- ${extra_args[@]+"${extra_args[@]}"}
# A test that calls quit() would end the runner silently; only the runner's own summary counts as completion.
if ! grep -Eq '^[0-9]+ passed, [0-9]+ failed$' "$log_dir/tests.log"; then
	step_fail "tests: runner printed no completion summary (a test or script ended the run early)"
fi

echo "== validator"
if [[ -f tools/validate_assets.gd ]]; then
	run_godot validator --script res://tools/validate_assets.gd
else
	echo "note: tools/validate_assets.gd does not exist yet (T06); validator step skipped"
fi

echo
if (( failures == 0 )); then echo "check OK"; exit 0; fi
echo "check FAILED: $failures failed step(s)"
exit 1
