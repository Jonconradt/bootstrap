#!/usr/bin/env bash
set -Eeuo pipefail

packages="$(go list ./...)"
found=0
while IFS= read -r package; do
  targets="$(go test -list '^Benchmark' "$package")"
  if grep -Eq '^Benchmark([^a-z].*)?$' <<< "$targets"; then
    found=1
    bash scripts/dev/run-quiet.sh "benchmark $package" \
      go test -p=1 -cpu=1 -run='^$' -bench=. -benchmem "$package"
  fi
done <<< "$packages"
if (( ! found )); then
  printf 'benchmark: skipped (no benchmarks)\n'
fi
