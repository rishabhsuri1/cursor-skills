#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# beforeShellExecution push review gate: hooks/before-push-review-gate.sh, its wrapper, hooks.json and plugin registration.
H="$PLUGIN_ROOT/hooks/before-push-review-gate.sh"
W="$PLUGIN_ROOT/hooks/run-hook.cmd"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.com GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.com

mkrepo() { # mkrepo <dir>
  git init -q "$1"
  git -C "$1" commit -q --allow-empty -m "initial"
}
commit() { echo "$2" >> "$1/f.txt"; git -C "$1" add f.txt; git -C "$1" commit -q -m "$2"; }
stamp() { # stamp <repo-or-gitdir> <head> [verdict]
  local gd; gd="$(git -C "$1" rev-parse --git-dir)"; case "$gd" in /*) ;; *) gd="$1/$gd" ;; esac
  printf 'head=%s\nverdict=%s\n' "$2" "${3:-CLEAN}" > "$gd/linqx-code-review-clean"
}
payload() { python3 -c 'import json,sys; print(json.dumps({"command": sys.argv[1], "cwd": sys.argv[2], "hook_event_name": "beforeShellExecution"}))' "$1" "$2"; }
OUT=""
gate() { # gate <command> <cwd> [hook-runner...]
  local runner=("$@"); local c="$1" d="$2"; shift 2
  if [ "$#" -gt 0 ]; then OUT="$(payload "$c" "$d" | "$@" 2>/dev/null)"; else OUT="$(payload "$c" "$d" | bash "$H" 2>/dev/null)"; fi
}
perm() { printf '%s' "$OUT" | python3 -c 'import json,sys; print(json.load(sys.stdin).get("permission",""))' 2>/dev/null; }
expect() { # expect <allow|deny> <name>
  local p; p="$(perm)"
  if [ "$p" = "$1" ]; then ok "$2 -> $1"; else fail "$2 -> $1" "got [$p], output: $OUT"; fi
}

R="$TMP/repo"; mkrepo "$R"; H1="$(git -C "$R" rev-parse HEAD)"

# 1. Non-push commands
for c in "git status" 'git commit -m "git push"' 'echo "git push"' "npm test" "git log --grep push" "git pushd" 'git commit -am "prepare git push"' "ls && echo git-push"; do
  gate "$c" "$R"; expect allow "non-push: $c"
done

# 2. Dry-run and delete pushes without a stamp
for c in "git push --dry-run" "git push -n" "git push --dry-run origin feature" "git push --delete origin foo" "git push -d origin foo" "git push origin :foo"; do
  gate "$c" "$R"; expect allow "exempt push: $c"
done

# 3. Missing stamp
gate "git push" "$R"; expect deny "git push, missing stamp"
if printf '%s' "$OUT" | python3 -c 'import json,sys
d=json.load(sys.stdin); h=sys.argv[1]
a=d.get("agent_message","")
assert "<LINQX-CODE-REVIEW-GATE>" in a and "</LINQX-CODE-REVIEW-GATE>" in a, "gate tag"
assert h in a, "full HEAD"
assert h[:7] in d.get("user_message",""), "short HEAD in user_message"
assert "linqx-code-review" in a and "retry" in a, "instructions"
assert set(d) == {"permission","user_message","agent_message"}, "keys"
' "$H1"; then ok "deny output is valid JSON with gate tag, full HEAD and instructions"; else fail "deny output is valid JSON with gate tag, full HEAD and instructions" "$OUT"; fi
for c in "git push origin feature" "FOO=1 git push" "FOO=1 BAR=2 git push origin HEAD" "git status && git push origin feature" "git status; git push" "git fetch || git push" "git push | cat" "(git push)" "bash -c 'git push'" '/usr/bin/git push' "git -c push.default=current push" "if true; then git push; fi"; do
  gate "$c" "$R"; expect deny "push form, missing stamp: $c"
done

# 4. Matching stamp
stamp "$R" "$H1"
gate "git push" "$R"; expect allow "git push, matching HEAD + verdict=CLEAN"
gate "git push origin feature" "$R"; expect allow "git push origin feature, matching stamp"
gate "git status && git push origin feature" "$R"; expect allow "chained push, matching stamp"
printf 'head=%s\r\nverdict=CLEAN\r\n' "$H1" > "$R/.git/linqx-code-review-clean"
gate "git push" "$R"; expect allow "matching stamp with CRLF line endings"
printf 'head = %s\nverdict = CLEAN\n' "$H1" > "$R/.git/linqx-code-review-clean"
gate "git push" "$R"; expect allow "matching stamp with spaces around ="

# 5. Stale stamp after a new commit
stamp "$R" "$H1"
commit "$R" second; H2="$(git -C "$R" rev-parse HEAD)"
gate "git push" "$R"; expect deny "git push after a new commit (stale stamp)"
printf '%s' "$OUT" | grep -q "$H2" && ok "stale deny names the new HEAD" || fail "stale deny names the new HEAD" "$OUT"

# 6. Non-CLEAN or malformed stamp
stamp "$R" "$H2" ACTIONABLE_FINDINGS
gate "git push" "$R"; expect deny "stamp verdict=ACTIONABLE_FINDINGS"
stamp "$R" "$H2" BLOCKED
gate "git push" "$R"; expect deny "stamp verdict=BLOCKED"
printf 'head=%s\n' "$H2" > "$R/.git/linqx-code-review-clean"
gate "git push" "$R"; expect deny "malformed stamp (no verdict)"
printf 'verdict=CLEAN\n' > "$R/.git/linqx-code-review-clean"
gate "git push" "$R"; expect deny "malformed stamp (no head)"
printf 'garbage\n' > "$R/.git/linqx-code-review-clean"
gate "git push" "$R"; expect deny "malformed stamp (garbage)"
printf 'head=%s\nverdict=clean\n' "$H2" > "$R/.git/linqx-code-review-clean"
gate "git push" "$R"; expect deny "stamp verdict=clean (wrong case)"
printf 'head=%s\nverdict=CLEAN\n' "${H2:0:7}" > "$R/.git/linqx-code-review-clean"
gate "git push" "$R"; expect deny "stamp with short sha"
: > "$R/.git/linqx-code-review-clean"
gate "git push" "$R"; expect deny "empty stamp file"
rm -f "$R/.git/linqx-code-review-clean"

# 7. git -C and cd target another repo; cwd is elsewhere
A="$TMP/a"; B="$TMP/b"; mkrepo "$A"; mkrepo "$B"
stamp "$A" "$(git -C "$A" rev-parse HEAD)"
gate "git -C $A push" "$TMP"; expect allow "git -C <reviewed repo> push from outside"
gate "git -C a push" "$TMP"; expect allow "git -C <relative reviewed repo> push"
gate "git -C $B push" "$TMP"; expect deny "git -C <unreviewed repo> push from outside"
gate "git -C $B push" "$A"; expect deny "git -C <unreviewed repo> push, cwd is reviewed repo"
gate "git -C $A push" "$B"; expect allow "git -C <reviewed repo> push, cwd is unreviewed repo"
gate "cd $A && git push" "$TMP"; expect allow "cd <reviewed repo> && git push"
gate "cd b && git push origin main" "$TMP"; expect deny "cd <unreviewed repo> && git push"
gate "git -C $B status && git push" "$A"; expect allow "git status && git push checks cwd repo"
gate "git --git-dir=$B/.git --work-tree=$B push" "$A"; expect deny "git --git-dir=<unreviewed> push"

# 8. Outside a git repo
gate "git push" "$TMP"; expect allow "git push outside a git repo"
E="$TMP/empty"; git init -q "$E"
gate "git push" "$E"; expect allow "git push in a repo with no commits"

# 9. Worktree
WT="$TMP/wt"
git -C "$R" worktree add -q -b wt-branch "$WT" >/dev/null 2>&1
gate "git push" "$WT"; expect deny "worktree: missing stamp"
WTGD="$(git -C "$WT" rev-parse --git-dir)"
case "$WTGD" in *worktrees*) ok "worktree: git-dir is the worktree git dir ($WTGD)" ;; *) fail "worktree: git-dir is the worktree git dir" "$WTGD" ;; esac
case "$WTGD" in /*) WTABS="$WTGD" ;; *) WTABS="$WT/$WTGD" ;; esac
stamp "$R" "$(git -C "$WT" rev-parse HEAD)"
gate "git push" "$WT"; expect deny "worktree: stamp in the main .git does not count"
rm -f "$R/.git/linqx-code-review-clean"
printf 'head=%s\nverdict=CLEAN\n' "$(git -C "$WT" rev-parse HEAD)" > "$WTABS/linqx-code-review-clean"
gate "git push" "$WT"; expect allow "worktree: stamp in the worktree git dir matches"
commit "$WT" wt-second
gate "git push" "$WT"; expect deny "worktree: stale stamp after a new commit"

# 10. Wrapper (run-hook.cmd) and JSON edge cases
gate "git push" "$WT" bash "$W" before-push-review-gate.sh; expect deny "via run-hook.cmd: stale worktree stamp"
gate "git status" "$R" bash "$W" before-push-review-gate.sh; expect allow "via run-hook.cmd: non-push"
OUT="$(printf '' | bash "$H")"; expect allow "empty stdin"
OUT="$(printf 'not json' | bash "$H")"; expect allow "invalid JSON stdin"
OUT="$(printf '{"cwd": "%s"}' "$R" | bash "$H")"; expect allow "JSON without command"
OUT="$(payload 'git push "quoted" && git status' "$R" | bash "$H")"; expect deny "escaped quotes in command JSON"
OUT="$(printf '{"command": "git push", "cwd": "%s"}\r\n' "$R" | bash "$H")"; expect deny "CRLF JSON input"

# 11. bash fallback (no Python on PATH)
NP="$TMP/nopy"; mkdir -p "$NP"
for b in bash sh git sed grep tr cat dirname env; do p="$(command -v $b)"; [ -n "$p" ] && ln -sf "$p" "$NP/$b"; done
fb() { OUT="$(payload "$1" "$2" | env PATH="$NP" bash "$H" 2>/dev/null)"; }
if env PATH="$NP" sh -c 'command -v python3 || command -v python' >/dev/null 2>&1; then fail "fallback PATH has no python"; else ok "fallback PATH has no python"; fi
for c in "git status" 'git commit -m "git push"' 'echo "git push"' "npm test" "git push --dry-run" "git push -n" "git push --delete origin foo" "git push -d origin foo"; do
  fb "$c" "$R"; expect allow "fallback: $c"
done
fb "git push" "$R"; expect deny "fallback: git push, missing stamp"
printf '%s' "$OUT" | grep -q "<LINQX-CODE-REVIEW-GATE>" && ok "fallback: deny carries the gate tag" || fail "fallback: deny carries the gate tag" "$OUT"
stamp "$R" "$H2"
fb "git push" "$R"; expect allow "fallback: matching stamp"
fb "git -C $R push" "$TMP"; expect allow "fallback: git -C <reviewed repo> push"
fb "git -C $B push" "$TMP"; expect deny "fallback: git -C <unreviewed repo> push"
commit "$R" third
fb "git push" "$R"; expect deny "fallback: stale stamp"

# 12. Hook never writes, and no git pre-push hook is shipped
[ ! -e "$PLUGIN_ROOT/hooks/pre-push" ] && ok "no pre-push hook shipped" || fail "no pre-push hook shipped"
redir="$(grep -nE '(^|[[:space:];&|(])>>?[[:space:]]*"?[^[:space:]]*(stamp|linqx-code-review-clean)' "$H" || true)"
pywrite="$(grep -nE 'open[(].*,[[:space:]]*["'"'"']w' "$H" || true)"
if [ -z "$redir" ] && [ -z "$pywrite" ]; then ok "hook only reads the stamp, never writes it"; else fail "hook only reads the stamp, never writes it" "$redir $pywrite"; fi

# 13. hooks.json schema, wrapper, registration
if python3 - "$PLUGIN_ROOT" <<'PY'
import json, os, sys
root = sys.argv[1]
h = json.load(open(os.path.join(root, "hooks", "hooks.json")))
assert h.get("version") == 1
assert list(h["hooks"]) == ["beforeShellExecution"], h["hooks"].keys()
cmds = [e["command"] for e in h["hooks"]["beforeShellExecution"]]
assert cmds == ["./hooks/run-hook.cmd before-push-review-gate.sh"], cmds
p = json.load(open(os.path.join(root, ".cursor-plugin", "plugin.json")))
assert p["hooks"] == "./hooks/hooks.json" and p["version"] == "1.1.0"
for f in ("run-hook.cmd", "before-push-review-gate.sh"):
    assert os.access(os.path.join(root, "hooks", f), os.X_OK), f
    assert b"\r\n" not in open(os.path.join(root, "hooks", f), "rb").read(), f + " CRLF"
PY
then ok "hooks.json schema, plugin.json registers hooks (v1.1.0), scripts executable with LF endings"; else fail "hooks.json schema, plugin.json registers hooks (v1.1.0), scripts executable with LF endings"; fi
cmp -s "$W" "$PLUGIN_ROOT/../linqx-dev-loop/hooks/run-hook.cmd" && ok "run-hook.cmd matches linqx-dev-loop's wrapper" || fail "run-hook.cmd matches linqx-dev-loop's wrapper"
bash -n "$H" && ok "before-push-review-gate.sh parses" || fail "before-push-review-gate.sh parses"

# 14. Documented stamp contract
S="$SK/SKILL.md"; PL="$PLUGIN_ROOT/../linqx-dev-loop/skills/linqx-dev-loop/references/post-loop.md"
assert_file_contains "SKILL documents the stamp path" "$S" '$(git rev-parse --git-dir)/linqx-code-review-clean'
assert_file_contains "SKILL documents verdict=CLEAN" "$S" "verdict=CLEAN"
assert_file_contains "rule documents the push review gate" "$PLUGIN_ROOT/rules/linqx-code-review.mdc" "<LINQX-CODE-REVIEW-GATE>"
assert_file_contains "post-loop documents the shared stamp" "$PL" '$(git rev-parse --git-dir)/linqx-code-review-clean'
assert_file_contains "post-loop documents P4B_HEAD" "$PL" "P4B_HEAD"
assert_file_contains "post-loop documents graph-only refresh" "$PL" 'git diff --name-only <P4B_HEAD>..HEAD'
assert_file_contains "post-loop documents release_<env> stamping" "$PL" "Review-clean stamp at P5"
finish
