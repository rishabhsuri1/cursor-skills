---
name: linqx-ops-offline-sync
description: "LINQX frac-pro-ops fracproop-ui (Angular 9.1) operations module: one write path for offline queueing and direct API calls, with idempotency keys and 409/412 conflict handling. Use when a change touches writes in the operations module, offline queueing, IndexedDB (DbContextService), sync services, src/sw-sync.js or the operations *-data.service.ts files."
license: UNLICENSED
metadata:
  author: Rishabh Suri (LINQX team, WalkingTree Technologies)
  version: 1.1.1
---
# Operations module: one write path for offline and direct API (Angular 9.1)

## Rules
- Every write (create, update, delete) in the operations module goes through ONE service: the entity's data service extending `SyncableService` (`_services/syncable.interface.ts`). New writes must use or extend that service; don't add a parallel one.
- That service generates one idempotency key per logical write (for example a UUID sent as an `Idempotency-Key` header and stored with the record) and keeps it for the life of that write.
- Order: try the direct API first. If the call fails (offline, timeout, 5xx), queue the same request with the same key into IndexedDB through `DbContextService`. Never generate a new key on retry.
- Replays reuse that key and that service's path: `activity-log-sync.service.ts`, the other sync services, and `src/sw-sync.js` must send the stored key and must not rebuild the request another way.
- Components never inject `HttpClient` and never write to IndexedDB (`idb` or `DbContextService`) directly. They call the data service only.
- Never mix direct API calls and offline-queue calls in one flow. Each user action takes exactly one path through the service.
- Conflicts: treat server 409 (key already used, so the write already landed) as success-and-dequeue, and 412 (stale ETag/If-Match) as a conflict handled through the existing `chemical-sync-conflict.service.ts` pattern. Don't overwrite silently.
- Angular 9.1 APIs only: NgModule components, RxJS 6 operators, `HttpClient`/`HttpHeaders`. No standalone components, signals, `inject()` or `@angular/pwa` APIs from newer versions.
- Server side (idempotency keys, ETag/If-Match, 409/412 responses): follow the 302-frameworks-spring-boot-rest skill.

## Files this covers (fracproop-ui/src/)
- `app/operations/` (overview, maintenance, consumable, consumable-summary, checklist, shift-report, iron-failure-report)
- `app/current-job/operation-sub-page/operation-sub-page.component.ts`
- IndexedDB store: `app/_services/db-context.service.ts` (DbContextService, `idb`)
- Sync and conflicts: `app/_services/activity-log-sync.service.ts`, `app/_services/chemical-sync-conflict.service.ts`, `app/_services/syncable.interface.ts`, `sw-sync.js`
- Direct-API data services used by the operations components: `app/_services/operations-overview-data.service.ts`, `maintenance-entry-data-service.ts`, `pending-maintenance-entry-data-service.ts`, `consumable-delivery-data.service.ts`, `activity-log-entry-data.service.ts`, `check-list-data.service.ts`, `iron-failure-report-data.service.ts`, `pending-iron-failure-data-service.ts`, `on-site-equipment-data.service.ts`
