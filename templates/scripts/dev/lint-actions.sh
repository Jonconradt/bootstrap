#!/usr/bin/env bash
set -Eeuo pipefail

version="${1:?actionlint version required}"
mapfile -d '' -t files < <(
  find ./.github/workflows -type f \( -name '*.yml' -o -name '*.yaml' \) -print0 2>/dev/null
)
[[ "${#files[@]}" -gt 0 ]] || exit 0

go run "github.com/rhysd/actionlint/cmd/actionlint@$version" "${files[@]}"
