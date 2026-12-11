#!/usr/bin/env bash
# pr-preflight.sh - PR preflight for linqx-dev-loop.
#
# Run by the parent at P5 (see ../SKILL.md, "PR step"), only after a pass. It does the checks and
# the push, then prints one JSON object for the parent. The parent writes the PR title and
# description itself and creates the PR through the ADO MCP connector. This script makes no
# model call and no ADO call, and never creates a PR.
#
# Usage:
#   pr-preflight.sh --work-item <id> --repo <frac-pro-ops|chat-ai> --source <branch> \
#                   --base <sha> --loop-dir <path> [--target-env <qa|uat|preprod|production>] \
#                   [--base-branch <branch>] [--push]
#
# Steps:
#   1. Verify the latest pass's judge-report.md ends with "OVERALL: YES" and the same pass's
#      validation-report.md ends with "OVERALL: PASS". Otherwise exit 3, no JSON.
#   2. Compute the target, branching on --repo:
#        frac-pro-ops -> release_<env> from --target-env qa|uat|preprod (production has no
#                        release branch: none, ask the tech lead).
#        chat-ai      -> the branch the work branch was cut from, passed as --base-branch
#                        (required; the loop overrides linqx-branching-strategy for chat-ai).
#      It also notes (never fails) a source branch name that breaks the repo's convention:
#        frac-pro-ops <id>-<short-desc>;  chat-ai story/us-<id>-..., task/..., fix/..., feature/...
#   3. With --push (only after the developer said yes to "Raise this PR?" at P5):
#      git push --set-upstream origin <source>. Never forced. Without --push nothing is pushed.
#   4. Print JSON to stdout: ok, work_item, repo, source, target, target_status, push,
#      remote_url, compare_url, commits, files, judge_report, validation_report, notes.
#
# Exit codes: 0 ok, 2 bad usage, 3 verdict check failed, 4 push failed.
# Requirements: bash, git, python3 (stdlib only). Tokens are never read, printed or stored here.
set -euo pipefail

work_item="" repo="" source_branch="" base="" loop_dir="" target_env="" base_branch="" push="no"

usage() { sed -n '2,25p' "$0"; exit 2; }

while [ $# -gt 0 ]; do
  case "$1" in
    --work-item)  work_item="${2:-}"; shift 2 ;;
    --repo)       repo="${2:-}"; shift 2 ;;
    --source)     source_branch="${2:-}"; shift 2 ;;
    --base)       base="${2:-}"; shift 2 ;;
    --loop-dir)   loop_dir="${2:-}"; shift 2 ;;
    --target-env) target_env="${2:-}"; shift 2 ;;
    --base-branch) base_branch="${2:-}"; shift 2 ;;
    --push)       push="yes"; shift ;;
    -h|--help)    usage ;;
    *) echo "unknown argument: $1" >&2; usage ;;
  esac
done

for v in work_item repo source_branch base loop_dir; do
  [ -n "${!v}" ] || { echo "missing --${v//_/-}" >&2; usage; }
done
case "$repo" in frac-pro-ops|chat-ai) ;; *) echo "repo must be frac-pro-ops or chat-ai" >&2; exit 2 ;; esac
case "$target_env" in ""|qa|uat|preprod|production) ;; *) echo "--target-env must be qa, uat, preprod or production" >&2; exit 2 ;; esac
if [ "$repo" = chat-ai ] && [ -z "$base_branch" ]; then echo "chat-ai needs --base-branch (the branch the work branch was cut from)" >&2; usage; fi
git rev-parse --verify "${source_branch}^{commit}" >/dev/null 2>&1 || { echo "unknown source branch: $source_branch" >&2; exit 2; }
git rev-parse --verify "${base}^{commit}" >/dev/null 2>&1 || { echo "unknown --base: $base" >&2; exit 2; }

# 1. Verdict checks: Judge YES and validation OVERALL: PASS, both from the latest pass.
latest_judge="$(find "$loop_dir" -path '*/pass-*/judge-report.md' 2>/dev/null | sort -V | tail -n 1)"
[ -n "$latest_judge" ] || { echo "no judge-report.md found in $loop_dir; refusing" >&2; exit 3; }
grep -q '^OVERALL: YES' "$latest_judge" || { echo "latest Judge verdict is not YES; refusing" >&2; exit 3; }
latest_validation="$(dirname "$latest_judge")/validation-report.md"
[ -f "$latest_validation" ] || { echo "no validation-report.md next to the judge report; refusing" >&2; exit 3; }
tail -n 1 "$latest_validation" | grep -q '^OVERALL: PASS' || { echo "validation did not end OVERALL: PASS; refusing" >&2; exit 3; }

# 2. Target, per repo.
#    frac-pro-ops: the PR goes from the work branch INTO release_<env>. Production has no release branch
#                  (branching-strategy 5.1): ask the tech lead.
#    chat-ai:      no release_*/unified_* flow: the PR goes back into the branch the work branch was cut
#                  from (--base-branch, recorded as BASE_BRANCH in the ledger).
target="" target_status=""
notes=()
if [ "$repo" = "frac-pro-ops" ]; then
  if ! printf '%s' "$source_branch" | grep -Eq '^[0-9]+-[a-z0-9]'; then
    notes+=("source branch ${source_branch} doesn't follow the frac-pro-ops convention <id>-<short-desc>")
  fi
  if [ -z "$target_env" ]; then
    target_status="no target environment given: ask the developer (qa, uat or preprod)"
  elif [ "$target_env" = production ]; then
    target_status="production has no release branch (branching-strategy 5.1): ask the tech lead"
    notes+=("production has no release_* branch: ask the tech lead for the target")
  else
    target="release_${target_env}"
    # Branch names can change (branching-strategy 0.2): check the branch exists locally or as origin/<name>.
    if git rev-parse --verify --quiet "${target}^{commit}" >/dev/null || git rev-parse --verify --quiet "origin/${target}^{commit}" >/dev/null; then
      target_status="release_${target_env} (from linqx-branching-strategy)"
    else
      target_status="release_${target_env} (from linqx-branching-strategy), but not found locally: fetch, or confirm the branch name with the developer"
      notes+=("${target} was not found locally or as origin/${target}")
    fi
  fi
else
  if ! printf '%s' "$source_branch" | grep -Eq '^(story/us|task|fix|feature)[-/][a-z0-9]'; then
    notes+=("source branch ${source_branch} doesn't follow the chat-ai convention story/us-<id>-<short-desc> (or task/, fix/, feature/)")
  fi
  target="$base_branch"
  target_status="${base_branch} (the branch the work branch was cut from, BASE_BRANCH)"
  if ! git rev-parse --verify --quiet "${target}^{commit}" >/dev/null && ! git rev-parse --verify --quiet "origin/${target}^{commit}" >/dev/null; then
    notes+=("${target} was not found locally or as origin/${target}")
  fi
fi

# 3. Push the feature branch (never forced), only when asked to.
pushed="no"
if [ "$push" = "yes" ]; then
  git push --set-upstream origin "$source_branch" >&2 || { echo "push failed" >&2; exit 4; }
  pushed="yes"
fi

# 4. Facts for the parent.
remote_url="$(git remote get-url origin 2>/dev/null || true)"
commits="$(git log --oneline "${base}..${source_branch}")"
files="$(git diff --name-only "${base}..${source_branch}")"

REPO="$repo" WORK_ITEM="$work_item" SOURCE="$source_branch" TARGET="$target" TSTATUS="$target_status" \
PUSHED="$pushed" REMOTE="$remote_url" COMMITS="$commits" FILES="$files" JUDGE="$latest_judge" \
VALIDATION="$latest_validation" NOTES="$(printf '%s\n' "${notes[@]+"${notes[@]}"}")" \
python3 - <<'PY'
import json, os, re
from urllib.parse import quote
e = os.environ
remote = e["REMOTE"]
# Azure DevOps remotes: https://[user@]dev.azure.com/<org>/<project>/_git/<repo>
compare = None
m = re.match(r"https://(?:[^@/]+@)?dev\.azure\.com/(.+/_git/[^/]+?)(?:\.git)?$", remote)
if m and e["TARGET"]:
    compare = ("https://dev.azure.com/%s/pullrequestcreate?sourceRef=%s&targetRef=%s"
               % (m.group(1), quote(e["SOURCE"], safe=""), quote(e["TARGET"], safe="")))
remote_clean = re.sub(r"//[^@/]+@", "//", remote)  # never print credentials embedded in a URL
lines = lambda k: [x for x in e[k].split("\n") if x]
print(json.dumps({
    "ok": True,
    "work_item": e["WORK_ITEM"],
    "repo": e["REPO"],
    "source": e["SOURCE"],
    "target": e["TARGET"] or None,
    "target_status": e["TSTATUS"],
    "pushed": e["PUSHED"] == "yes",
    "remote_url": remote_clean or None,
    "compare_url": compare,
    "commits": lines("COMMITS"),
    "files": lines("FILES"),
    "judge_report": e["JUDGE"],
    "validation_report": e["VALIDATION"],
    "notes": lines("NOTES"),
}, indent=2))
PY
