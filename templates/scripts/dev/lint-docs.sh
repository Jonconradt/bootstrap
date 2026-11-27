#!/usr/bin/env bash
set -Eeuo pipefail

for file in README.md CONTRIBUTING.md ARCHITECTURE.md SECURITY.md; do
  [[ -f "$file" ]] || { printf 'missing required document: %s\n' "$file" >&2; exit 1; }
done
