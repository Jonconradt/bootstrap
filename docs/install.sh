#!/usr/bin/env bash

set -Eeuo pipefail

owner=""
if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
  owner="$(gh api user --jq '.login' 2>/dev/null || true)"
fi
if [[ -z "$owner" ]]; then
  owner="$(git config --get github.user 2>/dev/null || true)"
fi

repository=""
if [[ -n "$owner" ]]; then
  read -r -e -i "${owner}/" -p "Repository name (OWNER/NAME): " repository
else
  read -r -p "Repository name (OWNER/NAME): " repository
fi

if [[ -z "$repository" ]]; then
  printf 'Repository name is required.\n' >&2
  exit 1
fi

if [[ "$repository" != */* ]]; then
  if [[ -n "$owner" ]]; then
    repository="${owner}/${repository}"
  else
    printf 'Enter the repository as OWNER/NAME.\n' >&2
    exit 1
  fi
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

git clone --depth 1 https://github.com/Jonconradt/bootstrap.git "$tmp/bootstrap"
cd "$tmp/bootstrap"
./bootstrap.sh "$repository"
