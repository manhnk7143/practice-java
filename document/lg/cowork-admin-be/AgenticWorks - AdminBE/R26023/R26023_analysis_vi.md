# R26023 — Cải thiện Lịch sử Nghiệp vụ Phê duyệt / Lịch sử Thay đổi Người phê duyệt

## 1. Tổng quan

### 1.1. Applicable Versions
TBD

### 1.2. Tóm tắt
Hiện tại, khi một nghiệp vụ phê duyệt bị xóa cứng (hard delete) khỏi `tae_approval_mgmt`, các bản ghi lịch sử trong `tae_approval_mgmt_hist` mất đối tượng JOIN và không hiển thị trên màn hình Lịch sử Nghiệp vụ Phê duyệt và Lịch sử Thay đổi Người phê duyệt. Ticket này cải thiện hành vi xóa sang **soft delete** (cờ `del_yn`) để lịch sử vẫn có thể truy vấn được sau khi xóa.

---

## 2. Yêu cầu

1. **Soft delete**: Xóa nghiệp vụ phê duyệt set `del_yn = 'Y'` thay vì xóa vật lý.
2. **Lọc active**: Các query list/detail/kiểm tra trùng thêm điều kiện `del_yn = 'N'`.
3. **Bảo toàn lịch sử**: JOIN lịch sử với `tae_approval_mgmt` không lọc `del_yn` để hiển thị toàn bộ thao tác kể cả sau khi xóa.
4. **Restore khi đăng ký lại**: Nếu `approvalId` đã tồn tại với `del_yn = 'Y'` → restore (`del_yn = 'N'`, ghi history `NW`) thay vì báo lỗi trùng lặp.

---

## 3. Phân tích cơ chế

### 3.1. Tác động DB

| Table | Thay đổi |
|---|---|
| `tae_approval_mgmt` | Thêm cột `DEL_YN VARCHAR(1) NOT NULL DEFAULT 'N'` + backfill bản ghi hiện tại |
| `tae_approval_mgmt_hist` | Không thay đổi |
| `tae_approver_mgmt` | Không thay đổi |
| `tae_approver_mgmt_hist` | Không thay đổi |

```sql
ALTER TABLE tae_approval_mgmt ADD COLUMN DEL_YN VARCHAR(1) NOT NULL DEFAULT 'N';
UPDATE tae_approval_mgmt SET DEL_YN = 'N';
```

---

### 3.2. Tác động API

#### POST `/v1/api/approval/list` — `ApprovalServiceImpl.retrieveApprovalPage`
- **Thay đổi**: thêm điều kiện `del_yn = 'N'` vào query `retrieveApprovalList` trong repository.
- Input/output: không thay đổi.

#### POST `/v1/api/approval/download-list`
- **Thay đổi**: sử dụng cùng query với list → tự động có `del_yn = 'N'` filter.

#### GET `/v1/api/approval/{approvalId}` — `ApprovalServiceImpl.retrieveApproval`
- **Thay đổi**: `ApprovalRepository.retrieveApproval` phải lọc `del_yn = 'N'` (trả về 404 nếu bị soft-delete).

#### POST `/v1/api/approval/create` — `ApprovalServiceImpl.insertApproval`
- **Logic hiện tại**: kiểm tra `approvalId` tồn tại → báo lỗi `err.3.duplicateInfo`.
- **Logic mới**:
  - Nếu `approvalId` tồn tại với `del_yn = 'N'` → báo lỗi trùng lặp (giữ nguyên).
  - Nếu `approvalId` tồn tại với `del_yn = 'Y'` → restore: set `del_yn = 'N'`, cập nhật `LAST_UPD_USER` / `LAST_UPD_TIME`, insert `ApprovalHis` với `HIST_TYPE_CD = 'NW'`, tạo lại approvers và conditions.
  - Nếu `approvalId` chưa tồn tại → tạo mới (giữ nguyên).

#### POST `/v1/api/approval/delete` — `ApprovalServiceImpl.deleteApproval`
- **Logic hiện tại**: `approvalRepository.delete(approval)` — xóa cứng.
- **Logic mới**: set `approval.delYn = 'Y'`, cập nhật `LAST_UPD_USER` / `LAST_UPD_TIME`, save. Ghi lịch sử `HIST_TYPE_CD = 'RM'` giữ nguyên.

#### POST `/v1/api/history/approval-change/list` — `HistoryController.approvalChangeList`
- **Thay đổi**: JOIN giữa `tae_approval_mgmt_hist` và `tae_approval_mgmt` không được lọc `del_yn` → đảm bảo lịch sử của nghiệp vụ đã xóa vẫn hiển thị.
- Input/output: không thay đổi.

#### POST `/v1/api/history/approver-change/list` — `HistoryController.approverChangeList`
- **Thay đổi**: tương tự approval-change — JOIN với `tae_approval_mgmt` không lọc `del_yn`.
- Input/output: không thay đổi.

---

### 3.3. Tác động UI
Không thay đổi giao diện. Các màn hình Lịch sử Nghiệp vụ Phê duyệt và Lịch sử Thay đổi Người phê duyệt đã có sẵn; fix hoàn toàn ở backend.

---

## 4. Quyết định kiến trúc

**Soft delete bằng cờ `del_yn`** được chọn vì bảng lịch sử đã dùng `APPROVAL_ID` làm khóa tham chiếu; giữ bản ghi gốc với cờ là cách ít tác động nhất.

Phương thức `checkApprovalExists` phải được cập nhật để chỉ kiểm tra `del_yn = 'N'`, tránh nhầm bản ghi đã soft-delete là trùng lặp.

---

## 5. Ràng buộc

- Filter `del_yn = 'N'` phải được áp dụng nhất quán trên TẤT CẢ query đọc nghiệp vụ phê duyệt.
- Query lịch sử tuyệt đối **không** thêm `del_yn` filter vào phía JOIN với `tae_approval_mgmt`.
- Nếu `tae_approver_mgmt` bị hard-delete khi soft-delete nghiệp vụ, phải tạo lại khi restore (xem Open Questions).

---

## 6. Cân nhắc thêm

- **Thứ tự lịch sử**: màn hình lịch sử sắp xếp theo `LAST_UPD_TIME` hoặc `APPROVAL_HIST_ID`. Cần xác nhận thứ tự chính xác khi đăng ký lại.
- **Sinh `approvalId` trùng**: `approvalId = APRV + clusterId + targetCd + taskCd`. Nếu tồn tại bản ghi soft-deleted cùng combination, luồng restore xử lý đúng.
- **Race condition**: nếu 2 request đồng thời restore cùng `approvalId`, cần đảm bảo transaction isolation hoặc pessimistic lock.
- **Guard `checkApprovalReqExists`**: kiểm tra request đang ongoing — cần xác nhận có áp dụng cho luồng re-register không.

---

## 7. Tài liệu tham khảo

- Confluence: https://wire.lgcns.com/confluence/spaces/BDP/pages/1552735455/R26023_%EC%8A%B9%EC%9D%B8%EC%97%85%EB%AC%B4%EC%9D%B4%EB%A0%A5+%EC%8A%B9%EC%9D%B8%EC%9E%90%EB%B3%80%EA%B2%BD%EC%9D%B4%EB%A0%A5+%EA%B0%9C%EC%84%A0
- Entity: `Approval.java` → `tae_approval_mgmt`
- Service: `ApprovalServiceImpl.java` — `deleteApproval()`, `insertApproval()`
- History: `HistoryController` → `POST /v1/api/history/approval-change/list`, `POST /v1/api/history/approver-change/list`

## 8. Khác
N/A

---

## Open Questions

| # | Câu hỏi | Raised By | Status |
|---|---|---|---|
| 1 | Khi soft-delete nghiệp vụ phê duyệt, các bản ghi trong `tae_approver_mgmt` có soft-delete theo (thêm `del_yn`) hay vẫn hard-delete như hiện tại? Nếu hard-delete thì khi restore phải tạo lại. | Dev | Open |
| 2 | Các bản ghi trong `tae_approval_condition_mgmt` có được giữ lại khi soft-delete không? | Dev | Open |
| 3 | API `GET /v1/api/approval/{approvalId}` trả về 404 hay trả về bản ghi với `del_yn = 'Y'` khi nghiệp vụ đã bị xóa? | Dev | Open |
