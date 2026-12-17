#!/usr/bin/env bash
set -Eeuo pipefail

version="${1:-}"
if [[ ! "$version" =~ ^v[0-9]+\.[0-9]+\.[0-9]+([-.][0-9A-Za-z.-]+)?$ ]]; then
  printf 'invalid release version: %s\n' "$version" >&2
  exit 1
fi
if [[ -n "$(git status --porcelain)" ]]; then
  printf 'release requires a clean worktree\n' >&2
  exit 1
fi
if [[ "$(git cat-file -t "refs/tags/$version" 2>/dev/null || true)" != tag ]] ||
   [[ "$(git rev-parse "refs/tags/$version^{}" 2>/dev/null || true)" != "$(git rev-parse HEAD)" ]]; then
  printf 'release requires an annotated tag at HEAD: %s\n' "$version" >&2
  exit 1
fi
if [[ -n "${GITHUB_SHA:-}" ]] &&
   [[ "$(git rev-parse "${GITHUB_SHA}^{commit}" 2>/dev/null || true)" != "$(git rev-parse HEAD)" ]]; then
  printf 'checkout does not match GITHUB_SHA\n' >&2
  exit 1
fi

make build VERSION="$version"
binary="$(make --no-print-directory release-binary)"
[[ -f "$binary" && -x "$binary" ]] || {
  printf 'release package contains no executable\n' >&2
  exit 1
}
if [[ "$("$binary" -version)" != "$version" ]]; then
  printf 'release binary version does not match %s\n' "$version" >&2
  exit 1
fi
metadata="$(go version -m "$binary")"
if ! grep -Fx $'\tbuild\tvcs.revision='"$(git rev-parse HEAD)" <<<"$metadata" >/dev/null ||
   ! grep -Fx $'\tbuild\tvcs.modified=false' <<<"$metadata" >/dev/null; then
  printf 'release binary has incorrect source metadata\n' >&2
  exit 1
fi
