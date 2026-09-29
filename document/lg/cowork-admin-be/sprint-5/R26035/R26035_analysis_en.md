# R26035 — Gateway API Listener Management Improvement

Applies to: v1.5 · Jira: `SVBPP049-2976` (admin-be) / `IT250221R-4458` (portal-backend)

## 1. Summary

Today a single listener (a row in `tae_gateway_listener` — a **logical listener**, not a physical Kubernetes Gateway listener) can serve both Host-based and Path-based routes with no control from the system. As a result, a customer may need certificates for both URL forms without ever being warned.

Solution: every listener must declare its **supported routing method**, together with stricter HOST_NAME validation and stricter reference checks on delete.

| UI | DB | Meaning |
|---|---|---|
| Host-based only | `SUBDOMAIN_ONLY` | Only Host-based routes can be attached |
| Path-based only | `PATH_ONLY` | Only Path-based routes can be attached |
| Host & Path | `SHARED` | Both types can be attached |

## 2. Requirements

| # | Requirement | On violation |
|---|---|---|
| R1 | New column `LISTENER_ROUTE_CAPABILITY`; required on create; shown on the list screen (next to HOST_NAME) and the detail screen | — |
| R2 | A new HOST_NAME must be a fixed domain: no `*`, scheme, port or path. Never applied retroactively to existing data | 400 |
| R3 | HOST_NAME must be unique **system-wide** by canonical form (lowercase; trailing dot ignored when comparing), compared only against `DEL_YN='N'` listeners | 409 + guidance to expand the existing listener to `Host & Path` |
| R4 | Capability may only be **expanded**: `SUBDOMAIN_ONLY`→`SHARED` (runs the R5 checks), `PATH_ONLY`→`SHARED` (skips them). No narrowing, no sideways switch. Update must not change HOST_NAME / protocol / listener name / port | 400 |
| R5 | A path-capable listener (`PATH_ONLY`/`SHARED`), on create or when expanding from `SUBDOMAIN_ONLY`: (a) must not exactly match the effective hostname of an existing `DEFAULT`/`CUSTOM` Host Route in the same cluster; (b) must not use a host name reserved for Default Routes. `SUBDOMAIN_ONLY` is exempt from both | (a) 409 · (b) 400 |
| R6 | A listener/Gateway still referenced by `tae_route_mgmt.LISTENER_ID`, `tae_anly_env_create_mgmt.HTTP_SUBDOMAIN_LISTENER_ID` or `tae_infer_env_network.HTTP_SUBDOMAIN_LISTENER_ID`/`HTTP_PATH_LISTENER_ID` cannot be deleted; the whole transaction rolls back | 409 |
| R7 | v1.5 migration: add the column, backfill every existing listener to `SHARED`, keep existing HOST_NAME values unchanged (wildcards included) | — |
| R8 | Out of scope: creating/managing Routes, selecting a listener for an environment, judging certificates / `certificateRefs`, path conflicts between Routes | — |

## 3. Technical changes

### 3.1. Database

One new column: `tae_gateway_listener.LISTENER_ROUTE_CAPABILITY` (varchar 20). No unique constraint is added — the duplicate check is done by Admin BE at the application layer.

Script: **portal-backend** `schema/awx/latest/02_ddl_alter_foundation.sql`, in 4 steps: `ADD COLUMN ... NULL` → backfill `SHARED WHERE IS NULL` → add the listener id columns to the 2 environment tables → `MODIFY COLUMN ... NOT NULL`.

> ⚠️ On the dev environment the last step **has not been executed**, so the column is still nullable. One `NULL` row already slipped in (inserted manually), which makes updating that listener return `400 invalidListenerCapabilityTransition` — an error that misrepresents the real cause. DevOps needs to run the remaining step before release.

### 3.2. API

No API is added or removed; paths and the `SAU` authority stay the same.

| Method | Endpoint | Change |
|---|---|---|
| POST | `/v1/api/cluster/gateway-listener/list` | Response adds `listenerRouteCapability` |
| GET | `/v1/api/cluster/gateway-listener/{gatewayListenerId}` | Response adds the field; now filters `DEL_YN='N'` — a deleted listener returns `404` (fixes the old `findById` bug) |
| POST | `/v1/api/cluster/gateway-listener/create` | Request adds `listenerRouteCapability` (**required**) plus the R2/R3/R5 validations |
| POST | `/v1/api/cluster/gateway-listener/update` | Request adds `listenerRouteCapability` (optional, for expansion only); applies the R4 matrix |
| POST | `/v1/api/cluster/gateway-listener/delete` | Extended reference check (R6) |
| POST | `/v1/api/cluster/gateway/delete` | Rejected if **any** child listener is referenced |
| POST | `/v1/api/cluster/gateway-listener/get-port` | Unchanged |

**Validation order on create:** protocol → capability null check → HOST_NAME format → global canonical duplicate → (path-capable only) reserved name → duplicate against other path-capable listeners in the same cluster → Host Route conflict → resolve port/physical listener name → save.

### 3.3. Error table

| Case | HTTP | Message code |
|---|---|---|
| Invalid HOST_NAME format | 400 | `awx.admin.invalidListenerHostName` |
| Missing capability | 400 | `err.7.isRequired` |
| Invalid capability transition | 400 | `awx.admin.invalidListenerCapabilityTransition` |
| Host name reserved for Default Routes | 400 | `awx.admin.reservedListenerHostName` |
| Duplicate active HOST_NAME | 409 | `awx.admin.duplicateHostName` |
| Conflict with a Host Route hostname | 409 | `awx.admin.listenerHostNameConflict` |
| Listener/Gateway still referenced | 409 | `awx.admin.listenerInUse` |
| Listener deleted / not found | 404 | ❌ still a **hard-coded** string `"Gateway listener not found: "` (3 places) |

> Messages are stored in the `tbl_dctnr_mgmt` table. The key `awx.admin.duplicateHostName` already existed before this ticket and currently reads only `"This hostname is already in use."` — it is **missing the guidance to expand the existing listener to Host & Path** that the requirement asks for → the content must be updated for all 5 languages (en/ko/ja/de/pl).

## 4. Architecture Decision

| # | Decision | Why / trade-off |
|---|---|---|
| 1 | Also reject duplicates against other path-capable listeners in the same cluster (`findActivePathCapableHostNamesByClusterId`) → `409` | Not in the spec; prevents two listeners owning one hostname. Cost: 1 extra query |
| 2 | Strip the `*.` prefix on both sides of the canonical comparison | A legacy wildcard and its base domain count as one hostname. Stricter than the spec: while `*.awx.lgcns.com` exists, `awx.lgcns.com` cannot be registered |
| 3 | Accept ASCII domains only (RFC-style labels); reject single-label, IPv4, > 253 chars, labels > 63 chars, IDN | Keeps the canonical rule simple; avoids two spellings of one domain failing to match |
| 4 | Derive the reserved host name from the environment naming convention (`-aer<n>` / `-inf<n>`) with a regex on the first label | The requirement never defines it — a developer assumption; the BA should confirm, and it must be revisited if the convention changes |
| 5 | Check references with `COUNT(1)` native queries grouped in a new `GatewayListenerReferenceRepository` | Leaves the flows already using the 2 environment entities untouched; trade-off: no ORM-level relationship |

## 5. Portal & UI

- The Portal also enforces the capability before creating an HTTPRoute: `validateHttpRouteListener()` → `400 awx.gateway.listener.capabilityMismatch`. `RouteHostingType` is derived from the request itself (`hostPrefix` not blank → `SUBDOMAIN`, otherwise → `PATH`).
- **The capability never appears in the HTTPRoute YAML.** The field it actually affects is `spec.hostnames`: `SUBDOMAIN` → `["<hostPrefix>.<HOST_NAME>"]`, `PATH` → `["<HOST_NAME>"]`. `parentRefs[].sectionName` comes from the listener name (http/https) and is independent of the capability.
- UI: `Listener Name` and `Port` are auto-filled from Protocol and **disabled** (the BE overwrites them with values read from the Gateway on Kubernetes). The detail screen only offers the options allowed for expansion, so the BE guard `invalidListenerCapabilityTransition` **cannot be reached through the UI** (it is covered by unit tests only). The Delete action sits in the `"..."` menu on the detail screen.

## 6. Restrictions

- HOST_NAME cannot be changed after creation; a capability can only move one way, towards `SHARED`.
- No more than one active listener may share the same canonical HOST_NAME system-wide.
- The duplicate check is a read-then-write, so there **is a race condition**; the requirement accepts it (no unique constraint, no distributed lock).
- The conflict check applies only to `DEFAULT`/`CUSTOM` routes; `TEST` routes are excluded.

## 7. Risks / remaining work

| # | Item | Severity |
|---|---|---|
| 1 | `LISTENER_ROUTE_CAPABILITY` is still nullable on dev (the final migration step has not run) | High |
| 2 | The `duplicateHostName` message lacks the expansion guidance required by the requirement | Medium |
| 3 | The 404 "listener not found" error is still hard-coded — no message code and no "refresh the list" guidance | Medium |
| 4 | Missing regression unit test: updating the external port of a listener whose HOST_NAME is a wildcard | Medium |
| 5 | `RouteMgmtRepository` and `findFirstByHostNameAndDelYn` are now dead code | Low |

## 8. Open questions

8 of the 10 original questions were answered by the implementation. Remaining:

| # | Question | Status |
|---|---|---|
| 5 | What should happen to the `domainType` field in `RetrieveGatewayListenerOutput`? The API still returns `"domainType": null` | Open |
| 8 | Should the environment reference check filter by status? The current code treats any non-NULL listener id as "in use" | Open |

## 9. References

- Original requirement: `requirement-sprint-05/R26035_Gateway API 리스너 관리 체계 개선.html`
- **admin-be** `feature/SVBPP049-2976`: `ClusterServiceImpl` (the `*GatewayListener*` methods + `deleteGateway`), `GatewayListenerReferenceRepository` (new), `GatewayListenerRepository`, `ListenerRouteCapability` (new), `ClusterRequest`/`ClusterInput`/`ClusterOutput`/`ClusterMapper`, the `GatewayListener` entity
- **portal-backend** `feature/IT250221R-4458` (module `awx-foundation`): `ListenerRouteCapability`, `RouteHostingType`, `GatewayListenerServiceImpl.validateHttpRouteListener()`, `HttpRouteService.buildHostnames()`, the migration script
- Related documents: `R26035_dev-code-review-vi.md` (detailed code review), `R26035_scenario-shared-vi.md` / `R26035_scenario-thuc-te-vi.md` (scenarios), `R26035_TC.xlsx` (test cases)
