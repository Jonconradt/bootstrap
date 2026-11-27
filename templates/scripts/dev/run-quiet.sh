#!/usr/bin/env bash

set -u

label="$1"
shift

if [[ "${V:-0}" == "1" || "${VERBOSE:-0}" == "1" ]]; then
	"$@" </dev/null
	exit $?
fi

log="$(mktemp "${TMPDIR:-/tmp}/verify-${label//[^A-Za-z0-9_.-]/_}.XXXXXX")"
trap 'rm -f "$log"' EXIT

"$@" >"$log" 2>&1
status=$?
if [[ "$status" -eq 0 ]]; then
	printf '==> %s ... ok\n' "$label"
	exit 0
fi

printf '==> %s ... FAILED (exit %d)\n----- %s output -----\n%s\n----- end %s -----\n' \
	"$status" "$status" "$label" "$(cat "$log")" "$label"
exit "$status"
