#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/bootstrap-config-test.XXXXXX")"
trap '/bin/rm -rf "$TEST_ROOT"' EXIT

mkdir -p "$TEST_ROOT/bin" "$TEST_ROOT/project/githooks"
export CALLS="$TEST_ROOT/calls"
export PATH="$TEST_ROOT/bin"
/bin/ln -s /usr/bin/head "$TEST_ROOT/bin/head"
/bin/ln -s /usr/bin/chmod "$TEST_ROOT/bin/chmod"
/bin/cat > "$TEST_ROOT/bin/uname" <<'EOF'
#!/bin/bash
printf '%s\n' "$TEST_OS"
EOF
for tool in git go gh shellcheck; do
  /bin/cat > "$TEST_ROOT/bin/$tool" <<'EOF'
#!/bin/bash
printf 'mock version\n'
EOF
done
/usr/bin/chmod +x "$TEST_ROOT/bin/uname" "$TEST_ROOT/bin/git" "$TEST_ROOT/bin/go" \
  "$TEST_ROOT/bin/gh" "$TEST_ROOT/bin/shellcheck"
cd "$TEST_ROOT/project"

for TEST_OS in Linux Darwin; do
  export TEST_OS
  /bin/bash "$ROOT/templates/scripts/dev/config.sh" >/dev/null
done

/bin/cat > "$TEST_ROOT/bin/sudo" <<'EOF'
#!/bin/bash
printf '%s\n' "$*" >> "$CALLS"
if [[ "$*" == *" install "* ]]; then
  /bin/cp "$SAVED_TOOLS/"* "$MOCK_BIN/"
fi
EOF
/bin/cat > "$TEST_ROOT/bin/apt-get" <<'EOF'
#!/bin/bash
exit 1
EOF
/bin/cat > "$TEST_ROOT/bin/brew" <<'EOF'
#!/bin/bash
printf '%s\n' "$*" >> "$CALLS"
/bin/cp "$SAVED_TOOLS/$2" "$MOCK_BIN/$2"
EOF
/usr/bin/chmod +x "$TEST_ROOT/bin/sudo" "$TEST_ROOT/bin/apt-get" "$TEST_ROOT/bin/brew"
export SAVED_TOOLS="$TEST_ROOT/saved-tools" MOCK_BIN="$TEST_ROOT/bin"
/bin/mkdir "$SAVED_TOOLS"
/bin/mv "$TEST_ROOT/bin/go" "$TEST_ROOT/bin/shellcheck" "$SAVED_TOOLS/"
TEST_OS=Linux /bin/bash "$ROOT/templates/scripts/dev/config.sh" >/dev/null
/usr/bin/grep -Fx -- '-A apt-get update' "$CALLS" >/dev/null
/usr/bin/grep -Fx -- '-A apt-get install -y golang-go shellcheck' "$CALLS" >/dev/null

: > "$CALLS"
/bin/rm "$TEST_ROOT/bin/go" "$TEST_ROOT/bin/shellcheck"
TEST_OS=Darwin /bin/bash "$ROOT/templates/scripts/dev/config.sh" >/dev/null
/usr/bin/grep -Fx 'install go' "$CALLS" >/dev/null
/usr/bin/grep -Fx 'install shellcheck' "$CALLS" >/dev/null

printf 'config test passed\n'
