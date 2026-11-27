#!/usr/bin/env bash
set -Eeuo pipefail

make build
mkdir -p dist

binary="$(find dist -maxdepth 1 -type f -perm -111 -print -quit)"
[[ -n "$binary" ]] || {
  printf 'release package contains no executable\n' >&2
  exit 1
}
