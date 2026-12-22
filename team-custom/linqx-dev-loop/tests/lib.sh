#!/usr/bin/env bash
# shellcheck disable=SC2034  # variables set here are used by the test scripts that source this file
# Shared helpers for the linqx-dev-loop tests. Source this; don't run it.
# bash 3.2 and BSD tool compatible. Temp dirs are made with mk_tmp and removed on exit.
# Each test-*.sh is small and tests one behaviour; tests/run-all.sh runs them all.

PLUGIN_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TESTS_DIR="$PLUGIN_ROOT/tests"
SK="$PLUGIN_ROOT/skills/linqx-dev-loop"
# shellcheck disable=SC2034  # these are used by the test scripts that source this file
VALIDATE="$SK/scripts/validate.sh"
# shellcheck disable=SC2034
PREFLIGHT="$SK/scripts/pr-preflight.sh"
# shellcheck disable=SC2034
CHECK_PROGRESS="$SK/scripts/check-progress.sh"
# shellcheck disable=SC2034
HOOK="$PLUGIN_ROOT/hooks/session-start.sh"
# shellcheck disable=SC2034
WRAPPER="$PLUGIN_ROOT/hooks/run-hook.cmd"
# shellcheck disable=SC2034
CLASSIFY="$TESTS_DIR/classify-request.sh"

T_PASS=0 T_FAIL=0
T_TMPS=""
T_NAME="$(basename "$0" .sh)"

mk_tmp() { # mk_tmp: prints a new temp dir (removed on exit)
  local d
  d="$(mktemp -d "${TMPDIR:-/tmp}/linqx-test.XXXXXX")" || exit 1
  d="$(cd "$d" && pwd -P)"
  T_TMPS="$T_TMPS
$d"
  printf '%s' "$d"
}
cleanup_tmps() {
  local d
  while IFS= read -r d; do
    [ -n "$d" ] && [ -d "$d" ] && rm -rf "$d"
  done <<EOT
$T_TMPS
EOT
}
trap cleanup_tmps EXIT

ok()   { T_PASS=$((T_PASS + 1)); printf '  ok   %s\n' "$1"; }
fail() { T_FAIL=$((T_FAIL + 1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '       %s\n' "$2"; }

assert_eq() { # <name> <expected> <actual>
  if [ "$2" = "$3" ]; then ok "$1"; else fail "$1" "expected '$2', got '$3'"; fi
}
assert_contains() { # <name> <haystack> <needle>
  case "$2" in *"$3"*) ok "$1" ;; *) fail "$1" "missing: $3" ;; esac
}
assert_not_contains() { # <name> <haystack> <needle>
  case "$2" in *"$3"*) fail "$1" "unexpected: $3" ;; *) ok "$1" ;; esac
}
assert_file_contains() { # <name> <file> <needle>
  if grep -qF -- "$3" "$2" 2>/dev/null; then ok "$1"; else fail "$1" "$2 lacks: $3"; fi
}
assert_file_lacks() { # <name> <file> <needle>
  if grep -qF -- "$3" "$2" 2>/dev/null; then fail "$1" "$2 contains: $3"; else ok "$1"; fi
}
assert_file_exists() { # <name> <file>
  if [ -f "$2" ]; then ok "$1"; else fail "$1" "no such file: $2"; fi
}

finish() { # print the totals and exit non-zero if anything failed
  printf '%s: %s passed, %s failed\n' "$T_NAME" "$T_PASS" "$T_FAIL"
  [ "$T_FAIL" -eq 0 ]
  exit $?
}

# ---------------------------------------------------------------------------------------------
# validate.sh fixture: a throwaway git repo with a Java project (pom.xml + a changed .java file)
# whose ./mvnw is a stub, so no Maven is needed. STUB_FAIL=compile|test makes that phase exit 1.
# Sets REPO, OUTD, BASE, HEAD_SHA and cd's into REPO.
# ---------------------------------------------------------------------------------------------
git_quiet_init() { # git_quiet_init <dir>
  git init -q "$1" || exit 1
  git -C "$1" config user.email t@example.com
  git -C "$1" config user.name t
  git -C "$1" config commit.gpgsign false
}
mk_java_repo() {
  local root; root="$(mk_tmp)"
  REPO="$root/repo"; OUTD="$root/out"
  git_quiet_init "$REPO"
  cd "$REPO" || exit 1
  echo base > README.md
  git add README.md && git commit -q -m base
  BASE="$(git rev-parse HEAD)"
  echo '<project/>' > pom.xml
  cat > mvnw <<'X'
#!/bin/sh
case "$*" in
  *compile*) [ "${STUB_FAIL:-}" = compile ] && { echo "COMPILATION ERROR (stub)"; exit 1; } ;;
  *test*)
    [ "${STUB_FAIL:-}" = test ] && { echo "Tests run: 1, Failures: 1 (stub)"; exit 1; }
    [ -f "$(dirname "$0")/src/Foo.java" ] || { echo "FooTest FAILED: src/Foo.java missing (stub)"; exit 1; }
    ;;
esac
echo "stub ok: $*"
exit 0
X
  chmod +x mvnw
  mkdir -p src && echo 'class Foo {}' > src/Foo.java && echo 'class FooTest {}' > src/FooTest.java
  git add -A && git commit -q -m feature
  HEAD_SHA="$(git rev-parse HEAD)"
}
run_validate() { # run_validate <stub fail mode: compile|test|"" > [extra args]; sets RC, REPORT, ERR
  local mode="$1"; shift
  rm -rf "$OUTD"
  RC=0
  STUB_FAIL="$mode" bash "$VALIDATE" --base "$BASE" --out "$OUTD" "$@" >"$OUTD.stdout" 2>"$OUTD.stderr" || RC=$?
  REPORT="$OUTD/validation-report.md"; ERR="$OUTD.stderr"
}

# ---------------------------------------------------------------------------------------------
# Session-start hook helpers
# ---------------------------------------------------------------------------------------------
HOOK_CWD=""
hook_setup() { HOOK_CWD="$(mk_tmp)"; }  # an empty working dir, so only the ledgers we create are found
run_hook() { # run_hook <stdin json> [VAR=value ...]; prints stdout
  ( cd "$HOOK_CWD" && printf '%s' "$1" | env -u CURSOR_PROJECT_DIR -u CURSOR_PLUGIN_ROOT -u CLAUDE_PLUGIN_ROOT -u COPILOT_CLI "${@:2}" bash "$HOOK" )
}
# write_progress <root> <work item> <state> <waiting_on> [crlf]: a progress.md in the simplified format
# (header, STATE lines, PASS lines). Earlier STATE lines come first, so "the last STATE line wins" is exercised.
write_progress() {
  local nl='\n'; [ "${5:-}" = crlf ] && nl='\r\n'
  mkdir -p "$1/.linqx/dev-loop/$2"
  {
    printf "# linqx-dev-loop progress$nl""WORK_ITEM: $2$nl""REPO: frac-pro-ops$nl""BRANCH: $2-x$nl""BASE_BRANCH: unified_production$nl"
    printf "BASE: 3f9c2a1e0b7d4c6a8e5f1029384756abcdef0123$nl""STARTED: 2026-12-11T15:40+05:30$nl$nl"
    printf "STATE: RUNNING | pass: 0$nl""STATE: RUNNING | pass: 1$nl"
    printf "PASS 1: 3f9c2a1..b2c3d4e | validation: FAIL | judge: NO | note: x$nl""STATE: RUNNING | pass: 2$nl"
    case "$3" in
      PAUSED)  printf "STATE: PAUSED | pass: 2 | waiting_on: $4 | question: which one?$nl" ;;
      PASSED)  printf "STATE: PASSED | pass: 2 | pr: pending manual creation$nl" ;;
      STOPPED) printf "STATE: STOPPED | pass: 3 | reason: cap$nl" ;;
      *)       printf "STATE: $3 | pass: 2$nl" ;;
    esac
  } > "$1/.linqx/dev-loop/$2/progress.md"
}

# ---------------------------------------------------------------------------------------------
# pr-preflight.sh fixture: a repo with a work branch, release branches and unified targets, and a loop dir whose
# progress.md and pass-1 reports can be set to pass or fail. Sets PF_REPO, PF_LOOP, PF_BASE and cd's in.
# mk_pf_repo <frac-pro-ops|chat-ai>
# set_pf <progress validation PASS|FAIL> <progress judge YES|NO> <judge report YES|NO> <validation report PASS|FAIL>
# ---------------------------------------------------------------------------------------------
mk_pf_repo() {
  local root work; root="$(mk_tmp)"
  PF_REPO="$root/repo"; PF_LOOP="$root/repo/.linqx/dev-loop/164772"
  git_quiet_init "$PF_REPO"
  cd "$PF_REPO" || exit 1
  git checkout -q -b "$([ "$1" = chat-ai ] && echo xena-qa || echo unified_production)"
  echo base > README.md; git add README.md; git commit -q -m base
  PF_BASE="$(git rev-parse HEAD)"
  if [ "$1" = chat-ai ]; then work="story/us-164772-genie-fallback"; else work="164772-fix-sync"; fi
  git checkout -q -b "$work"
  echo change > change.txt; git add change.txt; git commit -q -m "AB#164772 change"
  PF_WORK="$work"
  if [ "$1" = frac-pro-ops ]; then
    for env in qa uat preprod; do
      git branch "release_$env" HEAD
      git branch "unified_$env" "$PF_BASE"
    done
  fi
  mkdir -p "$PF_LOOP/pass-1"
  PF_BOTH="$root"
  set_pf PASS YES YES PASS
}
set_pf() {
  cat > "$PF_LOOP/progress.md" <<X
# linqx-dev-loop progress
WORK_ITEM: 164772
REPO: frac-pro-ops
BRANCH: $PF_WORK
BASE_BRANCH: unified_production
BASE: $PF_BASE
STARTED: 2026-12-11T15:40+05:30

STATE: RUNNING | pass: 0
STATE: RUNNING | pass: 1
PASS 1: ${PF_BASE:0:7}..abc1234 | validation: $1 | judge: $2 | note: test
STATE: RUNNING | pass: 1
X
  printf '# Judge report\nOVERALL: %s\n' "$3" > "$PF_LOOP/pass-1/judge-report.md"
  printf '# Validation report\n| S1 | all touched | SKIPPED | parked: awaiting Sonar token/setup |\n\nOVERALL: %s\n' "$4" > "$PF_LOOP/pass-1/validation-report.md"
}
run_pf() { # run_pf <repo> [extra args]; sets RC, OUT, ERR
  local repo="$1" source="$PF_WORK" target_env="" previous="" source_overridden=no arg; shift
  if [ "$repo" = frac-pro-ops ]; then
    for arg in "$@"; do
      if [ "$previous" = target-env ]; then target_env="$arg"; previous=""; continue; fi
      if [ "$previous" = source ]; then source="$arg"; source_overridden=yes; previous=""; continue; fi
      case "$arg" in
        --target-env) previous=target-env ;;
        --source) previous=source ;;
      esac
    done
    if [ "$source_overridden" = no ]; then
      case "$target_env" in qa|uat|preprod) source="release_$target_env" ;; esac
    fi
  fi
  RC=0
  if [ "$repo" = chat-ai ]; then
    bash "$PREFLIGHT" --work-item 164772 --repo chat-ai --source "$PF_WORK" --base "$PF_BASE" --loop-dir "$PF_LOOP" "$@" >"$PF_BOTH/out.json" 2>"$PF_BOTH/err.txt" || RC=$?
  else
    bash "$PREFLIGHT" --work-item 164772 --repo frac-pro-ops --source "$source" --base "$PF_BASE" --loop-dir "$PF_LOOP" "$@" >"$PF_BOTH/out.json" 2>"$PF_BOTH/err.txt" || RC=$?
  fi
  OUT="$(cat "$PF_BOTH/out.json")"; ERR="$(cat "$PF_BOTH/err.txt")"
}
