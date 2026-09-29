# R26036 — Reflect Cluster Namespace Configuration to Admin (EN)

## 1. Overview

### 1.1. Applicable Versions
TBD.

### 1.2. Summary
Cluster-Manager now maps Logical Namespace (`development`, `inference`, ...) to Actual Namespace (`awx-development`, `awx-inference`, ...). Admin currently hard-codes the logical namespace in 2 places when calling K8s — fix these to use the actual namespace of the target cluster. Clusters without mapping keep the current behaviour.

## 2. Requirements

1. `InferenceServingServiceImpl.getInferenceServingDetail:167` — build `clusterServiceDomain` from the actual namespace instead of hard-coding `inference`.
2. `UserInfoServiceImpl.createClusterUserSharedVolume` (3 blocks around lines 1777, 1793, 1810) — drop PV/PVC name concatenation; call the check API with `{namespace (logical), userId}`.
3. Cache namespace mapping in-JVM to avoid calling Cluster-Manager on every request.

## 3. Mechanism Analysis

### 3.1. DB Impact
None.

### 3.2. API Impact

**Admin-BE APIs (internal behaviour change, public contract unchanged):**

| Method | Endpoint | Service method | Change |
|---|---|---|---|
| POST | `/v1/api/inference/serving/{inferSvcId}` | `InferenceServingServiceImpl.retrieveInferenceServingDetail` | `clusterServiceDomain` now uses the actual namespace of the target cluster instead of hard-coded `inference` |
| POST | `/v1/api/user/create` | `UserInfoServiceImpl.insertUser` | Sub-flow `createClusterUserSharedVolume` no longer composes PV/PVC names; existence is checked via Cluster-Manager with `{logical namespace, userId}` |
| POST | `/v1/api/user/upload-template` | `UserInfoServiceImpl.importExcelFileInsertUser` | Bulk user insert — shares the same sub-flow |

Additionally: internal flow `insertUserFromKeycloak` (auto-provisioning on first OAuth Keycloak login) — not a public endpoint but reuses the same `createClusterUserSharedVolume` sub-flow, so its behaviour changes too.

**Cluster-Manager APIs (called by Admin-BE):**

| Method | Endpoint | Kind | Note |
|---|---|---|---|
| GET | `/v1/api/k8s/namespace/mappings` | Newly used | Fetch full mapping per cluster, cached in-JVM once |
| POST | `/v1/api/k8s/user-shared-volume/exist-pv` | Existing — request payload changed | New request: `{namespace (logical), userId}` |
| POST | `/v1/api/k8s/user-shared-volume/exist-pvc` | Existing — request payload changed | New request: `{namespace (logical), userId}` |

**Admin internal:**
- Add `NamespaceMappingCache` (in-JVM) + `NamespaceMappingsResponse` DTO.
- `KubernetesClient`: add `resolveNamespace(clusterId, ns)` + `getNamespaceMappings(clusterId)`; change payload of `existsUserSharedPv/Pvc`.

### 3.3. UI Impact
None.

## 4. Architecture Decision

- Keep logical namespace throughout business code; convert to actual only at the boundary that calls K8s.
- In-JVM cache (`ConcurrentHashMap.computeIfAbsent`, lifetime-of-JVM). Restart Admin to refresh.
- `fallbackToOriginal=true` — clusters without mapping return the logical name → backward-compatible.

## 5. Restrictions

- Clusters without mapping must behave exactly as today.
- Logical namespace stays the canonical form in DB/DTO/log/event.

## 6. Further Considerations

- Confirm with Cluster-Manager team whether other generic APIs (`list-environment-status` at `InferenceServingServiceImpl:608`, Secret CRUD at `ClusterServiceImpl:585/665/721`) auto-resolve namespace. If not → additional fixes required.
- `K8sConstants.POSTFIX_USER_SHARED_VOLUME(_CLAIM)` has no callers after this change — can be removed.
- Testing: HYB107 for full regression; HYB017 for mapping verification (`development → awx-development`, `inference → awx-inference`).

## 7. References

- Requirement: <https://wire.lgcns.com/confluence/spaces/BDP/pages/1585992427/>
- Cluster-Manager owner: 이예진 책임/AI플랫폼Innovation팀

---

## Open Questions

| # | Question | Raised By | Status |
|---|---|---|---|
| 1 | Do `list-environment-status` (used at `InferenceServingServiceImpl:608`) and Secret CRUD APIs auto-resolve namespace? If not → additional fixes needed. | Dev | Open |
| 2 | Delete user (`KubernetesClient.deleteUserSharedVolume(clusterId, userId)`) — does Cluster-Manager sweep all zones on delete? | Dev | Open |
