#!/usr/bin/env bash
# check-design.sh - deterministic structure and citation check for linqx-design-doc (v0.4.0).
# Usage: check-design.sh [--approved] [--notes <notes.md>] <design.md>
#        check-design.sh --touch-status <status.md>   (refresh UPDATED: to the current ISO-8601 time)
# Exit codes: 0 PASS, 1 FAIL, 2 usage/missing file.
# Bash 3.2 compatible (macOS default bash + Linux bash).
set -u

approved=0
notes_file=""
touch_status=""
file=""

usage() { echo "Usage: check-design.sh [--approved] [--notes <notes.md>] <design.md> | check-design.sh --touch-status <status.md>"; }

while [ $# -gt 0 ]; do
  case "$1" in
    --approved) approved=1; shift ;;
    --notes)
      notes_file="${2:-}"
      [ -n "$notes_file" ] || { usage >&2; exit 2; }
      shift 2
      ;;
    --touch-status)
      touch_status="${2:-}"
      [ -n "$touch_status" ] || { usage >&2; exit 2; }
      shift 2
      ;;
    -h|--help) usage; exit 0 ;;
    *)
      if [ -z "$file" ]; then
        file="$1"; shift
      else
        echo "Unexpected argument: $1" >&2; exit 2
      fi
      ;;
  esac
done

# --touch-status mode: atomically rewrite the UPDATED: line of status.md with the current time.
# Run it after EVERY status.md write (init, every Judge round, Diagnoser invocation, promotion, approval).
if [ -n "$touch_status" ]; then
  if [ -n "$file" ] || [ -n "$notes_file" ] || [ "$approved" -eq 1 ]; then
    echo "--touch-status cannot be combined with a design file, --notes, or --approved" >&2; exit 2
  fi
  [ -f "$touch_status" ] || { echo "Status file not found: $touch_status" >&2; exit 2; }
  now="$(date '+%Y-%m-%dT%H:%M:%S%z')"
  st_dir="$(dirname "$touch_status")"
  st_tmp="$(mktemp "$st_dir/.status-touch.XXXXXX")" || { echo "Cannot create temp file in $st_dir" >&2; exit 2; }
  if grep -qE '^UPDATED:' "$touch_status"; then
    awk -v now="$now" '/^UPDATED:/ { print "UPDATED: " now; next } { print }' "$touch_status" > "$st_tmp" || { rm -f "$st_tmp"; exit 2; }
  else
    { cat "$touch_status"; printf 'UPDATED: %s\n' "$now"; } > "$st_tmp" || { rm -f "$st_tmp"; exit 2; }
  fi
  mv -f "$st_tmp" "$touch_status" || { rm -f "$st_tmp"; echo "Cannot update $touch_status" >&2; exit 2; }
  echo "UPDATED: $now"
  exit 0
fi

[ -n "$file" ] && [ -f "$file" ] || { usage >&2; exit 2; }
if [ -n "$notes_file" ] && [ ! -f "$notes_file" ]; then
  echo "Notes file not found: $notes_file" >&2
  exit 2
fi

fails=0
bad() { echo "FAIL: $1"; fails=$((fails + 1)); }
pass() { echo "OK:   $1"; }

# Metadata rows.
for field in "Title" "Story" "Codebase" "Section packs" "Judge verdict" "Status"; do
  if grep -qE "^\|[[:space:]]*${field}[[:space:]]*\|[[:space:]]*[^[:space:]|]" "$file"; then
    pass "metadata: $field"
  else
    bad "metadata row missing or empty: $field"
  fi
done

# Required top-level sections 1..7 in order.
prev=0
for n in 1 2 3 4 5 6 7; do
  line="$(grep -nE "^## ${n}\. " "$file" | head -n 1 | cut -d: -f1)"
  if [ -z "$line" ]; then bad "section $n heading missing (^## $n. ...)"; continue; fi
  if [ "$line" -lt "$prev" ]; then bad "section $n is out of order"; else pass "section $n present"; fi
  prev="$line"
done

for pair in "1:Goals" "2:Current state" "4:Detailed design" "5:Component-by-component change list" "6:Testing" "7:Effort estimate proposal"; do
  n="${pair%%:*}"; t="${pair#*:}"
  if grep -qE "^## ${n}\. .*${t}" "$file"; then :; else bad "section $n heading should name '$t'"; fi
done

if grep -qE "^## Open questions" "$file"; then pass "Open questions present"; else bad "Open questions section missing (^## Open questions)"; fi

# ## Delta summary: present, before section 1, and non-empty.
delta_line="$(grep -nE '^## Delta summary[[:space:]]*$' "$file" | head -n 1 | cut -d: -f1)"
sec1_line="$(grep -nE '^## 1\. ' "$file" | head -n 1 | cut -d: -f1)"
if [ -z "$delta_line" ]; then
  bad "## Delta summary section missing"
else
  if [ -n "$sec1_line" ] && [ "$delta_line" -gt "$sec1_line" ]; then
    bad "## Delta summary must appear before section 1 (top of doc)"
  else
    pass "## Delta summary present before section 1"
  fi
  delta_body="$(awk 'NR <= d { next } /^#{1,2} / { exit } { print }' d="$delta_line" "$file" | grep -vE '^[[:space:]]*$' || true)"
  if [ -n "$delta_body" ]; then pass "## Delta summary is non-empty"; else bad "## Delta summary is empty"; fi
fi

# Line citations in section 2 (Current state).
sec2="$(awk '/^## 2\. /{f=1;next} /^## /{f=0} f' "$file")"
if [ -n "$sec2" ]; then
  if printf '%s\n' "$sec2" | grep -qE '(^|[^A-Za-z0-9])L[0-9]+|[A-Za-z0-9_-]\.[A-Za-z]+:[0-9]+'; then
    pass "section 2 cites source lines"
  elif printf '%s\n' "$sec2" | grep -qi 'not found'; then
    pass "section 2 has no citations but records 'not found'"
  else
    bad "section 2 (Current state) has no line citations (e.g. 'Foo.java' L41-47) and no 'not found'"
  fi
else
  bad "section 2 (Current state) is empty"
fi

# Every "not found" claim must include "checked patterns:" (case-insensitive).
bad_nf=""
nf_matches="$(grep -in 'not found' "$file" || true)"
if [ -n "$nf_matches" ]; then
  while IFS= read -r nf_line || [ -n "$nf_line" ]; do
    [ -n "$nf_line" ] || continue
    if printf '%s\n' "$nf_line" | grep -qi 'checked patterns:'; then
      :
    else
      bad_nf="$nf_line"
      break
    fi
  done <<EOF_NF
$nf_matches
EOF_NF
fi
if [ -n "$bad_nf" ]; then
  bad "'not found' claim must include '(checked patterns: ...)' — got: $bad_nf"
else
  pass "'not found' claims include checked patterns (or none present)"
fi

# Section 7 wording.
sec7="$(awk '/^## 7\. /{f=1;next} /^## /{f=0} f' "$file")"
if printf '%s\n' "$sec7" | grep -qi 'not an ADO estimate'; then pass "section 7 says 'not an ADO estimate'"; else bad "section 7 must say 'not an ADO estimate'"; fi
if printf '%s\n' "$sec7" | grep -q 'linqx-dev-loop'; then pass "section 7 assumes linqx-dev-loop"; else bad "section 7 must state it assumes linqx-dev-loop AI execution"; fi

# Optional --notes check: GRAPH_DRIFT and UNREAD_ATTACHMENTS markers must be reflected in ## Open questions.
if [ -n "$notes_file" ]; then
  open_q="$(awk '/^## Open questions/{f=1;next} /^## /{f=0} f' "$file")"

  gd_val="$(grep -E '^GRAPH_DRIFT:' "$notes_file" | head -n 1 | sed 's/^GRAPH_DRIFT:[[:space:]]*//; s/[[:space:]]*$//')"
  gd_low="$(printf '%s' "$gd_val" | tr '[:upper:]' '[:lower:]')"
  if [ -n "$gd_low" ] && [ "$gd_low" != "none" ]; then
    if printf '%s\n' "$open_q" | grep -qiE 'graph[[:space:]-]*drift|architecture[[:space:]]+graph'; then
      pass "notes GRAPH_DRIFT reflected in Open questions"
    else
      bad "notes.md reports GRAPH_DRIFT ($gd_val) but ## Open questions does not mention graph drift"
    fi
  else
    pass "notes GRAPH_DRIFT: none (or absent)"
  fi

  ua_val="$(grep -E '^UNREAD_ATTACHMENTS:' "$notes_file" | head -n 1 | sed 's/^UNREAD_ATTACHMENTS:[[:space:]]*//; s/[[:space:]]*$//')"
  ua_low="$(printf '%s' "$ua_val" | tr '[:upper:]' '[:lower:]')"
  if [ -n "$ua_low" ] && [ "$ua_low" != "none" ]; then
    if printf '%s\n' "$open_q" | grep -qiE 'attachment|unread|binary'; then
      pass "notes UNREAD_ATTACHMENTS reflected in Open questions"
    else
      bad "notes.md reports UNREAD_ATTACHMENTS ($ua_val) but ## Open questions does not mention unread attachment"
    fi
  else
    pass "notes UNREAD_ATTACHMENTS: none (or absent)"
  fi

  ext_val="$(grep -E '^EXTERNAL_API_BLOCKERS:' "$notes_file" | head -n 1 | sed 's/^EXTERNAL_API_BLOCKERS:[[:space:]]*//; s/[[:space:]]*$//')"
  ext_low="$(printf '%s' "$ext_val" | tr '[:upper:]' '[:lower:]')"
  if [ -n "$ext_low" ] && [ "$ext_low" != "none" ]; then
    if printf '%s\n' "$open_q" | grep -qiE 'blocker:'; then
      pass "notes EXTERNAL_API_BLOCKERS reflected as BLOCKER: in Open questions"
    else
      bad "notes.md reports EXTERNAL_API_BLOCKERS ($ext_val) but ## Open questions has no BLOCKER: item"
    fi
    if [ "$approved" -eq 1 ]; then
      bad "--approved: unresolved EXTERNAL_API_BLOCKERS in notes.md ($ext_val) block approval"
    fi
  else
    pass "notes EXTERNAL_API_BLOCKERS: none (or absent)"
  fi
fi

# Approved status + Judge verdict PASS + no unresolved BLOCKER: items in Open questions.
if [ "$approved" -eq 1 ]; then
  open_q_app="$(awk '/^## Open questions/{f=1;next} /^## /{f=0} f' "$file")"
  if printf '%s\n' "$open_q_app" | grep -iE 'blocker:' | grep -qivE '\bresolved\b'; then
    bad "--approved: ## Open questions still contains an unresolved BLOCKER: item"
  else
    pass "no unresolved BLOCKER: items in Open questions"
  fi
  status="$(grep -E '^\|[[:space:]]*Status[[:space:]]*\|' "$file" | head -n 1)"
  case "$status" in
    *Approved*) pass "Status is Approved" ;;
    *) bad "--approved: Status row is not Approved (got:${status:- <none>})" ;;
  esac
  jv="$(grep -E '^\|[[:space:]]*Judge verdict[[:space:]]*\|' "$file" | head -n 1)"
  case "$jv" in
    *PASS*) pass "Judge verdict is PASS" ;;
    *) bad "--approved: Judge verdict row does not contain PASS (got:${jv:- <none>})" ;;
  esac
fi

if [ "$fails" -eq 0 ]; then echo "RESULT: PASS"; exit 0; fi
echo "RESULT: FAIL ($fails)"
exit 1
