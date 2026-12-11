#!/usr/bin/env bash
# Tests for hooks/session-start.sh and the hooks/run-hook.cmd wrapper (its bash path).
#
# What the hook can and cannot do: sessionStart fires before the user's first prompt exists, so the
# hook does NOT detect development requests. It injects the gate text that tells the agent to
# classify the first request (the rule and the skill do the classifying). So these tests check the
# gate text is injected, and that paused or running loop ledgers are detected from the filesystem.
# The Windows (cmd) path of run-hook.cmd and cygpath handling are only simulated (a fake cygpath).
set -u
. "$(dirname "$0")/lib.sh"

WORK="$(mk_tmp)"
mkdir -p "$WORK/home"
# Run from an empty dir so the loops we create are the only ones found.
run_hook() { # run_hook <stdin json> [env assignments via env]; prints stdout
  ( cd "$WORK/home" && printf '%s' "$1" | env -u CURSOR_PROJECT_DIR -u CURSOR_PLUGIN_ROOT "${@:2}" bash "$HOOK" )
}
write_ledger() { # write_ledger <root> <work item> <state> <waiting_on> [crlf]
  local nl='\n'; [ "${5:-}" = crlf ] && nl='\r\n'
  mkdir -p "$1/.linqx/dev-loop/$2"
  printf "WORK_ITEM: $2$nl""STATE: $3$nl""WAITING_ON: $4$nl""CAP: 3$nl" > "$1/.linqx/dev-loop/$2/progress.md"
}

echo "session-start hook"

# 1. nothing in progress: gate + root, no loop state
out="$(run_hook '{"session_id":"s","composer_mode":"agent"}')"
assert_contains "gate is injected (agent mode)" "$out" "<LINQX-DEV-LOOP-GATE>"
assert_contains "gate tells the agent to classify the first request" "$out" "Classify the developer's FIRST request"
assert_contains "gate says to load the skill for development requests" "$out" "load the linqx-dev-loop skill"
assert_contains "gate tells sub-agents to skip it" "$out" "<SUBAGENT-STOP>"
assert_contains "gate says non-development requests are ignored" "$out" "If it is NOT: ignore this gate"
assert_contains "output is the additional_context JSON" "$out" '{"additional_context": "'
assert_not_contains "no loop state when none exists" "$out" "LINQX-DEV-LOOP-STATE"

# 2. LINQX_DEV_LOOP_ROOT is injected and points at this plugin
assert_contains "LINQX_DEV_LOOP_ROOT is injected" "$out" "LINQX_DEV_LOOP_ROOT=$PLUGIN_ROOT;"
assert_contains "scripts path is named" "$out" "scripts at $PLUGIN_ROOT/skills/linqx-dev-loop/scripts/"
assert_contains "role files are named (builder)" "$out" "roles/: builder.md, judge.md, diagnoser.md"
for r in builder judge diagnoser; do
  if [ -f "$PLUGIN_ROOT/skills/linqx-dev-loop/roles/$r.md" ]; then ok "named role file exists: roles/$r.md"; else fail "named role file exists: roles/$r.md"; fi
done
assert_contains "README is named" "$out" "$PLUGIN_ROOT/README.md"
if [ -f "$PLUGIN_ROOT/README.md" ]; then ok "named README.md exists"; else fail "named README.md exists"; fi
if [ -x "$PLUGIN_ROOT/skills/linqx-dev-loop/scripts/validate.sh" ]; then ok "named validate.sh exists and is executable"; else fail "named validate.sh exists and is executable"; fi

# 3. one JSON line, valid JSON when python3 is there
lines="$(printf '%s\n' "$out" | wc -l | tr -d ' ')"
assert_eq "output is a single line" 1 "$lines"
if command -v python3 >/dev/null 2>&1; then
  printf '%s' "$out" | python3 -c 'import json,sys; d=json.load(sys.stdin); assert "LINQX-DEV-LOOP-GATE" in d["additional_context"]' 2>/dev/null \
    && ok "output parses as JSON with the gate in additional_context" || fail "output parses as JSON"
fi

# 4. CURSOR_PLUGIN_ROOT wins when it is a real plugin dir
out="$(run_hook '{"composer_mode":"agent"}' CURSOR_PLUGIN_ROOT="$PLUGIN_ROOT")"
assert_contains "CURSOR_PLUGIN_ROOT is used for LINQX_DEV_LOOP_ROOT" "$out" "LINQX_DEV_LOOP_ROOT=$PLUGIN_ROOT;"

# 5. Ask mode: nothing
out="$(run_hook '{"session_id":"s","composer_mode":"ask"}')"
assert_eq "Ask mode outputs {}" "{}" "$out"

# 6. paused loop (pr-confirm) in the working dir
write_ledger "$WORK/home" 164772 PAUSED pr-confirm
out="$(run_hook '{"composer_mode":"agent"}')"
assert_contains "paused loop is announced" "$out" "A linqx-dev-loop is paused for work item 164772 (waiting on pr-confirm)"
assert_contains "paused loop: resume instruction" "$out" "load linqx-dev-loop and resume from the ledger"
assert_contains "paused loop: state block present" "$out" "<LINQX-DEV-LOOP-STATE>"
# Ask mode can't edit code, so even a paused loop is ignored there.
out="$(run_hook '{"composer_mode":"ask"}')"
assert_eq "Ask mode ignores a paused loop" "{}" "$out"

# 7. running loop
rm -rf "$WORK/home/.linqx"
write_ledger "$WORK/home" 1234 RUNNING none
out="$(run_hook '{"composer_mode":"agent"}')"
assert_contains "running loop is announced" "$out" "A linqx-dev-loop is running for work item 1234 (waiting on none)"

# 8. finished loops are not announced
rm -rf "$WORK/home/.linqx"
write_ledger "$WORK/home" 55 PASSED none
write_ledger "$WORK/home" 56 STOPPED none
out="$(run_hook '{"composer_mode":"agent"}')"
assert_not_contains "PASSED/STOPPED loops are not announced" "$out" "LINQX-DEV-LOOP-STATE"

# 9. a ledger in a workspace_roots entry (not the working dir) is found
mkdir -p "$WORK/ws"
write_ledger "$WORK/ws" 777 PAUSED builder
out="$(run_hook "{\"composer_mode\":\"agent\",\"workspace_roots\":[\"$WORK/ws\"]}")"
assert_contains "ledger under workspace_roots is found" "$out" "work item 777 (waiting on builder)"
out="$(run_hook '{"composer_mode":"agent"}' CURSOR_PROJECT_DIR="$WORK/ws")"
assert_contains "ledger under CURSOR_PROJECT_DIR is found" "$out" "work item 777 (waiting on builder)"

# 10. CRLF ledger (a Windows checkout) is read the same
rm -rf "$WORK/ws/.linqx"
write_ledger "$WORK/ws" 888 PAUSED pr-confirm crlf
out="$(run_hook "{\"composer_mode\":\"agent\",\"workspace_roots\":[\"$WORK/ws\"]}")"
assert_contains "CRLF ledger is read" "$out" "work item 888 (waiting on pr-confirm)"
# CRLF stdin too
out="$(run_hook "$(printf '{"composer_mode":"ask"\r\n}')")"
assert_eq "CRLF stdin in Ask mode outputs {}" "{}" "$out"

# 11. a work item name that isn't a plain id is skipped (it ends up in the injected text)
rm -rf "$WORK/ws/.linqx" "$WORK/home/.linqx"
write_ledger "$WORK/home" 'bad item;rm' PAUSED builder
out="$(run_hook '{"composer_mode":"agent"}')"
assert_not_contains "unsafe work item name is not injected" "$out" "bad item"
rm -rf "$WORK/home/.linqx"

# 12. Windows-style paths with a fake cygpath on PATH (simulation only): roots are converted with
#     -u when reading, and LINQX_DEV_LOOP_ROOT is printed with -m.
mkdir -p "$WORK/bin" "$WORK/win"
cat > "$WORK/bin/cygpath" <<'X'
#!/bin/sh
# fake cygpath: -u turns "W:<rest>" into "<rest>" (also from W:\\ JSON-unescaped), -m turns "<path>" into "M:<path>"
mode="$1"; p="$2"
case "$mode" in
  -u) printf '%s' "$p" | sed -e 's|^W:||' -e 's|\\|/|g' ;;
  -m) printf 'M:%s' "$p" ;;
esac
X
chmod +x "$WORK/bin/cygpath"
write_ledger "$WORK/win" 999 PAUSED pr-confirm
winroot="W:$WORK/win"
out="$(run_hook "{\"composer_mode\":\"agent\",\"workspace_roots\":[\"$winroot\"]}" PATH="$WORK/bin:$PATH")"
assert_contains "cygpath -u converts a workspace root" "$out" "work item 999 (waiting on pr-confirm)"
assert_contains "cygpath -m is used for LINQX_DEV_LOOP_ROOT" "$out" "LINQX_DEV_LOOP_ROOT=M:$PLUGIN_ROOT;"
# JSON-escaped backslashes in a root (W:\\dir in the JSON text) are unescaped to one backslash first
bsroot="$(printf '%s' "$WORK/win" | sed 's|/|\\\\|g')"
out="$(run_hook "{\"composer_mode\":\"agent\",\"workspace_roots\":[\"W:$bsroot\"]}" PATH="$WORK/bin:$PATH")"
assert_contains "JSON-escaped backslash root is unescaped and converted" "$out" "work item 999 (waiting on pr-confirm)"

echo "run-hook.cmd wrapper (bash path)"
out="$(cd "$WORK/home" && printf '{"composer_mode":"agent"}' | bash "$WRAPPER" session-start.sh)"
assert_contains "wrapper runs the hook and passes stdin through" "$out" "<LINQX-DEV-LOOP-GATE>"
out="$(cd "$WORK/home" && printf '{"composer_mode":"ask"}' | bash "$WRAPPER" session-start.sh)"
assert_eq "wrapper passes Ask mode stdin through" "{}" "$out"
# executed directly (how Cursor calls it on macOS/Linux)
if [ -x "$WRAPPER" ]; then ok "wrapper is executable"; else fail "wrapper is executable"; fi
out="$(cd "$WORK/home" && printf '{"composer_mode":"ask"}' | "$WRAPPER" session-start.sh)"
assert_eq "wrapper works when executed directly" "{}" "$out"
RC=0; "$WRAPPER" >/dev/null 2>&1 </dev/null || RC=$?
assert_eq "wrapper without a script name exits 1" 1 "$RC"
# hooks.json points at the wrapper and the script it names exists
assert_file_contains "hooks.json calls the wrapper" "$PLUGIN_ROOT/hooks/hooks.json" "./hooks/run-hook.cmd session-start.sh"
if [ -f "$PLUGIN_ROOT/hooks/session-start.sh" ]; then ok "script named in hooks.json exists"; else fail "script named in hooks.json exists"; fi
# the wrapper must keep LF endings (cmd and bash both parse it)
if grep -q "$(printf '\r')" "$WRAPPER"; then fail "wrapper has LF line endings only"; else ok "wrapper has LF line endings only"; fi
if head -n1 "$WRAPPER" | grep -q "^: << 'CMDBLOCK'"; then ok "wrapper starts with the polyglot header"; else fail "wrapper starts with the polyglot header"; fi

finish
