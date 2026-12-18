#!/usr/bin/env bash

set -Eeuo pipefail

if ! { exec 3</dev/tty; } 2>/dev/null; then
  printf 'An interactive terminal is required to enter the repository name.\n' >&2
  exit 1
fi

owner=""
if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
  owner="$(gh api user --jq '.login' 2>/dev/null || true)"
fi
if [[ -z "$owner" ]]; then
  owner="$(git config --get github.user 2>/dev/null || true)"
fi

repository_input=""
if [[ -n "$owner" ]]; then
  read -r -u 3 -p "Repository name (OWNER/NAME, default owner ${owner}): " repository_input
else
  read -r -u 3 -p "Repository name (OWNER/NAME): " repository_input
fi

if [[ -z "$repository_input" ]]; then
  printf 'Repository name is required.\n' >&2
  exit 1
fi

case "$repository_input" in
  */*)
    repository_slug="$repository_input"
    ;;
  *)
    [[ -n "$owner" ]] || {
      printf 'Enter the repository as OWNER/NAME.\n' >&2
      exit 1
    }
    repository_slug="${owner}/${repository_input}"
    ;;
esac

if [[ ! "$repository_slug" =~ ^[^/[:space:]]+/[^/[:space:]]+$ ]]; then
  printf 'Repository must use OWNER/NAME form and include a repository name.\n' >&2
  exit 1
fi

original_directory="$PWD"
repository_name="${repository_slug#*/}"
[[ -n "${HOME:-}" ]] || {
  printf 'HOME is not set.\n' >&2
  exit 1
}
bootstrap_directory="$(cd "$HOME" 2>/dev/null && pwd -P)/.bootstrap"
bootstrap_link="${original_directory}/bootstrap.sh"
target_directory="${original_directory}/${repository_name}"

case "$repository_name" in
  *[!A-Za-z0-9._-]*|"."|"..")
    printf 'Invalid repository name: %s\n' "$repository_name" >&2
    exit 1
    ;;
esac

if [[ "$target_directory" == "$bootstrap_link" ]]; then
  printf 'Repository name is reserved for the bootstrap link: %s\n' "$repository_name" >&2
  exit 1
fi

if [[ -e "$target_directory" || -L "$target_directory" ]]; then
  printf 'Cannot create repository: directory already exists: %s\n' "$target_directory" >&2
  printf 'Choose a different repository name or remove/move that directory.\n' >&2
  exit 1
fi

if [[ -e "$bootstrap_link" || -L "$bootstrap_link" ]]; then
  if [[ ! -L "$bootstrap_link" || ! "$bootstrap_link" -ef "$bootstrap_directory/bootstrap.sh" ]]; then
    printf 'Cannot create bootstrap link: path already exists and does not point to %s\n' "$bootstrap_directory/bootstrap.sh" >&2
    exit 1
  fi
fi

if [[ -e "$bootstrap_directory" || -L "$bootstrap_directory" ]]; then
  root="$(git -C "$bootstrap_directory" rev-parse --show-toplevel 2>/dev/null)" || {
    printf 'Existing bootstrap path is not a Git repository: %s\n' "$bootstrap_directory" >&2
    exit 1
  }
  remote="$(git -C "$bootstrap_directory" config --get remote.origin.url)" || {
    printf 'Existing bootstrap repository has no origin URL: %s\n' "$bootstrap_directory" >&2
    exit 1
  }
  if [[ "$root" != "$(cd "$bootstrap_directory" && pwd -P)" ]] ||
    [[ ! "$remote" =~ ^(https://github\.com/|ssh://git@github\.com/|git@github\.com:)Jonconradt/bootstrap(\.git)?/?$ ]] ||
    [[ ! -x "$bootstrap_directory/bootstrap.sh" || ! -d "$bootstrap_directory/templates" ]]; then
    printf 'Existing bootstrap path is not a usable Jonconradt/bootstrap checkout: %s\n' "$bootstrap_directory" >&2
    exit 1
  fi
  printf '==> Reusing bootstrap repository: %s\n' "$bootstrap_directory"
  if remote_head="$(GIT_TERMINAL_PROMPT=0 GIT_ASKPASS=false SSH_ASKPASS=false \
    GIT_SSH_COMMAND='ssh -o BatchMode=yes -o StrictHostKeyChecking=yes -o ConnectTimeout=10 -o ServerAliveInterval=5 -o ServerAliveCountMax=2' \
    git -C "$bootstrap_directory" -c credential.helper= -c http.lowSpeedLimit=1 -c http.lowSpeedTime=10 \
    ls-remote --exit-code origin refs/heads/main </dev/null 2>/dev/null)" &&
    local_head="$(git -C "$bootstrap_directory" rev-parse --verify HEAD 2>/dev/null)"; then
    remote_head="${remote_head%%[[:space:]]*}"
    if [[ "$local_head" != "$remote_head" ]]; then
      printf 'Warning: bootstrap checkout differs from origin/main; update it manually before generating repositories if desired.\n' >&2
    fi
  else
    printf 'Warning: could not check bootstrap checkout against origin/main; it may be stale.\n' >&2
  fi
else
  git clone --depth 1 https://github.com/Jonconradt/bootstrap.git "$bootstrap_directory"
  printf '==> Installed bootstrap repository: %s\n' "$bootstrap_directory"
fi

if [[ ! -L "$bootstrap_link" ]]; then
  ln -s "$bootstrap_directory/bootstrap.sh" "$bootstrap_link"
  printf '==> Created link: %s\n' "$bootstrap_link"
fi

"$bootstrap_link" "$repository_slug" "$target_directory"
