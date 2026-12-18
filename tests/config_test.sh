#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/bootstrap-config-test.XXXXXX")"
trap 'rm -rf "$TEST_ROOT"' EXIT

mkdir -p "$TEST_ROOT/bin" "$TEST_ROOT/project/githooks" "$TEST_ROOT/saved-tools"
export CALLS="$TEST_ROOT/calls" MOCK_BIN="$TEST_ROOT/bin"
export SAVED_TOOLS="$TEST_ROOT/saved-tools" REAL_CP
REAL_CP="$(command -v cp)"
for tool in bash head chmod; do
  ln -s "$(command -v "$tool")" "$MOCK_BIN/$tool"
done
cat > "$MOCK_BIN/uname" <<'EOF'
#!/bin/bash
printf '%s\n' "$TEST_OS"
EOF
cat > "$MOCK_BIN/git" <<'EOF'
#!/bin/bash
printf 'git %s\n' "$*" >> "$CALLS"
printf 'mock version\n'
EOF
for tool in go gh shellcheck; do
  cat > "$MOCK_BIN/$tool" <<'EOF'
#!/bin/bash
printf 'mock version\n'
EOF
done
chmod +x "$MOCK_BIN/uname" "$MOCK_BIN/git" "$MOCK_BIN/go" \
  "$MOCK_BIN/gh" "$MOCK_BIN/shellcheck"
cp "$MOCK_BIN/go" "$MOCK_BIN/gh" "$MOCK_BIN/shellcheck" "$SAVED_TOOLS/"
cd "$TEST_ROOT/project"

run_config() {
  PATH="$MOCK_BIN" TEST_OS="$1" bash "$ROOT/templates/scripts/dev/config.sh"
}

for os in Linux Darwin; do
  : > "$CALLS"
  run_config "$os" >/dev/null
  grep -Fx 'git config core.hooksPath githooks' "$CALLS" >/dev/null
done

cat > "$MOCK_BIN/sudo" <<'EOF'
#!/bin/bash
printf '%s\n' "$*" >> "$CALLS"
[[ "$*" == *" install "* ]] || exit 0
if [[ "${FAIL_ALL_INSTALLS:-0}" == 1 ]]; then
  exit 1
fi
for package in "$@"; do
  if [[ "$package" == gh && "${FAIL_GH_INSTALL:-0}" == 1 ]]; then
    exit 1
  fi
done
for package in "$@"; do
  case "$package" in
    golang-go) "$REAL_CP" "$SAVED_TOOLS/go" "$MOCK_BIN/go" ;;
    gh|shellcheck) "$REAL_CP" "$SAVED_TOOLS/$package" "$MOCK_BIN/$package" ;;
  esac
done
EOF
cat > "$MOCK_BIN/apt-get" <<'EOF'
#!/bin/bash
exit 1
EOF
cat > "$MOCK_BIN/brew" <<'EOF'
#!/bin/bash
printf '%s\n' "$*" >> "$CALLS"
"$REAL_CP" "$SAVED_TOOLS/$2" "$MOCK_BIN/$2"
EOF
chmod +x "$MOCK_BIN/sudo" "$MOCK_BIN/apt-get" "$MOCK_BIN/brew"
rm "$MOCK_BIN/go" "$MOCK_BIN/shellcheck"
: > "$CALLS"
run_config Linux >/dev/null
grep -Fx -- '-A apt-get update' "$CALLS" >/dev/null
grep -Fx -- '-A apt-get install -y golang-go shellcheck' "$CALLS" >/dev/null

rm "$MOCK_BIN/gh"
: > "$CALLS"
run_config Linux >/dev/null
grep -Fx -- '-A apt-get install -y gh' "$CALLS" >/dev/null
test -x "$MOCK_BIN/gh"

rm "$MOCK_BIN/go" "$MOCK_BIN/shellcheck" "$MOCK_BIN/gh"
: > "$CALLS"
output="$(FAIL_GH_INSTALL=1 run_config Linux)"
grep -Fx -- '-A apt-get install -y golang-go shellcheck gh' "$CALLS" >/dev/null
grep -Fx -- '-A apt-get install -y golang-go shellcheck' "$CALLS" >/dev/null
grep -F 'GitHub CLI: not installed' <<<"$output" >/dev/null

: > "$CALLS"
output="$(FAIL_GH_INSTALL=1 run_config Linux)"
test "$(grep -c 'apt-get install' "$CALLS")" -eq 1
grep -F 'GitHub CLI: not installed' <<<"$output" >/dev/null

rm "$MOCK_BIN/shellcheck"
if FAIL_ALL_INSTALLS=1 run_config Linux >/dev/null 2>&1; then
  printf 'Failed required package install was accepted\n' >&2
  exit 1
fi

cp "$SAVED_TOOLS/gh" "$MOCK_BIN/gh"
: > "$CALLS"
if FAIL_ALL_INSTALLS=1 run_config Linux >/dev/null 2>&1; then
  printf 'Failed required package install was accepted with gh present\n' >&2
  exit 1
fi
test "$(grep -c 'apt-get install' "$CALLS")" -eq 1

rm "$MOCK_BIN/gh"
rm "$MOCK_BIN/go"
: > "$CALLS"
run_config Darwin >/dev/null
grep -Fx 'install go' "$CALLS" >/dev/null
grep -Fx 'install gh' "$CALLS" >/dev/null
grep -Fx 'install shellcheck' "$CALLS" >/dev/null

printf 'config test passed\n'
