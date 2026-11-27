#!/usr/bin/env bash
set -Eeuo pipefail

while IFS= read -r -d '' file; do
  bash -n "$file"
  if command -v shellcheck >/dev/null 2>&1; then
    shellcheck "$file"
  fi
done < <(find . -type f -name '*.sh' -print0)
