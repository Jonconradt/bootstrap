#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/go-version-test.XXXXXX")"
trap 'rm -rf "$TEST_ROOT"' EXIT

cat > "$TEST_ROOT/curl" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$MOCK_RELEASE"
exit "${MOCK_STATUS:-0}"
EOF
chmod +x "$TEST_ROOT/curl"
export PATH="$TEST_ROOT:$PATH"
IFS=. read -r major minor patch < <(awk '$1 == "toolchain" {sub(/^go/, "", $2); print $2}' "$ROOT/templates/go.mod")

for release in "go$major.$minor.$patch" "go$major.$((minor + 1)).0" "go$major.0.0"; do
  MOCK_RELEASE="$release" bash "$ROOT/scripts/check-go-version.sh" >/dev/null
done
for release in "go$major.$((minor + 2)).0" "go$((major + 1)).0.0"; do
  if MOCK_RELEASE="$release" bash "$ROOT/scripts/check-go-version.sh" >"$TEST_ROOT/output" 2>&1; then
    printf 'Stale Go version was accepted: %s\n' "$release" >&2
    exit 1
  fi
  grep -F 'more than one minor release behind' "$TEST_ROOT/output" >/dev/null
done
for release in '' go1.28rc1 garbage; do
  if MOCK_RELEASE="$release" bash "$ROOT/scripts/check-go-version.sh" >"$TEST_ROOT/output" 2>&1; then
    printf 'Invalid Go release was accepted: %s\n' "$release" >&2
    exit 1
  fi
  grep -F 'Invalid latest Go release' "$TEST_ROOT/output" >/dev/null
done
if MOCK_RELEASE=go1.27.5 MOCK_STATUS=22 bash "$ROOT/scripts/check-go-version.sh" >/dev/null 2>&1; then
  printf 'Failed release lookup was accepted\n' >&2
  exit 1
fi
printf 'Go version staleness test passed\n'
