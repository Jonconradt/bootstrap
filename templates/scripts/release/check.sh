#!/usr/bin/env bash
set -Eeuo pipefail

check_source() {
  local branch push_url remote_head default_branch remote_branch
  test -z "$(git status --porcelain)" || {
    printf 'release requires a clean worktree\n' >&2
    return 1
  }
  branch="$(git symbolic-ref --short HEAD 2>/dev/null)" || {
    printf 'release cannot run from a detached HEAD\n' >&2
    return 1
  }
  push_url="$(git remote get-url --push --all origin)" || return 1
  if [[ -z "$push_url" || "$push_url" == *$'\n'* ]]; then
    printf 'release requires exactly one origin push URL\n' >&2
    return 1
  fi
  remote_head="$(git ls-remote --symref "$push_url" HEAD)" || return 1
  default_branch="$(printf '%s\n' "$remote_head" | sed -n 's|^ref: refs/heads/\(.*\)[[:space:]]HEAD$|\1|p')"
  if [[ -z "$default_branch" || "$branch" != "$default_branch" ]]; then
    printf 'release requires the origin default branch (current: %s)\n' "$branch" >&2
    return 1
  fi
  remote_branch="$(git ls-remote --heads "$push_url" "refs/heads/$branch")" || return 1
  if [[ "${remote_branch%%[[:space:]]*}" != "$(git rev-parse HEAD)" ]]; then
    printf 'release requires HEAD to be pushed to origin/%s\n' "$branch" >&2
    return 1
  fi
}

check_source
make verify build
check_source
