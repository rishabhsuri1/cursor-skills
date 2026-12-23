---
name: linqx-design-doc
description: "Use when a design document is requested for a LINQX work item, user story or feature in frac-pro-ops or chat-ai, e.g. 'write a design doc for US 171447', 'design this story', 'technical design for AB#<id>', 'revise the design for 150368', or before linqx-dev-loop when no approved design exists yet. Not for ADRs, code implementation, or PR reviews."
license: UNLICENSED
metadata:
  author: Rishabh Suri (LINQX team, WalkingTree Technologies)
  version: 0.1.0
---

# LINQX design document

Turns an Azure DevOps (ADO) user story, or pasted story text, into a versioned LINQX design document, grounded in read-only, line-cited evidence from a pinned branch, and hands the approved design to **linqx-dev-loop**. It runs **before** linqx-dev-loop and writes no product code.

Files and layout: [references/output-files.md](references/output-files.md). Template: [references/template.md](references/template.md). Checker: [scripts/check-design.sh](scripts/check-design.sh).

`<work-item>` = the bare ADO ID (e.g. `171447`), the same ID linqx-dev-loop uses. Pasted story with no ID: `story-<short-slug>`.

## Workflow

### 1. ADO intake (read-only)
- Take the story ID / URL and read it with the ADO MCP (`user-ado`), read-only. If ADO is unavailable, use pasted story text and record `source: pasted text` in `notes.md`.
- Read the title, description, acceptance criteria numbered `AC1..ACn` (keep the story's AC groups), comments (**later comments override the description**), parent Feature, related / predecessor stories and their comments, and attachments.
- A Task or Bug: use its parent story. A Task/Bug, or a story with no testable ACs: list that under **Open questions**.
- If the developer provides an existing draft design (a file, link or pasted text), start from it and **refine / enhance it** against the pinned-branch evidence from steps 2–3; keep what the evidence supports and correct or cite what it doesn't. Record it as a source in `notes.md`.

### 2. Pin branch and commit
- Analyse the branch the developer names. Otherwise use the linqx-branching-strategy defaults: `unified_production` for frac-pro-ops, `xena-qa` for chat-ai (`xena-uat` if the developer says the work targets UAT). If this work item's feature branch already exists and has no commits yet, its base is the pin.
- Read with `git fetch` + `git show <sha>:<path>` / `git grep <pattern> <sha>` (no checkout needed, nothing modified). Record repo, branch and full SHA per repo in the metadata table and `notes.md`.
- Never commit, push, check out or change branches while authoring.

### 3. Read-only architecture graph lookup, then codebase inspection with evidence
**3a. Architecture graph (read-only), at the start of inspection.**
- Check whether `graph/` exists on the pinned SHA (`git ls-tree <sha> graph/`). If it does, read `graph/_modules.yaml` (mapped / unmapped modules), `graph/_shared.yaml` (shared platform nodes such as the gateway) and the `graph/<module>.yaml` files for the modules the story touches, including modules that call them or are called by them (cross-module edges). All reads use `git show <sha>:graph/<file>`.
- Use the graph to map the impacted backend services, Angular UI screens, API endpoints (and gateway routes), Kafka topics and MongoDB collections, plus cross-module callers and edges.
- The graph is a **map, not evidence**: verify every behaviour you cite line-by-line against the actual source files on the pinned SHA (3b).
- **Strictly read-only:** never create, edit, move or delete anything under `graph/`. During design authoring `graph/` is read-only; linqx-dev-loop's Builder updates it later, during implementation.
- In `notes.md`, list the graph files consulted, or note that `graph/` is not present on the pinned branch (then inspect the source directly). Flag any drift between `graph/` and the source (missing node, wrong route, stale edge, module not mapped yet) under `notes.md` and **Open questions**; do not fix it in `graph/`.

**3b. Codebase inspection.**
- Every claim about current behaviour cites `path` + line(s) on the pinned SHA (e.g. `field-ticket-deviation.component.ts` L460–502).
- If something can't be found, write **"not found"** (and list it in `notes.md` under Not verified); never guess.
- Cover the request flow across the backend services, the Angular 9.1 UI (fracproop-ui) and chat-ai / MCP, as applicable.

### 4. Optional C4 diagram
When the change spans more than one service or repo, or crosses an architectural boundary (e.g. deterministic XOPS vs AI), invoke **`c4-architecture`** for a C4 Container or Dynamic (request-flow) Mermaid diagram and embed it in section 3. Single-component changes skip it.

### 4a. Clarify before drafting (only when needed)
If the ADO story has **ambiguous requirements** or **competing architectural options**, align with the developer before writing `design-v0.1.md`:
- Load Superpowers' **brainstorming** skill and follow only its **"Understanding the idea"** step (one clarifying question at a time) and its **"Exploring approaches"** step (propose 2–3 approaches with trade-offs and a recommendation). Don't duplicate its prose here.
- Ground the approaches in the pinned-branch evidence from steps 2–3, and record the questions, answers and chosen approach in `notes.md`.
- Same boundary as the Spec Review: do **not** write to `docs/superpowers/specs/` and do **not** transition to **writing-plans**. Stay in linqx-design-doc (`design-vX.Y.md` → `docs/designs/<work-item>/approved.md` → linqx-dev-loop).
- If the requirements and approach are already clear, skip this and draft directly.

### 5. Write the draft
- Fill [references/template.md](references/template.md) exactly, in its order.
- Write `.linqx/design/<work-item>/design-v0.1.md`, `notes.md` and `status.md` (`STATUS: DRAFT`). This folder is local and git-ignored: add `.linqx/` to `.git/info/exclude` if `git check-ignore .linqx` says it isn't ignored.
- Include **Section 7, Effort estimate proposal**: very optimistic and AI-assisted, calibrated for AI coding with linqx-dev-loop and Cursor, not hand-coding. Split **AI implementation (linqx-dev-loop)** from **human review, verification, QA and PR merge**, in hours or fractional days in 0.25-day steps (no multi-day manual ranges). State that it assumes linqx-dev-loop AI execution, mark it as a proposal, **not an ADO estimate**, and flag where an open question could materially raise it.
- Include **Open questions** (unnumbered heading at the end).
- Run `bash <plugin>/skills/linqx-design-doc/scripts/check-design.sh .linqx/design/<work-item>/design-v0.1.md` and fix what it reports.
- **Spec Review (before human review).** Load `spec-document-reviewer-prompt.md` from Superpowers' **brainstorming** skill and apply its review checklist to `.linqx/design/<work-item>/design-vX.Y.md` (the version just written). Don't duplicate or copy its rubric here. Fix any real issues it finds inline in that same draft version (it hasn't been presented yet), re-run `check-design.sh`, and note the review outcome in `notes.md`.
  - Use **only** the spec-reviewer prompt from brainstorming. Do **not** run brainstorming's full workflow, do **not** write to `docs/superpowers/specs/`, and do **not** transition to **writing-plans**. Stay in linqx-design-doc, then hand off to linqx-dev-loop.
  - The Spec Review is an agent self-check, not human approval: the sign-off gate (step 7) still needs explicit human approval.
- Present the draft to the developer for review.

### 6. Revisions
- Each review round writes the **next** version file: `design-v0.2.md`, `design-v0.3.md`, …
- **Never modify or delete earlier version files.**
- Update the Change summary line, Status/Version and the Change log in the new file, and point `status.md` `VERSION` / `FILE` at it.
- Run the Spec Review from step 5 on the new version, and fix real issues inline, before presenting it for review.
- If the pinned branch moved since the last version, add a short "Branch movement" note and re-check the affected evidence (and the graph, if present).

### 7. Human sign-off gate
- Only an **explicit approval in chat** from the developer running Cursor or the tech lead marks a version approved. **The agent never approves its own design**, and silence or "looks fine, continue" is not approval; ask.
- On approval:
  1. `status.md` → `STATUS: APPROVED | version: vX.Y | approved_by: <name> | approved_at: <ISO time>` (plus `APPROVED_VERSION: vX.Y`).
  2. Write the approved version to **`docs/designs/<work-item>/approved.md`** with its `Status` row set to `Approved, **vX.Y**`, on the feature branch, so it is committed with the feature and Azure DevOps PR CI and linqx-dev-loop can find it for `AB#<work-item>`.
  3. If a previous `approved.md` exists (re-approval after a revision), first archive it as `docs/designs/<work-item>/approved-v<old>.md`; never discard it.
  4. Run `bash <plugin>/skills/linqx-design-doc/scripts/check-design.sh --approved docs/designs/<work-item>/approved.md`.
- Changes requested after approval create a new `DRAFT` version under `.linqx/design/<work-item>/`; `docs/designs/<work-item>/approved.md` keeps the last approved version until the new one is explicitly approved.
- Saving or attaching the design to ADO stays **opt-in**: ask first, and only do it if the developer says yes.
- **Handoff:** linqx-dev-loop's Builder implements against `docs/designs/<work-item>/approved.md` (via `{{DESIGN_POINTERS}}`), and its Judge verifies the diff, every acceptance criterion and the component change list against it.

## Read-only guardrails (while authoring)
- No ADO writes (no comments, field edits, attachments or state changes).
- No git commits, pushes, checkouts or branch changes until sign-off; never push.
- No edits under `graph/`.
- No Teams messages or emails.
- Write only under `.linqx/design/<work-item>/`, plus `docs/designs/<work-item>/` after explicit sign-off.

## Red flags
- Approving the design yourself, or treating silence as approval.
- Editing an earlier `design-vX.Y.md` or an approved version instead of writing the next version.
- Stating current behaviour without a `path` + line citation, or guessing instead of writing "not found".
- Editing `graph/`, or citing the graph instead of the source.
- Presenting the effort proposal as an ADO estimate, or in manual multi-day ranges.
- Committing drafts from `.linqx/design/`, or writing to ADO without being asked.
