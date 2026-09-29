# R26024 — Remove Cluster Type Column / On-Premise UI Display Change

## 1. Overview

### 1.1. Applicable Versions
TBD

### 1.2. Summary
The Cluster management screens currently show a "Cloud Type" column and a "Scalable" checkbox that are not meaningful to administrators. This ticket cleans up the UI by: removing the "Cloud Type" column from the list (keeping "Cluster Type" column which now shows `cloudTypeNm`), removing the "Scalable" checkbox from create/detail, populating the "Cluster Type" dropdown from the `CLOUDTP` common code API, adding "On-Premise" (`codeId=default`) to that code list, and replacing the "Cloud Type" filter on the Resource Quota screen with a "Category" (`instCategory`) filter.

---

## 2. Requirements

1. **Common code**: Add "On-Premise" entry to the `CLOUDTP` code list with `codeId = "default"`.
2. **Cluster list screen**: Remove the "Cloud Type" column. The existing "Cluster Type" column remains and now displays `cloudTypeNm` (resolved from `CLOUDTP`).
3. **Cluster create / detail screen**:
   - Remove the "Scalable" checkbox.
   - The "Cluster Type" dropdown is populated from the common code API with `codeType = CLOUDTP`.
   - Backend receives and saves `cloudType` without any logic change.
4. **Resource Quota search**: Remove the "Cloud Type" filter; add a "Category" (`instCategory`) filter in its place. The dropdown options for this filter are populated from a new API: `GET /v1/api/resource/quota/on-premise/node-type-options`.

---

## 3. Mechanism Analysis

### 3.1. DB Impact

#### 3.1.1. DDL
No DDL changes. The `tae_cluster_mgmt` table already has both `clusterType` and `cloudType` columns.

#### 3.1.2. Init Data
Add a new entry to the `CLOUDTP` common code group:
- Code value: a new code representing "On-Premise" (e.g., `default` or a dedicated code)
- Display name: `On-Premise`

This allows the FE dropdown to list "On-Premise" alongside existing entries. The exact code value must be confirmed (see Open Questions).

---

### 3.2. API Impact

#### POST `/v1/api/cluster/list` — `ClusterController` → cluster list
- **Change**: Remove `cloudTypeNm` (or `cloudType`) field from the response so the FE no longer renders the "Cloud Type" column. Ensure `clusterTypeNm` is populated with `cloudTypeNm` (resolved from `CLOUDTP`) so the "Cluster Type" column displays the correct label.
- Input: no change.

#### POST `/v1/api/cluster/create` — cluster create
- **Change**: No backend logic change. FE sends `cloudType` value from the CLOUDTP dropdown selection. Backend saves as-is.
- Input/output: no change at the API contract level.

#### POST/GET `/v1/api/cluster/{clusterId}` — cluster detail/edit
- **Change**: Ensure the response includes `cloudType` and `cloudTypeNm` (resolved from `CLOUDTP`) so the edit screen populates the Cluster Type dropdown correctly.

#### POST `/v1/api/resource/quota/on-demand/list` — `ResourceQuotaController.retrieveResourceQuotaOnDemandList`
- **Current**: `RetrieveResourceQuotaOnDemand` request contains a required `cloudType` field.
- **Change**:
  - Remove `cloudType` from the request (or make optional and ignored).
  - Add `instCategory` as an optional search filter.
  - Update service/repository to filter by `instCategory` instead of `cloudType`.
- Output: no change.

---

### 3.3. UI Impact

- **Cluster list**: "Cloud Type" column removed; "Cluster Type" column stays and shows `cloudTypeNm`.
- **Cluster create / detail**: "Scalable" checkbox removed; "Cluster Type" dropdown populated from `codeType=CLOUDTP` common code API.
- **Resource Quota search**: "Cloud Type" filter removed; "Category" (`instCategory`) filter added.

---

## 4. Architecture Decision

The `clusterType` field (always `"ONP"`) is an internal classification that has no display value for administrators. Rather than removing it from the DB or API, the UI simply stops showing it and instead uses `cloudType` (mapped via `CLOUDTP` code group) as the user-facing selector. This keeps backend logic unchanged and requires only:
- A new common code entry in `CLOUDTP`
- FE mapping logic for the "On-Premise" → `cloudType = "default"` case
- Minor API response cleanup (remove `clusterTypeNm` from list output if present)

For the Resource Quota screen, replacing `cloudType` with `nodeType` as the search filter aligns the filter semantics with the displayed data (the list already returns `nodeType` per row).

---

## 5. Restrictions

- Backend business logic that uses `cloudType = "default"` internally (e.g., `ResourceQuotaServiceImpl` MEMORY/DISK handling) must NOT be changed — only the API request parameter changes.
- The `CLOUDTP` code group addition must not break existing `cloudType = "AWS"` behavior.
- If `cloudType` is currently required (`@NotBlank`) in `RetrieveResourceQuotaOnDemand`, that validation must be removed or the field made optional.

---

## 6. Further Considerations

- **Existing clusters**: Clusters already saved with `cloudType = "default"` should display "On-Premise" on the edit screen once the `CLOUDTP` code entry is added. Verify that the code lookup correctly resolves `"default"` → `"On-Premise"`.
- **On-Demand list without cloudType filter**: Removing `cloudType` from the search means the list may return records from multiple cloud types. Confirm that the FE table headers and data layout handle mixed-cloud-type rows correctly (they already include `cloudTypeNm` in the output).
- **nodeType filter**: Confirm the exact code values for `nodeType` and whether the filter should be a free-text search or a dropdown driven by a code group.

---

## 7. References

- Confluence: https://wire.lgcns.com/confluence/spaces/BDP/pages/1552737167/R26024_%ED%81%B4%EB%9F%AC%EC%8A%A4%ED%84%B0+on-premise+%EC%82%AD%EC%A0%9C
- Entity: `Cluster.java` → `tae_cluster_mgmt` (fields: `clusterType`, `cloudType`)
- Input models: `ClusterInput.java`, `ResourceQuotaRequest.java`
- Service: `ResourceQuotaServiceImpl.java` — `retrieveResourceQuotaOnDemandList(String cloudType, ...)`
- Controller: `ResourceQuotaController.java` — `POST /v1/api/resource/quota/on-demand/list`

## 8. Other
N/A

---

## Open Questions

| # | Question | Raised By | Status |
|---|---|---|---|
| 1 | ~~What code value for "On-Premise" in CLOUDTP?~~ Confirmed: `codeId=default` | Dev | Closed |
| 2 | Should `cloudType` / `cloudTypeNm` be fully removed from the cluster list API response, or just hidden on FE? | Dev | Open |
| 3 | For the Resource Quota On-Demand list without `cloudType` filter, should all cloud types be returned, or should a default be assumed? | Dev | Open |
| 4 | ~~nodeType filter~~ Confirmed: Category filter uses `instCategory` field | Dev | Closed |


## Story Description
As a System Administrator
I want to manage cluster type through a clean "Cluster Type" selector
So that I can create and view On-Premise/AWS clusters without unnecessary fields cluttering the screen

## Acceptance Criteria
- Add "On-Premise" to the common code list with codeType=CLOUDTP and codeId=default
- Cluster list screen: remove the "Cloud Type" column; the "Cluster Type" column displays the value of cloudTypeNm
- Cluster create/detail screen: remove the "Scalable" checkbox; the "Cluster Type" dropdown is populated from the common code API with codeType=CLOUDTP
- Resource Quota search: "Cloud Type" filter is removed; "Category" filter (instCategory) is added in its place

## Specification
- Add codeType=CLOUDTP, codeId=default, display name="On-Premise" to common code init data
- Cluster list API: remove cloudTypeNm from output; ensure clusterTypeNm is resolved from CLOUDTP
- Resource Quota On-Demand list API: replace cloudType param with instCategory param
- No changes to internal backend business logic or DB schema