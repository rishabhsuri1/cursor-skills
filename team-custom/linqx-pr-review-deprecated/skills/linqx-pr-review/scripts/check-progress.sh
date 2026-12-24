#!/usr/bin/env bash
# Read-only validation for the minimal PR-review progress state.
set -u
[ $# -eq 1 ] || { echo "usage: check-progress.sh <progress.md>" >&2; exit 2; }
f="$1"
[ -f "$f" ] || { echo "progress INVALID: missing $f" >&2; exit 1; }
for key in ADO_ORG ADO_PROJECT REPOSITORY PR_ID SOURCE_REF TARGET_REF INITIAL_SHA STARTED; do
  count=0 value=""
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%$'\r'}"
    case "$line" in "$key:"*) count=$((count + 1)); value="${line#"$key":}" ;; esac
  done < "$f"
  [ "$count" -eq 1 ] || { echo "progress INVALID: $key appears $count times" >&2; exit 1; }
  value="$(printf '%s' "$value" | tr -d '[:space:]')"
  [ -n "$value" ] || { echo "progress INVALID: $key is empty" >&2; exit 1; }
done
last=""
while IFS= read -r line || [ -n "$line" ]; do
  line="${line%$'\r'}"
  case "$line" in STATE:*) last="$line" ;; esac
done < "$f"
[ -n "$last" ] || { echo "progress INVALID: no STATE line" >&2; exit 1; }
rest="${last#STATE: }"
state="${rest%% |*}"
case "$rest" in *"| iteration: "*) ;; *) echo "progress INVALID: missing iteration: $last" >&2; exit 1 ;; esac
iteration="${rest#*| iteration: }"
iteration="${iteration%% |*}"
case "$iteration" in ''|*[!0-9]*|0) echo "progress INVALID: bad iteration: $last" >&2; exit 1 ;; esac
case "$state" in
  RUNNING)
    case "$rest" in *"| stage: "*) ;; *) echo "progress INVALID: missing stage: $last" >&2; exit 1 ;; esac
    stage="${rest#*| stage: }"; stage="${stage%% |*}"
    case "$stage" in intake|review|resolve|validate|publish|final-gate|vote) ;; *) echo "progress INVALID: bad RUNNING stage: $last" >&2; exit 1 ;; esac ;;
  PAUSED)
    waiting="${rest#*| waiting_on: }"; waiting="${waiting%% |*}"
    case "$rest" in *"| waiting_on: "*) ;; *) echo "progress INVALID: missing waiting_on: $last" >&2; exit 1 ;; esac
    case "$waiting" in developer|ado-mcp|resolver|reviewer|validation) ;; *) echo "progress INVALID: bad waiting_on: $last" >&2; exit 1 ;; esac
    case "$rest" in *"| question: "*) ;; *) echo "progress INVALID: missing question: $last" >&2; exit 1 ;; esac ;;
  STOPPED)
    reason="${rest#*| reason: }"; reason="${reason%% |*}"
    case "$rest" in *"| reason: "*) ;; *) echo "progress INVALID: missing reason: $last" >&2; exit 1 ;; esac
    case "$reason" in iteration-cap|blocked|needs-human|stale-pr|ado-error|validation-failed|reviewer-error) ;; *) echo "progress INVALID: bad stop reason: $last" >&2; exit 1 ;; esac ;;
  COMPLETE)
    case "$rest" in *"| decision: "*) ;; *) echo "progress INVALID: missing decision: $last" >&2; exit 1 ;; esac
    decision="${rest#*| decision: }"; decision="${decision%% |*}"
    case "$decision" in CLEAN|ACTIONABLE_FINDINGS|NEEDS_HUMAN|STALE_REVIEW) ;; *) echo "progress INVALID: bad decision: $last" >&2; exit 1 ;; esac
    case "$rest" in *"| vote: "*) ;; *) echo "progress INVALID: missing vote: $last" >&2; exit 1 ;; esac
    vote="${rest#*| vote: }"; vote="${vote%% |*}"
    [ -n "$vote" ] || { echo "progress INVALID: empty vote: $last" >&2; exit 1; } ;;
  *) echo "progress INVALID: unknown state: $last" >&2; exit 1 ;;
esac
echo "progress OK: $last"
