#!/usr/bin/env bash
set -Eeuo pipefail

version="${1:?yamlfmt version required}"
mapfile -d '' -t files < <(
  find . -type f \( -name '*.yml' -o -name '*.yaml' \) \
    -not -path './.git/*' -print0
)
[[ "${#files[@]}" -gt 0 ]] || exit 0

go run "github.com/google/yamlfmt/cmd/yamlfmt@$version" -lint "${files[@]}"
