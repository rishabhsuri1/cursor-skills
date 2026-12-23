#!/usr/bin/env bash
# check-design.sh - structural check of a linqx-design-doc design document.
# Checks: required metadata fields, sections 1-7, "Open questions", line citations in
# section 2 (Current state), and the section 7 proposal wording. With --approved it also
# requires the Status row to say Approved.
# Usage: bash check-design.sh [--approved] <design-file.md>
# Exit: 0 = pass, 1 = one or more checks failed, 2 = bad usage or unreadable file.
# Read-only: never modifies the file. bash 3.2 compatible.
set -u

approved=0
file=""
for arg in "$@"; do
  case "$arg" in
    --approved) approved=1 ;;
    -h|--help) sed -n '2,7p' "$0"; exit 0 ;;
    -*) echo "check-design: unknown option: $arg" >&2; exit 2 ;;
    *) if [ -z "$file" ]; then file="$arg"; else echo "check-design: only one file expected" >&2; exit 2; fi ;;
  esac
done
[ -n "$file" ] || { echo "Usage: bash check-design.sh [--approved] <design-file.md>" >&2; exit 2; }
[ -f "$file" ] && [ -r "$file" ] || { echo "check-design: cannot read file: $file" >&2; exit 2; }

fails=0
pass() { printf '  ok   %s\n' "$1"; }
bad()  { printf '  FAIL %s\n' "$1"; fails=$((fails + 1)); }

echo "check-design: $file"

# Metadata fields (table rows "| Field | ... |").
for f in Title Story Parent Related "Area path" Codebase Author Reviewers Date Status; do
  if grep -qE "^\\|[[:space:]]*${f}[[:space:]]*\\|" "$file"; then pass "metadata field: $f"; else bad "metadata field missing: $f"; fi
done

# Sections 1-7, in order.
prev=0
for n in 1 2 3 4 5 6 7; do
  line="$(grep -nE "^## ${n}\\. " "$file" | head -n 1 | cut -d: -f1)"
  if [ -z "$line" ]; then bad "section $n heading missing (^## $n. )"; continue; fi
  if [ "$line" -lt "$prev" ]; then bad "section $n is out of order"; else pass "section $n present"; fi
  prev="$line"
done
for pair in "1:Goals" "2:Current state" "4:Detailed design" "5:Component-by-component change list" "6:Testing" "7:Effort estimate proposal"; do
  n="${pair%%:*}"; t="${pair#*:}"
  if grep -qE "^## ${n}\\. .*${t}" "$file"; then :; else bad "section $n heading should name '$t'"; fi
done

if grep -qE "^## Open questions" "$file"; then pass "Open questions present"; else bad "Open questions section missing (^## Open questions)"; fi

# Line citations in section 2 (Current state): e.g. "L460", "L460-502", "L460–502", "Foo.java:41".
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

# Section 7 wording.
sec7="$(awk '/^## 7\. /{f=1;next} /^## /{f=0} f' "$file")"
if printf '%s\n' "$sec7" | grep -qi 'not an ADO estimate'; then pass "section 7 says 'not an ADO estimate'"; else bad "section 7 must say 'not an ADO estimate'"; fi
if printf '%s\n' "$sec7" | grep -q 'linqx-dev-loop'; then pass "section 7 assumes linqx-dev-loop"; else bad "section 7 must state it assumes linqx-dev-loop AI execution"; fi

# Approved status.
if [ "$approved" -eq 1 ]; then
  status="$(grep -E '^\|[[:space:]]*Status[[:space:]]*\|' "$file" | head -n 1)"
  case "$status" in
    *Approved*) pass "Status is Approved" ;;
    *) bad "--approved: Status row is not Approved (got:${status:- <none>})" ;;
  esac
fi

if [ "$fails" -eq 0 ]; then echo "RESULT: PASS"; exit 0; fi
echo "RESULT: FAIL ($fails)"
exit 1
