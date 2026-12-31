#!/usr/bin/env bash
# linqx-dev-loop sessionStart hook.
#
# sessionStart fires when a conversation is created, before the user's first prompt exists,
# so this hook cannot classify the request itself. It injects a short gate instruction
# (additional_context) that tells the agent how to classify the first request and to load
# the linqx-dev-loop skill only for a development request. It also looks for a paused or
# running loop in the session's working directory and tells the agent about it.
#
# Dependency-free (bash 3.2 and BSD sed compatible: bash builtins and sed only), no network,
# no files written, prints only JSON on stdout. Cloud agents are out of scope.
# The injected context also names the plugin's absolute path (LINQX_DEV_LOOP_ROOT).
# Windows: run through hooks/run-hook.cmd (Git for Windows bash). Paths are converted with cygpath
# when it exists (-u to read workspace roots, -m to print LINQX_DEV_LOOP_ROOT as C:/...), and CR is
# stripped from the input and from progress lines, so CRLF checkouts and C:\ roots both work.
# Input (stdin): {"session_id": "...", "is_background_agent": bool, "composer_mode": "agent|ask|edit",
#                 optionally "workspace_roots": ["/path", ...]}
# Output (stdout): {"additional_context": "..."} (Cursor; other hosts get their own field name, see the end)
#                  or {} to do nothing.
set -u

input="$(cat 2>/dev/null || true)"
input="${input//$'\r'/}"

# to_unix <path>: a Windows path (C:\x, C:/x) becomes a bash path when cygpath exists; otherwise unchanged.
to_unix() {
  if command -v cygpath >/dev/null 2>&1; then cygpath -u "$1" 2>/dev/null || printf '%s' "$1"; else printf '%s' "$1"; fi
}

# Ask mode can't edit code, so the loop never applies there: do nothing.
case "$input" in
  *'"composer_mode"'*'"ask"'*) printf '{}\n'; exit 0 ;;
esac

gate='<LINQX-DEV-LOOP-GATE>
<SUBAGENT-STOP>
If you are a sub-agent (you were dispatched by a parent agent with a brief, e.g. a linqx-dev-loop Builder, Judge or Diagnoser brief), skip this gate entirely and follow your brief.
</SUBAGENT-STOP>

Classify the developer'"'"'s FIRST request in this session once, before acting on it.

It is a DEVELOPMENT request when it asks to implement or fix code for a work item or feature in frac-pro-ops or chat-ai. Signals:
- Development intent: develop, implement, fix bug, bugfix, start work on, build this, pick up, code this, work on US / task / bug.
- Work item IDs: a bare 5-6 digit ADO ID (164772), US 164772, Task 164351, Bug 12345, #164772, or an ADO work item link (https://dev.azure.com/<org>/<project>/_workitems/edit/<id>).
- A work item ID together with an action verb (implement, fix, build, develop, code, start, pick up, work on) counts as development.
- Addressing/fixing PR review comments on a work item, resuming a linqx-dev-loop, or answering one of its questions, also counts.

It is NOT a development request when it is a question (how does, explain, what is, why), a review, research, docs, an ADR, an estimation, or anything else that doesn'"'"'t ask for code changes. A work item ID alone, without an action verb, is not enough.

If it IS a development request: load the linqx-dev-loop skill and follow it (it starts by looking up the approved design doc; if none is found it warns and continues, and it never writes or starts a design doc).
If it is NOT: ignore this gate and the linqx-dev-loop entirely, do nothing extra and don'"'"'t mention it. Handle the request as usual.
If unsure, ask the developer one short question: run the linqx-dev-loop for this, yes or no.

This applies later in the session too: a later reply that answers a question from a paused linqx-dev-loop resumes that loop (load the skill and continue from its progress file).
</LINQX-DEV-LOOP-GATE>'

# ---- Look for a paused or running loop: .linqx/dev-loop/*/progress.md in the working directory ----
roots="$PWD"
[ -n "${CURSOR_PROJECT_DIR:-}" ] && roots="$roots
$(to_unix "$CURSOR_PROJECT_DIR")"
# workspace_roots from the input, if present: take the [...] list, split on commas, strip quotes.
wr="$(printf '%s' "$input" | tr -d '\n' | sed -n 's/.*"workspace_roots"[[:space:]]*:[[:space:]]*\[\([^]]*\)\].*/\1/p')"
if [ -n "$wr" ]; then
  # JSON strings: \\ is one backslash (Windows paths) and \/ is a slash.
  wr_list="$(printf '%s' "$wr" | sed -e 's/","/\
/g' -e 's/^[[:space:]]*"//' -e 's/"[[:space:]]*$//' -e 's|\\\\|\\|g' -e 's|\\/|/|g')"
  while IFS= read -r w; do
    [ -n "$w" ] || continue
    roots="$roots
$(to_unix "$w")"
  done <<EOF2
$wr_list
EOF2
fi

notes=""
seen=""
while IFS= read -r root; do
  [ -n "$root" ] || continue
  case "
$seen
" in *"
$root
"*) continue ;; esac
  seen="$seen
$root"
  for f in "$root"/.linqx/dev-loop/*/progress.md; do
    [ -f "$f" ] || continue
    # Header: WORK_ITEM. State: the LAST "STATE: <state> | pass: N | waiting_on: <role> | ..." line wins.
    state="" waiting="" item="" n=0
    while IFS= read -r line || [ -n "$line" ]; do   # also reads a last line with no newline
      line="${line%$'\r'}"
      case "$line" in
        STATE:*)
          rest="${line#STATE:}"
          state="${rest%%|*}"
          waiting=""
          case "$rest" in *"waiting_on:"*) waiting="${rest#*waiting_on:}"; waiting="${waiting%%|*}" ;; esac ;;
        WORK_ITEM:*) [ -n "$item" ] || item="${line#WORK_ITEM:}" ;;
      esac
      n=$((n + 1)); [ "$n" -ge 2000 ] && break
    done < "$f"
    state="$(printf '%s' "$state" | tr -d '[:space:]')"
    waiting="$(printf '%s' "$waiting" | tr -d '[:space:]')"
    item="$(printf '%s' "$item" | tr -d '[:space:]')"
    case "$item" in ''|*[!A-Za-z0-9_-]*) continue ;; esac
    case "$waiting" in ''|*[!A-Za-z0-9_-]*) waiting="none" ;; esac
    case "$state" in
      PAUSED)  word="paused" ;;
      RUNNING) word="running" ;;
      *) continue ;;
    esac
    notes="$notes
A linqx-dev-loop is $word for work item $item (waiting on $waiting). If the developer's message answers it or asks to resume, load linqx-dev-loop and resume from the progress file. This applies even if the first request isn't a development request."
  done
done <<EOF
$roots
EOF

# Where this plugin lives, so the parent can fill {{VALIDATE_SH}} and the preflight path (SKILL.md, "Placeholders").
plugin_root="${CURSOR_PLUGIN_ROOT:-}"
[ -n "$plugin_root" ] && plugin_root="$(to_unix "$plugin_root")"
if [ -z "$plugin_root" ] || [ ! -d "$plugin_root/skills/linqx-dev-loop" ]; then
  plugin_root="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")/.." 2>/dev/null && pwd)"
fi
ctx="$gate"
if [ -d "$plugin_root/skills/linqx-dev-loop/scripts" ]; then
  # Print it the way the agent's own shell wants it: C:/... on Windows (cygpath -m), unchanged elsewhere.
  if command -v cygpath >/dev/null 2>&1; then plugin_root="$(cygpath -m "$plugin_root" 2>/dev/null || printf '%s' "$plugin_root")"; fi
  ctx="$ctx
<LINQX-DEV-LOOP-PATHS>
LINQX_DEV_LOOP_ROOT=$plugin_root; scripts at $plugin_root/skills/linqx-dev-loop/scripts/ (validate.sh, pr-preflight.sh, check-progress.sh); run them as: bash <path>
Role files (prompt files, not skills) at $plugin_root/skills/linqx-dev-loop/roles/: builder.md, judge.md, diagnoser.md. Workflow, files and roles are listed in $plugin_root/README.md.
</LINQX-DEV-LOOP-PATHS>"
fi
if [ -n "$notes" ]; then
  ctx="$ctx
<LINQX-DEV-LOOP-STATE>$notes
</LINQX-DEV-LOOP-STATE>"
fi

# JSON-escape with bash parameter expansion (no sed escapes, so it behaves the same on BSD and GNU).
tab="$(printf '\t')"
ctx="${ctx//\\/\\\\}"
ctx="${ctx//\"/\\\"}"
ctx="${ctx//$tab/\\t}"
ctx="${ctx//$'\n'/\\n}"
# Output format by platform (as Superpowers does): Cursor reads additional_context; Claude Code reads
# hookSpecificOutput.additionalContext (and would read both, so emit only one); Copilot CLI and other
# SDK hosts read a top-level additionalContext.
if [ -n "${CURSOR_PLUGIN_ROOT:-}" ] || [ -z "${CLAUDE_PLUGIN_ROOT:-}${COPILOT_CLI:-}" ]; then
  printf '{"additional_context": "%s"}\n' "$ctx"
elif [ -z "${COPILOT_CLI:-}" ]; then
  printf '{"hookSpecificOutput": {"hookEventName": "SessionStart", "additionalContext": "%s"}}\n' "$ctx"
else
  printf '{"additionalContext": "%s"}\n' "$ctx"
fi
exit 0
