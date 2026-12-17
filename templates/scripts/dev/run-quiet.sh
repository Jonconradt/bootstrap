#!/usr/bin/env bash
# Copyright (c) 2026 Jonathan L. Conradt
# SPDX-License-Identifier: MIT

# run-quiet.sh - run a command, echoing output only when it fails.
#
# Set V=1 or VERBOSE=1 to stream command output.

set -u

label="$1"
shift

run_command() {
	if command -v setsid >/dev/null 2>&1; then
		setsid --wait -- "$@" </dev/null
	else
		"$@" </dev/null
	fi
}

if [[ "${V:-0}" == "1" || "${VERBOSE:-0}" == "1" ]]; then
	run_command "$@"
	exit $?
fi

log="$(mktemp "${TMPDIR:-/tmp}/bootstrap-verify-${label//[^A-Za-z0-9_.-]/_}.XXXXXX")"
trap 'rm -f "$log"' EXIT

run_command "$@" >"$log" 2>&1
status=$?
if [[ "$status" -eq 0 ]]; then
	printf '==> %s ... ok\n' "$label"
	exit 0
fi

printf '==> %s ... FAILED (exit %d)\n----- %s output -----\n%s\n----- end %s -----\n' \
	"$label" "$status" "$label" "$(cat "$log")" "$label"
exit "$status"
