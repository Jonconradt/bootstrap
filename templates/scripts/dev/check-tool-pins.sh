#!/usr/bin/env bash
set -Eeuo pipefail

config="${1:-config.mk}"
status=0

check_pin() {
  local name="$1" source="$2" target="$3" pinned latest
  pinned="$(awk -v name="$name" '$1 == name && $2 == "?=" { print $3 }' "$config")"
  if [[ ! "$pinned" =~ ^v?[0-9]+(\.[0-9]+)+$ ]]; then
    printf '%s: missing, duplicate, or invalid pin in %s\n' "$name" "$config" >&2
    status=1
    return
  fi

  case "$source" in
    github) latest="$(gh api "repos/$target/releases/latest" --jq .tag_name)" || latest="" ;;
    go) latest="$(curl -fsSL "https://proxy.golang.org/$target/@latest" | jq -er .Version)" || latest="" ;;
    npm) latest="$(curl -fsSL "https://registry.npmjs.org/$target/latest" | jq -er .version)" || latest="" ;;
    pypi) latest="$(curl -fsSL "https://pypi.org/pypi/$target/json" | jq -er .info.version)" || latest="" ;;
  esac
  if [[ ! "$latest" =~ ^v?[0-9]+(\.[0-9]+)+$ ]]; then
    printf '%s: failed to retrieve a valid latest release\n' "$name" >&2
    status=1
  elif [[ "${pinned#v}" != "${latest#v}" ]]; then
    printf '%s: pinned %s, latest %s\n' "$name" "$pinned" "$latest"
    status=1
  else
    printf '%s: %s is current\n' "$name" "$pinned"
  fi
}

[[ -f "$config" ]] || { printf 'Config not found: %s\n' "$config" >&2; exit 1; }

check_pin GOLANGCI_LINT_VERSION github golangci/golangci-lint
check_pin GOSEC_VERSION github securego/gosec
check_pin GOVULNCHECK_VERSION go golang.org/x/vuln
check_pin STATICCHECK_VERSION github dominikh/go-tools
check_pin GITLEAKS_VERSION github gitleaks/gitleaks
check_pin YAMLFMT_VERSION github google/yamlfmt
check_pin RUFF_VERSION pypi ruff
check_pin MARKDOWNLINT_CLI2_VERSION npm markdownlint-cli2
check_pin HTML_VALIDATE_VERSION npm html-validate
check_pin ACTIONLINT_VERSION github rhysd/actionlint

exit "$status"
