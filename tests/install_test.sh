#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/bootstrap-install-test.XXXXXX")"
trap 'rm -rf "$TEST_ROOT"' EXIT

export REAL_GIT
REAL_GIT="$(command -v git)"
export FIXTURE="$TEST_ROOT/fixture"
export CAPTURE="$TEST_ROOT/capture"
export HOME="$TEST_ROOT/home"
mkdir -p "$HOME"
export GIT_CONFIG_GLOBAL=/dev/null
export PATH="$TEST_ROOT/bin:$PATH"
mkdir -p "$FIXTURE/templates" "$TEST_ROOT/bin"
touch "$FIXTURE/templates/.keep"

cat > "$FIXTURE/bootstrap.sh" <<'EOF'
#!/usr/bin/env bash
set -Eeuo pipefail
printf '%s\n' "$@" > "$CAPTURE"
mkdir "$2"
EOF
chmod +x "$FIXTURE/bootstrap.sh"
"$REAL_GIT" -C "$FIXTURE" init -q --initial-branch=main
"$REAL_GIT" -C "$FIXTURE" remote add origin https://github.com/Jonconradt/bootstrap.git
"$REAL_GIT" -C "$FIXTURE" add bootstrap.sh templates/.keep
"$REAL_GIT" -C "$FIXTURE" -c user.name=Test -c user.email=test@example.invalid commit -qm fixture

cat > "$TEST_ROOT/bin/git" <<'EOF'
#!/usr/bin/env bash
set -Eeuo pipefail
if [[ "$1" == clone ]]; then
  cp -R "$FIXTURE" "$5"
elif [[ "$*" == *"ls-remote --exit-code origin refs/heads/main" ]]; then
  [[ "${GIT_TERMINAL_PROMPT:-}" == 0 && "${GIT_ASKPASS:-}" == false && "${SSH_ASKPASS:-}" == false ]]
  [[ "$*" == *"-c credential.helper= -c http.lowSpeedLimit=1 -c http.lowSpeedTime=10"* ]]
  if [[ "${TEST_REAL_REMOTE:-0}" == 1 ]]; then
    exec "$REAL_GIT" "$@"
  fi
  [[ "${TEST_FETCH_FAIL:-0}" != 1 ]] || exit 1
  printf '%s\trefs/heads/main\n' "${TEST_REMOTE_HEAD:-$("$REAL_GIT" -C "$FIXTURE" rev-parse HEAD)}"
else
  exec "$REAL_GIT" "$@"
fi
EOF
cat > "$TEST_ROOT/bin/gh" <<'EOF'
#!/usr/bin/env bash
if [[ "${TEST_GH_OWNER:-}" ]]; then
  case "$1 $2" in
    'auth status') exit 0 ;;
    'api user') printf '%s\n' "$TEST_GH_OWNER"; exit 0 ;;
  esac
fi
exit 1
EOF
chmod +x "$TEST_ROOT/bin/git" "$TEST_ROOT/bin/gh"

run_installer() {
  local directory="$1" input="$2" command
  printf -v command 'cd %q && cat %q | bash' "$directory" "$ROOT/docs/install.sh"
  case "$(uname -s)" in
    Linux) printf '%s\n' "$input" | script -q -e -c "$command" /dev/null ;;
    Darwin) printf '%s\n' "$input" | script -q /dev/null bash -c "$command" ;;
    *) printf 'Unsupported test platform\n' >&2; return 1 ;;
  esac
}

bash -n "$ROOT/docs/install.sh"
mkdir "$TEST_ROOT/projects"
run_installer "$TEST_ROOT/projects" firehook/reverseproxy
test -d "$HOME/.bootstrap/.git"
test "$(readlink "$TEST_ROOT/projects/bootstrap.sh")" = "$HOME/.bootstrap/bootstrap.sh"
test -d "$TEST_ROOT/projects/reverseproxy"
test "$(sed -n '1p' "$CAPTURE")" = firehook/reverseproxy
test "$(sed -n '2p' "$CAPTURE")" = "$TEST_ROOT/projects/reverseproxy"

output="$(run_installer "$TEST_ROOT/projects" firehook/another-project)"
test -d "$TEST_ROOT/projects/another-project"
if grep -F 'Warning:' <<<"$output"; then
  printf 'Current checkout unexpectedly warned\n' >&2
  exit 1
fi
original_head="$("$REAL_GIT" -C "$HOME/.bootstrap" rev-parse HEAD)"
output="$(TEST_REMOTE_HEAD=0123456789012345678901234567890123456789 run_installer "$TEST_ROOT/projects" firehook/stale-project)"
grep -F 'bootstrap checkout differs from origin/main' <<<"$output" >/dev/null
test "$("$REAL_GIT" -C "$HOME/.bootstrap" rev-parse HEAD)" = "$original_head"
test -d "$TEST_ROOT/projects/stale-project"
output="$(TEST_FETCH_FAIL=1 run_installer "$TEST_ROOT/projects" firehook/offline-project)"
grep -F 'could not check bootstrap checkout against origin/main' <<<"$output" >/dev/null
test -d "$TEST_ROOT/projects/offline-project"
export TEST_GH_OWNER=firehook
run_installer "$TEST_ROOT/projects" project-with-default-owner
test "$(sed -n '1p' "$CAPTURE")" = firehook/project-with-default-owner
unset TEST_GH_OWNER
if run_installer "$TEST_ROOT/projects" firehook/reverseproxy; then
  printf 'Existing target was accepted\n' >&2
  exit 1
fi

mkdir -p "$HOME/.bootstrap"
if run_installer "$TEST_ROOT/invalid" firehook/project; then
  printf 'Invalid bootstrap checkout was accepted\n' >&2
  exit 1
fi
rm -rf "$HOME/.bootstrap"
cp -R "$FIXTURE" "$HOME/.wrong-origin"
"$REAL_GIT" -C "$HOME/.wrong-origin" remote set-url origin https://example.com/Jonconradt/bootstrap.git
mv "$HOME/.wrong-origin" "$HOME/.bootstrap"
if run_installer "$TEST_ROOT/projects" firehook/project; then
  printf 'Incorrect bootstrap origin was accepted\n' >&2
  exit 1
fi
rm -rf "$HOME/.bootstrap"

mkdir "$TEST_ROOT/conflict"
touch "$TEST_ROOT/conflict/bootstrap.sh"
if run_installer "$TEST_ROOT/conflict" firehook/project; then
  printf 'Conflicting file was accepted\n' >&2
  exit 1
fi
rm "$TEST_ROOT/conflict/bootstrap.sh"
ln -s missing "$TEST_ROOT/conflict/bootstrap.sh"
if run_installer "$TEST_ROOT/conflict" firehook/project; then
  printf 'Conflicting link was accepted\n' >&2
  exit 1
fi
test ! -e "$TEST_ROOT/conflict/bootstrap"

cat > "$TEST_ROOT/bin/ssh" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$SSH_CALLS"
exit 1
EOF
chmod +x "$TEST_ROOT/bin/ssh"
export SSH_CALLS="$TEST_ROOT/ssh-calls"
cp -R "$FIXTURE" "$HOME/.bootstrap"
"$REAL_GIT" -C "$HOME/.bootstrap" remote set-url origin git@github.com:Jonconradt/bootstrap.git
output="$(TEST_REAL_REMOTE=1 run_installer "$TEST_ROOT/projects" firehook/ssh-project)"
grep -F 'could not check bootstrap checkout against origin/main' <<<"$output" >/dev/null
grep -F -- '-o BatchMode=yes -o StrictHostKeyChecking=yes -o ConnectTimeout=10 -o ServerAliveInterval=5 -o ServerAliveCountMax=2' "$SSH_CALLS" >/dev/null
test -d "$TEST_ROOT/projects/ssh-project"
rm -rf "$HOME/.bootstrap"

"$REAL_GIT" clone -q --bare "$FIXTURE" "$TEST_ROOT/upstream.git"
"$REAL_GIT" clone -q --depth 1 "file://$TEST_ROOT/upstream.git" "$HOME/.bootstrap"
test "$("$REAL_GIT" -C "$HOME/.bootstrap" rev-parse --is-shallow-repository)" = true
"$REAL_GIT" -C "$HOME/.bootstrap" remote set-url origin https://github.com/Jonconradt/bootstrap.git
"$REAL_GIT" -C "$HOME/.bootstrap" config "url.file://$TEST_ROOT/upstream.git.insteadOf" https://github.com/Jonconradt/bootstrap.git
printf 'new template\n' > "$FIXTURE/templates/new-template"
"$REAL_GIT" -C "$FIXTURE" add templates/new-template
"$REAL_GIT" -C "$FIXTURE" -c user.name=Test -c user.email=test@example.invalid commit -qm update
"$REAL_GIT" -C "$FIXTURE" push -q "$TEST_ROOT/upstream.git" main
output="$(TEST_REAL_REMOTE=1 run_installer "$TEST_ROOT/projects" firehook/shallow-stale)"
grep -F 'bootstrap checkout differs from origin/main' <<<"$output" >/dev/null
"$REAL_GIT" -C "$HOME/.bootstrap" pull --ff-only origin main
test -f "$HOME/.bootstrap/templates/new-template"
test "$("$REAL_GIT" -C "$HOME/.bootstrap" rev-parse HEAD)" = "$("$REAL_GIT" -C "$FIXTURE" rev-parse HEAD)"
output="$(TEST_REAL_REMOTE=1 run_installer "$TEST_ROOT/projects" firehook/shallow-current)"
if grep -F 'Warning:' <<<"$output"; then
  printf 'Updated shallow checkout unexpectedly warned\n' >&2
  exit 1
fi
rm -rf "$HOME/.bootstrap"

mkdir "$TEST_ROOT/reserved"
run_installer "$TEST_ROOT/reserved" firehook/bootstrap
test -d "$TEST_ROOT/reserved/bootstrap"

printf 'installer test passed\n'
