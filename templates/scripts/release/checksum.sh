#!/usr/bin/env bash
set -Eeuo pipefail

binary="$(make --no-print-directory release-binary)"
cd "$(dirname "$binary")"
if command -v sha256sum >/dev/null 2>&1; then
  checksum=(sha256sum)
else
  checksum=(shasum -a 256)
fi
"${checksum[@]}" "$(basename "$binary")" > SHA256SUMS
"${checksum[@]}" --check SHA256SUMS
