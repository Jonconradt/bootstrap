#!/usr/bin/env bash
set -Eeuo pipefail

repo_root="$(git rev-parse --show-toplevel)"
tmp_root="$(mktemp -d "${TMPDIR:-/tmp}/bootstrap-pre-push.XXXXXX")"
worktree=""
cleanup() {
  if [[ -n "$worktree" && -d "$worktree" ]]; then
    git -C "$repo_root" worktree remove --force "$worktree"
  fi
  rmdir "$tmp_root" 2>/dev/null || true
}
trap cleanup EXIT

validated=0
while read -r local_ref local_oid remote_ref remote_oid; do
  [[ -n "${local_ref:-}" ]] || continue
  [[ "$local_oid" =~ ^0+$ ]] && continue
  git -C "$repo_root" cat-file -e "${local_oid}^{commit}" 2>/dev/null ||
    { printf 'pushed commit is not available locally: %s\n' "$local_oid" >&2; exit 1; }

  push_base=""
  if [[ ! "$remote_oid" =~ ^0+$ ]]; then
    push_base="$(git -C "$repo_root" merge-base "$remote_oid" "$local_oid" 2>/dev/null || true)"
  fi

  worktree="$tmp_root/revision"
  git -C "$repo_root" worktree add --quiet --detach "$worktree" "$local_oid"
  (
    cd "$worktree"
    make pre-push PUSH_BASE="$push_base"
  )
  git -C "$repo_root" worktree remove --force "$worktree"
  worktree=""
  validated=1
done

(( validated == 1 )) || {
  printf 'no pushed commits to validate\n' >&2
  exit 1
}
