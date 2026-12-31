#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# Source-branch card (linqx-branching-strategy 0.6a and linqx-dev-loop S2 BRANCH):
# a. both skills ask for the source/base branch with Cursor's interactive question card (AskQuestion, plain-text fallback)
#    with clickable options (frac-pro-ops: unified_production; chat-ai: xena-qa and xena-uat), none preselected or labelled default, plus a free-text custom branch input,
#    and no longer forbid cutting from a branch the developer chose;
# b. the click-default and type-custom-branch paths work through the loop's branch cut, progress file (check-progress.sh) and pr-preflight.sh.
BS="$PLUGIN_ROOT/../linqx-branching-strategy/skills/linqx-branching-strategy/SKILL.md"
DL="$SK/SKILL.md"

# ---- a. skill text ----
assert_file_exists "linqx-branching-strategy SKILL.md exists" "$BS"
for f in "$BS"; do
  n="$(basename "$(dirname "$f")")"
  assert_file_contains "$n: uses the AskQuestion card" "$f" 'AskQuestion'
  assert_file_contains "$n: mentions the interactive question card" "$f" 'interactive question card'
  assert_file_contains "$n: plain-text fallback" "$f" 'plain-text'
  assert_file_contains "$n: frac-pro-ops clickable unified_production" "$f" 'unified_production'
  assert_file_contains "$n: free-text custom branch input" "$f" 'free-text custom branch'
  assert_file_contains "$n: chat-ai clickable xena-qa" "$f" 'xena-qa'
  assert_file_contains "$n: chat-ai clickable xena-uat" "$f" 'xena-uat'
done
for f in "$BS" "$DL"; do
  n="$(basename "$(dirname "$f")")"
  assert_file_lacks "$n: no 'xena-ut' misspelling" "$f" 'xena-ut`'
  assert_file_lacks "$n: no hard ban on cutting from release_*/unified_*" "$f" 'Never cut from a `release_*`'
done
# linqx-dev-loop defers branching to linqx-branching-strategy and doesn't copy its card details.
assert_file_contains "linqx-dev-loop: defers branching to linqx-branching-strategy" "$DL" 'linqx-branching-strategy'
for copied in 'AskQuestion' 'unified_production' 'xena-qa' 'xena-uat' 'free-text custom branch'; do
  assert_file_lacks "linqx-dev-loop: no copied branching-card detail ($copied)" "$DL" "$copied"
done
assert_file_lacks "linqx-dev-loop progress example: no unified_production base" "$SK/references/progress-file.md" 'BASE_BRANCH: unified_production'
# branching-strategy 1.6.0: no recommended/default source branch; always ask when none is named.
assert_file_lacks "branching-strategy: no 'recommended default' option" "$BS" 'recommended default'
assert_file_lacks "branching-strategy: no '(clickable, default)' option" "$BS" '(clickable, default)'
assert_file_lacks "branching-strategy: no 'the default base is' wording" "$BS" 'the default base is'
assert_file_contains "branching-strategy 0.6a: always ask when no source branch is named" "$BS" "If the developer hasn't named the source/base branch, always ask"
assert_file_contains "branching-strategy 0.6a: no preselection" "$BS" 'never preselect an option'
bs_card="$(grep -F 'frac-pro-ops card:' "$BS")"
assert_contains "branching-strategy: frac-pro-ops card offers unified_production" "$bs_card" 'unified_production'
assert_contains "branching-strategy: frac-pro-ops card offers free-text custom branch" "$bs_card" 'free-text custom branch'
bs_card="$(grep -F 'chat-ai card:' "$BS")"
assert_contains "branching-strategy: chat-ai card offers xena-qa" "$bs_card" 'xena-qa'
assert_contains "branching-strategy: chat-ai card offers xena-uat" "$bs_card" 'xena-uat'
assert_contains "branching-strategy: chat-ai card offers free-text custom branch" "$bs_card" 'free-text custom branch'
assert_file_contains "branching-strategy: card in section 0 (start development)" "$BS" '0.6a. **Ask for the source/base branch with a card'
s12="$(grep '^1\.2\.' "$BS")"
assert_contains "branching-strategy 1.2: asks with the card" "$s12" 'card in 0.6a'
assert_contains "branching-strategy 1.2: any branch the developer names or picks is allowed" "$s12" 'Any branch the developer names, picks on the card or types in is allowed'
chat="$(sed -n '/^## chat-ai/,$p' "$BS")"
assert_contains "branching-strategy chat-ai section: card" "$chat" 'card in 0.6a'
assert_contains "branching-strategy chat-ai section: xena-uat" "$chat" 'xena-uat'
assert_file_contains "branching-strategy: never merges or pushes to shared branches" "$BS" 'Never merge into, commit or push directly to any `unified_*` branch or any `release_*` branch; push only the feature branch'
assert_file_contains "branching-strategy: guardrail kept (no force-push)" "$BS" 'never force-push'
assert_file_contains "branching-strategy 1.8.0 in frontmatter" "$BS" 'version: 1.8.0'
assert_file_contains "branching-strategy plugin.json 1.8.0" "$PLUGIN_ROOT/../linqx-branching-strategy/.cursor-plugin/plugin.json" '"version": "1.8.0"'
# ---- a2. branching-strategy 1.4.0: four mandatory confirmations removed, kept prompts and guardrails stay ----
assert_file_lacks "BS 1.4.0: no guardrail 'only after the user confirms'" "$BS" 'only after the user confirms'
assert_file_lacks "BS 1.4.0: 1.4 no longer confirms base and name before creating" "$BS" 'Confirm the chosen base and the name'
assert_file_lacks "BS 1.4.0: 6.4 no longer creates the PR only after confirmation" "$BS" 'create it only after they confirm'
assert_file_lacks "BS 1.4.0: old section 7 confirmation list gone" "$BS" 'Ask the user before each of these'
assert_file_lacks "BS 1.4.0: 0.2 no longer re-confirms the base before pulling" "$BS" 'confirm it with the developer before pulling'
assert_file_contains "BS 1.4.0: 1.4 creates the branch without re-confirming" "$BS" 'without asking the user to confirm the base or the name again'
assert_file_contains "BS 1.4.0: 1.4 pushes the feature branch without confirmation" "$BS" 'push the feature branch without asking for a separate confirmation'
for item in '2.1. After implementation and the developer self-check, raise a PR **feature branch → `release_qa`**' 'same feature branch → `release_uat`' 'same feature branch → `release_preprod`'; do
  assert_file_contains "branching-strategy: feature PR ($item)" "$BS" "$item"
done
assert_file_contains "branching-strategy: push needs a clean review" "$BS" 'Before pushing, the feature branch'"'"'s current HEAD must have a clean review stamp from **linqx-code-review**'
assert_file_contains "branching-strategy: unified promotion only on request" "$BS" 'only when someone explicitly asks for that promotion'
assert_file_contains "branching-strategy: ends at the feature PR" "$BS" 'end once the feature branch → `release_<env>` PR is open'
assert_file_contains "BS 1.4.0: 6.4 creates the PR without confirming its details" "$BS" 'without asking the user to confirm the title, source, target or description first'
s7="$(sed -n '/^## 7\./,/^## chat-ai/p' "$BS")"
assert_contains "BS 1.4.0: section 7 lists the card as the always-asked question" "$s7" 'source-branch card (0.6a, always)'
assert_contains "BS 1.4.0: section 7 keeps the conditional target-environment question (0.2)" "$s7" '(0.2, conditional)'
assert_contains "branching-strategy: section 7 keeps the conditional conflict question (2.2)" "$s7" 'a conflict (2.2, conditional)'
assert_contains "BS 1.4.0: section 7 keeps the chat-ai tech-lead confirmation" "$s7" 'chat-ai, still confirm merge and PR targets with the tech lead'
assert_file_contains "BS 1.4.0: 0.6a source-branch card kept" "$BS" '0.6a. **Ask for the source/base branch with a card; never cut silently.**'
assert_file_contains "BS 1.4.0: 0.2 conditional target-environment question kept" "$BS" 'Ask the developer which target environment the work is for'
assert_file_contains "branching-strategy: 2.2 stops on any conflict" "$BS" '**stop and ask the developer to resolve it**'
assert_file_contains "branching-strategy: agent never resolves conflicts" "$BS" 'The agent never resolves it on `release_*` and never merges `release_*` into the feature branch itself.'
assert_contains "BS 1.4.0: chat-ai merge/PR target confirmation kept" "$chat" 'confirm merge and PR targets with the tech lead'
guard="$(grep '^\*\*Guardrails:\*\*' "$BS")"
assert_contains "branching-strategy: guardrail kept (no PR approval/completion)" "$guard" 'never approve, complete, auto-complete or merge any PR yourself'
assert_contains "BS 1.4.0: guardrail kept (no ADO service hook changes)" "$guard" 'never create, change or delete ADO service hooks'
assert_file_contains "branching-strategy 6.4: no approve/complete/merge of PRs" "$BS" "Don't approve, complete, auto-complete or merge any PR yourself."

s2="$(grep -F 'S2 BRANCH`:' "$DL")"
assert_contains "dev-loop S2: keeps branch-proposal.md" "$s2" 'branch-proposal.md'
assert_contains "dev-loop S2: keeps W1 WAIT role branch" "$s2" 'role `branch`'
assert_contains "dev-loop S2: sets BRANCH and BASE_BRANCH to chosen values" "$s2" 'set `BRANCH` and `BASE_BRANCH` to the exact chosen values'
# ---- a3. linqx-dev-loop delegates branching to linqx-branching-strategy 1.4.0 (single source of truth) ----
assert_contains "dev-loop S2: delegates to linqx-branching-strategy sections 0-1" "$s2" 'follow **linqx-branching-strategy** sections 0–1'
assert_contains "dev-loop S2: waits for the source-branch choice" "$s2" "waiting for the developer's source-branch choice"
assert_contains "dev-loop S2: never a separate branch-name confirmation" "$s2" 'never for a branch-name confirmation'
assert_not_contains() { case "$2" in *"$3"*) fail "$1" "unexpected: $3" ;; *) ok "$1" ;; esac; }
assert_not_contains "dev-loop S2: old branch-name confirmation gone" "$s2" 'Confirm the feature-branch name'
p5="$(grep -F 'P5 PROMOTE / PR`:' "$DL")"
assert_contains "dev-loop P5: delegates promotion, conflicts and PR to linqx-branching-strategy sections 2-6" "$p5" 'follow **linqx-branching-strategy** (sections 2–6'
assert_contains "dev-loop P5: pauses only when linqx-branching-strategy asks" "$p5" 'only when linqx-branching-strategy itself asks'
for f in "$DL" "$SK/references/pr-step.md" "$PLUGIN_ROOT/README.md"; do
  n="\${f#$PLUGIN_ROOT/}"
  assert_file_lacks "$n: no promotion-confirm pause" "$f" 'promotion-confirm'
  assert_file_lacks "$n: no pr-confirm pause" "$f" 'pr-confirm'
done
assert_file_contains "pr-step.md: promotion and PR rules come from linqx-branching-strategy" "$SK/references/pr-step.md" 'Promotion, conflict resolution and PR rules come from linqx-branching-strategy'
for f in "$DL" "$SK/references/pr-step.md" "$SK/references/post-loop.md" "$SK/references/progress-file.md" "$SK/scripts/pr-preflight.sh" "$PLUGIN_ROOT/README.md"; do
  n="${f#$PLUGIN_ROOT/}"
  for copied in '`release_<env>`' '`unified_<env>`' 'unified_${target_env}' 'release_${target_env}' 'resolve on `release_*`'; do
    assert_file_lacks "$n: no copied promotion detail ($copied)" "$f" "$copied"
  done
done
assert_file_lacks "README S2: no branch-name confirmation" "$PLUGIN_ROOT/README.md" 'get confirmation'

# ---- b. end-to-end: cut from the chosen source, record it, validate progress, run preflight ----
# mk_src_repo <repo>: origin with the candidate source branches, cloned into a working repo.
mk_src_repo() {
  local root; root="$(mk_tmp)"
  SR="$root/repo"; SL="$SR/.linqx/dev-loop/164772"
  git_quiet_init "$root/origin"
  git -C "$root/origin" checkout -q -b main
  echo base > "$root/origin/README.md"; git -C "$root/origin" add README.md; git -C "$root/origin" commit -q -m base
  if [ "$1" = chat-ai ]; then
    for b in xena-qa xena-uat story/us-160000-earlier; do git -C "$root/origin" branch "$b"; done
    git -C "$root/origin" checkout -q xena-uat; echo uat > "$root/origin/uat.txt"
    git -C "$root/origin" add uat.txt; git -C "$root/origin" commit -q -m 'uat change'
    git -C "$root/origin" checkout -q story/us-160000-earlier; echo earlier > "$root/origin/earlier.txt"
    git -C "$root/origin" add earlier.txt; git -C "$root/origin" commit -q -m 'earlier story'
  else
    for b in unified_production release_qa; do git -C "$root/origin" branch "$b"; done
    git -C "$root/origin" checkout -q release_qa; echo qa > "$root/origin/qa.txt"
    git -C "$root/origin" add qa.txt; git -C "$root/origin" commit -q -m 'qa change'
    for e in uat preprod; do git -C "$root/origin" branch "release_$e" unified_production; git -C "$root/origin" branch "unified_$e" unified_production; done
    git -C "$root/origin" branch unified_qa unified_production
  fi
  git -C "$root/origin" checkout -q main
  git clone -q "$root/origin" "$SR" 2>/dev/null
  git -C "$SR" config user.email t@example.com; git -C "$SR" config user.name t; git -C "$SR" config commit.gpgsign false
}
# cut_from <source> <work branch>: what S2 does after the card answer: fetch the chosen source, cut from its latest commit.
cut_from() {
  git -C "$SR" fetch -q origin
  git -C "$SR" checkout -q -b "$2" "origin/$1"
  SRC_TIP="$(git -C "$SR" rev-parse "origin/$1")"
  CUT_BASE="$(git -C "$SR" rev-parse HEAD)"
  mkdir -p "$SR/docs/designs/164772"
  cat > "$SR/docs/designs/164772/approved.md" <<'DESIGN_EOF'
Change summary (v0.1, 28 Dec 2026): fixture approved design.

| Field | Value |
|---|---|
| Title | Fixture story (US 164772) |
| Story | 164772 (User Story, Active, rev 1) |
| Codebase | frac-pro-ops @ `abc1234` (`origin/unified_production`, committed 28 Dec 2026, pin_reason: default) |
| Section packs | backend-service |
| Judge verdict | PASS (round 1, 28 Dec 2026) |
| Status | Approved, **v0.1** |

## Delta summary
- frac-pro-ops: fixture approved design. Initial draft (v0.1).

## 1. Goals / Non-goals
## 2. Current state (with evidence)
See `App.java` L10-20.
## 3. Architectural boundary
Not applicable.
## 4. Detailed design
## 5. Component-by-component change list
## 6. Testing, rollout & backward compatibility
## 7. Effort estimate proposal (AI-assisted, not an ADO estimate)
Proposal only, not an ADO estimate. Assumes linqx-dev-loop AI execution.
## Open questions
None.
DESIGN_EOF
  echo change > "$SR/change.txt"; git -C "$SR" add change.txt docs/designs/164772/approved.md; git -C "$SR" commit -q -m 'AB#164772 change'
  WORK="$2"
}
write_branch_progress() { # write_branch_progress <repo> <source> <work>
  mkdir -p "$SL/pass-1"
  cat > "$SL/progress.md" <<X
# linqx-dev-loop progress
WORK_ITEM: 164772
REPO: $1
BRANCH: $3
BASE_BRANCH: $2
BASE: $CUT_BASE
STARTED: 2026-12-22T14:00+05:30

STATE: RUNNING | pass: 0
STATE: PAUSED | pass: 0 | waiting_on: branch | question: Use source $2 and branch $3?
STATE: RUNNING | pass: 0
STATE: RUNNING | pass: 1
PASS 1: ${CUT_BASE:0:7}..abc1234 | validation: PASS | judge: YES | note: test
STATE: RUNNING | pass: 1
X
  printf '# Judge report\nOVERALL: YES\n' > "$SL/pass-1/judge-report.md"
  printf '# Validation report\nOVERALL: PASS\n' > "$SL/pass-1/validation-report.md"
  printf 'source: %s\nfeature: %s\n' "$2" "$3" > "$SL/branch-proposal.md"
}
check_path() { # check_path <label> <repo> <source> <work>
  local label="$1" repo="$2" src="$3" work="$4" rc out
  mk_src_repo "$repo"
  cut_from "$src" "$work"
  assert_eq "$label: feature branch cut from latest $src" "$SRC_TIP" "$CUT_BASE"
  assert_eq "$label: on the feature branch" "$work" "$(git -C "$SR" rev-parse --abbrev-ref HEAD)"
  write_branch_progress "$repo" "$src" "$work"
  rc=0; out="$(bash "$CHECK_PROGRESS" "$SL/progress.md" 2>&1)" || rc=$?
  assert_eq "$label: check-progress.sh exit 0" 0 "$rc"
  assert_contains "$label: progress OK" "$out" 'progress OK'
  assert_file_contains "$label: BASE_BRANCH is the exact chosen source" "$SL/progress.md" "BASE_BRANCH: $src"
  assert_file_contains "$label: BRANCH is the feature branch" "$SL/progress.md" "BRANCH: $work"
  rc=0
  if [ "$repo" = chat-ai ]; then
    out="$(cd "$SR" && bash "$PREFLIGHT" --work-item 164772 --repo chat-ai --source "$work" --base "$CUT_BASE" --loop-dir "$SL" --target-branch "$src" 2>&1)" || rc=$?
    assert_eq "$label: pr-preflight.sh exit 0" 0 "$rc"
    assert_contains "$label: PR target is the chosen base $src" "$out" "\"target\": \"$src\""
  else
    # Promotion per linqx-branching-strategy: preflight the feature branch itself, with the target supplied by the caller.
    before="$(git -C "$SR" rev-parse refs/remotes/origin/release_qa)"
    out="$(cd "$SR" && bash "$PREFLIGHT" --work-item 164772 --repo frac-pro-ops --source "$work" --base "$before" --loop-dir "$SL" --target-branch release_qa 2>&1)" || rc=$?
    assert_eq "$label: pr-preflight.sh exit 0" 0 "$rc"
    assert_contains "$label: PR source is the feature branch" "$out" "\"source\": \"$work\""
    assert_contains "$label: PR target is release_qa" "$out" '"target": "release_qa"'
    assert_eq "$label: remains on the feature branch" "$work" "$(git -C "$SR" rev-parse --abbrev-ref HEAD)"
    assert_eq "$label: remote release branch is unchanged" "$before" "$(git -C "$SR" ls-remote origin refs/heads/release_qa | cut -f1)"
  fi
  assert_eq "$label: preflight without --push pushes nothing" "" "$(git -C "$SR" branch -r --list 'origin/164772*' 'origin/story/*164772*')"
}

check_path "frac-pro-ops click unified_production" frac-pro-ops unified_production 164772-fix-sync
check_path "frac-pro-ops typed custom release_qa" frac-pro-ops release_qa 164772-fix-sync
check_path "chat-ai click xena-qa" chat-ai xena-qa story/us-164772-genie-fallback
check_path "chat-ai click xena-uat" chat-ai xena-uat story/us-164772-genie-fallback
check_path "chat-ai typed custom story/us-160000-earlier" chat-ai story/us-160000-earlier story/us-164772-genie-fallback

# A typed branch that doesn't exist must not be cut from.
mk_src_repo frac-pro-ops
git -C "$SR" fetch -q origin
rc=0; git -C "$SR" rev-parse --verify --quiet 'origin/no-such-branch^{commit}' >/dev/null || rc=$?
if [ "$rc" -ne 0 ]; then ok "typed branch that doesn't exist is detected"; else fail "typed branch that doesn't exist is detected"; fi
finish
