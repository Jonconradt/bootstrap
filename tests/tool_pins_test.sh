#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/tool-pins-test.XXXXXX")"
trap 'rm -rf "$TEST_ROOT"' EXIT

mkdir "$TEST_ROOT/bin"
cat > "$TEST_ROOT/bin/gh" <<'EOF'
#!/usr/bin/env bash
set -Eeuo pipefail
[[ "$1" == api && "$3" == --jq && "$4" == .tag_name ]]
case "$2" in
  repos/golangci/golangci-lint/releases/latest|repos/securego/gosec/releases/latest|\
  repos/dominikh/go-tools/releases/latest|repos/gitleaks/gitleaks/releases/latest|\
  repos/google/yamlfmt/releases/latest|repos/rhysd/actionlint/releases/latest) ;;
  *) exit 1 ;;
esac
printf '%s\n' "$2" >> "$CALLS"
[[ "${FAIL_LOOKUP:-}" != "$2" ]] || exit 1
printf '%s\n' "${MOCK_RELEASE:-v1.2.3}"
EOF
cat > "$TEST_ROOT/bin/curl" <<'EOF'
#!/usr/bin/env bash
set -Eeuo pipefail
[[ "$1" == -fsSL ]]
case "$2" in
  https://proxy.golang.org/golang.org/x/vuln/@latest|\
  https://pypi.org/pypi/ruff/json|\
  https://registry.npmjs.org/markdownlint-cli2/latest|\
  https://registry.npmjs.org/html-validate/latest) ;;
  *) exit 1 ;;
esac
printf '%s\n' "$2" >> "$CALLS"
[[ "${FAIL_LOOKUP:-}" != "$2" ]] || exit 1
printf '{"Version":"v1.2.3","version":"1.2.3","info":{"version":"1.2.3"}}\n'
EOF
chmod +x "$TEST_ROOT/bin/gh" "$TEST_ROOT/bin/curl"
export PATH="$TEST_ROOT/bin:$PATH" CALLS="$TEST_ROOT/calls"

cat > "$TEST_ROOT/config.mk" <<'EOF'
GOLANGCI_LINT_VERSION ?= v1.2.3
GOSEC_VERSION ?= v1.2.3
GOVULNCHECK_VERSION ?= v1.2.3
STATICCHECK_VERSION ?= 1.2.3
GITLEAKS_VERSION ?= v1.2.3
YAMLFMT_VERSION ?= v1.2.3
RUFF_VERSION ?= 1.2.3
MARKDOWNLINT_CLI2_VERSION ?= 1.2.3
HTML_VALIDATE_VERSION ?= 1.2.3
ACTIONLINT_VERSION ?= v1.2.3
EOF

check() {
  bash "$ROOT/templates/scripts/dev/check-tool-pins.sh" "$TEST_ROOT/config.mk"
}

output="$(check)"
test "$(wc -l < "$CALLS")" -eq 10
test "$(grep -c 'is current' <<<"$output")" -eq 10

sed 's/^RUFF_VERSION .*/RUFF_VERSION ?= 1.0.0/' "$TEST_ROOT/config.mk" > "$TEST_ROOT/stale"
cp "$TEST_ROOT/config.mk" "$TEST_ROOT/valid"
cp "$TEST_ROOT/stale" "$TEST_ROOT/config.mk"
if output="$(check 2>&1)"; then
  printf 'Stale pin was accepted\n' >&2; exit 1
fi
grep -F 'RUFF_VERSION: pinned 1.0.0, latest 1.2.3' <<<"$output" >/dev/null

cp "$TEST_ROOT/valid" "$TEST_ROOT/config.mk"
printf 'RUFF_VERSION ?= 1.2.3\n' >> "$TEST_ROOT/config.mk"
if output="$(check 2>&1)"; then
  printf 'Duplicate pin was accepted\n' >&2; exit 1
fi
grep -F 'RUFF_VERSION: missing, duplicate, or invalid pin' <<<"$output" >/dev/null

grep -v '^RUFF_VERSION ' "$TEST_ROOT/valid" > "$TEST_ROOT/config.mk"
if output="$(check 2>&1)"; then
  printf 'Missing pin was accepted\n' >&2; exit 1
fi
grep -F 'RUFF_VERSION: missing, duplicate, or invalid pin' <<<"$output" >/dev/null

cp "$TEST_ROOT/valid" "$TEST_ROOT/config.mk"
if output="$(FAIL_LOOKUP=repos/securego/gosec/releases/latest check 2>&1)"; then
  printf 'Failed lookup was accepted\n' >&2; exit 1
fi
grep -F 'GOSEC_VERSION: failed to retrieve a valid latest release' <<<"$output" >/dev/null
if output="$(MOCK_RELEASE=invalid check 2>&1)"; then
  printf 'Invalid release was accepted\n' >&2; exit 1
fi
grep -F 'GOSEC_VERSION: failed to retrieve a valid latest release' <<<"$output" >/dev/null

printf 'tool pin test passed\n'
