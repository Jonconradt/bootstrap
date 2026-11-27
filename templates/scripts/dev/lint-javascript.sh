#!/usr/bin/env bash
set -Eeuo pipefail

if ! command -v node >/dev/null 2>&1; then
  if find . -type f -name '*.js' -not -path './.git/*' -not -path './node_modules/*' -not -path './dist/*' | grep -q .; then
    printf 'JavaScript lint requires Node.js on PATH\n' >&2
    exit 1
  fi
  exit 0
fi

while IFS= read -r -d '' file; do
  node --check "$file"
done < <(find . -type f -name '*.js' -not -path './.git/*' -not -path './node_modules/*' -not -path './dist/*' -print0)
