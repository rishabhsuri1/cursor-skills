#!/usr/bin/env bash
# check-progress.sh - checks a linqx-dev-loop progress.md against the two validation rules
# (references/progress-file.md, section 5). Read-only; prints one line and exits.
#
# Usage: check-progress.sh <path to progress.md>
#
# Rule 1, the header exists: WORK_ITEM, REPO, BRANCH, BASE_BRANCH, BASE and STARTED, each exactly once
#         and not empty.
# Rule 2, the last "STATE:" line is a valid state:
#         STATE: RUNNING | pass: N
#         STATE: PAUSED  | pass: N | waiting_on: builder|diagnoser|criteria|branch|branching | question: ...
#         (promotion-confirm and pr-confirm are accepted too, for loops paused by older versions)
#         STATE: PASSED  | pass: N | pr: <url|pending manual creation|declined by developer>
#         STATE: STOPPED | pass: N | reason: cap|blocked|ended-by-human|review-cap
#         A RUNNING line may carry optional post-loop fields: stage: code-review|arch-graph and round: 1|2|3.
#         REVIEW and GRAPH lines (post-loop) are ignored here and never counted as PASS lines.
#
# Exit codes: 0 valid (prints "progress OK: state=<S> pass=<N> passes=<finished pass lines>"),
#             1 invalid (prints why), 2 bad usage.
# Requirements: bash 3.2+ and POSIX sed/tr only. CRLF files are fine.
set -u

[ $# -eq 1 ] && [ "$1" != "-h" ] && [ "$1" != "--help" ] || { sed -n '2,15p' "$0" >&2; exit 2; }
f="$1"
bad() { echo "progress INVALID: $1" >&2; exit 1; }
[ -f "$f" ] || bad "no progress.md at $f (never rebuild it from the pass folders: stop and ask)"

# Rule 1: the header
for key in WORK_ITEM REPO BRANCH BASE_BRANCH BASE STARTED; do
  n=0
  val=""
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%$'\r'}"
    case "$line" in
      "$key:"*) n=$((n + 1)); val="${line#"$key":}" ;;
    esac
  done < "$f"
  [ "$n" -eq 1 ] || bad "header field $key appears $n times (needs exactly once)"
  val="$(printf '%s' "$val" | tr -d '[:space:]')"
  [ -n "$val" ] || bad "header field $key is empty"
done

# Rule 2: the last STATE line
last="" passes=0
while IFS= read -r line || [ -n "$line" ]; do
  line="${line%$'\r'}"
  case "$line" in
    STATE:*) last="$line" ;;
    PASS\ [0-9]*:*) passes=$((passes + 1)) ;;
  esac
done < "$f"
[ -n "$last" ] || bad "no STATE: line"

field() { # field <name>: the trimmed value of "| name: value" in the last state line, or empty
  local rest="${last#STATE:}" v
  case "$rest" in *"| $1:"*) ;; *) return 0 ;; esac
  v="${rest#*| "$1":}"; v="${v%%|*}"
  printf '%s' "$v" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//'
}
rest="${last#STATE:}"
state="$(printf '%s' "${rest%%|*}" | tr -d '[:space:]')"
pass="$(field pass)"
case "$pass" in ''|*[!0-9]*) bad "last STATE line has no numeric 'pass: N': $last" ;; esac
case "$state" in
  RUNNING) ;;
  PAUSED)
    case "$(field waiting_on)" in builder|diagnoser|criteria|branch|branching|promotion-confirm|pr-confirm) ;; *) bad "PAUSED needs waiting_on: builder|diagnoser|criteria|branch|branching: $last" ;; esac ;;
  PASSED)
    [ -n "$(field pr)" ] || bad "PASSED needs pr: <url|pending manual creation|declined by developer>: $last" ;;
  STOPPED)
    case "$(field reason)" in cap|blocked|ended-by-human|review-cap) ;; *) bad "STOPPED needs reason: cap|blocked|ended-by-human|review-cap: $last" ;; esac ;;
  *) bad "last STATE line is not RUNNING, PAUSED, PASSED or STOPPED: $last" ;;
esac
echo "progress OK: state=$state pass=$pass passes=$passes"
