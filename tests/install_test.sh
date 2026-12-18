#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/bootstrap-install-test.XXXXXX")"
trap 'rm -rf "$TEST_ROOT"' EXIT

export REAL_GIT
REAL_GIT="$(command -v git)"
export FIXTURE="$TEST_ROOT/fixture"
export CAPTURE="$TEST_ROOT/capture"
export TEST_INSTALLER="$TEST_ROOT/install.sh"
export HOME="$TEST_ROOT/home"
mkdir -p "$HOME"
export GIT_CONFIG_GLOBAL="$TEST_ROOT/gitconfig"
export PATH="$TEST_ROOT/bin:$PATH"
mkdir -p "$FIXTURE/templates" "$TEST_ROOT/bin"

cat > "$FIXTURE/bootstrap.sh" <<'EOF'
#!/usr/bin/env bash
set -Eeuo pipefail
printf '%s\n' "$@" > "$CAPTURE"
mkdir "$2"
EOF
chmod +x "$FIXTURE/bootstrap.sh"
printf 'template\n' > "$FIXTURE/templates/example"
"$REAL_GIT" -C "$FIXTURE" init -q
"$REAL_GIT" -C "$FIXTURE" remote add origin https://github.com/Jonconradt/bootstrap.git
"$REAL_GIT" -C "$FIXTURE" -c user.name=Test -c user.email=test@example.com add .
"$REAL_GIT" -C "$FIXTURE" -c user.name=Test -c user.email=test@example.com commit -qm fixture
fixture_old_revision="$("$REAL_GIT" -C "$FIXTURE" rev-parse HEAD)"
printf 'updated template\n' >> "$FIXTURE/templates/example"
"$REAL_GIT" -C "$FIXTURE" -c user.name=Test -c user.email=test@example.com add .
"$REAL_GIT" -C "$FIXTURE" -c user.name=Test -c user.email=test@example.com commit -qm updated-fixture
fixture_revision="$("$REAL_GIT" -C "$FIXTURE" rev-parse HEAD)"
sed "s/^bootstrap_revision=\".*\"$/bootstrap_revision=\"$fixture_revision\"/" "$ROOT/docs/install.sh" > "$TEST_INSTALLER"
grep -F "bootstrap_revision=\"$fixture_revision\"" "$TEST_INSTALLER" >/dev/null
"$REAL_GIT" config --global "url.file://$FIXTURE.insteadOf" https://github.com/Jonconradt/bootstrap.git

cat > "$TEST_ROOT/bin/git" <<'EOF'
#!/usr/bin/env bash
set -Eeuo pipefail
if [[ "${3:-}" == fetch ]]; then
  printf '%s\n' "$@" > "$TEST_ROOT_FETCH"
fi
exec "$REAL_GIT" "$@"
EOF
export TEST_ROOT_FETCH="$TEST_ROOT/fetch-args"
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
  printf -v command 'cd %q && cat %q | bash' "$directory" "$TEST_INSTALLER"
  case "$(uname -s)" in
    Linux) printf '%s\n' "$input" | script -q -e -c "$command" /dev/null ;;
    Darwin) printf '%s\n' "$input" | script -q /dev/null bash -c "$command" ;;
    *) printf 'Unsupported test platform\n' >&2; return 1 ;;
  esac
}

bash -n "$ROOT/docs/install.sh"
(cd "$ROOT/docs" && shasum -a 256 -c install.sh.sha256)
checksum="$(cut -d ' ' -f 1 "$ROOT/docs/install.sh.sha256")"
grep -F "$checksum" "$ROOT/README.md" >/dev/null
grep -F "$checksum" "$ROOT/docs/index.html" >/dev/null
mkdir "$TEST_ROOT/projects"
run_installer "$TEST_ROOT/projects" firehook/reverseproxy
test -d "$HOME/.bootstrap/.git"
test "$("$REAL_GIT" -C "$HOME/.bootstrap" rev-parse HEAD)" = "$fixture_revision"
grep -Fx "$fixture_revision" "$TEST_ROOT_FETCH"
test "$(readlink "$TEST_ROOT/projects/bootstrap.sh")" = "$HOME/.bootstrap/bootstrap.sh"
test -d "$TEST_ROOT/projects/reverseproxy"
test "$(sed -n '1p' "$CAPTURE")" = firehook/reverseproxy
test "$(sed -n '2p' "$CAPTURE")" = "$TEST_ROOT/projects/reverseproxy"

run_installer "$TEST_ROOT/projects" firehook/another-project
test -d "$TEST_ROOT/projects/another-project"

printf 'modified\n' >> "$HOME/.bootstrap/bootstrap.sh"
if output="$(run_installer "$TEST_ROOT/projects" firehook/dirty 2>&1)"; then
  printf 'Modified bootstrap checkout was accepted\n' >&2
  exit 1
fi
grep -F 'To recover safely' <<<"$output" >/dev/null
"$REAL_GIT" -C "$HOME/.bootstrap" add bootstrap.sh
if run_installer "$TEST_ROOT/projects" firehook/staged; then
  printf 'Staged bootstrap changes were accepted\n' >&2
  exit 1
fi
"$REAL_GIT" -C "$HOME/.bootstrap" reset -q --hard
touch "$HOME/.bootstrap/templates/untracked"
if run_installer "$TEST_ROOT/projects" firehook/untracked; then
  printf 'Untracked bootstrap files were accepted\n' >&2
  exit 1
fi
rm "$HOME/.bootstrap/templates/untracked"
printf 'ignored\n' > "$HOME/.bootstrap/.git/info/exclude"
touch "$HOME/.bootstrap/ignored"
if run_installer "$TEST_ROOT/projects" firehook/ignored; then
  printf 'Ignored bootstrap files were accepted\n' >&2
  exit 1
fi
rm "$HOME/.bootstrap/ignored"
"$REAL_GIT" -C "$HOME/.bootstrap" -c user.name=Test -c user.email=test@example.com commit --allow-empty -qm other
if run_installer "$TEST_ROOT/projects" firehook/wrong-revision; then
  printf 'Incorrect bootstrap revision was accepted\n' >&2
  exit 1
fi
"$REAL_GIT" -C "$HOME/.bootstrap" reset -q --hard "$fixture_revision"

rm -rf "$HOME/.bootstrap"
mkdir "$TEST_ROOT/old-projects"
sed "s/^bootstrap_revision=\".*\"$/bootstrap_revision=\"$fixture_old_revision\"/" "$ROOT/docs/install.sh" > "$TEST_ROOT/old-install.sh"
TEST_INSTALLER="$TEST_ROOT/old-install.sh"
run_installer "$TEST_ROOT/old-projects" firehook/old-install
test "$("$REAL_GIT" -C "$HOME/.bootstrap" rev-parse HEAD)" = "$fixture_old_revision"
TEST_INSTALLER="$TEST_ROOT/install.sh"
if output="$(run_installer "$TEST_ROOT/old-projects" firehook/updated-install 2>&1)"; then
  :
else
  printf '%s\n' "$output" >&2
  exit 1
fi
grep -F '==> Updated bootstrap repository' <<<"$output" >/dev/null
test "$("$REAL_GIT" -C "$HOME/.bootstrap" rev-parse HEAD)" = "$fixture_revision"

export TEST_GH_OWNER=firehook
run_installer "$TEST_ROOT/projects" project-with-default-owner
test "$(sed -n '1p' "$CAPTURE")" = firehook/project-with-default-owner
unset TEST_GH_OWNER
if run_installer "$TEST_ROOT/projects" firehook/reverseproxy; then
  printf 'Existing target was accepted\n' >&2
  exit 1
fi

rm -rf "$HOME/.bootstrap"
mkdir "$HOME/.bootstrap"
if run_installer "$TEST_ROOT/projects" firehook/project; then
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

mkdir "$TEST_ROOT/reserved"
run_installer "$TEST_ROOT/reserved" firehook/bootstrap
test -d "$TEST_ROOT/reserved/bootstrap"

printf 'installer test passed\n'
