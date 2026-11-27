#!/usr/bin/env bash
set -Eeuo pipefail

test -z "$(git status --porcelain)" || {
  printf 'release requires a clean worktree\n' >&2
  exit 1
}
test "$(git symbolic-ref --short HEAD 2>/dev/null || true)" != "" || {
  printf 'release cannot run from a detached HEAD\n' >&2
  exit 1
}

make verify build
