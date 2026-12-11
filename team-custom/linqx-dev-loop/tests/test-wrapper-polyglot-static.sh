#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# hooks/run-hook.cmd, static checks that it is a valid polyglot (we can't run cmd.exe here).
W="$WRAPPER"
assert_eq "line 1 is the bash no-op heredoc opener" ": << 'CMDBLOCK'" "$(head -n1 "$W")"
assert_eq "line 2 is @echo off for cmd" "@echo off" "$(sed -n 2p "$W")"
assert_eq "exactly one CMDBLOCK terminator line" 1 "$(grep -c '^CMDBLOCK$' "$W")"
if grep -q "$(printf '\r')" "$W"; then fail "LF endings only (CR would break the bash heredoc terminator)"; else ok "LF endings only (CR would break the bash heredoc terminator)"; fi
assert_file_contains "looks for Git for Windows bash" "$W" 'C:\Program Files\Git\bin\bash.exe'
assert_file_contains "falls back to bash on PATH" "$W" "where bash"
assert_file_contains "exits silently when there is no bash" "$W" "exit /b 0"
assert_file_contains "passes the script name through" "$W" '%HOOK_DIR%%~1'
# the bash part after the terminator parses
T="$(mk_tmp)/tail.sh"; sed -n '/^CMDBLOCK$/,$p' "$W" | sed '1d' > "$T"
if bash -n "$T"; then ok "the bash tail parses"; else fail "the bash tail parses"; fi
if bash -n "$W"; then ok "the whole file parses as bash"; else fail "the whole file parses as bash"; fi
# batch: every opening paren block closes
opens="$(sed -n '2,/^CMDBLOCK$/p' "$W" | grep -c '^[^R].*($')"; closes="$(sed -n '2,/^CMDBLOCK$/p' "$W" | grep -c '^)')"
assert_eq "cmd blocks: opening parens match closing parens" "$opens" "$closes"
finish
