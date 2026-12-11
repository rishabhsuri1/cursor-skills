#!/usr/bin/env bash
# validate.sh - deterministic validation for linqx-dev-loop (the Builder runs it; nobody edits its report).
#
# Usage (from the repo root):
#   validate.sh --base <sha> --out <dir> [--stacks java,python,angular]
#
# Steps, in order:
#   a. Typecheck (fails fast: if it fails, b and c are marked NOT_RUN)
#        java    compile + test-compile (mvn/gradle, wrapper if present)
#        python  mypy if configured, else python3 -m compileall on the changed files
#        angular tsc --noEmit -p tsconfig.app.json (or ng build if there's no tsconfig.app.json)
#   b. Tests
#        java    mvn/gradle test       python  pytest       angular  ng test --watch=false
#   c. SonarQube: PARKED. Reports S1 SKIPPED and doesn't fail OVERALL (see the stub below).
#   Then writes <out>/validation-report.md, ending in "OVERALL: PASS|FAIL".
#
# Result values: PASS, FAIL, SKIPPED (the project has no such check: doesn't fail OVERALL),
#                NOT_RUN (the check exists but couldn't run: fails OVERALL, never counts as a pass).
# OVERALL is FAIL if any check is FAIL or NOT_RUN, or if no check passed at all (nothing verified).
# Exit code: 0 = PASS, 1 = FAIL (a quality result), 2 = bad usage or a dirty working tree (no check ran,
#            so this is NOT a quality FAIL: fix the usage or commit, then re-run).
#
# The tree must be clean: the script refuses (exit 2) if there are tracked changes or untracked files
# that aren't ignored, so it validates exactly the committed HEAD that the Judge's diff.patch shows.
# .linqx/ and the --out folder are ignored for this check. The report records HEAD.
#
# Check IDs are qualified with the project so they are unique across services: J1[services/invoice-svc];
# a project at the repo root is written J1[root].
#
# Requirements: bash, git (Git Bash on Windows). Python (python3, python or py) only for Python projects. Optional: timeout, mvn/gradle (or wrappers),
# pytest, mypy, node + the project's node_modules (npx runs with --no-install, never downloads).
# This script makes no network calls and writes nothing in the repo; the project's own build
# tools write their usual (gitignored) output folders, and may fetch dependencies as they normally do.
# Environment: LINQX_CHECK_TIMEOUT (seconds per check, default 1800), LINQX_NG_TEST_CMD (override
# the Angular test command), LINQX_SONAR_ENABLED (default off; see the stub).
set -euo pipefail

usage() { sed -n '2,33p' "$0" >&2; exit 2; }

base="" out="" stacks_arg=""
while [ $# -gt 0 ]; do
  case "$1" in
    --base)   base="${2:-}"; shift 2 ;;
    --out)    out="${2:-}"; shift 2 ;;
    --stacks) stacks_arg="${2:-}"; shift 2 ;;
    -h|--help) usage ;;
    *) echo "unknown argument: $1" >&2; usage ;;
  esac
done
[ -n "$base" ] && [ -n "$out" ] || { echo "--base and --out are required" >&2; usage; }
root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "not inside a git repo" >&2; exit 2; }
cd "$root"
base_sha="$(git rev-parse --verify "${base}^{commit}" 2>/dev/null)" || { echo "unknown base commit: $base" >&2; exit 2; }
head_sha="$(git rev-parse HEAD)"
mkdir -p "$out/logs"
out="$(cd "$out" && pwd)"

# Refuse a dirty tree (tracked changes, or untracked files that aren't ignored), apart from .linqx/ and --out.
out_rel=""
case "$out/" in "$root"/*) out_rel="${out#"$root"/}" ;; esac
dirty=""
while IFS= read -r line; do
  [ -n "$line" ] || continue
  path="${line:3}"
  case "$path" in .linqx|.linqx/*) continue ;; esac
  if [ -n "$out_rel" ]; then case "$path" in "$out_rel"|"$out_rel"/*) continue ;; esac; fi
  dirty="$dirty  $path"$'\n'
done < <(git status --porcelain --untracked-files=all)
if [ -n "$dirty" ]; then
  {
    echo "validate.sh: refusing to run on a dirty working tree (exit 2: no check ran, this is not a quality FAIL)."
    echo "Commit your changes first (.linqx/ and the --out folder are ignored). Uncommitted or untracked:"
    printf '%s' "$dirty" | head -n 10
  } >&2
  exit 2
fi

# A working Python for the Python checks: python3, python or py (Windows often has only python or py,
# and the Microsoft Store python3 stub exists but fails to run, hence the trial run).
PY=""
for c in python3 python py; do
  if command -v "$c" >/dev/null 2>&1 && "$c" -c 'import sys' >/dev/null 2>&1; then PY="$c"; break; fi
done

timeout_s="${LINQX_CHECK_TIMEOUT:-1800}"
tmo=()   # empty when there is no `timeout` (stock macOS): expand it as "${tmo[@]+"${tmo[@]}"}" so bash 3.2 + set -u is fine
if command -v timeout >/dev/null 2>&1; then tmo=(timeout "$timeout_s"); fi

changed="$(git diff --name-only --diff-filter=ACMR "$base_sha..HEAD")"

# ---------- helpers ----------
# nearest_up <start dir> <file name>...: nearest ancestor (up to the repo root) holding one of the files.
nearest_up() {
  local d="$1"; shift
  while :; do
    local f
    for f in "$@"; do [ -e "$root/$d/$f" ] && { echo "$d"; return 0; }; done
    [ "$d" = "." ] && return 1
    d="$(dirname "$d")"
  done
}
# wrapper_up <dir> <wrapper name> <fallback command>
wrapper_up() {
  local d="$1" w="$2" fb="$3"
  while :; do
    [ -x "$root/$d/$w" ] && { echo "$root/$d/$w"; return; }
    [ "$d" = "." ] && break
    d="$(dirname "$d")"
  done
  echo "$fb"
}
files_for() { # files_for <extension regex>: changed files matching
  printf '%s\n' "$changed" | grep -E "$1" || true
}
tc_rows="" test_rows="" excerpts=""
fail_count=0 notrun_count=0 pass_count=0
tc_failed=0
esc() { printf '%s' "$1" | tr '|\n' '/ ' | cut -c1-150; }

# record <section: tc|test> <id> <project> <command string> <result> <exit> <summary> [log]
record() {
  local sec="$1" id="$2" proj="$3" cmd="$4" res="$5" code="$6" sum="$7" log="${8:-}"
  local row projq="$proj" qid
  [ "$proj" = . ] && projq=root
  qid="${id}[$(esc "$projq")]"
  row="| $qid | $(esc "$proj") | \`$(esc "$cmd")\` | $code | $res | $(esc "$sum") |"
  if [ "$sec" = tc ]; then tc_rows="$tc_rows$row"$'\n'; else test_rows="$test_rows$row"$'\n'; fi
  case "$res" in
    PASS) pass_count=$((pass_count + 1)) ;;
    FAIL) fail_count=$((fail_count + 1)); [ "$sec" = tc ] && tc_failed=1
          if [ -n "$log" ] && [ -f "$log" ]; then
            excerpts="$excerpts"$'\n'"### $qid"$'\n''```'$'\n'"$(tail -n 40 "$log")"$'\n''```'$'\n'
          fi ;;
    NOT_RUN) notrun_count=$((notrun_count + 1)) ;;
  esac
}
# run_check <section> <id> <project label> <dir relative to root> <command...>   (optional: skip_exit=<code> -> SKIPPED)
run_check() {
  local sec="$1" id="$2" proj="$3" dir="$4"; shift 4
  local log code=0
  log="$out/logs/${id}-$(printf '%s' "$proj" | tr -c 'A-Za-z0-9' '_').log"
  if [ "$sec" = test ] && [ "$tc_failed" = 1 ]; then
    record "$sec" "$id" "$proj" "$*" NOT_RUN "-" "typecheck failed"; return
  fi
  ( cd "$root/$dir" && "${tmo[@]+"${tmo[@]}"}" "$@" ) >"$log" 2>&1 || code=$?
  local last; last="$(grep -v '^[[:space:]]*$' "$log" | tail -n 1 || true)"
  if [ -n "${skip_exit:-}" ] && [ "$code" -eq "$skip_exit" ]; then record "$sec" "$id" "$proj" "$*" SKIPPED "$code" "${last:-no tests}"
  elif [ "$code" -eq 0 ]; then record "$sec" "$id" "$proj" "$*" PASS 0 "${last:-ok}"
  elif [ "$code" -eq 124 ]; then record "$sec" "$id" "$proj" "$*" FAIL 124 "timed out after ${timeout_s}s" "$log"
  else record "$sec" "$id" "$proj" "$*" FAIL "$code" "${last:-failed}" "$log"; fi
}
skip_or_notrun() { # <section> <id> <project> <command text> <RESULT> <reason>
  local sec="$1" id="$2" proj="$3" cmd="$4" res="$5" why="$6"
  if [ "$sec" = test ] && [ "$tc_failed" = 1 ]; then res=NOT_RUN; why="typecheck failed"; fi
  record "$sec" "$id" "$proj" "$cmd" "$res" "-" "$why"
}

# ---------- stack detection ----------
want_stack() { # is this stack selected?
  [ -z "$stacks_arg" ] || printf ',%s,' "$stacks_arg" | grep -q ",$1,"
}
java_projects="" py_projects="" ng_projects=""
add_unique() { printf '%s\n%s\n' "$1" "$2" | sed '/^$/d' | sort -u; }
for f in $(files_for '\.java$'); do
  d="$(nearest_up "$(dirname "$f")" pom.xml build.gradle build.gradle.kts)" || d="."
  java_projects="$(add_unique "$java_projects" "$d")"
done
for f in $(files_for '\.py$'); do
  d="$(nearest_up "$(dirname "$f")" pyproject.toml setup.cfg setup.py pytest.ini tox.ini)" || d="."
  py_projects="$(add_unique "$py_projects" "$d")"
done
for f in $(files_for '\.(ts|js|html|scss|css)$'); do
  d="$(nearest_up "$(dirname "$f")" angular.json)" || continue
  ng_projects="$(add_unique "$ng_projects" "$d")"
done
# --stacks given but nothing detected for that stack: fall back to the repo root as the project.
if [ -n "$stacks_arg" ]; then
  want_stack java    && [ -z "$java_projects" ] && java_projects="."
  want_stack python  && [ -z "$py_projects" ]   && py_projects="."
  want_stack angular && [ -z "$ng_projects" ]  && ng_projects="."
fi
want_stack java    || java_projects=""
want_stack python  || py_projects=""
want_stack angular || ng_projects=""
stacks_found=""
[ -n "$java_projects" ] && stacks_found="java"
[ -n "$py_projects" ] && stacks_found="${stacks_found:+$stacks_found,}python"
[ -n "$ng_projects" ] && stacks_found="${stacks_found:+$stacks_found,}angular"

# ---------- a. typecheck ----------
for p in $java_projects; do
  if [ -f "$root/$p/pom.xml" ]; then
    w="$(wrapper_up "$p" mvnw mvn)"
    if [ "$w" = mvn ] && ! command -v mvn >/dev/null 2>&1; then
      skip_or_notrun tc J1 "$p" "mvn compile test-compile" NOT_RUN "mvn not found (install Maven or add mvnw)"
    else run_check tc J1 "$p" "$p" "$w" -q -B compile test-compile; fi
  else
    w="$(wrapper_up "$p" gradlew gradle)"
    if [ "$w" = gradle ] && ! command -v gradle >/dev/null 2>&1; then
      skip_or_notrun tc J1 "$p" "gradle compileJava compileTestJava" NOT_RUN "gradle not found (install Gradle or add gradlew)"
    else run_check tc J1 "$p" "$p" "$w" -q compileJava compileTestJava; fi
  fi
done
for p in $py_projects; do
  pyfiles="$(files_for "^$( [ "$p" = . ] && echo '' || echo "$p/")[^[:space:]]*\.py$" | sed "s|^$p/||" | tr '\n' ' ')"
  [ "$p" = . ] && pyfiles="$(files_for '\.py$' | tr '\n' ' ')"
  mypy_cfg=0
  { [ -f "$root/$p/mypy.ini" ] || [ -f "$root/$p/.mypy.ini" ] || grep -qs '^\[mypy' "$root/$p/setup.cfg" "$root/$p/tox.ini" || grep -qs '^\[tool\.mypy' "$root/$p/pyproject.toml"; } && mypy_cfg=1
  if [ "$mypy_cfg" = 1 ]; then
    if [ -n "$PY" ] && "$PY" -m mypy --version >/dev/null 2>&1; then
      # shellcheck disable=SC2086
      run_check tc P1 "$p" "$p" "$PY" -m mypy $pyfiles
    else skip_or_notrun tc P1 "$p" "python -m mypy" NOT_RUN "mypy is configured but python or mypy is not installed"; fi
  elif [ -n "$PY" ]; then
    # shellcheck disable=SC2086
    run_check tc P1 "$p" "$p" "$PY" -m compileall -q $pyfiles
  else skip_or_notrun tc P1 "$p" "python -m compileall" NOT_RUN "python not found (tried python3, python, py)"; fi
done
for p in $ng_projects; do
  if [ ! -d "$root/$p/node_modules" ]; then
    skip_or_notrun tc A1 "$p" "tsc --noEmit" NOT_RUN "node_modules missing: run npm ci in $p"
  elif [ -f "$root/$p/tsconfig.app.json" ]; then
    run_check tc A1 "$p" "$p" npx --no-install tsc --noEmit -p tsconfig.app.json
  else
    run_check tc A1 "$p" "$p" npx --no-install ng build
  fi
done

# ---------- b. tests (NOT_RUN if the typecheck failed) ----------
for p in $java_projects; do
  if [ -f "$root/$p/pom.xml" ]; then
    w="$(wrapper_up "$p" mvnw mvn)"
    if [ "$w" = mvn ] && ! command -v mvn >/dev/null 2>&1; then
      skip_or_notrun test J2 "$p" "mvn test" NOT_RUN "mvn not found"
    else run_check test J2 "$p" "$p" "$w" -B test; fi
  else
    w="$(wrapper_up "$p" gradlew gradle)"
    if [ "$w" = gradle ] && ! command -v gradle >/dev/null 2>&1; then
      skip_or_notrun test J2 "$p" "gradle test" NOT_RUN "gradle not found"
    else run_check test J2 "$p" "$p" "$w" test; fi
  fi
done
for p in $py_projects; do
  if [ -n "$PY" ] && "$PY" -m pytest --version >/dev/null 2>&1; then
    # pytest exit code 5 = no tests collected: the project has no tests, so SKIPPED, not FAIL.
    skip_exit=5 run_check test P2 "$p" "$p" "$PY" -m pytest -q
  else skip_or_notrun test P2 "$p" "python -m pytest" NOT_RUN "python or pytest not installed"; fi
done
for p in $ng_projects; do
  if [ ! -d "$root/$p/node_modules" ]; then
    skip_or_notrun test A2 "$p" "ng test" NOT_RUN "node_modules missing: run npm ci in $p"
  elif [ -n "${LINQX_NG_TEST_CMD:-}" ]; then
    # shellcheck disable=SC2086
    run_check test A2 "$p" "$p" $LINQX_NG_TEST_CMD
  else
    run_check test A2 "$p" "$p" npx --no-install ng test --watch=false --browsers=ChromeHeadless
  fi
done

# ---------- c. SonarQube (lint folded in): PARKED ----------
# Parked until Rishabh has the Sonar token/setup. No Sonar code exists yet: no server, token or scanner.
# When it's wired, it must follow the severity gate below. Don't invent other rules.
#   TODO(sonar) gate: look at issues that are new since BASE (on lines added or changed in
#     `git diff -U0 BASE..HEAD`), then
#     - legacy severities: Blocker, Critical, Major FAIL. Minor and Info are omitted entirely.
#     - MQR severities:    Blocker, High FAIL. Medium is reported only, in an info-only list that does
#                          not fail the gate. Low and Info are omitted entirely.
#     - a failed quality gate also fails S1.
#   TODO(sonar) lint is folded into Sonar: no separate lint check. Import ESLint/TSLint/ruff/flake8/
#     Checkstyle reports as external issues where a project has a custom lint config.
#   TODO(sonar) when Sonar can't run once it's wired, S1 is NOT_RUN and OVERALL is FAIL.
sonar_row="| S1 | all touched | SKIPPED | parked: awaiting Sonar token/setup |"
sonar_fail=0
case "${LINQX_SONAR_ENABLED:-0}" in
  1|true|TRUE|yes|YES|on|ON)
    echo "validate.sh: Sonar step is not implemented (parked: awaiting Sonar token/setup)" >&2
    sonar_row="| S1 | all touched | FAIL | not implemented: LINQX_SONAR_ENABLED is set but the Sonar step is parked |"
    sonar_fail=1 ;;
esac

# ---------- report ----------
overall=PASS
[ "$fail_count" -gt 0 ] && overall=FAIL
[ "$notrun_count" -gt 0 ] && overall=FAIL
[ "$sonar_fail" -gt 0 ] && overall=FAIL
nothing=""
if [ "$pass_count" -eq 0 ]; then
  overall=FAIL
  [ "$fail_count" -eq 0 ] && [ "$notrun_count" -eq 0 ] && nothing="No check passed: nothing was verified (no recognised stack in the diff, or every check was skipped). Pass --stacks if the stack wasn't detected."
fi

report="$out/validation-report.md"
tmp="$(mktemp "$out/.validation-report.XXXXXX")"
{
  echo "# Validation report: generated by validate.sh"
  echo "BASE: $base_sha"
  echo "HEAD: $head_sha"
  echo "STACKS: ${stacks_found:-none}"
  echo
  echo "## a. Typecheck"
  echo "| ID | Project | Command | Exit | Result | Summary |"
  echo "|---|---|---|---|---|---|"
  printf '%s' "${tc_rows:-| - | - | - | - | SKIPPED | nothing to typecheck |$'\n'}"
  echo
  echo "## b. Tests"
  echo "| ID | Project | Command | Exit | Result | Summary |"
  echo "|---|---|---|---|---|---|"
  printf '%s' "${test_rows:-| - | - | - | - | SKIPPED | nothing to test |$'\n'}"
  echo
  echo "## c. SonarQube (lint included)"
  echo "| ID | Project | Result | Summary |"
  echo "|---|---|---|---|"
  echo "$sonar_row"
  echo
  echo "## Failing output excerpts"
  if [ -n "$excerpts" ]; then printf '%s\n' "$excerpts"; else echo "none"; fi
  [ -n "$nothing" ] && { echo; echo "$nothing"; }
  echo
  echo "OVERALL: $overall"
} >"$tmp"
mv "$tmp" "$report"
echo "validate.sh: OVERALL: $overall (report: $report)" >&2
[ "$overall" = PASS ]
