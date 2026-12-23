# linqx-design-doc output files

## Working drafts: `.linqx/design/<work-item>/` (local, git-ignored)

Follows the existing `.linqx/<plugin>/<id>/` pattern (`.linqx/dev-loop/`, `.linqx/pr-review/`). `.linqx/` is added to `.git/info/exclude`, never committed, and linqx-dev-loop's `validate.sh` ignores it.

```
.linqx/design/<work-item>/
├── status.md            WORK_ITEM, STATUS, VERSION, FILE, APPROVED_VERSION, APPROVED_BY, APPROVED_AT, BRANCH/SHA per repo, GRAPH
├── design-v0.1.md       first draft; immutable once written
├── design-v0.2.md       next revision … (earlier versions never modified or deleted)
└── notes.md             sources read (incl. any provided draft), pinned commits, graph files consulted (or "graph/ not present"), graph/source drift, key line references, not verified / assumptions, actions not taken
```

`<work-item>` = bare ADO ID, same as `dev-loop`. Pasted story with no ID: `story-<short-slug>`.

### `status.md`
```
WORK_ITEM: 171447
STATUS: DRAFT            # DRAFT | IN_REVIEW | APPROVED
VERSION: v0.2            # latest draft version
FILE: design-v0.2.md
APPROVED_VERSION: none   # vX.Y once signed off
APPROVED_BY: none
APPROVED_AT: none
CODEBASE: frac-pro-ops origin/unified_production @ <full sha>
GRAPH: consulted graph/_modules.yaml, graph/_shared.yaml, graph/<module>.yaml   # or: graph/ not present on pinned branch
```

On explicit human approval the status line becomes:
```
STATUS: APPROVED | version: vX.Y | approved_by: <name> | approved_at: <ISO time>
```

## Approved handoff: `docs/designs/<work-item>/approved.md` (committed on the feature branch)

```
docs/designs/<work-item>/
├── approved.md          copy of the approved version, Status row = "Approved, **vX.Y**" (exists only after explicit sign-off)
└── approved-vX.Y.md     previously approved versions, archived when a newer version is approved
```

- Written only after the developer or tech lead explicitly approves in chat.
- Committed with the feature branch so Azure DevOps PR CI can locate it for the linked `AB#<work-item>` story and run `check-design.sh --approved`.
- **linqx-dev-loop** reads it: the Builder implements against it (`{{DESIGN_POINTERS}}`), and the Judge verifies the diff, every acceptance criterion and the component change list (section 5) against it.
- **Marker:** `docs/designs/<work-item>/approved.md` exists **and** `status.md` has `APPROVED_VERSION:` set to a version. If `status.md` shows a newer `DRAFT` than `APPROVED_VERSION`, the Builder still gets `approved.md`, and the developer is told a newer unapproved draft exists.
- Check: `bash skills/linqx-design-doc/scripts/check-design.sh --approved docs/designs/<work-item>/approved.md`.
