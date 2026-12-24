# Code review checklist (Code Review Bot review brain, local adaptation)

Ported from Code Review Bot's review pipeline (`review_pr.py`) and the team guide `PR-Review-Guide.md` (FracPro-OPS), so a local review applies the same review standard Code Review Bot applies on Azure DevOps PRs. Only the local-diff parts are ported: this review is strictly local and read-only.

## 1. What the reviewer looks at
- The **git diff of the local change**, with whitespace-only changes ignored (`-w`):
  - **In-loop mode** (called by linqx-dev-loop): `git diff -w <BASE>..HEAD`.
  - **Standalone local mode:** the branch diff `git diff -w <BASE>..HEAD` plus the developer's uncommitted work: staged (`git diff -w --cached`) and unstaged (`git diff -w`) changes, and untracked files shown as fully added. Uncommitted lines are numbered as in the working tree.
- Other files at `HEAD` (or in the working tree, standalone with uncommitted changes) may be read for context.
- **Review only the changed lines**: the lines the change adds or modifies (`+` lines in the diff).
- Cover in one pass:
  1. **Correctness and bugs**
  2. **Security**: auth, secrets, injection, data isolation, and fail-open paths
  3. **Lean code**: dead, duplicated or unnecessary code
  4. **Promotion risk**: what could go wrong when this change reaches the merge target branch or environment
  5. **Impact areas**: which features, services or users the change touches
- **Don't invent findings.** Every issue points to a specific changed line, cited as `<file>:<line>` (new-file line numbers).
- **Skip style nits.** No comments about formatting preferences.
- Unchanged lines: a problem on a line the change didn't touch is context only ("not a changed line"), not a finding.

Finding categories: `bug`, `security`, `correctness`, `lean`, `promotion`. Impact areas are listed separately.

## 2. Excluded files (never reviewed)
Removed from the diff before review:

| Type | Patterns |
|---|---|
| Lock files | `*.lock`, `package-lock.json`, `yarn.lock`, `pnpm-lock.yaml`, `poetry.lock`, `Pipfile.lock`, `go.sum` |
| Vendored / installed deps | `vendor/`, `node_modules/` |
| Snapshots | `__snapshots__/`, `*.snap` |
| Build output and minified files | `dist/`, `build/`, `*.min.js`, `*.min.css`, `*.map` |
| Generated code | `generated/`, `*.generated.*`, protobuf output (`*_pb2.py`, `*_pb2_grpc.py`, `*.pb.go`), `*.designer.cs`, `migrations/*.Designer.cs` |
| Binaries, images, fonts, data | `*.png`, `*.jpg`, `*.jpeg`, `*.gif`, `*.ico`, `*.svg`, `*.pdf`, `*.zip`, `*.gz`, `*.jar`, `*.dll`, `*.exe`, `*.woff`, `*.woff2`, `*.ttf`, `*.parquet`, `*.pkl`, `*.bin` |

Git pathspecs (42, exactly as Code Review Bot uses them): `*.lock`, `**/package-lock.json`, `package-lock.json`, `**/yarn.lock`, `**/pnpm-lock.yaml`, `**/poetry.lock`, `**/Pipfile.lock`, `**/go.sum`, `**/vendor/**`, `**/node_modules/**`, `**/__snapshots__/**`, `*.snap`, `*.min.js`, `*.min.css`, `*.map`, `**/dist/**`, `**/build/**`, `**/generated/**`, `*.generated.*`, `*_pb2.py`, `*_pb2_grpc.py`, `*.pb.go`, `**/migrations/*.Designer.cs`, `*.designer.cs`, `*.png`, `*.jpg`, `*.jpeg`, `*.gif`, `*.ico`, `*.pdf`, `*.zip`, `*.gz`, `*.jar`, `*.dll`, `*.exe`, `*.woff`, `*.woff2`, `*.ttf`, `*.parquet`, `*.pkl`, `*.bin`, `*.svg`.

Applied as `-- . ':(exclude)*.lock' ':(exclude)**/package-lock.json' ...` on each diff command.

## 3. Low-risk docs and tests (summary only)
Docs (`docs/`, `README`, `CHANGELOG`, `LICENSE`, `*.md`, `*.rst`, `*.txt`, `*.adoc`) and tests (`test/`, `tests/`, `__tests__/`, `spec/`, `test_*`, `*_test.*`, `*.spec.*`, `*.test.*`) appear only as a file and line count, with **no line comments**.

**Exception (risky-path override):** if a doc or test file's path matches a risky keyword (for example under an `auth/` folder), it's reviewed in full like any other risky file. The review may still note that tests don't cover an edge case the code introduces.

Low-risk pattern (case-insensitive), exactly as Code Review Bot uses it:
```
(^|/)(docs?/|README|CHANGELOG|LICENSE)|\.(md|rst|txt|adoc)$|(^|/)(tests?|__tests__|spec)/|(^|/)test_[^/]*$|_test\.[a-z]+$|\.(spec|test)\.[a-z]+$
```
A file is low-risk only if it matches the low-risk pattern **and not** the risky pattern.

## 4. Risky paths (deepest review)
A file gets extra scrutiny if its **path or changed content** matches any of these keywords (case-insensitive):

> auth, security, secret, jwt, token, permission, rbac, acl, middleware, payment, billing, config, settings, .env, appsettings, credential, password, crypto, oauth, sso, login, session, cors, policy

Risky pattern (case-insensitive), exactly as Code Review Bot uses it:
```
(auth|security|secret|jwt|token|permission|rbac|acl|middleware|payment|billing|config|settings|\.env|appsettings|credential|password|crypto|oauth|sso|login|session|cors|policy)
```
So a one-line change to a security config, a gateway filter, `appsettings`, a Kubernetes manifest with secrets or env vars, or anything touching tokens is read very carefully.

## 5. Severity rubric and gating
Each finding gets one of three severities: **High**, **Medium** or **Low**.

| Severity | What it usually means | Examples of the kind of thing flagged | Gate |
|---|---|---|---|
| **High** | Likely to break something, expose data or open a security hole if merged. Fix it before merge. | Role or access checks removed; secrets committed to source; auth disabled or spoofable headers trusted; a deploy that references a Secret or file that doesn't exist; data silently corrupted or lost | **Blocks** |
| **Medium** | A real bug, risk or gap that will bite under some conditions: edge cases, failure paths, load or a specific environment. Expected to be fixed or explicitly discussed. | Error swallowed and treated as success; client and server rules disagree; unbounded work on a request path; missing timeout; timezone mismatch; a new collection with no data migration | **Blocks** |
| **Low** | Minor correctness, clarity or hygiene issues. Cheap to fix and worth doing. | Comment or doc that no longer matches the code; unreachable branch; noisy logging; missing test case for an edge path; mislabelled script | **Advisory**: listed in the report and the final summary, never blocks |

- **High and Medium both block:** one or more open High or Medium findings (including a prior-round High/Medium finding not fixed at `HEAD`) → `ACTIONABLE_FINDINGS` (reported as `FAIL` by the gate).
- **Low stays advisory:** only Low findings (or none) → `CLEAN`, with the Low notes listed as advisory.

Each finding is also tagged with a **category**: `bug`, `security`, `correctness`, `lean` or `promotion`.

Alongside the findings, the review gives a **promotion risk** rating (low, medium or high, with a one-line reason) and the **impact areas**.

## 6. The 17 common issues
These are the themes that come up again and again in recent reviews, with generic examples:

1. **Missing auth or role checks.** A role rule is replaced with "authenticated", or a new page or link skips the access check its sibling pages have.
2. **Trusting the client.** Org id, role or user email comes from headers or the body instead of a verified token.
3. **Fail-open error handling.** An authz or validation exception is caught, logged, and the request is allowed anyway.
4. **Secrets in source.** API keys, DB passwords or SAS URLs end up in `.env`, YAML or pipeline files.
5. **Null handling.** A failed or partial response becomes `null`, and the save then wipes existing fields.
6. **Errors treated as success.** `catch` returns empty or 0, and the caller carries on as if it worked.
7. **Client vs server validation mismatch.** Different limits, file types or cutoff dates on the UI and the API.
8. **Timezone bugs.** The UI parses local midnight while the server uses UTC, so records near the cutoff flip.
9. **Unbounded queues or thread pools.** Fire-and-forget async on a common pool, or a fixed pool with an unbounded queue.
10. **Missing timeouts.** `Future.get()` or HTTP calls with no timeout, or a pipeline job shorter than the step it waits on.
11. **Config without defaults.** A new env var has no default, or a referenced Secret or key doesn't exist in the target environment.
12. **Logging too much at INFO or DEBUG.** Full job or tenant lists logged on every request.
13. **Full-body fetches.** Whole documents loaded with no projection, or a full response read and then discarded.
14. **Missing data migrations.** Data moved to a new collection or field without migrating what's already there.
15. **Un-indexed queries.** New query patterns without an index, or an index created on the request path.
16. **Code not wired in.** A filter or helper that's correct and tested but never attached or called.
17. **Stale comments and docs.** A comment claims a date or behaviour the code doesn't have.

## 7. Prior-round finding verification (round 2+)
Local adaptation of Code Review Bot's earlier-thread verification. From round 2 on, the Code Reviewer receives the **prior round's `code-review-report.md`** (never `builder-report.md` or any other claim about what was fixed):

1. Read every High and Medium finding of the prior round (and note its Low findings).
2. **Never take any claim at face value.** Verify each prior High/Medium finding directly against the actual code at `HEAD` (read the relevant files, callers, config and sync code). A commit message, code comment, or a Builder's or developer's "fixed" statement is not evidence.
3. Record, per prior finding, its id, severity, location, and what the code at `HEAD` shows, with `<file>:<line>` evidence.
4. A prior High/Medium finding counts as **fixed only when the code actually changed** to address it. If it is still present at `HEAD`, it stays open and keeps blocking, listed again under Findings.
5. New issues introduced by the fixes are new findings on their changed lines.

## 8. Blocked or empty is not clean
- If the diff has **no reviewable changed lines** after exclusions, the verdict is **`NO_CHANGE`**, never `CLEAN`.
- If the Code Reviewer fails, returns nothing, or its report can't be parsed (no `HEAD`, no `VERDICT`, a missing Findings or Prior-round section, or a finding without file:line or severity), the verdict is **`BLOCKED`**, never `CLEAN`, never zero findings.

## 9. Out of scope for this review
- Functionality against the request criteria and the approved design (linqx-dev-loop's Judge).
- Architecture graph updates (linqx-dev-loop's post-loop architecture graph step).
- Pull request metadata and anything on Azure DevOps.
