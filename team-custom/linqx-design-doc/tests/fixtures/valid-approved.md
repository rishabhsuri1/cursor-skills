Change summary (v0.1, 23 Dec 2026): add district filter to the districts list endpoint.

| Field | Value |
|---|---|
| Title | District filter (US 171447) |
| Story | 171447 (User Story, Active, rev 3) |
| Parent | Feature 170000 "Districts" |
| Related | none |
| Area path | LINQX |
| Codebase | frac-pro-ops @ `d218ae61bb58653a5185f4ae4cb1b79989067381` (`origin/unified_production`, committed 20 Dec 2026) |
| Author | developer |
| Reviewers | tech lead |
| Date | 23 Dec 2026 |
| Status | Approved, **v0.1** |

### Change log
| Date | Version | Change |
|---|---|---|
| 23 Dec 2026 | v0.1 | First draft |

# Technical Design Document: District filter

## 1. Goals / Non-goals
### 1.1 Goals (from US 171447 acceptance criteria)
| # | AC group | AC text |
|---|---|---|
| AC1 | Listing | The list can be filtered by district |
### 1.2 Non-goals
- Export changes

## 2. Current state (with evidence)
### 2.1 Request flow today
The UI calls `GET /api/district/v1/districts/` (`DistrictServiceController.java` L41-47).

## 3. Architectural boundary
Not applicable: single component.

## 4. Detailed design
### 4.1 AC1 — filter by district
Add an optional `districtId` query parameter.

## 5. Component-by-component change list
### 5.1 frac-pro-ops backend (district-service)
- DistrictServiceController: optional districtId parameter

## 6. Testing, rollout & backward compatibility
- Unit: controller test for the filter
- Backward compatibility: parameter optional
- UAT checklist: AC1 filter returns only that district

## 7. Effort estimate proposal (AI-assisted, not an ADO estimate)
> Proposal only, not an ADO estimate. Assumes implementation by AI coding with linqx-dev-loop and Cursor, not hand-coding.

| Area | Scope | AI implementation (linqx-dev-loop) | Human review, verification, QA, PR merge | Total |
|---|---|---|---|---|
| Backend (district-service) | filter param | 1 h | 1 h | 2 h |
| **Total** | | | | **2 h (≈ 0.25 day)** |

## Open questions
1. Should the filter accept multiple district ids?
