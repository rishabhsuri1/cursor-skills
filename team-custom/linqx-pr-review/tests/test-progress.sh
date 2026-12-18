#!/usr/bin/env bash
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
CHECK="$ROOT/skills/linqx-pr-review/scripts/check-progress.sh"
FILE="$TMP/progress.md"
cat > "$FILE" <<'EOF'
# linqx-pr-review progress
ADO_ORG: org
ADO_PROJECT: project
REPOSITORY: repo
PR_ID: 42
SOURCE_REF: refs/heads/feature
TARGET_REF: refs/heads/main
INITIAL_SHA: abcdef0123456789
STARTED: 2026-12-16T00:00:00Z
STATE: RUNNING | iteration: 1 | stage: review
EOF
if bash "$CHECK" "$FILE"; then echo "valid RUNNING state: pass"; else echo "valid RUNNING state: FAIL"; exit 1; fi
printf '%s\n' 'STATE: PAUSED | iteration: 1 | waiting_on: developer | question: publish?' >> "$FILE"
if bash "$CHECK" "$FILE"; then echo "valid PAUSED state: pass"; else echo "valid PAUSED state: FAIL"; exit 1; fi
printf '%s\n' 'STATE: COMPLETE | iteration: 1 | decision: CLEAN | vote: not-requested' >> "$FILE"
if bash "$CHECK" "$FILE"; then echo "valid COMPLETE state: pass"; else echo "valid COMPLETE state: FAIL"; exit 1; fi
printf '%s\n' 'STATE: PAUSED | iteration: 1 | waiting_on: unknown | question: x' >> "$FILE"
if bash "$CHECK" "$FILE" >/dev/null 2>&1; then echo "rejects unknown wait role: FAIL"; exit 1; else echo "rejects unknown wait role: pass"; fi
grep -v '^PR_ID:' "$FILE" > "$FILE.tmp" && mv "$FILE.tmp" "$FILE"
if bash "$CHECK" "$FILE" >/dev/null 2>&1; then echo "rejects missing header: FAIL"; exit 1; else echo "rejects missing header: pass"; fi
