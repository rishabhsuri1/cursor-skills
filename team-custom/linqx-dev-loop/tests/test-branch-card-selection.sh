#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
# Source-branch card (linqx-branching-strategy 0.6a and linqx-dev-loop S2 BRANCH):
# a. both skills ask for the source/base branch with Cursor's interactive question card (AskQuestion, plain-text fallback)
#    with a clickable default (frac-pro-ops: unified_production; chat-ai: xena-qa and xena-uat) plus a free-text custom branch input,
#    and no longer forbid cutting from a branch the developer chose;
# b. the click-default and type-custom-branch paths work through the loop's branch cut, progress file (check-progress.sh) and pr-preflight.sh.
BS="$PLUGIN_ROOT/../linqx-branching-strategy/skills/linqx-branching-strategy/SKILL.md"
DL="$SK/SKILL.md"

# ---- a. skill text ----
assert_file_exists "linqx-branching-strategy SKILL.md exists" "$BS"
for f in "$BS" "$DL"; do
  n="$(basename "$(dirname "$f")")"
  assert_file_contains "$n: uses the AskQuestion card" "$f" 'AskQuestion'
  assert_file_contains "$n: mentions the interactive question card" "$f" 'interactive question card'
  assert_file_contains "$n: plain-text fallback" "$f" 'plain-text'
  assert_file_contains "$n: frac-pro-ops clickable unified_production" "$f" 'unified_production'
  assert_file_contains "$n: free-text custom branch input" "$f" 'free-text custom branch'
  assert_file_contains "$n: chat-ai clickable xena-qa" "$f" 'xena-qa'
  assert_file_contains "$n: chat-ai clickable xena-uat" "$f" 'xena-uat'
  assert_file_lacks "$n: no 'xena-ut' misspelling" "$f" 'xena-ut`'
  assert_file_lacks "$n: no hard ban on cutting from release_*/unified_*" "$f" 'Never cut from a `release_*`'
done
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
assert_contains "branching-strategy 1.2: developer-chosen custom branch allowed" "$s12" 'custom branch the developer explicitly picks'
chat="$(sed -n '/^## chat-ai/,$p' "$BS")"
assert_contains "branching-strategy chat-ai section: card" "$chat" 'card in 0.6a'
assert_contains "branching-strategy chat-ai section: xena-uat" "$chat" 'xena-uat'
assert_file_contains "branching-strategy: guardrail kept (no direct unified_* commits)" "$BS" 'never commit or push directly to any `unified_*` branch'
assert_file_contains "branching-strategy: guardrail kept (no force-push)" "$BS" 'never force-push'
assert_file_contains "branching-strategy 1.4.0 in frontmatter" "$BS" 'version: 1.4.0'
assert_file_contains "branching-strategy plugin.json 1.4.0" "$PLUGIN_ROOT/../linqx-branching-strategy/.cursor-plugin/plugin.json" '"version": "1.4.0"'
# ---- a2. branching-strategy 1.4.0: four mandatory confirmations removed, kept prompts and guardrails stay ----
assert_file_lacks "BS 1.4.0: no guardrail 'only after the user confirms'" "$BS" 'only after the user confirms'
assert_file_lacks "BS 1.4.0: 1.4 no longer confirms base and name before creating" "$BS" 'Confirm the chosen base and the name'
assert_file_lacks "BS 1.4.0: 6.4 no longer creates the PR only after confirmation" "$BS" 'create it only after they confirm'
assert_file_lacks "BS 1.4.0: old section 7 confirmation list gone" "$BS" 'Ask the user before each of these'
assert_file_lacks "BS 1.4.0: 0.2 no longer re-confirms the base before pulling" "$BS" 'confirm it with the developer before pulling'
assert_file_contains "BS 1.4.0: 1.4 creates the branch without re-confirming" "$BS" 'without asking the user to confirm the base or the name again'
assert_file_contains "BS 1.4.0: 1.4 pushes the feature branch without confirmation" "$BS" 'push the feature branch without asking for a separate confirmation'
assert_file_contains "BS 1.4.0: 2.1 merges into release_qa without confirmation" "$BS" '**into `release_qa`** without asking for a separate confirmation'
assert_file_contains "BS 1.4.0: 6.4 creates the PR without confirming its details" "$BS" 'without asking the user to confirm the title, source, target or description first'
s7="$(sed -n '/^## 7\./,/^## chat-ai/p' "$BS")"
assert_contains "BS 1.4.0: section 7 lists the card as the always-asked question" "$s7" 'source-branch card (0.6a, always)'
assert_contains "BS 1.4.0: section 7 keeps the conditional target-environment question (0.2)" "$s7" '(0.2, conditional)'
assert_contains "BS 1.4.0: section 7 keeps the conditional others'-code conflict question (2.2)" "$s7" '(2.2, conditional)'
assert_contains "BS 1.4.0: section 7 keeps the chat-ai tech-lead confirmation" "$s7" 'chat-ai, still confirm merge and PR targets with the tech lead'
assert_file_contains "BS 1.4.0: 0.6a source-branch card kept" "$BS" '0.6a. **Ask for the source/base branch with a card; never cut silently.**'
assert_file_contains "BS 1.4.0: 0.2 conditional target-environment question kept" "$BS" 'Ask the developer which target environment the work is for'
assert_file_contains "BS 1.4.0: 2.2 conditional others'-code conflict question kept" "$BS" "if a conflict touches someone else's work, ask its owner or the tech lead"
assert_contains "BS 1.4.0: chat-ai merge/PR target confirmation kept" "$chat" 'confirm merge and PR targets with the tech lead'
guard="$(grep '^\*\*Guardrails:\*\*' "$BS")"
assert_contains "BS 1.4.0: guardrail kept (no PR approval/completion into unified_*)" "$guard" 'never approve, complete or merge PRs into `unified_*` yourself'
assert_contains "BS 1.4.0: guardrail kept (no ADO service hook changes)" "$guard" 'never create, change or delete ADO service hooks'
assert_file_contains "BS 1.4.0: 6.4 keeps no approve/complete/merge of PRs into unified_*" "$BS" "Don't approve, complete or merge PRs into \`unified_*\` yourself."

s2="$(grep -F 'S2 BRANCH`:' "$DL")"
assert_contains "dev-loop S2: AskQuestion card" "$s2" 'AskQuestion'
assert_contains "dev-loop S2: never cut silently" "$s2" 'never cutting silently'
assert_contains "dev-loop S2: unified_production" "$s2" 'unified_production'
assert_contains "dev-loop S2: xena-qa" "$s2" 'xena-qa'
assert_contains "dev-loop S2: xena-uat" "$s2" 'xena-uat'
assert_contains "dev-loop S2: free-text custom branch" "$s2" 'free-text custom branch'
assert_contains "dev-loop S2: keeps branch-proposal.md" "$s2" 'branch-proposal.md'
assert_contains "dev-loop S2: keeps W1 WAIT role branch" "$s2" 'role `branch`'
assert_contains "dev-loop S2: sets BRANCH and BASE_BRANCH to chosen values" "$s2" 'set `BRANCH` and `BASE_BRANCH` to the exact chosen values'
# ---- a3. linqx-dev-loop delegates branching to linqx-branching-strategy 1.4.0 (single source of truth) ----
assert_contains "dev-loop S2: delegates to linqx-branching-strategy sections 0-1" "$s2" 'follow **linqx-branching-strategy** sections 0–1'
assert_contains "dev-loop S2: waits only for the 0.6a card" "$s2" 'only for this card'
assert_contains "dev-loop S2: never a separate branch-name confirmation" "$s2" 'never a branch-name confirmation'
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
  echo change > "$SR/change.txt"; git -C "$SR" add change.txt; git -C "$SR" commit -q -m 'AB#164772 change'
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
    out="$(cd "$SR" && bash "$PREFLIGHT" --work-item 164772 --repo chat-ai --source "$work" --base "$CUT_BASE" --loop-dir "$SL" --base-branch "$src" 2>&1)" || rc=$?
    assert_eq "$label: pr-preflight.sh exit 0" 0 "$rc"
    assert_contains "$label: PR target is the chosen base $src" "$out" "\"target\": \"$src\""
  else
    # Promotion (per linqx-branching-strategy, no confirmation asked): merge the feature branch into release_qa, then preflight release_qa -> unified_qa.
    git -C "$SR" branch -f release_qa origin/release_qa
    git -C "$SR" checkout -q release_qa
    git -C "$SR" merge -q --no-edit "$work" >/dev/null 2>&1
    git -C "$SR" checkout -q "$work"
    out="$(cd "$SR" && bash "$PREFLIGHT" --work-item 164772 --repo frac-pro-ops --source release_qa --base "$(git -C "$SR" rev-parse origin/unified_qa)" --loop-dir "$SL" --target-env qa 2>&1)" || rc=$?
    assert_eq "$label: pr-preflight.sh exit 0" 0 "$rc"
    assert_contains "$label: PR target is unified_qa" "$out" '"target": "unified_qa"'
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
