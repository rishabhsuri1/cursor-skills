#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
S="$SK/SKILL.md"
# Step 1: read-only ADO intake
assert_file_contains "ADO intake is read-only" "$S" "ADO intake (read-only)"
assert_file_contains "ADO MCP named" "$S" "user-ado"
assert_file_contains "pasted story fallback" "$S" "pasted story text"
assert_file_contains "AC numbering" "$S" "AC1..ACn"
assert_file_contains "comments override description" "$S" "later comments override the description"
assert_file_contains "provided draft is refined" "$S" "refine / enhance it"
# Step 2: pinned branch
for b in unified_production xena-qa; do assert_file_contains "default branch $b" "$S" "$b"; done
assert_file_contains "read-only git show" "$S" "git show <sha>:<path>"
# Step 3: read-only architecture graph lookup, then line-cited source verification
graph_line="$(grep -n 'Architecture graph (read-only)' "$S" | head -n1 | cut -d: -f1)"
code_line="$(grep -n '3b. Codebase inspection' "$S" | head -n1 | cut -d: -f1)"
if [ -n "$graph_line" ] && [ -n "$code_line" ] && [ "$graph_line" -lt "$code_line" ]; then ok "graph lookup comes before codebase inspection"; else fail "graph lookup comes before codebase inspection" "graph=$graph_line code=$code_line"; fi
for g in 'graph/_modules.yaml' 'graph/_shared.yaml' 'graph/<module>.yaml'; do assert_file_contains "graph step names $g" "$S" "$g"; done
assert_file_contains "graph consultation is read-only" "$S" "never create, edit, move or delete anything under \`graph/\`"
assert_file_contains "graph maps endpoints" "$S" "API endpoints"
assert_file_contains "graph maps Kafka topics" "$S" "Kafka topics"
assert_file_contains "graph maps MongoDB collections" "$S" "MongoDB collections"
assert_file_contains "graph maps cross-module edges" "$S" "cross-module callers and edges"
assert_file_contains "verify against source line-by-line" "$S" "line-by-line against the actual source files"
assert_file_contains "record graph files in notes.md" "$S" "list the graph files consulted"
assert_file_contains "note when graph/ absent" "$S" "\`graph/\` is not present on the pinned branch"
assert_file_contains "flag graph drift" "$S" "drift between \`graph/\` and the source"
assert_file_contains "line citation rule" "$S" "cites \`path\` + line(s)"
assert_file_contains "not found rule" "$S" "\"not found\""
assert_file_contains "covers Angular 9.1 UI" "$S" "Angular 9.1 UI"
assert_file_contains "covers chat-ai / MCP" "$S" "chat-ai / MCP"
# Step 4
assert_file_contains "delegates diagrams to c4-architecture" "$S" "c4-architecture"
assert_file_lacks "no copied C4 syntax block" "$S" "C4Container"
# Step 5
assert_file_contains "draft path" "$S" ".linqx/design/<work-item>/design-v0.1.md"
assert_file_contains "status DRAFT" "$S" "STATUS: DRAFT"
assert_file_contains "effort proposal section" "$S" "Effort estimate proposal"
assert_file_contains "effort is optimistic AI-assisted" "$S" "very optimistic and AI-assisted"
assert_file_contains "effort not an ADO estimate" "$S" "not an ADO estimate"
assert_file_contains "effort splits AI vs human" "$S" "human review, verification, QA and PR merge"
# Clarify before drafting (brainstorming steps)
assert_file_contains "clarify step present" "$S" "### 4a. Clarify before drafting"
assert_file_contains "references brainstorming Understanding the idea" "$S" "**\"Understanding the idea\"**"
assert_file_contains "references brainstorming Exploring approaches" "$S" "**\"Exploring approaches\"**"
assert_file_contains "one clarifying question at a time" "$S" "one clarifying question at a time"
assert_file_contains "2-3 approaches with trade-offs" "$S" "2–3 approaches with trade-offs and a recommendation"
cl_line="$(grep -n '^### 4a. Clarify before drafting' "$S" | head -n1 | cut -d: -f1)"
draft_h="$(grep -n '^### 5. Write the draft' "$S" | head -n1 | cut -d: -f1)"
if [ -n "$cl_line" ] && [ -n "$draft_h" ] && [ "$cl_line" -lt "$draft_h" ]; then ok "clarify step comes before drafting"; else fail "clarify step comes before drafting" "clarify=$cl_line draft=$draft_h"; fi
cl_block="$(awk '/^### 4a\. /{f=1} /^### 5\. /{f=0} f' "$S")"
case "$cl_block" in *"do **not** write to "*) ok "clarify step: do not write to docs/superpowers/specs" ;; *) fail "clarify step: do not write to docs/superpowers/specs" ;; esac
case "$cl_block" in *docs/superpowers/specs/*) ok "clarify step names docs/superpowers/specs/" ;; *) fail "clarify step names docs/superpowers/specs/" ;; esac
case "$cl_block" in *"do **not** transition to **writing-plans**"*) ok "clarify step: do not transition to writing-plans" ;; *) fail "clarify step: do not transition to writing-plans" ;; esac
case "$cl_block" in *"docs/designs/<work-item>/approved.md"*"linqx-dev-loop"*) ok "clarify step keeps the linqx-design-doc -> linqx-dev-loop path" ;; *) fail "clarify step keeps the linqx-design-doc -> linqx-dev-loop path" ;; esac
# Spec Review
assert_file_contains "spec review references brainstorming's spec-document-reviewer-prompt.md" "$S" "spec-document-reviewer-prompt.md"
if grep -qF "spec-document-reviewer-prompt.md" "$S" && grep -qF "Understanding the idea" "$S" && grep -qF "Exploring approaches" "$S"; then ok "brainstorming clarify steps referenced alongside spec-document-reviewer-prompt.md"; else fail "brainstorming clarify steps referenced alongside spec-document-reviewer-prompt.md"; fi
assert_file_contains "spec review names the brainstorming skill" "$S" "Superpowers' **brainstorming** skill"
sr_line="$(grep -n 'Spec Review (before human review)' "$S" | head -n1 | cut -d: -f1)"
draft_line="$(grep -n 'check-design.sh .linqx/design/<work-item>/design-v0.1.md' "$S" | head -n1 | cut -d: -f1)"
present_line="$(grep -n 'Present the draft to the developer for review' "$S" | head -n1 | cut -d: -f1)"
if [ -n "$sr_line" ] && [ -n "$draft_line" ] && [ -n "$present_line" ] && [ "$draft_line" -lt "$sr_line" ] && [ "$sr_line" -lt "$present_line" ]; then ok "spec review sits after drafting and before presenting for review"; else fail "spec review sits after drafting and before presenting for review" "draft=$draft_line review=$sr_line present=$present_line"; fi
assert_file_contains "spec review fixes real issues inline" "$S" "Fix any real issues it finds inline"
assert_file_contains "only the spec-reviewer prompt is used" "$S" "Use **only** the spec-reviewer prompt from brainstorming"
assert_file_contains "does not run brainstorming's full workflow" "$S" "Do **not** run brainstorming's full workflow"
assert_file_contains "does not write to docs/superpowers/specs/" "$S" 'do **not** write to `docs/superpowers/specs/`'
assert_file_contains "does not transition to writing-plans" "$S" "do **not** transition to **writing-plans**"
assert_file_lacks "no instruction to invoke writing-plans" "$S" "invoke writing-plans"
assert_file_lacks "spec reviewer rubric not copied" "$S" "Unrequested features, over-engineering"
assert_file_contains "revisions also get the spec review" "$S" "Run the Spec Review from step 5 on the new version"
# Step 6
assert_file_contains "revisions v0.2" "$S" "design-v0.2.md"
assert_file_contains "never modify earlier versions" "$S" "Never modify or delete earlier version files"
# Step 7
assert_file_contains "explicit approval in chat" "$S" "explicit approval in chat"
assert_file_contains "developer or tech lead approves" "$S" "developer running Cursor or the tech lead"
assert_file_contains "agent never self-approves" "$S" "The agent never approves its own design"
assert_file_contains "approved status format" "$S" "STATUS: APPROVED | version: vX.Y | approved_by"
assert_file_contains "approved handoff path" "$S" "docs/designs/<work-item>/approved.md"
assert_file_contains "archive prior approved version" "$S" "approved-v<old>.md"
assert_file_contains "ADO save is opt-in" "$S" "opt-in"
assert_file_contains "handoff to linqx-dev-loop" "$S" "linqx-dev-loop"
# Guardrails
assert_file_contains "no ADO writes" "$S" "No ADO writes"
assert_file_contains "no commits until sign-off" "$S" "No git commits, pushes"
assert_file_contains "no Teams/email" "$S" "No Teams messages or emails"
# References
O="$SK/references/output-files.md"
assert_file_contains "output-files: drafts path" "$O" ".linqx/design/<work-item>/"
assert_file_contains "output-files: approved path" "$O" "docs/designs/<work-item>/approved.md"
T="$SK/references/template.md"
for h in "## 1. Goals / Non-goals" "## 2. Current state (with evidence)" "## 3. Architectural boundary" "## 4. Detailed design" "## 5. Component-by-component change list" "## 6. Testing, rollout" "## 7. Effort estimate proposal (AI-assisted, not an ADO estimate)" "## Open questions"; do
  assert_file_contains "template has $h" "$T" "$h"
done
assert_file_contains "template splits AI implementation" "$T" "AI implementation (linqx-dev-loop)"
finish
