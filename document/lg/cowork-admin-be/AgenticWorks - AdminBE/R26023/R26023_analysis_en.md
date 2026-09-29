# R26023 — Approval Task History / Approver Change History Improvement

## 1. Overview

### 1.1. Applicable Versions
TBD

### 1.2. Summary
Currently, when an approval task is hard-deleted from `tae_approval_mgmt`, the associated history records in `tae_approval_mgmt_hist` lose their JOIN target and become invisible on the Approval Task History and Approver Change History screens. This ticket improves the delete behavior to use **soft delete** (`del_yn` flag) so that history data remains accessible even after a task is deleted.

---

## 2. Requirements

1. **Soft delete**: Deleting an approval task sets `del_yn = 'Y'` instead of physically removing the record.
2. **Filter active records**: All list/detail/duplicate-check queries must include `del_yn = 'N'`.
3. **Preserve history**: History queries JOIN `tae_approval_mgmt` without filtering `del_yn`, so all operations remain visible even after deletion.
4. **Restore on re-register**: If `approvalId` exists with `del_yn = 'Y'`, restore it (`del_yn = 'N'`, insert history `NW`) instead of throwing a duplicate error.

---

## 3. Mechanism Analysis

### 3.1. DB Impact

| Table | Change |
|---|---|
| `tae_approval_mgmt` | Add `DEL_YN VARCHAR(1) NOT NULL DEFAULT 'N'` + backfill existing rows |
| `tae_approval_mgmt_hist` | No change |
| `tae_approver_mgmt` | No change |
| `tae_approver_mgmt_hist` | No change |

```sql
ALTER TABLE tae_approval_mgmt ADD COLUMN DEL_YN VARCHAR(1) NOT NULL DEFAULT 'N';
UPDATE tae_approval_mgmt SET DEL_YN = 'N';
```

---

### 3.2. API Impact

#### POST `/v1/api/approval/list` — `ApprovalController.list` → `ApprovalServiceImpl.retrieveApprovalPage`
- **Change**: add `del_yn = 'N'` filter to the underlying repository query `retrieveApprovalList`.
- Input/output fields: no change.

#### POST `/v1/api/approval/download-list` — `ApprovalController.downloadList`
- **Change**: same underlying query as list — inherits `del_yn = 'N'` filter automatically.

#### GET `/v1/api/approval/{approvalId}` — `ApprovalController.get` → `ApprovalServiceImpl.retrieveApproval`
- **Change**: `ApprovalRepository.retrieveApproval` must filter `del_yn = 'N'` (or throw 404 if soft-deleted).

#### POST `/v1/api/approval/create` — `ApprovalController.create` → `ApprovalServiceImpl.insertApproval`
- **Current logic**: `checkApprovalExists(approvalId)` checks if the record exists → throws `err.3.duplicateInfo`.
- **New logic**:
  - If `approvalId` exists with `del_yn = 'N'` → throw duplicate error (unchanged).
  - If `approvalId` exists with `del_yn = 'Y'` → restore: set `del_yn = 'N'`, update `LAST_UPD_USER` / `LAST_UPD_TIME`, insert `ApprovalHis` with `HIST_TYPE_CD = 'NW'`, recreate approvers and conditions.
  - If `approvalId` does not exist → create new (unchanged).

#### POST `/v1/api/approval/delete` — `ApprovalController.delete` → `ApprovalServiceImpl.deleteApproval`
- **Current logic**: `approvalRepository.delete(approval)` (hard delete).
- **New logic**: set `approval.delYn = 'Y'`, update `LAST_UPD_USER` / `LAST_UPD_TIME`, save. History insert with `HIST_TYPE_CD = 'RM'` remains unchanged.
- Note: `tae_approver_mgmt` records and `tae_approval_condition_mgmt` records can be kept or soft-deleted depending on team decision (see Open Questions).

#### POST `/v1/api/history/approval-change/list` — `HistoryController.approvalChangeList`
- **Change**: the JOIN between `tae_approval_mgmt_hist` and `tae_approval_mgmt` must NOT filter by `del_yn` (must include soft-deleted approval rows so history is visible).
- Input/output fields: no change.

#### POST `/v1/api/history/approver-change/list` — `HistoryController.approverChangeList`
- **Change**: same as above — JOIN to `tae_approval_mgmt` must not filter `del_yn`.
- Input/output fields: no change.

---

### 3.3. UI Impact
No UI changes. The Approval Task History and Approver Change History screens already display data; the fix is purely backend.

---

## 4. Architecture Decision

**Soft delete via `del_yn` flag** is chosen because existing history tables already use `APPROVAL_ID` as a FK reference; keeping the parent record with a flag is the minimal-impact approach.

The `checkApprovalExists` method must be updated to check `del_yn = 'N'` only, so that a previously deleted `approvalId` is not considered a duplicate.

---

## 5. Restrictions

- The `del_yn` filter must be applied consistently across ALL approval read queries to prevent deleted records from appearing in the active list.
- History queries must explicitly **not** apply `del_yn` filter on the `tae_approval_mgmt` JOIN, otherwise history for deleted approvals will be invisible.
- If `tae_approver_mgmt` records are deleted during soft-delete of an approval, they must be re-created during re-registration. Confirm with team whether approvers should also be soft-deleted or hard-deleted (see Open Questions).

---

## 6. Further Considerations

- **Ordering of history entries**: The history screen relies on `LAST_UPD_TIME` (or `APPROVAL_HIST_ID` sequence) for chronological ordering. Verify that re-registration timestamps do not conflict with previous history timestamps.
- **Duplicate `approvalId` generation**: `approvalId` is generated as `APRV + clusterId + targetCd + taskCd`. If a soft-deleted approval is not restored but a new one is created for the same combination, IDs would collide. The restore pattern handles this correctly.
- **Concurrent requests**: If two requests simultaneously try to re-register the same soft-deleted `approvalId`, a race condition could result in duplicate restore. Transactional lock or optimistic locking should be considered.
- **`checkApprovalReqExists` guard**: The existing guard (throws error if an ongoing approval request exists) applies to update and delete operations. Confirm whether it also applies to re-registration.

---

## 7. References

- Confluence: https://wire.lgcns.com/confluence/spaces/BDP/pages/1552735455/R26023_%EC%8A%B9%EC%9D%B8%EC%97%85%EB%AC%B4%EC%9D%B4%EB%A0%A5+%EC%8A%B9%EC%9D%B8%EC%9E%90%EB%B3%80%EA%B2%BD%EC%9D%B4%EB%A0%A5+%EA%B0%9C%EC%84%A0
- Entity: `Approval.java` → `tae_approval_mgmt`
- Service: `ApprovalServiceImpl.java` — `deleteApproval()`, `insertApproval()`
- History: `HistoryController` → `POST /v1/api/history/approval-change/list`, `POST /v1/api/history/approver-change/list`

## 8. Other
N/A

---

## Open Questions

| # | Question | Raised By | Status |
|---|---|---|---|
| 1 | When soft-deleting an approval task, should `tae_approver_mgmt` records also be soft-deleted (add `del_yn`) or hard-deleted as currently? If hard-deleted, they must be re-created on re-registration. | Dev | Open |
| 2 | Should `tae_approval_condition_mgmt` records be preserved on soft-delete? | Dev | Open |
| 3 | Should the `GET /v1/api/approval/{approvalId}` endpoint return a 404 for a soft-deleted approval, or return the record with `del_yn = 'Y'`? | Dev | Open |
