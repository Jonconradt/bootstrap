#!/usr/bin/env bash
set -Eeuo pipefail

seconds="${1:?fuzz duration required}"
packages="$(go list ./...)"
found=0
while IFS= read -r package; do
  targets="$(go test -list '^Fuzz' "$package")"
  while IFS= read -r target; do
    [[ "$target" =~ ^Fuzz([^a-z].*)?$ ]] || continue
    found=1
    bash scripts/dev/run-quiet.sh "fuzz $package/$target" \
      go test -run='^$' -fuzz="^${target}$" -fuzztime="${seconds}s" "$package"
  done <<< "$targets"
done <<< "$packages"
if (( ! found )); then
  printf 'fuzz: skipped (no fuzz targets)\n'
fi
