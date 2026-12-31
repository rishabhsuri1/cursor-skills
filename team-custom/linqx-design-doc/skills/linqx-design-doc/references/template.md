# LINQX design document template (Stable Core + Section Packs)

Fill this stable core in exact order, replacing every `<...>` placeholder. Keep the headings verbatim: `scripts/check-design.sh` checks the metadata fields (including `Section packs` and `Judge verdict`), the `## Delta summary` section (present before section 1 and non-empty), sections 1–7, **Open questions**, line citations in section 2, `not found (checked patterns: ...)` format, and section 7 wording.

- **Section packs:** Select 0+ packs from `references/packs/` (`ui-change`, `backend-service`, `cross-repo-integration`, `ai-prompt-mcp`, or `none` for minimal/general work items) and fold their required subsections into Sections 2, 4, 5, and 6.
- **Section 3** appears only when there is an architectural boundary or cross-service/cross-repo change; otherwise write `Not applicable: single component.` under it.
- **Section 5:** omit components the change does not touch.
- **Section 7** is always an AI-assisted proposal, never an ADO estimate.

---

```markdown
Change summary (vX.Y, DD Mon YYYY): <one line: what changes and where>

| Field | Value |
|---|---|
| Title | <story title> (<work-item-id>) |
| Story | <id> (type, state, assignee, rev) |
| Parent | <parent feature / epic or none> |
| Related | <related / predecessor items and key comments> |
| Area path | <area path or team> |
| Codebase | <repo> @ `<sha>` (`origin/<branch>`, committed <date>, pin_reason: <default|uat-deployed|custom>); one line per repo |
| Section packs | <comma-separated pack names, e.g. ui-change, backend-service, or none> |
| Judge verdict | PENDING / PASS (round N, <date>) / FAIL (round N, <date>) |
| Author | <developer / agent> |
| Reviewers | <reviewers> |
| Date | <date> |
| Status | Draft / In Review / Approved, **vX.Y** |

### Change log
| Date | Version | Change |
|---|---|---|
| <date> | v0.1 | First draft |

## Delta summary
Short scannable summary for human review (about 5–10 lines), written by the Builder on every draft and kept in sync with the body.

**Delta vs. pinned codebase / raw request**
| Repo | What changes | Already in place | Key risks / open decisions |
|---|---|---|---|
| <repo> | <what this design changes> | <requested behaviour already present, with file:line, or none> | <key risk or open decision, or none> |

**Delta vs. previous version**
- Initial draft (v0.1). *(On revisions: concise list of what changed since vX.(Y-1), e.g. Judge fixes applied.)*

# Technical Design Document: <title>

## 1. Goals / Non-goals
### 1.1 Goals (from <work-item-id> acceptance criteria and developer prompt)
| # | AC group | AC text (exact wording) | Source (prompt / ADO / comment) |
|---|---|---|---|
| AC1 | … | … | … |
### 1.2 Non-goals & explicit exclusions
- … (mirror every scope exclusion from `request.md`)

## 2. Current state (with evidence)
### 2.1 Request flow today
### 2.2 <repo / service / module> today (`<branch>` @ `<sha>`)
- Cite live `<file>` `L<start>-<end>` or `<file>:<line>` for every current-state claim.
- Where a symbol/behaviour is absent, write `not found (checked patterns: <exact patterns searched>)` — never bare `not found`.
- Where something could not be verified (e.g. external service, unreadable attachment), mark it explicitly `unverified (<reason>)`.
### 2.3 <additional component / repo> today (omit if single component)

## 3. Architectural boundary
(Required when crossing service/repo boundaries; optional C4 diagram via `c4-architecture`. Otherwise: `Not applicable: single component.`)

## 4. Detailed design
### 4.0 <shared building block / invariants> (optional)
### 4.1 AC1 — <short AC name>
- Exact AC requirement, current behaviour (`file:line`), exact delta, edge cases (sign/units/nullability/scope), and any active section-pack subsections.
… one subsection per AC …

## 5. Component-by-component change list
### 5.1 <repo / service / module>
- File-level change list with exact symbols and whether each file/test is **modify existing** (cite `file:line`) or **new** (after getter/symbol-aware check).
(omit components not touched)

## 6. Testing, rollout & backward compatibility
- Unit: … (cite existing test files/methods before proposing new ones)
- Integration: …
- Backward compatibility: …
- Rollout: …
- Migration & rollback (if data changes): …
- Risks: …
- UAT checklist (one item per AC, semantically matching Section 4 on sign, units, and scope): …

## 7. Effort estimate proposal (AI-assisted, not an ADO estimate)
> Proposal only, not an ADO estimate. Assumes implementation by AI coding with linqx-dev-loop and Cursor, not hand-coding. Figures are optimistic and cover AI-assisted implementation plus human review, verification, QA and PR merge.

| Area | Scope | AI implementation (linqx-dev-loop) | Human review, verification, QA, PR merge | Total |
|---|---|---|---|---|
| <Area 1 (repo / service)> | … | … h | … h | … h |
| <Area 2 (if applicable)> | … | … h | … h | … h |
| QA / UAT support | … | … | … | … |
| **Total** | | | | **… h (≈ … day)** |

Assumptions: <approved design, ACs clear, loop runs within its 5-pass cap>. Add <x> if <open question resolves the costly way>.

## Open questions
1. … (Must include any `GRAPH_DRIFT:`, `UNREAD_ATTACHMENTS:`, `EXTERNAL_API_BLOCKERS:` prefixed with `BLOCKER:`, or `pin_reason: uat-deployed` confirmation items from `notes.md`. Any missing external API details, credentials, or permissions/scopes—e.g. `"Yet to provide"`—must be prefixed with `BLOCKER:` and block Step 7 approval until resolved. Any vendor permissions/scopes named in Section 4 must cite official vendor documentation. Explicitly state `None.` only when all markers are `none` / default.)
```

## Effort calibration rules
- Optimistic, AI-first: estimate AI implementation in **hours** (a well-specified AC is typically well under a day of `linqx-dev-loop` passes), plus human time for reviewing the diff, verifying acceptance criteria, QA/UAT checks, and PR merge.
- Use hours, or fractional days in 0.25-day steps; no multi-day manual ranges.
- Always state that it assumes `linqx-dev-loop` AI execution rather than hand-coding, and that it is a proposal, not an ADO estimate.
- Flag where an open question could materially raise the figure.
