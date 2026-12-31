#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"

S="$SK/SKILL.md"
T="$SK/references/template.md"
O="$SK/references/output-files.md"
J="$SK/roles/design-judge.md"
D="$SK/roles/design-diagnoser.md"
B="$SK/roles/design-builder.md"

assert_file_contains "SKILL version 0.3.0" "$S" "version: 0.3.0"
assert_file_contains "SKILL immutable request.md" "$S" "request.md"
assert_file_contains "SKILL precedence rule" "$S" "Developer prompt narrows or overrides ADO"
assert_file_contains "SKILL Step 3c verification pass" "$S" "Step 3c"
assert_file_contains "SKILL checked patterns rule" "$S" "checked patterns:"
assert_file_contains "SKILL UI click handler trace" "$S" "html2canvas"
assert_file_contains "SKILL UAT pin rule" "$S" "pin_reason: uat-deployed"
assert_file_contains "SKILL 5-round cap" "$S" "round = 1..5"
assert_file_contains "SKILL conditional Diagnoser" "$S" "NEEDS_DIAGNOSIS: yes"
assert_file_contains "SKILL round 5 NEEDS_HUMAN" "$S" "STATUS: NEEDS_HUMAN"
assert_file_contains "SKILL Step 7 writes .linqx approved.md" "$S" ".linqx/design/<work-item>/approved.md"

assert_file_contains "Judge has Criterion #0" "$J" "Criterion #0"
assert_file_contains "Judge has REQ_FIDELITY" "$J" "REQ_FIDELITY"
assert_file_contains "Judge emits FAIL_IDS" "$J" "FAIL_IDS:"
assert_file_contains "Judge emits NEEDS_DIAGNOSIS" "$J" "NEEDS_DIAGNOSIS:"
assert_file_contains "Judge has verify or mark unverified" "$J" "unverified"

assert_file_contains "Diagnoser has ROOT_CAUSES" "$D" "ROOT_CAUSES:"
assert_file_contains "Diagnoser has FIX_PLAN" "$D" "FIX_PLAN:"
assert_file_contains "Builder has Step 3c" "$B" "Step 3c"

assert_file_contains "output-files documents GRAPH_DRIFT" "$O" "GRAPH_DRIFT:"
assert_file_contains "output-files documents UNREAD_ATTACHMENTS" "$O" "UNREAD_ATTACHMENTS:"
assert_file_contains "output-files documents round-N draft.md" "$O" "round-1/"

for h in "| Section packs |" "| Judge verdict |" "## 1. Goals" "## 2. Current state" "## 3. Architectural boundary" "## 4. Detailed design" "## 5. Component-by-component change list" "## 6. Testing" "## 7. Effort estimate proposal" "## Open questions"; do
  assert_file_contains "template has $h" "$T" "$h"
done
assert_file_contains "template splits AI implementation" "$T" "AI implementation (linqx-dev-loop)"
assert_file_contains "SKILL requires --touch-status on status writes" "$S" "--touch-status"
assert_file_contains "output-files documents --touch-status" "$O" "--touch-status"
assert_file_contains "template has ## Delta summary" "$T" "## Delta summary"
assert_file_contains "Builder populates ## Delta summary" "$B" "## Delta summary"
assert_file_contains "Judge checks ## Delta summary" "$J" "## Delta summary"
assert_file_contains "SKILL Step 7 publishes with publish-design.sh" "$S" "publish-design.sh <story-id>"
assert_file_contains "SKILL Step 7 names the docs/designs branch" "$S" "docs/designs/<story-id>/approved.md"
assert_file_contains "SKILL never commits design to feature branch" "$S" "Never commit the design doc to a feature branch"
assert_file_contains "SKILL asks before writing to ADO" "$S" "Ask the developer before writing to ADO"
assert_file_lacks "SKILL no longer copies approved.md onto the feature branch" "$S" "if already on the feature branch"
assert_file_lacks "output-files no longer copies approved.md onto the feature branch" "$O" "already on the work item's feature branch"
assert_file_contains "output-files documents publish-design.sh" "$O" "publish-design.sh"
finish
