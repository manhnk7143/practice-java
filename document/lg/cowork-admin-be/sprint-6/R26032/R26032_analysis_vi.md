# R26032 — Framework Image: thêm service port hermes vào Init Data & validate Custom Key của Connection Solution (Task 1)

**New Feature** · Admin (admin-be) · quyền System Administrator

## 1. Overview

### 1.1. Màn hình (Admin)

| Hạng mục | Màn hình | Thao tác |
|---|---|---|
| Init Data Load | **Basic Information > Framework** | Nút `Init Data Load` → popup tick Platform → `Create` → gọi `POST /v1/api/analysis/framework/initialize` |
| Custom Key | **Basic Information > Framework Image** → form Create / Edit | Bảng Connection Solution: `Add` dòng, Key = `Custom` → nhập `Custom Key` → `Create` / `Update` gọi `framework-image/create` / `/update` |

### 1.2. Summary

| | Actual | Expected | Solution |
|---|---|---|---|
| Init Data Load | Catalog chưa có image hermes | `Init Data Load` tạo image hermes kèm service port mặc định | Insert data catalog (script do team AI Platform Core cung cấp), không đổi code |
| Custom Key | Nhận mọi chuỗi (`1111`, `11111111111111111`... đang tồn tại trong DB) → lỗi khi dùng làm tên port | Chặn chuỗi sai format ngay lúc lưu | BE validate format (create/update); FE validate + hiển thị message mô tả rule |

## 2. Requirements

**R1 — Init Data Load hermes**: bấm `Init Data Load` → image hermes được tạo trên các cluster với service port mặc định → serving thử hermes chạy được.

**R2 — Validate Custom Key** (chỉ áp dụng dòng Key = `Custom`):

| Rule | Giá trị |
|---|---|
| Ký tự cho phép | `a-z`, `0-9`, `-` (không chữ hoa, không `_` hay ký tự đặc biệt khác) |
| Độ dài | tối đa 15 |
| Ký tự đầu | chữ cái |
| Ký tự cuối | chữ cái hoặc số |
| Không được toàn số | (đã bao hàm bởi rule ký tự đầu) |
| Không có `--` liên tiếp | **Dev bổ sung** (ngoài requirement) — K8s cấm trong tên container port |

Tương đương: regex `^[a-z](-?[a-z0-9])*$` + độ dài ≤ 15. FE và BE dùng cùng rule. Custom Key được Portal gửi sang Cluster Manager (`servicePorts[].name`) và dùng làm **tên port** trong K8s (port của Service/container), không phải tên Pod. K8s giới hạn tên port tối đa 15 ký tự → nguyên nhân gốc của lỗi.

## 3. Mechanism Analysis

### 3.1. DB Impact

#### 3.1.2. Init Data
- `tae_framework_img_init_mgmt`: thêm dòng image hermes; `PARAMETER_DATA.connectSolutionList` chứa service port mặc định. Có thể kèm 1 dòng `tae_framework_init_mgmt` nếu hermes là framework type mới (xem OQ#2).

Không đổi DDL, không thêm message (`tbl_dctnr_mgmt`).

### 3.2. API Impact

| API | Input/Output | Thay đổi logic |
|---|---|---|
| `POST /v1/api/analysis/framework-image/create` | Không đổi | Custom Key sai format → `400 err.13.isInvalid` |
| `POST /v1/api/analysis/framework-image/update` | Không đổi | Như trên |
| `POST /v1/api/analysis/framework/initialize` | Không đổi | Không sửa code; đi qua cùng `insertAnalysisImage` nên custom key trong catalog cũng bị validate |

Chi tiết:
- Vị trí: `AnalysisImageServiceImpl.validateCustomConnectSolution` (hàm đang set `customYn`). Dòng nào là Custom (`connectSolutionCd` không thuộc code `CNTSLT`) → check regex R2.
- Message: `{0} is invalid.` với `{0}` = `Custom Key: <giá trị>`.
- Validate chạy trước mọi thao tác ghi DB → không có dữ liệu dở dang.

```json
// connectSolutionList item bị chặn
{ "connectSolutionCd": "C_8000", "internalPort": "8000", "probePortYn": "N", "randomPortYn": "N" }
```

### 3.3. UI Impact
Form Framework Image > Connection Solution, cột `Custom Key`: FE validate theo R2 trước khi gọi API và hiển thị message mô tả rule cụ thể. BE chỉ là lớp chặn cuối.

## 4. Architecture Decision
- Đặt validate trong `validateCustomConnectSolution` — chỗ duy nhất đã phân biệt Standard/Custom, dùng chung cho create, update và Init Data Load.
- Không validate key Standard (`CNTSLT`): do admin quản lý qua Common Code, hiện có code không theo rule (vd `ZZ`).
- BE dùng lại `err.13.isInvalid`; message mô tả rule do FE đảm nhiệm → không cần thêm dictionary.

## 5. Restrictions
- Script hermes bắt buộc tuân thủ R2, nếu không `Init Data Load` lỗi 400 và rollback toàn bộ (`initializeFramework` là `@Transactional`, ảnh hưởng mọi platform/cluster). Catalog hiện tại đã kiểm: toàn bộ custom key hợp lệ (`flow`, `simulation`, `prod`, `server`, `router8000`, `litellm4000`, `custom8080`...).

## 6. Further Considerations
- Image đang có custom key sai format (DB local hiện có: `1`, `2`, `11`, `1111`, `11111111111111111`) → không migrate; update image đó bị chặn cho tới khi user sửa key cho đúng format trên form Edit. Image cũ vẫn xem/dùng bình thường.
- Không trim giá trị — có khoảng trắng sẽ bị chặn.

## 7. References
- Requirement: [R26032_프레임워크이미지 서비스포트 항목 및 접속솔루션 Custom Key Validation 추가(1차 TASK)](https://wire.lgcns.com/confluence/spaces/BDP/pages/1571107905) (v7)
- Jira: SVBPP049-3095
- Code: `AnalysisImageServiceImpl.validateCustomConnectSolution` (dòng ~781), `insertAnalysisImage` (~181), `updateAnalysisImage` (~217); `FrameworkServiceImpl.initializeFrameworkImage` (~248), `parseBuiltinImageInfo` (~331).

---

## Open Questions

| # | Question | Answer | Raised By | Status |
|---|---|---|---|---|
| 1 | Script hermes (image URL, image usage, danh sách service port) — khi nào team AI Platform Core giao? Requirement ghi cần xác nhận với người phụ trách bên đó. | Không cần chờ: Dev làm phần validate độc lập; script là data do team AI Platform Core cung cấp và chạy. Chỉ cần script tuân thủ R2 (xem mục 5). | Dev | Closed |
| 2 | Hermes thuộc platform/framework type nào? DB hiện có bản test `[TEST] FW_hermes_260716_001` ở `HUB / USER_IMAGE` (port `gateway` 8642, `webhook` 8644, `dashboard` 9119, `webdav` 8080) nhưng `USER_IMAGE` không có trong `tae_framework_init_mgmt`. Cần thêm framework mới không? | Không ảnh hưởng Dev — platform/framework type nằm sẵn trong script hermes. | Dev | Closed |
| 3 | Image cũ có custom key sai format (`1`, `1111`, `11111111111111111`...): chặn update cho tới khi user sửa, hay cần script migrate? | Chặn update cho tới khi user tự sửa key cho đúng. Không migrate. | Dev | Closed |
| 4 | Message lỗi: dùng chung `{0} is invalid.` hay cần message mô tả rule (thêm key mới 5 ngôn ngữ trong `tbl_dctnr_mgmt`)? | FE hiển thị message mô tả rule rõ ràng; BE chỉ cần trả `err.13.isInvalid` (`{0} is invalid.`). | Dev | Closed |
| 5 | 2 ảnh đính kèm bảng "Service Port" (Service / Internal Port / Internal HTTPS Port / Probe) không được nhúng vào nội dung — có thuộc scope task này không? | Không liên quan, task này tập trung vào validate. | Dev | Closed |
| 6 | Rule R2 cho phép `--` liên tiếp (vd `my--port`), nhưng K8s cấm `--` trong tên container port → qua validate vẫn lỗi khi deploy. Có bổ sung rule không? | Có — validate thêm "không có `--`" (đã đưa vào R2). Báo BA/FE để thống nhất. | Dev | Closed |
