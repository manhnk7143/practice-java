## 1. Overview

### 1.1. Applicable Versions

### 1.2. Summary
**Actual:** Legacy records have `codeId ≠ codeValue` (e.g. `codeId=LABELCHECK`, `codeValue=awx.check.label`). New registration only checks duplicates by `codeId` (PK), so the same `codeValue` can be re-registered under a different `codeId`.

**Expected:** "Key" column always shows `codeId` (List & Detail, Label & Option). Duplicate check on registration is standardized to `codeValue`.

**Solution:** Extend `create-node-label` duplicate validation to also check against existing `codeValue`, not just `codeId`. No DB or existing-data changes.

## 2. Requirements

- List & Detail "Key" column shows `codeId`, not `codeValue` — for both Label and Option.
- New registration is rejected if the value already exists as any record's `codeValue`, not only on `codeId` collision.
- Legacy data (`codeId ≠ codeValue`) stays untouched; same rule applies to old and new data alike.

## 3. Mechanism Analysis

### 3.1. DB Impact

#### 3.1.1. DDL (optional)
None. Table `tbl_cmn_code` (`Code` entity) already has primary key `(CODE_TYPE, CODE_ID)` and a plain, non-unique `CODE_VALUE` column — no structural change required.

#### 3.1.2. Init Data (optional)
None. Existing dev/test data (`LABELCHECK`, `SANDBOX`, etc.) that reproduces the bug is left as-is; see Further Considerations regarding potential cleanup.

### 3.2. API Impact

| Method | Endpoint | Controller / Method | Impact |
|---|---|---|---|
| POST | `/v1/api/node-label/node-label/list` | `StandardNodeLabelMgmtController.getNodeLabelList` | Controller now binds the "Key" search field to `codeValue` (previously `codeId`) and the "Name" search field to `codeValueNm`. Query in `CodeRepository.retrieveNodeLabelList` / `retrieveNodeLabelListCount` filters by `CODE_VALUE`. Response fields unchanged. |
| POST | `/v1/api/node-label/node-label` | `StandardNodeLabelMgmtController.getNodeLabelDetail` | No change — "Key" is read-only in Detail and already displays `codeId`. |
| POST | `/v1/api/node-label/node-label-option/list` | `StandardNodeLabelMgmtController.getNodeLabelOptionList` | Same shape as the label list: "Value" search field binds to `codeValue`, "Name" to `codeValueNm`; option list query filters by `CODE_VALUE`. |
| POST | `/v1/api/node-label/create-node-label` | `StandardNodeLabelMgmtController.insertNodeLabel` → `StandardNodeLabelMgmtServiceImpl.createNodeLabel` | **Logic change.** Service now sets `codeId = codeValue` from the user input, then rejects the request if the value already exists as any record's `codeValue` (or as another record's `codeId`) within the same `codeType`. No request/response field change. |
| POST | `/v1/api/node-label/update-node-label` | `StandardNodeLabelMgmtController.updateNodeLabel` → `updateNodeLabel` | Same duplicate-value guard is applied on update, excluding the record itself. In practice this is a defensive check — the Detail screen keeps "Key" read-only, so it should not trigger in normal use. |

### 3.3. UI Impact (optional)
List (Label & Option): "Key"/"Value" column binds to `codeValue`; the "Key"/"Value" search box maps to `codeValue`; the "Name" search box maps to `codeValueNm`. Detail: no change — "Key" is already read-only. Registration screen shows a new duplicate-key error message when the check rejects the request.

## 4. Architecture Decision
Extend the duplicate check to cover `codeValue` instead of migrating legacy data, since Higher Requirements require backward compatibility and migrating `codeId` risks breaking downstream consumers (e.g. K8s node selectors). For new records the create path sets `codeId = codeValue`, so both stay in sync going forward — scope is display + duplicate-check only.

## 5. Restrictions
- No DB schema change; existing mismatched data untouched.
- Only UI display and duplicate-check criteria change.

## 6. Further Considerations
- Fix only blocks *future* duplicates — existing duplicate rows are not auto-cleaned.
- Open: scope of the option duplicate check (per-parent vs. global across `codeType`).

## 7. References
- Confluence: *R26033_Change Standard Node Label Key Display Criteria* (content supplied as screenshots; original page URL not provided).

## 8. Other
None.

---

## Open Questions

| # | Question | Raised By | Status |
|---|---|---|---|
| 1 | List/Detail "Key" column: display `codeId` or `codeValue`? | Dev | Resolved — per Jira AC, "Key" column shows `codeId` (Label & Option). |
| 2 | Exact comparison rule for duplicate `codeValue` (case sensitivity, whitespace trimming, exact vs. partial)? | Dev | Resolved — exact-match comparison, no trim applied in this ticket. |
| 3 | Should the duplicate check also apply on `update-node-label`? | Dev | Resolved — "Key" is read-only in Detail; guard is kept as a defensive check only. |
| 4 | For Standard Node Label Options, should the duplicate check be scoped to the parent label (`upperCodeId`) or applied globally across the `codeType`? | Dev | Open |
| 5 | Should the pre-existing duplicate dev/test data (`LABELCHECK` vs. `awx.check.label`) be cleaned up as part of this ticket, or left untouched? | Dev | Open |
