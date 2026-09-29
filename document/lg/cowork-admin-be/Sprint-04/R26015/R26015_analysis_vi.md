# R26015 — Cải thiện đa ngôn ngữ cho Menu (Phương án B)

## 1. Overview

### 1.1. Applicable Versions
Chưa xác định — áp dụng cho AgenticWorks Admin (admin-be) từ Sprint#2 CoE '26.

### 1.2. Summary
Màn hình quản lý Menu hiện đang hiển thị `menuNm` cứng theo dữ liệu ở bảng chính `tbl_v3_menu_mgmt`, không đổi theo ngôn ngữ user chọn. Đồng thời API `/init` (menu phân quyền) đang đọc thuần từ bảng đa ngữ nên khi thiếu bản dịch sẽ trả `menuNm = null` (bug tiềm ẩn).

Design gốc (A안) đề xuất lưu trùng ngôn ngữ gốc ở cả bảng chính lẫn bảng đa ngữ và đồng bộ hai chiều. Sau review, team platform đã chốt **Phương án B**: bảng chính = ngôn ngữ gốc (single source of truth), bảng đa ngữ chỉ lưu các ngôn ngữ khác. Runtime dùng `COALESCE(lang[userLang], main)`. B안 phù hợp hơn vì bảng chính hiện không có cột `LANG`, và `updateMenu` hiện tại cũng chỉ ghi bảng chính.

**Actual | Expected | Solution**

| | Actual | Expected | Solution |
|---|---|---|---|
| List/Detail/Init | Luôn hiển thị tiếng Hàn (main) hoặc null (init) | Hiển thị theo ngôn ngữ user, fallback về ngôn ngữ gốc | Thêm `COALESCE(lang, main)` vào query |
| Update | Ghi thẳng bảng chính bất kể ngôn ngữ user | Nếu user = ngôn ngữ gốc → main; khác → lang | Branch theo `system.default.language` |
| Multilingual CRUD | Cho phép lưu ngôn ngữ gốc vào bảng lang → nguy cơ trùng | Cấm lưu ngôn ngữ gốc vào bảng lang | Guard + route ngôn ngữ gốc về main |
| Ngôn ngữ gốc | Hard-code `"ko"` trong `CommonUtil.getLang()` | Đọc từ config | Thêm `system.default.language` trong `tbl_configuration_mgmt` |

## 2. Requirements

1. Ngôn ngữ gốc của hệ thống (`system.default.language`) được cấu hình 1 lần theo quốc gia cài đặt (ko/ja/en/de), lưu ở `tbl_configuration_mgmt`, chỉ đọc, không cho sửa qua UI.
2. Khi user vào **Menu List**: cột tên menu hiển thị theo ngôn ngữ user; nếu chưa có bản dịch thì fallback về ngôn ngữ gốc từ bảng chính.
3. Khi user vào **Menu Detail**: hiển thị thông tin theo ngôn ngữ user (fallback tương tự). API nhận thêm tham số `lang`.
4. Khi user **Update Menu** ở màn detail:
   - Nếu ngôn ngữ user = ngôn ngữ gốc → update `tbl_v3_menu_mgmt` (main).
   - Nếu khác → UPSERT vào `tbl_v3_menu_mgmt_lang`, không đụng main.
5. Khi user vào **màn hình đa ngữ** (multilingual admin): danh sách ngôn ngữ hiển thị **loại trừ ngôn ngữ hiện tại của user**, giữ nguyên ngôn ngữ gốc trong danh sách. Dòng ngôn ngữ gốc lấy giá trị từ bảng chính; các dòng còn lại lấy từ bảng lang.
6. Khi user thêm/sửa bản dịch qua `/insert-multilingual`, `/update-multilingual`:
   - Nếu ngôn ngữ đang biên tập = ngôn ngữ gốc → route ghi vào bảng chính (không ghi vào bảng lang).
   - Ngược lại → ghi bảng lang như hiện tại.
7. API `/init` (menu phân quyền) phải fix bug null: dùng `COALESCE(lang, main)`.
8. API `/get-awx-menu-list` phải áp dụng COALESCE và loại bỏ hiện tượng trùng row do join nhiều ngôn ngữ.
9. Cung cấp stored procedure `sp_reconcile_menu_base_lang` idempotent để dùng cuối mỗi file patch DML, đảm bảo bất biến: bảng lang không tồn tại record LANG = ngôn ngữ gốc.
10. Chạy migration 1 lần cho dữ liệu hiện tại để đảm bảo mọi menu có đủ record ở bảng lang trước khi reconcile.

## 3. Mechanism Analysis

### 3.1. DB Impact

#### 3.1.1. DDL
Không thay đổi schema `tbl_v3_menu_mgmt` và `tbl_v3_menu_mgmt_lang`.

Cần tạo mới:
- Stored procedure `sp_reconcile_menu_base_lang` (1 lần định nghĩa; mỗi file patch cuối cùng gọi CALL).

#### 3.1.2. Init Data
- Insert 1 record vào `tbl_configuration_mgmt`: `CONFIG_TYPE = 'properties'`, `CONFIG_KEY = 'system.default.language'`, `CONFIG_VALUE = 'ko'` (hoặc theo quốc gia cài).
- Script migration 1 lần: Insert vào `tbl_v3_menu_mgmt_lang` các record `LANG = <ngôn ngữ gốc>` từ `tbl_v3_menu_mgmt` (nếu chưa có), sau đó `CALL sp_reconcile_menu_base_lang()` để: (1) nâng giá trị ngôn ngữ gốc từ lang lên main, (2) xóa record ngôn ngữ gốc khỏi bảng lang. Kết quả cuối: main giữ giá trị gốc, lang không có record ngôn ngữ gốc.

### 3.2. API Impact

| Endpoint | Hiện tại | Thay đổi |
|---|---|---|
| `POST /v1/api/menu/list` | `menuNm` = main.MENU_NM | `menuNm` = `COALESCE(lang[userLang].MENU_NM, main.MENU_NM)`; điều kiện search LIKE cũng dùng COALESCE. Response không đổi field, chỉ đổi giá trị. |
| `GET /v1/api/menu/{menuId}` | Trả về main, không nhận `lang` | Thêm query/header `lang`; response `menuNm` và `menuDesc` = COALESCE. |
| `POST /v1/api/menu/update` | UPDATE thẳng `tbl_v3_menu_mgmt` | Branch theo `lang` của user: ngôn ngữ gốc → UPDATE main; khác → UPSERT `tbl_v3_menu_mgmt_lang`. Input giữ nguyên (tự lấy `lang` từ Principal). |
| `POST /v1/api/menu/init` | Đọc `tblMenuManagementLang.menuNm` thuần → null nếu thiếu | Dùng `COALESCE(lang.menuNm, main.menuNm)` — fix bug null. |
| `POST /v1/api/menu/get-awx-menu-list` | Đọc main + join theo row per lang, có nguy cơ trùng | COALESCE(ML.MENU_NM, MAIN.MENU_NM) với `ML.LANG = :lang` (join 1 lần, dedup row). |
| `POST /v1/api/menu/insert-multilingual` | Cho phép insert bất kỳ LANG | Thêm guard: nếu `LANG = system.default.language` → không insert vào bảng lang, route ghi vào `tbl_v3_menu_mgmt` (main). |
| `POST /v1/api/menu/update-multilingual` | Update bảng lang theo LANG | Guard tương tự: LANG = ngôn ngữ gốc → update main. |
| `POST /v1/api/menu/get-multilingual-list` | Trả tất cả ngôn ngữ từ bảng lang | Loại trừ ngôn ngữ hiện tại của user; ghép thêm dòng ngôn ngữ gốc (lấy từ main) nếu ngôn ngữ gốc ≠ ngôn ngữ user. |
| `POST /v1/api/menu/get-multilingual` | Trả 1 record theo (menuId, lang) | Nếu lang = ngôn ngữ gốc → trả từ main; ngược lại → trả từ bảng lang. |
| `POST /v1/api/menu/delete-multilingual` | Xóa theo (menuId, lang) | Chặn nếu lang = ngôn ngữ gốc (không cho xóa record thuộc main). |

**Ví dụ response `/menu/list` — không đổi cấu trúc, chỉ đổi source giá trị:**
```json
{
  "menuId": "M0001",
  "menuNm": "Settings",
  "menuDesc": "...",
  "useFlag": "Y",
  "menuLevel": 2
}
```
(Với user = en: `menuNm` lấy từ `tbl_v3_menu_mgmt_lang`; nếu thiếu → fallback về `환경설정` ở main.)

### 3.3. UI Impact
- Màn Menu Detail: cho phép edit theo ngôn ngữ user; hiển thị nhãn ngôn ngữ đang edit.
- Màn quản lý Đa ngữ (multilingual grid): danh sách ngôn ngữ **ẩn ngôn ngữ hiện tại của user**; dòng ngôn ngữ gốc vẫn có mặt (data từ main).
- Selector chọn ngôn ngữ khi tạo bản dịch: loại bỏ ngôn ngữ gốc (không cho phép chọn ngôn ngữ gốc để tạo mới trong bảng lang).
- (Optional, cần confirm — xem Open Questions) Nút "Run migration" chỉ SAdmin thấy, dùng để thực thi reconcile procedure sau khi apply patch.

## 4. Architecture Decision

Chọn **Phương án B** thay vì A vì các lý do:

1. **Schema hiện tại đã phù hợp**: `tbl_v3_menu_mgmt` không có cột `LANG` → vốn là single-language canonical. A안 buộc phải thêm dual-write cho main+lang → tăng overhead không cần thiết.
2. **`updateMenu` hiện tại đã chỉ ghi main** → chuyển sang B chỉ cần thêm branch, không cần bỏ sync code cũ.
3. **Issue 2 (list/detail lệch nhau) tự động biến mất**: Vì ngôn ngữ gốc chỉ tồn tại ở main, khi user cùng ngôn ngữ gốc thì cả list và detail đều đọc main → luôn nhất quán.
4. **Đã có sẵn pattern COALESCE ở `get-as-tree` và `MyMenu`** → tái sử dụng, giảm risk.
5. **Không dual-write** → tránh race condition, không cần khóa 2 bảng khi update.

Tập trung hóa `system.default.language` vào `tbl_configuration_mgmt` để dùng chung với thiết kế common code (R26015 song song).

## 5. Restrictions

- `USE_FLAG` ở bảng lang là thuộc tính theo ngôn ngữ, không được nâng lên main trong reconcile procedure (main giữ USE_FLAG cấu trúc riêng).
- Record `system.default.language` là view-only — không cho phép sửa qua UI hoặc API sau khi cài.
- Menu không có API tạo/xóa runtime — chỉ seed/patch → mọi thay đổi menu phải đi qua patch DML tuân thủ rule §6.4 của thiết kế B안.
- Reconcile procedure phải chạy ở cuối mỗi file patch (`CALL sp_reconcile_menu_base_lang()`). Nếu quên → cần safety net khi app boot (chạy 1 lần với DB lock).
- Migration 1 lần chỉ cần khi hệ thống đã cài trước phát hành B안; các cài mới không cần vì init data đã đúng cấu trúc.

## 6. Further Considerations

- **Cài đặt ở nước ngoài (base ≠ ko)**: Với data hiện có, tiếng Hàn ở main phải được bảo tồn dưới dạng record `LANG='ko'` ở bảng lang trước khi reconcile promote base khác lên main. Cần script 3-bước riêng cho từng quốc gia.
- **Missing translation report**: Sau reconcile, nếu có menu thiếu bản dịch ngôn ngữ gốc → cần dashboard/log để phát hiện.
- **Session Principal.lang**: Cần verify việc đổi ngôn ngữ user (`/v1/api/user/update-language`) có refresh session ngay để menu hiển thị đúng ngôn ngữ mới.
- **get-awx-menu-list dedup**: Cần confirm chỗ nào (nếu có) đang chủ ý dùng multiple row per lang trước khi apply dedup.
- **Multi-instance boot**: Nếu bật safety-net reconcile khi boot, phải dùng DB advisory lock để tránh race giữa các instance.

## 7. References

- Requirement (A안 gốc): AWF-AN-06 R26015 – Improved Menu Multilingual
- Thiết kế B안 (đã chốt): R26015 메뉴 다국어 - B안 설계 (메인=기준언어 / 다국어=기준언어 제외)
- Code references: `MenuController.java`, `MenuServiceImpl.java`, `MyMenuServiceImpl.java`, `MenuQueryDslRepositoryImpl.java`, `Menu.java`, `MenuManagementLang.java`, `CommonUtil.java`
- Patch DML target: `portal-backend/schema/awx/latest/*_dml_*.sql`

## 8. Other

Task này gắn liền với phần R26015 áp dụng đa ngữ cho **Common Code** (thiết kế B안 song song). Nên đồng bộ 2 nhánh: dùng chung `system.default.language`, dùng chung pattern reconcile procedure và pattern patch DML để duy trì tính nhất quán.

---

## Open Questions

| # | Question | Raised By | Status |
|---|---|---|---|
| 1 | Có cần cung cấp UI (nút "Run migration") cho SAdmin thực thi reconcile procedure sau khi apply patch, hay chỉ để CALL cuối mỗi file patch là đủ? | Dev | Open |
| 2 | Màn hình quản lý đa ngữ hiện tại là dạng chọn 1 ngôn ngữ hay grid hiện tất cả ngôn ngữ? Cách loại trừ ngôn ngữ user sẽ ảnh hưởng UX khác nhau. | Dev | Open |
| 3 | `USE_FLAG` ở `tbl_v3_menu_mgmt_lang` có ý nghĩa gì (ẩn menu theo ngôn ngữ?) — cần confirm để không xử lý sai trong reconcile. | Dev | Open |
| 4 | Đổi `system.default.language` khi hệ thống đã chạy (VD nâng cấp bản cài nội địa Hàn thành bản Nhật) có nằm trong scope không? Nếu có → cần thêm re-migration flow. | Dev | Open |
| 5 | `get-awx-menu-list` có endpoint/màn hình nào đang cố ý dùng multiple row per lang không? Cần verify trước khi dedup. | Dev | Open |
| 6 | API `GET /v1/api/menu/{menuId}` nhận `lang` qua query param, header hay lấy từ Principal? Cần thống nhất convention. | Dev | Open |
