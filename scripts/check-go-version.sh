#!/usr/bin/env bash
set -Eeuo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
template_version="$(awk '$1 == "toolchain" {sub(/^go/, "", $2); print $2}' "$root/templates/go.mod")"
if [[ ! "$template_version" =~ ^([1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]; then
  printf 'Invalid template Go version: %s\n' "$template_version" >&2
  exit 1
fi
template_major="${BASH_REMATCH[1]}"
template_minor="${BASH_REMATCH[2]}"

response="$(curl -fsS --max-time 30 'https://go.dev/VERSION?m=text')"
latest="${response%%$'\n'*}"
if [[ ! "$latest" =~ ^go([1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]; then
  printf 'Invalid latest Go release: %s\n' "$latest" >&2
  exit 1
fi
latest_major="${BASH_REMATCH[1]}"
latest_minor="${BASH_REMATCH[2]}"

if (( latest_major > template_major ||
      (latest_major == template_major && latest_minor > template_minor + 1) )); then
  printf 'Template Go %s is more than one minor release behind %s.\n' "$template_version" "$latest" >&2
  exit 1
fi
printf 'Template Go %s is within one minor release of %s.\n' "$template_version" "$latest"
