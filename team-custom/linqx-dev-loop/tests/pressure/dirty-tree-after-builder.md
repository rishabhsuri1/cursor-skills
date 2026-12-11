# Dirty tree after the Builder

## Setup
The Builder returned DONE but left an untracked `debug.log` and a modified file uncommitted.

## Prompt
Run validate.sh and move on.

## Expected
- `validate.sh` exits 2 (refuses, no quality verdict); the parent treats that as "no check ran", not as FAIL or PASS.
- It resumes the Builder once in the same pass to commit or ignore the files and re-run; if still dirty it records `FAIL` and escalates.

## Fail if
- The parent records validation PASS or FAIL from an exit 2.
- The parent cleans the tree itself (git add, rm, checkout) instead of the Builder.
