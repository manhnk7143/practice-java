## 1. Overview

### 1.1. Applicable Versions
admin-be backend — module Standard Node Label Management (`business/standardnodelabelmgmt`, được thêm trong BDP-40660).

### 1.2. Summary
**Actual (hiện trạng):** Data cũ có `codeId ≠ codeValue` (vd `codeId=LABELCHECK`, `codeValue=awx.check.label`). Khi đăng ký mới, hệ thống chỉ check trùng theo `codeId` (PK), nên cùng một `codeValue` có thể bị đăng ký lại dưới `codeId` khác.

**Expected (kỳ vọng):** Cột "Key" luôn hiển thị `codeId` (List & Detail, cả Label và Option). Check trùng khi đăng ký được chuẩn hóa theo `codeValue`.

**Solution (hướng xử lý):** Bổ sung logic check trùng trong `create-node-label`: check thêm theo `codeValue` đã tồn tại, không chỉ theo `codeId`. Không đổi schema DB, không đổi data cũ.

## 2. Requirements

- Cột "Key" ở List & Detail hiển thị `codeId`, không phải `codeValue` — áp dụng cho cả Label và Option.
- Đăng ký mới bị từ chối nếu giá trị đã tồn tại dưới dạng `codeValue` của bản ghi khác, không chỉ khi trùng `codeId`.
- Data cũ (`codeId ≠ codeValue`) giữ nguyên; quy tắc áp dụng đồng nhất cho data cũ và mới.

## 3. Mechanism Analysis

### 3.1. DB Impact

#### 3.1.1. DDL (optional)
Không có thay đổi. Bảng `tbl_cmn_code` (entity `Code`) đã có primary key `(CODE_TYPE, CODE_ID)` và cột `CODE_VALUE` là cột thường, không có ràng buộc unique — không cần thay đổi cấu trúc.

#### 3.1.2. Init Data (optional)
Không có. Data dev/test hiện có (`LABELCHECK`, `SANDBOX`,...) dùng để tái hiện bug được giữ nguyên; xem thêm mục Further Considerations.

### 3.2. API Impact

| Method | Endpoint | Controller / Method | Impact |
|---|---|---|---|
| POST | `/v1/api/node-label/node-label/list` | `StandardNodeLabelMgmtController.getNodeLabelList` | Controller đổi bind ô tìm kiếm "Key" sang `codeValue` (trước là `codeId`), "Name" sang `codeValueNm`. Query trong `CodeRepository.retrieveNodeLabelList` / `retrieveNodeLabelListCount` lọc theo `CODE_VALUE`. Response giữ nguyên. |
| POST | `/v1/api/node-label/node-label` | `StandardNodeLabelMgmtController.getNodeLabelDetail` | Không đổi — trường "Key" ở màn Detail là read-only và đã hiển thị `codeId`. |
| POST | `/v1/api/node-label/node-label-option/list` | `StandardNodeLabelMgmtController.getNodeLabelOptionList` | Tương tự list label: ô "Value" bind `codeValue`, "Name" bind `codeValueNm`; query option list lọc theo `CODE_VALUE`. |
| POST | `/v1/api/node-label/create-node-label` | `StandardNodeLabelMgmtController.insertNodeLabel` → `StandardNodeLabelMgmtServiceImpl.createNodeLabel` | **Thay đổi logic.** Service set `codeId = codeValue` từ input user, sau đó reject request nếu giá trị đã tồn tại dưới dạng `codeValue` của bản ghi khác (hoặc `codeId` của bản ghi khác) trong cùng `codeType`. Không thêm field mới ở request/response. |
| POST | `/v1/api/node-label/update-node-label` | `StandardNodeLabelMgmtController.updateNodeLabel` → `updateNodeLabel` | Áp dụng cùng bước check trùng theo `codeValue`, loại trừ chính record đang sửa. Thực tế đây là check phòng thủ — màn Detail để "Key" read-only nên bình thường sẽ không kích hoạt. |

### 3.3. UI Impact (optional)
List (Label & Option): cột "Key"/"Value" bind vào `codeValue`; ô tìm kiếm "Key"/"Value" gửi vào field `codeValue`; ô tìm kiếm "Name" gửi vào `codeValueNm`. Detail: không đổi — "Key" đã read-only. Màn đăng ký hiển thị thêm message lỗi khi bị chặn do trùng key.

## 4. Architecture Decision
Chuẩn hóa check trùng theo `codeValue` thay vì migrate data cũ, vì Higher Requirements yêu cầu tương thích ngược và migrate `codeId` có thể phá vỡ hệ thống downstream (vd K8s node selector). Với record mới, create set `codeId = codeValue` nên 2 cột luôn khớp nhau từ giờ trở đi — phạm vi chỉ ở hiển thị + check trùng.

## 5. Restrictions
- Không đổi schema DB; không đổi data cũ đang lệch.
- Chỉ thay đổi hiển thị UI và tiêu chí check trùng.

## 6. Further Considerations
- Fix chỉ chặn trùng *trong tương lai* — data trùng cũ không tự dọn.
- Còn mở: scope check trùng cho Option (theo label cha hay toàn cục theo `codeType`).

## 7. References
- Confluence: *R26033_Change Standard Node Label Key Display Criteria* (nội dung được cung cấp dưới dạng ảnh chụp màn hình; chưa có URL gốc).

## 8. Other
Không có.

---

## Open Questions

| # | Question | Raised By | Status |
|---|---|---|---|
| 1 | Cột "Key" ở List/Detail hiển thị `codeId` hay `codeValue`? | Dev | Resolved — theo Jira AC, cột "Key" hiển thị `codeId` (cả Label và Option). |
| 2 | Quy tắc so sánh "trùng" `codeValue` (phân biệt hoa/thường, trim khoảng trắng, so khớp tuyệt đối hay một phần)? | Dev | Resolved — so khớp tuyệt đối, không áp dụng trim trong ticket này. |
| 3 | Check trùng có áp dụng cả khi update (`update-node-label`) hay không? | Dev | Resolved — "Key" ở Detail là read-only; giữ check ở update như biện pháp phòng thủ. |
| 4 | Với Standard Node Label Option, check trùng nên giới hạn theo label cha (`upperCodeId`) hay áp dụng toàn cục theo `codeType`? | Dev | Open |
| 5 | Data trùng đang tồn tại sẵn ở môi trường dev/test (`LABELCHECK` vs `awx.check.label`) có cần dọn dẹp trong phạm vi ticket này không? | Dev | Open |
