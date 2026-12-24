#!/usr/bin/env bash
# linqx-code-review beforeShellExecution push review gate.
#
# Fires before every shell command Cursor's agent runs. Only a real "git push" is gated; everything
# else (and "git push --dry-run" / -n, "git push --delete" / -d, pushes outside a git repo) passes.
# For a real push it compares the target repo's HEAD with the local stamp
#   <git-dir>/linqx-code-review-clean   (git-dir from "git rev-parse --git-dir", worktree-safe)
#     head=<full HEAD sha>
#     verdict=CLEAN
# Stamp matches HEAD with verdict=CLEAN -> {"permission": "allow"}.
# Stamp missing, malformed, not CLEAN, or for another commit -> {"permission": "deny", ...} with an
# agent_message asking the active agent to run linqx-code-review now, stamp on CLEAN and retry the push.
# The hook never runs the review itself, never uses the Cursor CLI, never writes files and never
# touches git config or .git/hooks. It covers only commands Cursor's agent runs.
#
# Parsing: Python 3 (shlex tokenizer + json) when available; otherwise a conservative bash fallback.
# Any unexpected failure allows the command, so the gate never breaks unrelated shell commands.
# Input (stdin): {"command": "...", "cwd": "...", ...}
# Output (stdout): {"permission": "allow"} or {"permission": "deny", "user_message": ..., "agent_message": ...}
set -u

input="$(cat 2>/dev/null || true)"
input="${input//$'\r'/}"

PY=""
for c in python3 python; do
  if command -v "$c" >/dev/null 2>&1 && "$c" -c 'import sys, json, shlex; sys.exit(0 if sys.version_info[0] >= 3 else 1)' >/dev/null 2>&1; then PY="$c"; break; fi
done

if [ -n "$PY" ]; then
  result="$(printf '%s' "$input" | "$PY" -c "$(cat <<'PYEOF'
import json, os, re, shlex, subprocess, sys

ALLOW = '{"permission": "allow"}'

def out(s):
    sys.stdout.write(s + "\n")
    sys.exit(0)

def git(args, cwd):
    try:
        r = subprocess.run(["git"] + args, cwd=cwd, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, timeout=10)
    except Exception:
        return None
    if r.returncode != 0:
        return None
    return r.stdout.decode("utf-8", "replace").strip()

try:
    data = json.loads(sys.stdin.read() or "{}")
except Exception:
    out(ALLOW)
if not isinstance(data, dict):
    out(ALLOW)
cmd = data.get("command") or ""
cwd = data.get("cwd") or ""
if not isinstance(cmd, str) or "push" not in cmd:
    out(ALLOW)
if not isinstance(cwd, str) or not cwd:
    cwd = os.getcwd()

def to_unix(p):
    # A Windows path from Cursor (C:\x) when the hook runs under Git Bash.
    m = re.match(r"^([A-Za-z]):[\\/](.*)$", p)
    if m and os.name != "nt" and os.path.isdir("/" + m.group(1).lower()):
        return "/" + m.group(1).lower() + "/" + m.group(2).replace("\\", "/")
    return p

cwd = to_unix(cwd)

def tokenize(s):
    try:
        lex = shlex.shlex(s, posix=True, punctuation_chars="();<>|&\n")
        lex.whitespace_split = True
        lex.commenters = ""
        return list(lex)
    except Exception:
        return s.split()

SEPARATORS = {";", ";;", "&", "&&", "|", "||", "(", ")", "\n", "{", "}"}
PREFIXES = {"!", "then", "do", "else", "elif", "if", "while", "until", "time", "command", "builtin", "exec", "nohup", "env"}
ENV_ASSIGN = re.compile(r"^[A-Za-z_][A-Za-z0-9_]*=")
GIT_GLOBAL_WITH_ARG = {"-C", "-c", "--git-dir", "--work-tree", "--namespace", "--super-prefix", "--config-env"}
SHELLS = ("bash", "sh", "zsh", "dash")

def base_name(tok):
    return os.path.basename(tok.replace("\\", "/")).lower()

def is_git(tok):
    return base_name(tok) in ("git", "git.exe")

def split_segments(toks):
    segs, cur = [], []
    for t in toks:
        if t in SEPARATORS or (t and all(ch in ";&|\n" for ch in t)):
            if cur:
                segs.append(cur)
            cur = []
        else:
            cur.append(t)
    if cur:
        segs.append(cur)
    return segs

def resolve(base, p):
    p = to_unix(os.path.expanduser(p))
    return p if os.path.isabs(p) else os.path.normpath(os.path.join(base, p))

def find_pushes(tokens, start_dir, depth=0):
    pushes = []
    seg_dir = start_dir
    for seg in split_segments(tokens):
        i = 0
        while i < len(seg) and (ENV_ASSIGN.match(seg[i]) or seg[i] in PREFIXES):
            i += 1
        if i >= len(seg):
            continue
        head_tok = seg[i]
        if head_tok == "cd":
            if i + 1 < len(seg) and not seg[i + 1].startswith("-"):
                seg_dir = resolve(seg_dir, seg[i + 1])
            continue
        if not is_git(head_tok):
            # bash -c "git push ..." : inspect the inner command string.
            if depth < 3 and base_name(head_tok) in SHELLS and "-c" in seg[i + 1:]:
                k = seg.index("-c", i + 1)
                if k + 1 < len(seg) and "git" in seg[k + 1]:
                    pushes.extend(find_pushes(tokenize(seg[k + 1]), seg_dir, depth + 1))
            continue
        j = i + 1
        repo = seg_dir
        git_dir_opt = None
        while j < len(seg):
            t = seg[j]
            if t == "-C" and j + 1 < len(seg):
                repo = resolve(repo, seg[j + 1]); j += 2; continue
            if t.startswith("-C") and len(t) > 2:
                repo = resolve(repo, t[2:]); j += 1; continue
            if t in GIT_GLOBAL_WITH_ARG and j + 1 < len(seg):
                if t == "--git-dir":
                    git_dir_opt = resolve(repo, seg[j + 1])
                j += 2; continue
            if t.startswith("--git-dir="):
                git_dir_opt = resolve(repo, t[len("--git-dir="):]); j += 1; continue
            if t.startswith("-"):
                j += 1; continue
            break
        if j >= len(seg) or seg[j] != "push":
            continue
        pushes.append((git_dir_opt or repo, seg[j + 1:]))
    return pushes

def exempt(args):
    for a in args:
        if a in ("--dry-run", "--delete"):
            return True
        if a.startswith("-") and not a.startswith("--") and ("n" in a[1:] or "d" in a[1:]):
            return True
        if a.startswith(":") and len(a) > 1:
            return True
    return False

def stamp_ok(git_dir_abs, head):
    try:
        with open(os.path.join(git_dir_abs, "linqx-code-review-clean"), "r", encoding="utf-8", errors="replace") as f:
            lines = [l.strip() for l in f.read().splitlines()]
    except Exception:
        return False
    kv = {}
    for l in lines:
        if "=" in l:
            k, v = l.split("=", 1)
            kv[k.strip()] = v.strip()
    stamped = kv.get("head", "").lower()
    if kv.get("verdict") != "CLEAN":
        return False
    if not re.fullmatch(r"[0-9a-f]{40}|[0-9a-f]{64}", stamped):
        return False
    return stamped == head.lower()

blocked_head = None
for repo, args in find_pushes(tokenize(cmd), cwd):
    if exempt(args):
        continue
    if not os.path.isdir(repo):
        continue
    gd = git(["rev-parse", "--git-dir"], repo)
    head = git(["rev-parse", "--verify", "HEAD"], repo)
    if gd is None or head is None:
        continue
    gd_abs = gd if os.path.isabs(gd) else os.path.join(repo, gd)
    if not stamp_ok(gd_abs, head):
        blocked_head = head
        break

if blocked_head is None:
    out(ALLOW)

agent = (
    "<LINQX-CODE-REVIEW-GATE>\n"
    "Push blocked because no CLEAN linqx-code-review stamp exists for HEAD (" + blocked_head + ").\n"
    "Action required right now in this turn:\n"
    "1. Run the linqx-code-review skill on the current local diff (BASE..HEAD).\n"
    "2. If the verdict is CLEAN (0 open High/Medium findings), write the stamp file to `<git-dir>/linqx-code-review-clean` containing:\n"
    "head=<full-sha>\n"
    "verdict=CLEAN\n"
    "and immediately retry the exact git push command.\n"
    "3. If High or Medium findings are returned, do NOT push and do NOT write the stamp \u2014 surface the findings to the developer (or auto-fix if inside linqx-dev-loop).\n"
    "</LINQX-CODE-REVIEW-GATE>"
)
print(json.dumps({
    "permission": "deny",
    "user_message": "Push blocked: linqx-code-review has not returned CLEAN for HEAD (" + blocked_head[:7] + "). Running code review first.",
    "agent_message": agent,
}, ensure_ascii=False))
PYEOF
)" 2>/dev/null)" && [ -n "$result" ] && { printf '%s\n' "$result"; exit 0; }
fi

# ---- bash fallback (no working Python 3, or Python failed) ----
# Conservative: a command that mentions "git ... push" as a command is gated unless it is plainly
# --dry-run/-n or --delete/-d. Quoted mentions (echo "git push", commit -m "git push") pass.
allow() { printf '{"permission": "allow"}\n'; exit 0; }
case "$input" in *push*) ;; *) allow ;; esac

# "command": "..." with JSON escapes; \" inside becomes a marker so the closing quote is found.
cmdline="$(printf '%s' "$input" | tr '\n' ' ' | sed -n 's/.*"command"[[:space:]]*:[[:space:]]*"//p' | sed 's/\\"/\x01/g; s/".*$//; s/\x01/"/g')"
hookcwd="$(printf '%s' "$input" | tr '\n' ' ' | sed -n 's/.*"cwd"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')"
[ -n "$hookcwd" ] && [ -d "$hookcwd" ] || hookcwd="$PWD"

# Drop quoted strings so echo "git push" / git commit -m "git push" don't look like pushes.
unquoted="$(printf '%s' "$cmdline" | sed -e "s/'[^']*'//g" -e 's/"[^"]*"//g')"
printf '%s' "$unquoted" | grep -Eq '(^|[;&|(]|[[:space:]])([^[:space:];&|()]*/)?git(\.exe)?([[:space:]]+-[^[:space:]]+([[:space:]]+[^-[:space:]][^[:space:]]*)?)*[[:space:]]+push([[:space:]]|$|[;&|)])' || allow

repo="$hookcwd"
cdir="$(printf '%s' "$unquoted" | sed -n 's/.*git[[:space:]]\{1,\}-C[[:space:]]\{1,\}\([^[:space:]]\{1,\}\).*/\1/p')"
if [ -z "$cdir" ]; then
  cdir="$(printf '%s' "$unquoted" | sed -n 's/^[[:space:]]*cd[[:space:]]\{1,\}\([^[:space:];&|]\{1,\}\)[[:space:]]*&&.*/\1/p')"
fi
if [ -n "$cdir" ]; then
  case "$cdir" in /*) repo="$cdir" ;; *) repo="$hookcwd/$cdir" ;; esac
fi
after="$(printf '%s' "$unquoted" | sed -n 's/.*[[:space:]]push\([[:space:]].*\)\{0,1\}$/\1/p')"
case " $after " in
  *" --dry-run "*|*" --delete "*|*" -n "*|*" -d "*) allow ;;
esac
gitdir="$(git -C "$repo" rev-parse --git-dir 2>/dev/null)" || allow
head="$(git -C "$repo" rev-parse --verify HEAD 2>/dev/null)" || allow
case "$gitdir" in /*) gd_abs="$gitdir" ;; *) gd_abs="$repo/$gitdir" ;; esac
stamp="$gd_abs/linqx-code-review-clean"
if [ -f "$stamp" ]; then
  s_head="$(tr -d '\r' < "$stamp" | sed -n 's/^[[:space:]]*head[[:space:]]*=[[:space:]]*//p' | sed -n '$p' | tr -d '[:space:]' | tr 'A-F' 'a-f')"
  s_verdict="$(tr -d '\r' < "$stamp" | sed -n 's/^[[:space:]]*verdict[[:space:]]*=[[:space:]]*//p' | sed -n '$p' | tr -d '[:space:]')"
  if [ "$s_verdict" = "CLEAN" ] && [ "$s_head" = "$head" ]; then allow; fi
fi
short="${head:0:7}"
printf '{"permission": "deny", "user_message": "Push blocked: linqx-code-review has not returned CLEAN for HEAD (%s). Running code review first.", "agent_message": "<LINQX-CODE-REVIEW-GATE>\\nPush blocked because no CLEAN linqx-code-review stamp exists for HEAD (%s).\\nAction required right now in this turn:\\n1. Run the linqx-code-review skill on the current local diff (BASE..HEAD).\\n2. If the verdict is CLEAN (0 open High/Medium findings), write the stamp file to `<git-dir>/linqx-code-review-clean` containing:\\nhead=<full-sha>\\nverdict=CLEAN\\nand immediately retry the exact git push command.\\n3. If High or Medium findings are returned, do NOT push and do NOT write the stamp \\u2014 surface the findings to the developer (or auto-fix if inside linqx-dev-loop).\\n</LINQX-CODE-REVIEW-GATE>"}\n' "$short" "$head"
exit 0
