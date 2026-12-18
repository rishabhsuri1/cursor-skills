#!/usr/bin/env bash
# Adds a request-classification gate and notes paused PR-review runs. No network calls or writes.
set -u
input="$(cat 2>/dev/null || true)"
input="${input//$'\r'/}"
case "$input" in *'"composer_mode"'*'"ask"'*) printf '{}\n'; exit 0 ;; esac

gate='<LINQX-PR-REVIEW-GATE>
<SUBAGENT-STOP>
If you are a Reviewer or Resolver dispatched by the PR Review Controller, ignore this gate and follow your role brief.
</SUBAGENT-STOP>

Classify the developer request. Load linqx-pr-review for an Azure DevOps pull request review, review-and-fix request, or resume of a paused PR-review run. A PR ID/link plus review intent qualifies. Do not start a review for general code questions, ad-hoc local diff reviews, or documentation tasks. Never infer permission to publish comments, push changes, or approve from the request to "review" alone; follow Controller gates.
If a paused run is noted below, resume it from its progress file even if the new message is only an answer to a saved question.
</LINQX-PR-REVIEW-GATE>'

notes=""
for f in "$PWD"/.linqx/pr-review/*/progress.md; do
  [ -f "$f" ] || continue
  state=""; pr=""
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%$'\r'}"
    case "$line" in
      PR_ID:*) pr="${line#PR_ID:}"; pr="$(printf '%s' "$pr" | tr -d '[:space:]')" ;;
      STATE:*) state="${line#STATE:}"; state="${state%%|*}"; state="$(printf '%s' "$state" | tr -d '[:space:]')" ;;
    esac
  done < "$f"
  case "$state" in
    RUNNING|PAUSED)
      case "$pr" in ''|*[!A-Za-z0-9_-]*) continue ;; esac
      notes="$notes
A linqx-pr-review run for PR $pr is $state. Read its progress file and resume only the recorded next step; do not repeat completed writes."
      ;;
  esac
done

plugin_root="${CURSOR_PLUGIN_ROOT:-}"
if [ -z "$plugin_root" ] || [ ! -d "$plugin_root/skills/linqx-pr-review" ]; then
  plugin_root="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")/.." 2>/dev/null && pwd)"
fi
if command -v cygpath >/dev/null 2>&1; then
  plugin_root="$(cygpath -m "$plugin_root" 2>/dev/null || printf '%s' "$plugin_root")"
fi
ctx="$gate
<LINQX-PR-REVIEW-PATHS>
LINQX_PR_REVIEW_ROOT=$plugin_root
Controller skill: $plugin_root/skills/linqx-pr-review/SKILL.md
Reviewer and Resolver role briefs: $plugin_root/skills/linqx-pr-review/roles/
Workflow, configuration and audit format: $plugin_root/README.md
</LINQX-PR-REVIEW-PATHS>"
[ -z "$notes" ] || ctx="$ctx
<LINQX-PR-REVIEW-STATE>$notes
</LINQX-PR-REVIEW-STATE>"
ctx="${ctx//\\/\\\\}"
ctx="${ctx//\"/\\\"}"
ctx="${ctx//$'\n'/\\n}"
printf '{"additional_context":"%s"}\n' "$ctx"
