# PR review comment fixes & developer decisions (`decisions.md`)

Moved from SKILL.md to keep SKILL.md within its size limit. SKILL.md links here.

## 1. PR review comment fixes go back through `linqx-dev-loop`

Never patch PR review comments ad hoc in the parent session or outside the loop. When a developer asks to address or fix PR review comments for a work item, route the fix back through the original `linqx-dev-loop` (Builder → `validate.sh` → fresh Judge → Post-Loop Code Review `P4B` → Arch Graph `P4C`):

1. **Reuse the existing `LOOP_DIR` and branch:** open `.linqx/dev-loop/<work-item>/` on the existing feature branch. Keep `decisions.md` and prior `request.md` intact — never archive or discard `decisions.md` for a review-fix cycle. (If `LOOP_DIR` does not exist yet because the original work ran outside the loop, initialize it at S1 and record any developer instructions from the session in `decisions.md` first.)
2. **Scope the review comments:** append each PR review comment as a numbered review-fix criterion (`RC1..RCk`) in `request.md` under `## PR review comments`, quoting the comment verbatim.
3. **Conflict check BEFORE coding (Parent and Builder):** compare every PR review comment against `decisions.md`.
   - If a review comment conflicts with an earlier recorded developer decision (for example, asks to re-introduce a call, cache, button, or behavior the developer explicitly asked to remove), **stop immediately and pause (`W1 WAIT`, role `criteria`) to ask the developer** which instruction wins. Never silently undo or override an earlier developer instruction.
   - Once the developer answers, append the resolution to `decisions.md` before resuming.
4. **Strict scope discipline:** keep the change strictly limited to what the review comment asks for. Never add unrequested backend fields, buttons, caches, endpoints, or features, and never restore code the developer asked to remove.
5. **Full check before reporting done:** before reporting a review fix as done, the Builder self-checks the whole diff against `decisions.md`, runs `validate.sh`, and the parent runs a fresh **Judge** (which verifies the whole diff against `request.md` and `decisions.md`) followed by Post-Loop Code Review (`P4B`).

## 2. Bookkeeping: `decisions.md`

- **Path:** `{{LOOP_DIR}}/decisions.md` (`.linqx/dev-loop/<work-item>/decisions.md`, never committed).
- **Written by:** Parent only (append-only).
- **Read by:** Builder, Judge, and Diagnoser.
- **When to append:**
  - At `S1 REQUEST`: any explicit developer constraints, removals, or exclusions in the initial prompt.
  - At `W2 ANSWER`: every developer decision from `setup-input.md` or `pass-N/human-input.md`.
  - During any turn or review-fix cycle: any direct developer instruction (for example, "do not call external API on typing", "remove the cache and Refresh button", "do not add extra fields").
- **Format:**
  ```markdown
  # Developer decisions: <work-item>
  - D1 (<ISO-8601>, <source: initial-request|pause-answer|developer-instruction|pr-review-decision>): <exact decision or constraint verbatim>
  - D2 (<ISO-8601>, <source>): <exact decision or constraint verbatim>
  ```
