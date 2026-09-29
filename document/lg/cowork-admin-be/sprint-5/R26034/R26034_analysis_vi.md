## 1. Overview
### 1.1. Applicable Versions
Chưa xác định.

### 1.2. Summary
Cải tiến màn **Service Authentication Key**: đổi giá trị/label auth type sang "Bearer" cho khớp Auth-Manager mới, sửa default radio, bật lại tạo Keycloak Client, và mở rộng service có thể chọn sang module KL.

- **Actual:** Luôn cho chọn `Header Key` hoặc `Header Key & Bearer Auth`; service chọn được chỉ có module Hub; label hiển thị đang là "Header Key & Bearer Auth"; default radio khi tạo mới đang là `Header Key` (sai); tạo Keycloak Client đang bị comment trong code.
- **Expected:** Auth type hiển thị đúng "Bearer"; default radio khi Create là `Bearer`; tạo Service Auth Key thì tạo kèm Keycloak Client; danh sách service chọn được gồm cả Hub và KL.
- **Solution:** Đổi giá trị `inferAuthType` và label "Header Key & Bearer Auth" → "Bearer" (khớp Auth-Manager mới chỉ nhận `HeaderKey`/`Bearer`); sửa default radio Create; bật lại tạo/sửa/xoá Keycloak Client; tích hợp thêm service module KL vào danh sách chọn.

## 2. Requirements

**R1. Đổi giá trị `inferAuthType` "HeaderKey&BearerAuth" → "Bearer"** (không chỉ đổi label UI)
- Auth-Manager phiên bản mới nhất chỉ chấp nhận `HeaderKey` hoặc `Bearer`, không còn nhận `HeaderKey&BearerAuth`. Vì giá trị `inferAuthType` lưu trong DB được gửi thẳng xuống Auth-Manager (không qua chuyển đổi), nên **giá trị lưu DB/API phải đổi thành `Bearer`**, không chỉ đổi label hiển thị trên UI như đánh giá ban đầu.
- Label hiển thị trên UI cũng đổi theo thành "Bearer" (đồng bộ với giá trị mới) — áp dụng mọi nơi hiển thị (Create, Update, List, Detail).
- Record cũ đang lưu `inferAuthType = HeaderKey&BearerAuth` sẽ không tương thích khi gọi Auth-Manager (update/delete/refresh/sync-upsert) nếu không migrate — xem Open Questions.

**R2. Sửa default radio khi mở màn Create** — hiện đang default `Header Key` (sai), phải là `Bearer`. Cả 2 lựa chọn `Header Key` và `Bearer` đều luôn hiển thị, chọn được bình thường (không ràng buộc theo cluster).

**R3. Tạo Keycloak Client khi tạo Service Auth Key**
- Code hiện đang bị comment trong source, cần bật lại đúng.
- Tạo thất bại → rollback toàn bộ thao tác tạo.

**R4. Bổ sung service module KL vào danh sách chọn**
- Popup "Related Inference Service" phải tìm/chọn được cả service KL, không chỉ Hub. Nguồn dữ liệu qua External API — chưa có, cần KL team cung cấp (xem Open Questions).

**R5. Lưu ý** — requirement có cảnh báo về sự cố cũ: auth method từng bị đổi ngoài ý muốn. R2 không được gây lại tình trạng tương tự — auth type của record cũ không tự đổi.

**R6. Đổi hiển thị field theo Authentication Type đã chọn** (phát sinh từ trao đổi với reviewer)
- `Authentication Type = Header Key`: chỉ hiển thị field "Authentication Key" (giá trị key thô dùng cho header xác thực).
- `Authentication Type = Bearer`: chỉ hiển thị field "Client Secret" (secret của Keycloak Client dùng cho xác thực Bearer), ẩn field "Authentication Key".
- Áp dụng ở các màn đang hiển thị field này (Create, Detail/Update).

## 3. Mechanism Analysis
### 3.1. DB Impact
#### 3.1.1. DDL
Không đổi schema.

#### 3.1.2. Init Data
- **Migrate dữ liệu cũ**: các record `tae_infer_auth_key_mgmt` đang có `INFER_AUTH_TYPE = 'HeaderKey&BearerAuth'` cần update thành `'Bearer'` để khớp giá trị mới Auth-Manager chấp nhận (xem Open Questions #4).

### 3.2. API Impact

| Method | Endpoint | Thay đổi |
|---|---|---|
| POST | `/v1/api/inference/auth-keys/create` | **Có đổi** — bật lại tạo Keycloak Client |
| POST | `/v1/api/inference/auth-keys/{inferAuthKeyId}/update` | Không đổi |
| POST | `/v1/api/inference/serving/list` | **Có đổi** — bổ sung trả thêm service module KL |

Input `create` (field không đổi, chỉ đổi giá trị hợp lệ của `inferAuthType`):
```json
{
  "clusterId": "cluster-001",
  "inferAuthKeyNm": "ML-Model-API-Key",
  "inferAuthType": "HeaderKey | Bearer",
  "relatedInferences": ["inference-service-001"],
  "expiryDateTime": "2025-12-31 23:59:59",
  "useYn": "Y"
}
```

`serving/list` cần thêm field phân biệt module (`HUB`/`KL`) trong response; nguồn dữ liệu KL lấy qua External API — chưa xác định endpoint, cần KL team cung cấp.

### 3.3. UI Impact
- Default radio khi mở màn Create là `Bearer`; cả 2 lựa chọn `Header Key`/`Bearer` đều hiển thị, chọn được bình thường (không ràng buộc theo cluster).
- Field "Authentication Key"/"Client Secret" hiển thị theo Authentication Type: `Header Key` → chỉ hiện "Authentication Key"; `Bearer` → chỉ hiện "Client Secret" (ẩn "Authentication Key"). Áp dụng cả Create và Update.
- Khung Service (cột "Module" đã có sẵn): popup "+ Add" cần trả thêm service KL.
- List, nút "Sync", màn "API Auth Key (Deprecated)": ngoài scope, không đổi.

## 4. Architecture Decision
Không tạo bảng/cơ chế cấu hình mới cho việc ràng buộc Auth Type — Auth Type luôn cho chọn tự do cả `Header Key` và `Bearer` ở mọi cluster. Chỉ tập trung vào: đổi giá trị/label, default radio, tạo Keycloak Client, mở rộng service KL, hiển thị field theo Auth Type.

## 5. Restrictions
- Không tự động đổi `inferAuthType` giữa `HeaderKey`/`Bearer` của record đã tồn tại (khác với việc migrate value `HeaderKey&BearerAuth` → `Bearer` ở R1, đây là đổi tên value chứ không đổi loại xác thực).
- Không ảnh hưởng CRUD của service đang dùng `Header Key`.

## 6. Further Considerations
- Rollback Keycloak Client khi tạo thất bại (đã có sẵn cấu trúc code, cần test kỹ).
- Quản lý Client ID không trùng.
- Chính sách xoá Keycloak Client khi xoá service auth key / khi Auth Manager thất bại — chưa rõ (Open Questions #2).
- Test riêng cho sự cố cũ (R5) để đảm bảo không tái diễn.

## 7. References
- File requirement gốc: `R26034_서비스 인증키 화면 개선(9월).html`
- Liên quan: `[AWX] Admin - Keycloak client 관리 화면` (trang requirement auth type improvement sprint trước).

## 8. Other
Không có.

---

## Open Questions
| # | Question | Raised By | Status |
|---|---|---|---|
| 1 | API lấy danh sách/chi tiết service module KL — chưa có sẵn, cần KL team xác nhận endpoint | Dev | Open |
| 2 | Chính sách xoá/rollback Keycloak Client khi xoá service auth key hoặc khi Auth Manager thất bại? | Dev | Open |
| 3 | Danh sách service KL trong popup chọn có cần gắn label phân biệt Hub/KL không? | Dev | Open |
| 4 | Migrate dữ liệu cũ `HeaderKey&BearerAuth` → `Bearer`: chạy 1 lần cho toàn bộ record hiện có, hay để hệ thống tự đổi dần mỗi khi record được update/refresh? Trong lúc chưa migrate, các thao tác update/delete/refresh/sync trên record cũ gọi xuống Auth-Manager mới có bị lỗi không? | Dev | Open |
| 5 | Nút "Sync" trên màn List có bị ảnh hưởng bởi thay đổi này không? | Dev | Open |

---

## Change Note
- (2026-09-17) BA yêu cầu bỏ hoàn toàn logic ràng buộc Auth Type theo cluster property `ENV_SYSAUTH_INFER` (Y/N) — không cần thiết. Đã rollback code + data, xem `R26034_rollback_ENV_SYSAUTH_INFER.sql`.
