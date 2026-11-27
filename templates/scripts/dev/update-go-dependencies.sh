#!/usr/bin/env bash
set -Eeuo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/../.."
export GOTOOLCHAIN=local
trap 'printf "Update failed; review any changes before retrying.\n" >&2' ERR

version_output="$(go version)"
if [[ ! "$version_output" =~ ^go\ version\ go([0-9]+\.[0-9]+\.[0-9]+)\  ]]; then
  printf 'Expected an installed Go release with a patch version; got: %s\n' "$version_output" >&2
  exit 1
fi
go_version="${BASH_REMATCH[1]}"

current_go_version="$(awk '$1 == "go" { print $2 }' go.mod)"
if [[ ! "$current_go_version" =~ ^[0-9]+\.[0-9]+(\.[0-9]+)?$ ]]; then
  printf 'Cannot determine the current Go minimum from go.mod: %s\n' "$current_go_version" >&2
  exit 1
fi
IFS=. read -r -a current_parts <<< "$current_go_version"
IFS=. read -r -a installed_parts <<< "$go_version"
for index in 0 1 2; do
  current_part="${current_parts[index]:-0}"
  installed_part="${installed_parts[index]:-0}"
  if (( 10#$installed_part < 10#$current_part )); then
    printf 'Installed Go %s is older than the module minimum %s; update Go first.\n' \
      "$go_version" "$current_go_version" >&2
    exit 1
  elif (( 10#$installed_part > 10#$current_part )); then
    break
  fi
done

if [[ "$(grep -c '^GO_VERSION[[:space:]]*:=' config.mk)" != 1 ]]; then
  printf 'Expected exactly one GO_VERSION := entry in config.mk.\n' >&2
  exit 1
fi

printf 'Updating Go minimum and toolchain to %s (this raises the minimum supported Go version).\n' "$go_version"
go mod edit -go="$go_version" -toolchain="go$go_version"

temp_config="$(mktemp "${TMPDIR:-/tmp}/go-config.XXXXXX")"
trap 'rm -f "$temp_config"' EXIT
sed "s/^GO_VERSION[[:space:]]*:=.*/GO_VERSION := $go_version/" config.mk > "$temp_config"
cat "$temp_config" > config.mk

go get -u ./...
go mod tidy
make --no-print-directory govulncheck
printf 'govulncheck passed with Go %s.\n' "$go_version"
