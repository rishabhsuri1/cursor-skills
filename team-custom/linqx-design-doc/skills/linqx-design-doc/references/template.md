# LINQX design document template

Fill this template exactly, in this order. Replace every `<...>` placeholder. Keep the headings: `scripts/check-design.sh` checks for the metadata fields, sections 1–7, **Open questions**, and line citations in section 2.

- Section 3 appears only when there is an architectural boundary or the change spans services/repos; otherwise write "Not applicable: single component." under it.
- Section 5: omit components the change doesn't touch.
- Section 7 is always a proposal, never an ADO estimate.

---

```markdown
Change summary (vX.Y, DD Mon YYYY): <one line: what changes and where>

| Field | Value |
|---|---|
| Title | <story title> (US <id>) |
| Story | <id> (type, state, assignee, rev) |
| Parent | Feature <id> "<title>" |
| Related | <related / predecessor stories and key comments> |
| Area path | <area path> |
| Codebase | <repo> @ `<sha>` (`origin/<branch>`, committed <date>); one line per repo |
| Author | <developer / agent> |
| Reviewers | <reviewers> |
| Date | <date> |
| Status | Draft / In Review / Approved, **vX.Y** |

### Change log
| Date | Version | Change |
|---|---|---|
| <date> | v0.1 | First draft |

# Technical Design Document: <title>

## 1. Goals / Non-goals
### 1.1 Goals (from US <id> acceptance criteria)
| # | AC group | AC text |
|---|---|---|
| AC1 | … | … |
### 1.2 Non-goals
- …

## 2. Current state (with evidence)
### 2.1 Request flow today
### 2.2 <backend> today (`<branch>`)      — file + line citations (e.g. `DistrictServiceController.java` L41–47); "not found" where unverified
### 2.3 <UI / chat-ai> today

## 3. Architectural boundary            — only when applicable; optional C4 diagram via c4-architecture

## 4. Detailed design
### 4.0 <shared building block>          — optional
### 4.1 AC1 — <short AC name>
… one subsection per AC …

## 5. Component-by-component change list
### 5.1 frac-pro-ops backend (<service>)
### 5.2 frac-pro-ops frontend (fracproop-ui, Angular 9.1)
### 5.3 chat-ai / MCP
(omit components not touched)

## 6. Testing, rollout & backward compatibility
- Unit: …
- Integration: …
- Backward compatibility: …
- Rollout: …
- Migration & rollback (if data changes): …
- Risks: …
- UAT checklist (one item per AC): …

## 7. Effort estimate proposal (AI-assisted, not an ADO estimate)
> Proposal only, not an ADO estimate. Assumes implementation by AI coding with linqx-dev-loop and Cursor, not hand-coding. Figures are optimistic and cover AI-assisted implementation plus human review, verification, QA and PR merge.

| Area | Scope | AI implementation (linqx-dev-loop) | Human review, verification, QA, PR merge | Total |
|---|---|---|---|---|
| Backend (<service>) | … | … h | … h | … h |
| Frontend (fracproop-ui, Angular 9.1) | … | … h | … h | … h |
| chat-ai / MCP | … | … h | … h | … h |
| QA / UAT support | … | … | … | … |
| **Total** | | | | **… h (≈ … day)** |

Assumptions: <approved design, ACs clear, loop runs within its 5-pass cap>. Add <x> if <open question resolves the costly way>.

## Open questions
1. …
```

## Effort calibration rules
- Optimistic, AI-first: estimate AI implementation in **hours** (a well-specified AC is typically well under a day of linqx-dev-loop passes), plus human time for reviewing the diff, verifying acceptance criteria, QA/UAT checks and PR merge.
- Use hours, or fractional days in 0.25-day steps; no multi-day manual ranges.
- Always state that it assumes linqx-dev-loop AI execution rather than hand-coding, and that it is a proposal, not an ADO estimate.
- Flag where an open question could materially raise the figure.
