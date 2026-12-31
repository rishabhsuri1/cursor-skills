#!/usr/bin/env bash
set -u
. "$(dirname "$0")/lib.sh"
run() { bash "$CHECK" "$@" >/dev/null 2>&1; echo $?; }

[ "$(run "$FIX/valid-draft.md")" = 0 ] && ok "valid draft passes" || fail "valid draft passes" "$(bash "$CHECK" "$FIX/valid-draft.md")"
[ "$(run --approved "$FIX/valid-approved.md")" = 0 ] && ok "approved doc with Judge PASS passes --approved" || fail "approved doc passes --approved" "$(bash "$CHECK" --approved "$FIX/valid-approved.md")"
[ "$(run --approved "$FIX/valid-draft.md")" = 1 ] && ok "draft fails --approved (Status not Approved)" || fail "draft fails --approved"
[ "$(run --approved "$FIX/approved-no-judge-pass.md")" = 1 ] && ok "approved doc without Judge PASS fails --approved" || fail "approved doc without Judge PASS fails --approved"
bash "$CHECK" --approved "$FIX/approved-no-judge-pass.md" | grep -q "Judge verdict row does not contain PASS" && ok "missing Judge PASS is named" || fail "missing Judge PASS is named"

[ "$(run "$FIX/missing-open-questions.md")" = 1 ] && ok "missing Open questions fails" || fail "missing Open questions fails"
bash "$CHECK" "$FIX/missing-open-questions.md" | grep -q "Open questions section missing" && ok "missing Open questions is named" || fail "missing Open questions is named"
[ "$(run "$FIX/missing-section-7.md")" = 1 ] && ok "missing section 7 fails" || fail "missing section 7 fails"
bash "$CHECK" "$FIX/missing-section-7.md" | grep -q "section 7 heading missing" && ok "missing section 7 is named" || fail "missing section 7 is named"
[ "$(run "$FIX/uncited-current-state.md")" = 1 ] && ok "uncited Current state fails" || fail "uncited Current state fails"
bash "$CHECK" "$FIX/uncited-current-state.md" | grep -q "no line citations" && ok "uncited Current state is named" || fail "uncited Current state is named"

[ "$(run "$FIX/bare-not-found.md")" = 1 ] && ok "bare 'not found' without checked patterns fails" || fail "bare 'not found' fails"
[ "$(run "$FIX/valid-not-found.md")" = 0 ] && ok "'not found (checked patterns: ...)' passes" || fail "'not found (checked patterns: ...)' passes" "$(bash "$CHECK" "$FIX/valid-not-found.md")"

[ "$(run --notes "$FIX/notes-clean.md" "$FIX/valid-draft.md")" = 0 ] && ok "--notes clean passes" || fail "--notes clean passes"
[ "$(run --notes "$FIX/notes-drift.md" "$FIX/valid-draft.md")" = 1 ] && ok "--notes with GRAPH_DRIFT & UNREAD_ATTACHMENTS fails when omitted from Open questions" || fail "--notes drift fails when omitted"
[ "$(run --notes "$FIX/notes-drift.md" "$FIX/valid-with-drift-openq.md")" = 0 ] && ok "--notes with GRAPH_DRIFT & UNREAD_ATTACHMENTS passes when reflected in Open questions" || fail "--notes drift passes when reflected" "$(bash "$CHECK" --notes "$FIX/notes-drift.md" "$FIX/valid-with-drift-openq.md")"

[ "$(run)" = 2 ] && ok "no argument is a usage error (exit 2)" || fail "no argument is a usage error (exit 2)"
[ "$(run "$FIX/does-not-exist.md")" = 2 ] && ok "missing file is exit 2" || fail "missing file is exit 2"
[ "$(run --notes "$FIX/does-not-exist.md" "$FIX/valid-draft.md")" = 2 ] && ok "missing notes file is exit 2" || fail "missing notes file is exit 2"
# v0.2.1: ## Delta summary
[ "$(run "$FIX/missing-delta-summary.md")" = 1 ] && ok "missing Delta summary fails" || fail "missing Delta summary fails"
bash "$CHECK" "$FIX/missing-delta-summary.md" | grep -q "Delta summary section missing" && ok "missing Delta summary is named" || fail "missing Delta summary is named"
[ "$(run "$FIX/empty-delta-summary.md")" = 1 ] && ok "empty Delta summary fails" || fail "empty Delta summary fails"
bash "$CHECK" "$FIX/empty-delta-summary.md" | grep -q "Delta summary is empty" && ok "empty Delta summary is named" || fail "empty Delta summary is named"
[ "$(run "$FIX/misplaced-delta-summary.md")" = 1 ] && ok "Delta summary after section 1 fails" || fail "Delta summary after section 1 fails"
bash "$CHECK" "$FIX/misplaced-delta-summary.md" | grep -q "must appear before section 1" && ok "misplaced Delta summary is named" || fail "misplaced Delta summary is named"
bash "$CHECK" "$FIX/valid-draft.md" | grep -q "OK:   ## Delta summary is non-empty" && ok "valid draft reports non-empty Delta summary" || fail "valid draft reports non-empty Delta summary"
[ "$(run --approved "$FIX/valid-approved.md")" = 0 ] && ok "approved doc with Delta summary passes --approved" || fail "approved doc with Delta summary passes --approved"

# v0.2.1: --touch-status refreshes UPDATED:
TS_DIR="$(mktemp -d)"
ST="$TS_DIR/status.md"
printf 'WORK_ITEM: 149971\nSTATUS: IN_REVIEW\nUPDATED: 2026-12-28T13:10:00+0530\nAPPROVED_BY: none\n' > "$ST"
bash "$CHECK" --touch-status "$ST" >/dev/null 2>&1; rc=$?
[ "$rc" = 0 ] && ok "--touch-status exits 0" || fail "--touch-status exits 0" "exit $rc"
grep -q '^UPDATED: 2026-12-28T13:10:00+0530$' "$ST" && fail "--touch-status replaces stale UPDATED" || ok "--touch-status replaces stale UPDATED"
grep -qE '^UPDATED: [0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}[+-][0-9]{4}$' "$ST" && ok "UPDATED is ISO-8601 with timezone" || fail "UPDATED is ISO-8601 with timezone" "$(grep '^UPDATED:' "$ST")"
[ "$(grep -c '^UPDATED:' "$ST")" = 1 ] && ok "exactly one UPDATED line" || fail "exactly one UPDATED line"
grep -q '^WORK_ITEM: 149971$' "$ST" && grep -q '^APPROVED_BY: none$' "$ST" && ok "--touch-status leaves other status lines intact" || fail "--touch-status leaves other status lines intact"
[ "$(grep -c '' "$ST")" = 4 ] && ok "--touch-status keeps line count" || fail "--touch-status keeps line count"
ls -a "$TS_DIR" | grep -q 'status-touch' && fail "--touch-status leaves no temp file" || ok "--touch-status leaves no temp file"
printf 'WORK_ITEM: 1\nSTATUS: DRAFT\n' > "$ST"
bash "$CHECK" --touch-status "$ST" >/dev/null 2>&1 && grep -qE '^UPDATED: ' "$ST" && ok "--touch-status adds missing UPDATED line" || fail "--touch-status adds missing UPDATED line"
bash "$CHECK" --touch-status "$TS_DIR/nope.md" >/dev/null 2>&1; rc=$?
[ "$rc" = 2 ] && ok "--touch-status missing file is exit 2" || fail "--touch-status missing file is exit 2" "exit $rc"
bash "$CHECK" --touch-status >/dev/null 2>&1; rc=$?
[ "$rc" = 2 ] && ok "--touch-status without path is exit 2" || fail "--touch-status without path is exit 2" "exit $rc"
bash "$CHECK" --touch-status "$ST" "$FIX/valid-draft.md" >/dev/null 2>&1; rc=$?
[ "$rc" = 2 ] && ok "--touch-status combined with design file is exit 2" || fail "--touch-status combined with design file is exit 2" "exit $rc"
rm -rf "$TS_DIR"

# v0.4.0: EXTERNAL_API_BLOCKERS in notes.md and BLOCKER: gating in --approved
EXT_DIR="$(mktemp -d)"
cat > "$EXT_DIR/notes-ext.md" <<'EOF_EXTN'
GRAPH_DRIFT: none
UNREAD_ATTACHMENTS: none
EXTERNAL_API_BLOCKERS: HubSpot API details marked "Yet to provide"
PIN_REASON: default
EOF_EXTN

# Draft without BLOCKER: in Open questions fails when notes has EXTERNAL_API_BLOCKERS
assert_exit "notes EXTERNAL_API_BLOCKERS missing from Open questions fails" 1 "$CHECK" --notes "$EXT_DIR/notes-ext.md" "$FIX/valid-draft.md"

# Draft with BLOCKER: in Open questions passes draft check, but FAILS --approved
sed 's/^1\. None\./1. BLOCKER: HubSpot API details and OAuth scopes marked "Yet to provide"./' "$FIX/valid-draft.md" > "$EXT_DIR/draft-with-blocker.md"
assert_exit "draft with BLOCKER: in Open questions passes --notes check" 0 "$CHECK" --notes "$EXT_DIR/notes-ext.md" "$EXT_DIR/draft-with-blocker.md"

sed 's/^1\. None\./1. BLOCKER: HubSpot API details and OAuth scopes marked "Yet to provide"./' "$FIX/valid-approved.md" > "$EXT_DIR/approved-with-blocker.md"
assert_exit "--approved fails when Open questions has unresolved BLOCKER:" 1 "$CHECK" --approved "$EXT_DIR/approved-with-blocker.md"
assert_exit "--approved --notes fails when notes has EXTERNAL_API_BLOCKERS" 1 "$CHECK" --approved --notes "$EXT_DIR/notes-ext.md" "$EXT_DIR/approved-with-blocker.md"

sed 's/^1\. None\./1. BLOCKER (RESOLVED): HubSpot API details and verified scopes added in Section 4./' "$FIX/valid-approved.md" > "$EXT_DIR/approved-resolved-blocker.md"
assert_exit "--approved passes when BLOCKER is marked RESOLVED and notes is clean" 0 "$CHECK" --approved --notes "$FIX/notes-clean.md" "$EXT_DIR/approved-resolved-blocker.md"

rm -rf "$EXT_DIR"

finish
