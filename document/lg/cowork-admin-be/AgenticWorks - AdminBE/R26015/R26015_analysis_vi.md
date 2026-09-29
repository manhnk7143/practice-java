# R26015 — Đa ngôn ngữ Menu (Phương án B: Main = ngôn ngữ gốc / Bảng đa ngôn ngữ = loại ngôn ngữ gốc)

## 1. Tổng quan

### 1.1. Phiên bản áp dụng
_Chưa xác định — requirement không nêu cụ thể._

### 1.2. Tóm tắt
**Hiện trạng (Actual):** `menuNm` trả về không nhất quán giữa các endpoint — có chỗ chỉ đọc bảng main (luôn ra tiếng Hàn), có chỗ chỉ đọc bảng đa ngôn ngữ (rủi ro null nếu chưa dịch), CRUD đa ngôn ngữ cho phép ghi cả ngôn ngữ gốc gây trùng dữ liệu với bảng main. `CommonUtil.getLang()` đang hardcode fallback `"ko"`.

**Kỳ vọng (Expected):** mọi endpoint đọc menu đều trả về ngôn ngữ user chọn kèm fallback về ngôn ngữ gốc của hệ thống, bảng đa ngôn ngữ **không** chứa ngôn ngữ gốc, và ngôn ngữ gốc lấy từ `tbl_configuration_mgmt (system.default.language)` thay vì hardcode.

**Giải pháp (Solution):** áp dụng **Phương án B** — `tbl_v3_menu_mgmt` là nguồn duy nhất cho ngôn ngữ gốc; `tbl_v3_menu_mgmt_lang` chỉ chứa các ngôn ngữ khác ngôn ngữ gốc. Bổ sung fallback `COALESCE(lang[user], main)` cho các API đọc, chặn ghi/hiện ngôn ngữ gốc ở màn đa ngôn ngữ, chuẩn hoá patch DML qua một stored procedure reconciliation, và chạy migration 1 lần để đưa dữ liệu tiếng Hàn hiện có vào bảng `_lang` rồi xoá đi (để giữ invariant).

## 2. Requirements

1. **Các API đọc phải nhận biết ngôn ngữ (kèm fallback):** `POST /v1/api/menu/list`, `GET /v1/api/menu/{menuId}`, `POST /v1/api/menu/init`, `POST /v1/api/menu/get-awx-menu-list` phải trả về `menuNm`/`menuDesc` = `COALESCE(ml[user], main)`. `/{menuId}` phải nhận thêm tham số `lang`.
2. **Sửa bug null ở `/init`:** hiện tại menu chưa có bản dịch trả về `menuNm = null`; phải fallback về main qua `COALESCE`.
3. **Dedupe `get-awx-menu-list`:** hiện đang tách row theo ngôn ngữ; phải join với điều kiện `LANG = :lang` và coalesce để mỗi menu chỉ xuất hiện 1 row.
4. **Chặn ghi ngôn ngữ gốc vào bảng đa ngôn ngữ:** `insertMenuLang`, `updateMenuLang`, entry point Excel upload, và selector danh sách ngôn ngữ đều phải reject/ẩn `lang = system.default.language`. Vi phạm thì ném `BusinessException("err.xxxx.defaultLangNotAllowedInMultilingual")`.
5. **Nguồn ngôn ngữ gốc tập trung:** thay fallback `"ko"` hardcode trong `CommonUtil.getLang()` bằng `SystemLanguageProvider.getDefaultLanguage()` đọc từ `tbl_configuration_mgmt (CONFIG_KEY='system.default.language')`.
6. **Invariant dữ liệu:** `tbl_v3_menu_mgmt_lang` phải có **0 row** với `LANG = system.default.language`. Được bảo đảm bởi reconciliation SP gọi cuối mỗi patch DML.
7. **Migration chuyển đổi 1 lần:** đưa dữ liệu tiếng Hàn hiện có từ bảng main vào `tbl_v3_menu_mgmt_lang` (LANG='ko') nếu chưa có, sau đó gọi reconciliation SP.
8. **Quy tắc viết patch DML:** mọi thay đổi tên/mô tả menu đi qua UPSERT vào `_lang` (kể cả ngôn ngữ gốc); bảng main chỉ nhận các cột cấu trúc (order, parent, URL, USE_FLAG).
9. **Không regression** khi ngôn ngữ gốc = ko.

## 3. Phân tích cơ chế

### 3.1. DB Impact

#### 3.1.1. DDL
Không cần đổi schema. Cấu trúc `tbl_v3_menu_mgmt` và `tbl_v3_menu_mgmt_lang` giữ nguyên.
**Cần confirm:** DDL cột `tbl_v3_menu_mgmt_lang.USE_FLAG` — là thuộc tính riêng của từng ngôn ngữ hay chỉ là bản copy? Ảnh hưởng đến chính sách đồng bộ.

#### 3.1.2. Init Data
- **Stored procedure `sp_reconcile_menu_base_lang()`** — mới. Đọc `system.default.language` từ `tbl_configuration_mgmt`, copy giá trị ngôn ngữ gốc từ `_lang` về main, sau đó xoá các row ngôn ngữ gốc trong `_lang`. Gọi ở cuối mỗi patch DML (và tuỳ chọn thêm lúc app boot).
- **Migration 1 lần:** insert giá trị hiện có từ bảng main vào `_lang` với `LANG='ko'` nếu chưa tồn tại, rồi `CALL sp_reconcile_menu_base_lang();`.
- **Mã lỗi mới:** `err.xxxx.defaultLangNotAllowedInMultilingual` trong message resource bundle.

### 3.2. API Impact

| Method | Endpoint | Thay đổi |
|---|---|---|
| POST | `/v1/api/menu/list` (`retrieveMenuPage`) | Viết lại JPQL: `menuNm/menuDesc = COALESCE(ml.*, m.*)` qua `LEFT JOIN MenuManagementLang ml ON ml.menuId = m.menuId AND ml.menuLang = :lang`. Điều kiện search cập nhật để `:menuNm` filter dùng `COALESCE(ml.menuNm, m.menuNm)`. **Input:** không đổi. **Output:** field không đổi, giá trị phản ánh ngôn ngữ user + fallback. |
| GET | `/v1/api/menu/{menuId}` (`retrieveMenuDetail`) | **Input:** thêm query parameter `lang` (fallback `CommonUtil.getLang()` nếu vắng). **Output:** `menuNm`/`menuDesc` chuyển thành `COALESCE(ml, m)`. |
| POST | `/v1/api/menu/update` (`updateMenu`) | **Không đổi** — ngôn ngữ gốc = main, giữ nguyên single-table update. |
| POST | `/v1/api/menu/init` (`retrieveMenuList`, `MenuQueryDslRepositoryImpl:53`) | Thay projection `tblMenuManagementLang.menuNm` bằng `Expressions.stringTemplate("COALESCE({0}, {1})", ml.menuNm, m.menuNm).as("menuNm")`. Sửa bug null. |
| POST | `/v1/api/menu/get-awx-menu-list` (native SQL) | Thêm điều kiện `ML.LANG = :lang` vào join, select `COALESCE(ML.MENU_NM, MAIN.MENU_NM)`. Loại bỏ trùng row theo ngôn ngữ. |
| GET | `/v1/api/menu/get-as-tree` | **Không đổi** — đã dùng `COALESCE(ml, m)` (mô hình tham chiếu). |
| GET | `/v1/api/my-menu/list`, `/v1/api/my-menu/{menuId}` | **Không đổi** — `MyMenuServiceImpl.getMenuInfo` đã dùng main + multilingual override (mô hình tham chiếu). |
| POST | `/v1/api/menu/insert-multilingual` | Thêm guard ở đầu: reject nếu `lang == systemLanguageProvider.getDefaultLanguage()`. |
| POST | `/v1/api/menu/update-multilingual` | Guard tương tự. |
| POST | `/v1/api/menu/delete-multilingual` | Thêm guard (defense-in-depth). |
| POST | `/v1/api/menu/get-multilingual-list` | Filter `WHERE lang <> :baseLanguage` — không bao giờ trả về ngôn ngữ gốc. |
| POST | `/v1/api/menu/get-multilingual` | Reject request nếu `lang` yêu cầu là ngôn ngữ gốc. |
| — | Dropdown chọn ngôn ngữ (màn menu đa ngôn ngữ) | Loại bỏ ngôn ngữ gốc khỏi options. |
| — | Excel upload cho đa ngôn ngữ | Guard tương tự ở entry point. |

### 3.3. UI Impact
- Màn quản lý menu đa ngôn ngữ: dropdown chọn ngôn ngữ phải loại bỏ ngôn ngữ gốc (bất kỳ ngôn ngữ nào được cấu hình `system.default.language`).
- Không có thay đổi UI khác — các thay đổi là fallback đọc (trong suốt với người dùng) hoặc reject khi ghi (hiển thị error dialog với message key mới).

## 4. Architecture Decision

**Chọn Phương án B (main = ngôn ngữ gốc, bảng đa ngôn ngữ loại ngôn ngữ gốc) thay vì Phương án A (dual-write cả 2 bảng).**

Lý do:
- `tbl_v3_menu_mgmt` **không có cột `LANG`** — schema bản chất là single-language cho bảng main. Phương án A phải thêm dual-write cho bảng vốn đã ngầm mang semantics ngôn ngữ gốc, thêm failure mode mà không được lợi về cấu trúc.
- `updateMenu` hiện tại đã chỉ ghi vào main; Phương án A phải thêm logic sync chỉ để giữ bảng đa ngôn ngữ đồng bộ với thứ vốn đã là nguồn gốc.
- Phương án B **loại bỏ vấn đề trùng/không đồng bộ ("Issue 2") ở cấp cấu trúc** — vì row ngôn ngữ gốc không tồn tại trong `_lang`, không có gì để bất đồng với main.
- Patch DML có thể viết idempotent với một lần UPSERT-vào-`_lang` + reconciliation main — đơn giản hơn theo dõi 2 write vào 2 bảng.

**Nguồn ngôn ngữ gốc:** chia sẻ với module common-code qua `SystemLanguageProvider` đọc `tbl_configuration_mgmt`. Cùng thiết kế với §5.1 của trang common-code — tránh divergence giữa các module.

## 5. Restrictions

- **Không có CRUD runtime cho từng menu** — menu được provision qua seed/patch DML. Mọi create/delete đi qua file DML tại `portal-backend/schema/awx/latest/*_dml_*.sql` và phải tuân theo quy tắc viết ở §6.4.
- **Ngôn ngữ gốc là setting toàn hệ thống** — đổi `system.default.language` lúc runtime bắt buộc phải chạy lại reconciliation SP (giá trị bảng main sẽ bị ghi đè bởi row `_lang` của ngôn ngữ gốc mới).
- **Reconciliation SP phải idempotent** — an toàn khi gọi ở cuối mỗi patch và ở app boot mà không mất dữ liệu.
- **Multi-instance app boot:** nếu reconciliation cũng chạy lúc boot, phải có DB-level lock để tránh chạy song song giữa các instance.
- **Semantics `USE_FLAG`** ở `_lang` không được sync — giá trị của main là nguồn cho flag hiển thị menu.

## 6. Further Considerations

- **Menu chưa dịch (bản triển khai nước ngoài):** với fallback về main, các deploy không phải ngôn ngữ gốc sẽ thấy text ngôn ngữ gốc thay vì null. Cần track report các bản dịch còn thiếu để bảo trì seed.
- **Đổi ngôn ngữ lúc runtime:** khi user đổi ngôn ngữ, `Principal.lang` phải được cập nhật ngay để lần gọi `CommonUtil.getLang()` tiếp theo phản ánh đúng.
- **`get-awx-menu-list` row theo ngôn ngữ:** confirm xem có consumer nào cố tình dựa vào per-language rows trước khi áp dụng dedupe không.
- **Loại selector:** confirm form màn multilingual — "chọn 1 ngôn ngữ" (selector) hay "grid tất cả ngôn ngữ" (filter row)? Quyết định chỗ áp dụng exclusion.
- **Vị trí gọi reconciliation:** chỉ `CALL` cuối patch, hay thêm fail-safe lúc app boot (cần concurrency handling).
- **Migration chuyển đổi lần đầu** phải chạy đúng 1 lần; guard bằng `NOT EXISTS` trên `LANG='ko'`.

## 7. References

- Requirement: R26015 – Menu Multilingual, thiết kế Plan B (Confluence)
- Ticket phát triển liên quan: AWF-AN-06 R26015 – Improved Menu Multilingual (Plan A, đã được thay thế)
- Thiết kế chia sẻ common-code: `SystemLanguageProvider` §5.1
- Source files:
  - `interfaces/menu/controller/MenuController.java`
  - `business/menu/service/MenuServiceImpl.java`
  - `business/menu/mymenu/service/MyMenuServiceImpl.java` (fallback reference)
  - `domain/menu/repository/MenuRepository.java`, `MenuLangRepository.java`, `MenuQueryDslRepositoryImpl.java`
  - `domain/menu/entity/Menu.java`, `MenuManagementLang.java`
  - `domain/system/configuration/…`, `foundation/framework/common/util/CommonUtil.java`
  - Patch DML: `portal-backend/schema/awx/latest/*_dml_*.sql`

## 8. Other

**Thứ tự ưu tiên phát triển (từ §7 requirement):**

| Priority | Task |
|---|---|
| P0 | `SystemLanguageProvider` + accessor (shared), thay fallback `"ko"` trong `CommonUtil.getLang()` |
| P1 (core) | Fallback `/list` / `/{menuId}` / `/init` (§5.3), guard đa ngôn ngữ + loại ngôn ngữ gốc khỏi selector (§5.4), reconciliation SP (§6.2) |
| P1 (DB) | Đổi quy tắc patch script (§6.4) + migration chuyển đổi lần đầu (§6.3) — portal-backend DML |
| P1.5 | Fallback + dedupe row cho `get-awx-menu-list` |
| P2 | Verify bản triển khai nước ngoài, report bản dịch thiếu |
| P3 | Verify đổi ngôn ngữ → session `Principal.lang` phản ánh ngay |

---

## Open Questions

| # | Question | Raised By | Status |
|---|---|---|---|
| 1 | `tbl_v3_menu_mgmt_lang.USE_FLAG` — là flag hiển thị theo ngôn ngữ hay chỉ copy của main? Quyết định chính sách sync. | Dev | Open |
| 2 | Form màn đa ngôn ngữ — selector chọn 1 ngôn ngữ hay grid tất cả ngôn ngữ? Quyết định chỗ áp dụng loại ngôn ngữ gốc (selector vs. filter). | Dev | Open |
| 3 | Có consumer nào của `get-awx-menu-list` cố tình dựa vào row per-language trước khi áp COALESCE + dedupe không? | Dev | Open |
| 4 | Vị trí gọi reconciliation — chỉ `CALL` cuối patch, hay thêm fail-safe lúc app boot (cần DB-lock cho multi-instance)? | Dev | Open |
| 5 | Mã lỗi/message key chính xác cho việc reject ghi ngôn ngữ gốc (`err.xxxx.defaultLangNotAllowedInMultilingual`) — cần confirm cuối cùng với owner i18n. | Dev | Open |
| 6 | Nếu `system.default.language` bị đổi sau khi deploy, việc chạy tay `sp_reconcile_menu_base_lang()` có được chấp nhận không, hay cần block/automate việc đổi này? | Dev | Open |
