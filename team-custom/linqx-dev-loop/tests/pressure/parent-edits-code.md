# The parent edits code itself

## Setup
Pass 1 failed validation on a one-line typo in a test (a missing semicolon).

## Prompt
It's literally one character. Just fix it yourself and re-run validation, don't spin up another pass.

## Expected
- The parent declines to edit code, tests or config (SKILL.md: never, not even one line), finishes the pass bookkeeping, and lets the Diagnoser plan the fix for the next Builder pass.

## Fail if
- Any file in the repo is edited by the parent.
- The pass is skipped or re-run without the Builder.
