#!/usr/bin/env bash
set -Eeuo pipefail

minimum="${1:?coverage minimum required}"
profile="$(mktemp "${TMPDIR:-/tmp}/coverage.XXXXXX")"
filtered="$(mktemp "${TMPDIR:-/tmp}/coverage.XXXXXX")"
trap 'rm -f "$profile" "$filtered"' EXIT
go test -count=1 -coverprofile="$profile" ./...
module="$(go list -m)"
awk -v module="$module" 'NR == 1 || (index($0, module "/cmd/") != 1 && index($0, module "/scripts/") != 1)' "$profile" > "$filtered"
if [[ "$(wc -l < "$filtered")" -eq 1 ]]; then
  printf 'coverage: skipped (no application statements outside cmd/ and scripts/)\n'
  exit 0
fi
covered="$(go tool cover -func="$filtered" | awk '/^total:/ {gsub(/%/, "", $3); print $3}')"
[[ "$covered" =~ ^[0-9]+([.][0-9]+)?$ ]] || {
  printf 'Unable to determine total coverage\n' >&2
  exit 1
}
awk -v covered="$covered" -v minimum="$minimum" \
  'BEGIN { if (covered + 0 < minimum + 0) exit 1 }'
printf 'Coverage: %s%% (minimum: %s%%)\n' "$covered" "$minimum"
