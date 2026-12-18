#!/usr/bin/env bash
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
HOOK="$ROOT/hooks/session-start.sh"
ask="$(printf '%s' '{"composer_mode":"ask"}' | CURSOR_PLUGIN_ROOT="$ROOT" bash "$HOOK")"
[ "$ask" = '{}' ] || { echo "Ask mode must be a no-op"; exit 1; }
out="$(cd "$TMP" && printf '%s' '{"composer_mode":"agent"}' | CURSOR_PLUGIN_ROOT="$ROOT" bash "$HOOK")"
case "$out" in *'LINQX-PR-REVIEW-GATE'*) echo "session gate: pass" ;; *) echo "session gate missing"; exit 1 ;; esac
mkdir -p "$TMP/.linqx/pr-review/repo-42"
cat > "$TMP/.linqx/pr-review/repo-42/progress.md" <<'EOF'
PR_ID: 42
STATE: RUNNING | iteration: 2 | stage: review
EOF
out="$(cd "$TMP" && printf '%s' '{"composer_mode":"agent"}' | CURSOR_PLUGIN_ROOT="$ROOT" bash "$HOOK")"
case "$out" in *'PR 42 is RUNNING'*) echo "paused/running run note: pass" ;; *) echo "run note missing"; exit 1 ;; esac
