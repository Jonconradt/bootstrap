#!/usr/bin/env bash
set -Eeuo pipefail

bash scripts/release/check.sh

version="${1:-}"
if [[ -z "$version" ]]; then
  printf 'Usage: make release VERSION=vMAJOR.MINOR.PATCH\n' >&2
  exit 2
fi
if [[ ! "$version" =~ ^v[0-9]+\.[0-9]+\.[0-9]+([-.][0-9A-Za-z.-]+)?$ ]]; then
  printf 'invalid release version: %s\n' "$version" >&2
  exit 1
fi

if git rev-parse "refs/tags/$version" >/dev/null 2>&1; then
  printf 'release tag already exists: %s\n' "$version" >&2
  exit 1
fi

git tag -a "$version" -m "Release $version"
printf 'Created tag %s. Push with: git push origin %s\n' "$version" "$version"
