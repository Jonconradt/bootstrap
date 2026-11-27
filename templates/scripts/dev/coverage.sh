#!/usr/bin/env bash
set -Eeuo pipefail

minimum="${1:?coverage minimum required}"
go test -count=1 -coverprofile=coverage.out ./...
covered="$(go tool cover -func=coverage.out | awk '/^total:/ {gsub(/%/, "", $3); print $3}')"
rm -f coverage.out
[[ "$covered" =~ ^[0-9]+([.][0-9]+)?$ ]] || {
  printf 'Unable to determine total coverage\n' >&2
  exit 1
}
awk -v covered="$covered" -v minimum="$minimum" \
  'BEGIN { if (covered + 0 < minimum + 0) exit 1 }'
printf 'Coverage: %s%% (minimum: %s%%)\n' "$covered" "$minimum"
