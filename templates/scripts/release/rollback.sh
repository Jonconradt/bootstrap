#!/usr/bin/env bash
set -Eeuo pipefail

bad_version="${1:-}"
good_version="${2:-}"

if [[ -z "$bad_version" ]]; then
  printf 'Usage: make release-rollback BAD_VERSION=vX.Y.Z GOOD_VERSION=vX.Y.Z\n' >&2
  exit 2
fi

command -v gh >/dev/null 2>&1 || {
  printf 'GitHub CLI (gh) is required for publication rollback\n' >&2
  exit 1
}
gh auth status >/dev/null 2>&1 || {
  printf 'Run gh auth login before publication rollback\n' >&2
  exit 1
}

if [[ -n "$good_version" ]]; then
  gh release view "$good_version" >/dev/null
fi

gh release view "$bad_version" >/dev/null || {
  printf 'No GitHub release exists for %s\n' "$bad_version" >&2
  exit 1
}

reason="Superseded by ${good_version:-a later release}. Publication rollback performed on $(date -u +%Y-%m-%dT%H:%M:%SZ)."
gh release edit "$bad_version" --prerelease --notes "$reason"

printf 'Marked %s as superseded' "$bad_version"
if [[ -n "$good_version" ]]; then
  printf '; superseding release: %s' "$good_version"
fi
printf '\n'
printf 'The immutable tag %s was retained.\n' "$bad_version"
