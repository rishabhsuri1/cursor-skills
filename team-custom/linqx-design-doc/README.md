# linqx-design-doc

LINQX design-document plugin for frac-pro-ops and chat-ai (Cursor plugin, v0.1.0). It turns an Azure DevOps user story (or pasted story text) into a versioned LINQX design document, grounded in a read-only architecture graph lookup and pinned-branch, line-cited code evidence, and hands the approved design to **linqx-dev-loop**. It runs before linqx-dev-loop and writes no product code.

## Workflow

1. **ADO intake (read-only):** story, acceptance criteria `AC1..ACn`, comments (later comments override the description), parent and related items. If an existing draft is provided, it is refined against the code evidence.
2. **Pin branch and SHA:** `unified_production` (frac-pro-ops), `xena-qa` (chat-ai), or the branch the developer names.
3. **Architecture graph, then code:** if `graph/` exists on the pinned SHA, read `graph/_modules.yaml`, `graph/_shared.yaml` and the affected module files (read-only) to map impacted services, UI screens, endpoints, Kafka topics and collections; then verify every cited behaviour line-by-line in the source.
4. **Optional C4 diagram** via `c4-architecture` when the change spans services/repos or crosses an architectural boundary.
5. **Draft** in the LINQX template, including section 7 (optimistic, AI-assisted effort estimate proposal, not an ADO estimate) and Open questions.
6. **Revisions** as new version files; earlier versions are never modified.
7. **Human sign-off gate:** only explicit approval in chat by the developer or tech lead approves a version.

## Output paths

| Path | Purpose |
|---|---|
| `.linqx/design/<work-item>/` | Local, git-ignored working drafts: `design-v0.1.md`, `design-v0.2.md`, …, `notes.md`, `status.md` |
| `docs/designs/<work-item>/approved.md` | The approved design, written on explicit sign-off and committed on the feature branch; the handoff to linqx-dev-loop (Builder and Judge) and Azure DevOps PR CI |
| `docs/designs/<work-item>/approved-vX.Y.md` | Previously approved versions, archived when a newer version is approved |

`<work-item>` is the bare ADO ID (e.g. `171447`).

## Files

| Path | What it is |
|---|---|
| `.cursor-plugin/plugin.json` | Plugin manifest |
| `rules/linqx-design-doc.mdc` | Apply Intelligently companion rule that points to the skill |
| `skills/linqx-design-doc/SKILL.md` | The workflow (steps 1–7), guardrails and red flags |
| `skills/linqx-design-doc/references/template.md` | The LINQX design document template |
| `skills/linqx-design-doc/references/output-files.md` | Draft and approved-handoff layout, `status.md` format |
| `skills/linqx-design-doc/scripts/check-design.sh` | Structural checker (metadata, sections 1–7, Open questions, line citations; `--approved` requires Status = Approved) |
| `tests/run-all.sh`, `tests/test-*.sh`, `tests/fixtures/` | Tests |

## Tests

`bash tests/run-all.sh`
