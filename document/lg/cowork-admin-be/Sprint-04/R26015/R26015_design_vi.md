# R26015 — Thiết kế Menu Multilingual (Phương án B)

> **Tài liệu này viết cho phase chuẩn bị dev** — trình bày ý tưởng, thiết kế, và kế hoạch triển khai. Không phải báo cáo đã làm.
> Đối tượng đọc: Dev, BA, Tester.

---

## Tổng quan

R26015 yêu cầu áp dụng đa ngôn ngữ cho màn quản lý Menu. Doc gốc của dev team đề xuất **Phương án A** (lưu ngôn ngữ gốc ở cả bảng chính lẫn bảng đa ngữ + đồng bộ 2 chiều). Sau khi review code thực tế, team platform đề xuất **Phương án B** (bảng chính = ngôn ngữ gốc duy nhất, bảng đa ngữ = các ngôn ngữ khác) — đơn giản hơn, phù hợp với schema hiện tại, và tự giải quyết bug list/detail lệch nhau.

Doc này chốt Phương án B và mô tả cách triển khai.

---

## 1. Thuật ngữ (Phương án A vs Phương án B)

| | Lưu ngôn ngữ gốc | Đồng bộ runtime |
|---|---|---|
| **Phương án A** (đề xuất gốc) | Cả bảng chính + bảng đa ngữ | Update cả 2 bảng |
| **Phương án B** (bản chốt) | Chỉ bảng chính | Không cần (bảng đa ngữ không chứa ngôn ngữ gốc) |

**Ngôn ngữ gốc (base language)** = ngôn ngữ mặc định của hệ thống, cấu hình theo quốc gia cài đặt (Hàn = `ko`, Nhật = `ja`, ...). Lưu trong `tbl_configuration_mgmt` với key `system.default.language`.

---

## 2. Thực trạng code hiện tại (admin-be)

Nguồn `menuNm` mỗi API mỗi kiểu → không nhất quán:

| API path | Nguồn `menuNm` | Fallback | Vấn đề |
|---|---|---|---|
| `POST /list` | Bảng chính | Không | Luôn hiển thị tiếng Hàn dù user đổi ngôn ngữ |
| `GET /{menuId}` | Bảng chính | Không | Không nhận param `lang` |
| `POST /update` | Ghi bảng chính | — | (Ghi đúng — chỉ 1 bảng) |
| `POST /init` (menu phân quyền) | Bảng đa ngữ | Không | Bug: nếu thiếu bản dịch → `menuNm = null` |
| `GET /get-as-tree` | `COALESCE(lang, main)` | Có | ✅ Đã đúng Phương án B pattern |
| `POST /get-awx-menu-list` ⚠️ | Bảng chính | Không (row dup) | Không đổi ngôn ngữ + nguy cơ trùng row. **Hiện tại UI admin-be không có màn nào call API này** — có thể là legacy hoặc dùng bởi client khác. Cần confirm trước khi sửa. |
| `POST /my-menu/*` | Bảng chính + lang override | Có | ✅ Đã đúng Phương án B pattern |
| `POST /*-multilingual` (CRUD) | Bảng đa ngữ | — | Chưa có guard cho ngôn ngữ gốc |

`CommonUtil.getLang()` fallback hard-code `"ko"` khi Principal không có lang.

**Kết luận:** Bảng chính `tbl_v3_menu_mgmt` **không có cột `LANG`** → vốn dĩ đã là single-language canonical. Rất phù hợp với Phương án B.

---

## 3. Tại sao chọn Phương án B thay vì Phương án A

1. **Schema đã sẵn sàng cho Phương án B** — bảng chính không có `LANG`, nên coi giá trị của nó là ngôn ngữ gốc là tự nhiên.
2. **`updateMenu` hiện tại đã chỉ ghi bảng chính** — Phương án A buộc phải thêm dual-write, tăng overhead vô ích. Phương án B giữ nguyên hành vi cho user gốc.
3. **Bug list/detail lệch nhau tự động biến mất** — vì ngôn ngữ gốc chỉ tồn tại ở 1 nơi, cả list và detail đều đọc cùng nguồn.
4. **Không dual-write** → tránh race condition, không cần khóa 2 bảng khi update.
5. **Đã có sẵn 2 pattern reference trong codebase**: `get-as-tree` và `MyMenu` đang dùng `COALESCE(lang, main)`.

---

## 4. Thiết kế Phương án B

### 4.1. Bất biến (luôn phải giữ)

- `tbl_v3_menu_mgmt` (main) = giá trị **ngôn ngữ gốc** (MENU_NM, MENU_DESC).
- `tbl_v3_menu_mgmt_lang` = **chỉ các ngôn ngữ khác** ngôn ngữ gốc.
- **Bảng đa ngữ không được chứa record `LANG = system.default.language`** ở trạng thái ổn định. (Trong patch DML có thể tạm có, nhưng reconcile procedure phải dọn xong trước khi kết thúc file patch.)

### 4.2. Data model (không đổi schema)

| Bảng | Cột chính | Nội dung |
|---|---|---|
| `tbl_v3_menu_mgmt` (entity `Menu`, PK `MENU_ID`) | MENU_NM, MENU_DESC, USE_FLAG, MENU_LEVEL, MENU_ORDER, UPPER_MENU_ID, URL_INFO, ... | Giá trị ngôn ngữ gốc + toàn bộ thuộc tính cấu trúc menu |
| `tbl_v3_menu_mgmt_lang` (entity `MenuManagementLang`, PK `MENU_ID + LANG`) | MENU_NM, MENU_DESC, USE_FLAG | Giá trị các ngôn ngữ ngoài ngôn ngữ gốc |

### 4.3. Quy tắc đọc/hiển thị (theo ngôn ngữ user)

**Menu list / detail / permission menu:**
`Giá trị = COALESCE(lang[ngôn ngữ user], main)` → hiển thị theo ngôn ngữ user, thiếu thì fallback về ngôn ngữ gốc.

**Màn quản lý đa ngữ (Multilingual admin):**
- Loại trừ ngôn ngữ hiện tại của user (vì user đang edit ở màn detail).
- Ngôn ngữ gốc luôn xuất hiện trong list (khi user ≠ base) — data lấy từ bảng chính.
- Các ngôn ngữ khác lấy từ bảng đa ngữ.

Ví dụ với base=`ko`:

| Ngôn ngữ user | List/Detail thấy | Multilingual admin thấy (loại user) |
|---|---|---|
| `ko` | `ko` (từ main) | `en, ja, de` (từ lang) |
| `en` | `en` (nếu có) hoặc `ko` fallback | `ko` (từ main), `ja, de` (từ lang) |
| `ja` | `ja` (nếu có) hoặc `ko` fallback | `ko` (từ main), `en, de` (từ lang) |

### 4.4. Thay đổi từng API (AS-IS → TO-BE)

| API | AS-IS | TO-BE |
|---|---|---|
| `POST /menu/list` | menuNm = main | `COALESCE(lang[user], main)`; search LIKE cũng dùng COALESCE |
| `GET /menu/{menuId}` | main, không nhận `lang` | Nhận `lang` (từ Principal); COALESCE fallback |
| `POST /menu/update` | UPDATE main | Nhánh: user = base → UPDATE main; khác → UPSERT lang |
| `POST /menu/init` | Chỉ lang (null nếu thiếu) | `COALESCE(lang, main)` — fix bug null |
| `POST /menu/get-awx-menu-list` ⚠️ | main + join multi-lang (dup row) | `COALESCE(lang, main)` với `LANG = :userLang` (single join, dedup). **UI admin-be không call — cần confirm scope trước khi implement.** |
| Multilingual CRUD (insert/update/delete) | Ghi lang bất kỳ ngôn ngữ | Nếu `LANG = base` → route sang UPDATE main (insert/update) hoặc reject (delete) |
| `POST /menu/get-multilingual-list` | Trả tất cả từ lang | UNION ALL (main + lang), loại trừ ngôn ngữ user |
| `POST /menu/get-multilingual` | Trả từ lang | Nếu `lang = base` → trả từ main; khác → từ lang |

→ **Điểm mấu chốt:** vì ngôn ngữ gốc chỉ tồn tại ở main, khi list và detail cùng đọc theo pattern COALESCE thì luôn nhất quán → **Bug list/detail lệch nhau bị triệt tiêu ở tầng thiết kế, không cần code fix.**

---

## 5. Chi tiết triển khai

### 5.1. `system.default.language` (dùng chung với common code)

**Lưu trữ:** `tbl_configuration_mgmt` (`CONFIG_KEY = 'system.default.language'`, `CONFIG_VALUE = 'ko'|'ja'|'en'|'de'`, chỉ đọc, không cho update qua UI).

**Đọc:** Component `SystemLanguageProvider` (đã có sẵn trong codebase) — cache in-memory, expose `getDefaultLanguage()`. Không cần tạo mới, chỉ verify wire vào đúng chỗ.

Dùng chung với thiết kế Phương án B của Common Code (song song R26015) để 2 nhánh menu + code đồng bộ.

### 5.2. Thay hard-code `"ko"`

Chỗ duy nhất trong module Menu: `CommonUtil.getLang()` fallback `"ko"` → thay bằng `systemLanguageProvider.getDefaultLanguage()`. (Đã wire sẵn — verify hoạt động.)

### 5.3. Thêm COALESCE fallback cho list/detail/init

**Pattern chuẩn (JPQL):**
```
SELECT NEW Menu(
    m.menuId,
    COALESCE(ml.menuNm, m.menuNm),
    COALESCE(ml.menuDesc, m.menuDesc),
    COALESCE(ml.menuLang, :lang),   ← để menuLang không null → FE không ẩn menu
    ... (các field cấu trúc từ m)
)
FROM Menu m
LEFT JOIN MenuManagementLang ml
       ON ml.menuId = m.menuId
      AND ml.menuLang = :lang
      AND ml.useFlag = 'Y'          ← BẮT BUỘC — record USE_FLAG='N' coi như thiếu bản dịch
WHERE ...
  AND (:menuNm IS NULL OR COALESCE(ml.menuNm, m.menuNm) LIKE CONCAT('%', :menuNm, '%'))
```

**Hai rule bắt buộc trong pattern:**

1. **`ml.useFlag = 'Y'` trong ON clause** — record có `USE_FLAG='N'` được coi như "bản dịch bị ẩn" và LEFT JOIN không match → COALESCE fallback về main. Nếu quên rule này thì record bị ẩn vẫn được trả về (sai).

2. **`menuLang` field trong response phải COALESCE về userLang** — vì QueryDSL/JPQL projection lấy `ml.menuLang` trực tiếp, khi LEFT JOIN không match sẽ ra null → FE dùng field này để render sẽ ẩn menu (đã gặp bug thật). Bọc `COALESCE(ml.menuLang, :lang)` hoặc `.coalesce(userLang)` trong QueryDSL.

**Áp dụng cho:**
- `MenuRepository.retrieveMenuPage` → `/list`
- `MenuRepository.retrieveMenuDetail` → `/{menuId}` (thêm param `:lang`)
- `MenuRepository.retrieveMenuTreeList` → `/get-as-tree` (đã có COALESCE nhưng **thiếu useFlag='Y'** — cần fix, đã gây bug production)
- `MenuQueryDslRepositoryImpl.retrieveMenuList` → `/init` (QueryDSL: dùng `Expressions.stringTemplate("COALESCE({0}, {1})", ...)`; JOIN thêm `.and(ml.useFlag.eq("Y")).and(ml.menuLang.eq(userLang))` trong ON, không dùng WHERE; menuLang projection dùng `ml.menuLang.coalesce(userLang)`)
- `MenuRepository.retrieveAwxMenuList` → `/get-awx-menu-list` (native SQL, thêm `SELECT DISTINCT` + useFlag filter — nhưng P3 hoãn implement)

### 5.4. Màn Multilingual admin = loại trừ ngôn ngữ user

Query trả về danh sách bản dịch **loại trừ ngôn ngữ user hiện tại**. Ngôn ngữ gốc (nếu ≠ user) luôn có mặt, data lấy từ bảng chính.

**Cách làm — UNION ALL native query** (theo pattern có sẵn của `CodeLangRepository.retrieveCombinedCmlCmnCodeList`):

```
SELECT * FROM (
    -- Nhánh 1: base row synthesize từ bảng chính
    SELECT M.MENU_ID AS menuId, :baseLang AS menuLang, ...
    FROM tbl_v3_menu_mgmt M
    WHERE M.MENU_ID = :menuId AND :baseLang <> :userLang

    UNION ALL

    -- Nhánh 2: các ngôn ngữ trong bảng đa ngữ, loại trừ user
    SELECT L.MENU_ID AS menuId, L.LANG AS menuLang, ...
    FROM tbl_v3_menu_mgmt_lang L
    WHERE L.MENU_ID = :menuId AND L.LANG <> :userLang
) combined
ORDER BY combined.menuLang
```

Kèm `countQuery` UNION tương ứng. Trả `Page<Tuple>` → service map sang DTO.

**Lợi ích:** phân trang do Spring `Page` handle tự nhiên, không cần logic prepend base row + shift offset ở service layer, không lệch page size.

### 5.5. Xử lý ngôn ngữ user khi tạo/sửa/xoá

Menu **không có API tạo/xoá runtime** — menu mới đi qua seed/patch DML. Runtime chỉ có sửa (update) và CRUD bản dịch.

**API `/menu/update`** — branch theo ngôn ngữ user:

| Ngôn ngữ user | Xử lý DB |
|---|---|
| = base (ví dụ `ko`) | `UPDATE tbl_v3_menu_mgmt SET MENU_NM=?, MENU_DESC=?` |
| ≠ base (`en`, `ja`, `de`) | `UPSERT tbl_v3_menu_mgmt_lang (MENU_ID, LANG=userLang, MENU_NM=?, MENU_DESC=?)`, bảng chính không đụng |

**API `/*-multilingual`** — guard ngôn ngữ base:

| API | Nếu `LANG = base` | Nếu `LANG ≠ base` |
|---|---|---|
| `/insert-multilingual` | Route sang UPDATE bảng chính (không insert vào lang) | Insert bảng lang bình thường |
| `/update-multilingual` | Route sang UPDATE bảng chính | Update bảng lang bình thường |
| `/delete-multilingual` | Reject (HTTP 400, `err.menu.baselang.deleteNotAllowed`) | Delete bảng lang bình thường |
| `/get-multilingual` | Trả từ bảng chính | Trả từ bảng lang |

Guard đảm bảo bất biến 4.1 không bao giờ bị vi phạm từ endpoint runtime.

> **⚠️ Note về `/delete-multilingual`:** UI admin-be hiện tại không có button Delete ở màn Multilingual. Endpoint vẫn giữ guard nhưng không có flow người dùng nào call. Cân nhắc deprecate — cần confirm với PM (xem Open Question mới #7).

---

## 6. Migration dữ liệu & patch automation

### 6.1. Nguyên tắc viết patch DML mới

- **Giá trị (MENU_NM, MENU_DESC):** UPSERT **tất cả ngôn ngữ, kể cả ngôn ngữ gốc**, vào `tbl_v3_menu_mgmt_lang`. Không UPDATE trực tiếp bảng chính.
- **Cột cấu trúc** (MENU_LEVEL, MENU_ORDER, UPPER_MENU_ID, URL_INFO, USE_FLAG…) vẫn viết vào bảng chính bằng UPSERT.
- **Cuối file patch, gọi `CALL sp_reconcile_menu_base_lang();`** — procedure dồn giá trị base từ lang → main và xoá record base khỏi lang.

Lý do: patch không cần biết ngôn ngữ gốc là gì (config có thể khác giữa các quốc gia cài đặt). Procedure tự phát hiện base từ config và xử lý.

### 6.2. Reconcile procedure (định nghĩa 1 lần, mỗi patch CALL ở cuối)

**File:** tạo mới, VD `sp_reconcile_menu_base_lang.sql`.

```sql
DELIMITER //
CREATE PROCEDURE sp_reconcile_menu_base_lang()
BEGIN
    DECLARE v_def VARCHAR(8);

    SELECT CONFIG_VALUE INTO v_def
    FROM tbl_configuration_mgmt
    WHERE CONFIG_TYPE='properties' AND CONFIG_KEY='system.default.language' LIMIT 1;

    IF v_def IS NULL THEN SET v_def='ko'; END IF;

    -- (1) Promote giá trị ngôn ngữ gốc từ lang lên main
    UPDATE tbl_v3_menu_mgmt m
      JOIN tbl_v3_menu_mgmt_lang l ON l.MENU_ID = m.MENU_ID
       SET m.MENU_NM   = l.MENU_NM,
           m.MENU_DESC = l.MENU_DESC
     WHERE l.LANG = v_def
       AND l.MENU_NM IS NOT NULL
       AND l.MENU_NM <> '';

    -- (2) Giữ bất biến: xoá record ngôn ngữ gốc khỏi bảng đa ngữ
    DELETE FROM tbl_v3_menu_mgmt_lang WHERE LANG = v_def;
END//
DELIMITER ;
```

**Đặc điểm:**
- **Idempotent** — chạy nhiều lần không hại (không có gì để promote/xoá thì UPDATE/DELETE 0 row).
- **Không promote `USE_FLAG`** — USE_FLAG ở lang là thuộc tính theo ngôn ngữ (có/không hiển thị bản dịch), khác nghĩa với USE_FLAG cấu trúc ở main → giữ nguyên giá trị main.

### 6.3. Migration 1 lần cho dữ liệu hiện có

**File:** `R26015_migrate_existing_menu_data.sql`.

```sql
-- (1) Copy dữ liệu ngôn ngữ gốc hiện tại từ main sang lang (nếu chưa có)
INSERT INTO tbl_v3_menu_mgmt_lang
    (MENU_ID, LANG, MENU_NM, MENU_DESC, USE_FLAG,
     FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME)
SELECT MENU_ID, 'ko', MENU_NM, MENU_DESC, USE_FLAG,
       'SYSTEM', NOW(), 'SYSTEM', NOW()
  FROM tbl_v3_menu_mgmt m
 WHERE NOT EXISTS (
    SELECT 1 FROM tbl_v3_menu_mgmt_lang l
     WHERE l.MENU_ID = m.MENU_ID AND l.LANG = 'ko'
 );

-- (2) Dồn base về main + xoá record base khỏi lang
CALL sp_reconcile_menu_base_lang();
```

Sau bước này, dữ liệu ở trạng thái chuẩn Phương án B (bất biến 4.1 được giữ).

### 6.4. Quy tắc viết patch DML mới (hiện hành → Phương án B)

**Case 1 — Sửa tên menu (đa ngôn ngữ):**
```sql
-- AS-IS (ghi trực tiếp main + lang)
UPDATE tbl_v3_menu_mgmt      SET MENU_NM='환경설정'       WHERE MENU_ID='M0001';
UPDATE tbl_v3_menu_mgmt_lang SET MENU_NM='Settings'      WHERE MENU_ID='M0001' AND LANG='en';
UPDATE tbl_v3_menu_mgmt_lang SET MENU_NM='設定'           WHERE MENU_ID='M0001' AND LANG='ja';
UPDATE tbl_v3_menu_mgmt_lang SET MENU_NM='Einstellungen' WHERE MENU_ID='M0001' AND LANG='de';

-- TO-BE (UPSERT toàn bộ ngôn ngữ vào lang, không đụng main trực tiếp)
INSERT INTO tbl_v3_menu_mgmt_lang (MENU_ID, LANG, MENU_NM, USE_FLAG) VALUES
    ('M0001', 'ko', '환경설정',      'Y'),
    ('M0001', 'en', 'Settings',      'Y'),
    ('M0001', 'ja', '設定',          'Y'),
    ('M0001', 'de', 'Einstellungen', 'Y')
ON DUPLICATE KEY UPDATE MENU_NM=VALUES(MENU_NM), USE_FLAG=VALUES(USE_FLAG);
```

**Case 2 — Chỉ sửa tiếng Hàn (ngôn ngữ gốc):**
```sql
INSERT INTO tbl_v3_menu_mgmt_lang (MENU_ID, LANG, MENU_NM, USE_FLAG) VALUES
    ('M0001', 'ko', '환경설정', 'Y')
ON DUPLICATE KEY UPDATE MENU_NM=VALUES(MENU_NM);
```

**Case 3 — Menu mới (cấu trúc vào main, giá trị đa ngôn ngữ vào lang):**
```sql
-- Structure vào main (không có giá trị tên/desc — reconcile sẽ điền)
INSERT INTO tbl_v3_menu_mgmt
    (MENU_ID, MENU_NM, MENU_LEVEL, MENU_ORDER, UPPER_MENU_ID, URL_INFO, USE_FLAG)
VALUES ('M9999', '(temp)', 2, 10, 'M0001', '/x', 'Y')
ON DUPLICATE KEY UPDATE
    MENU_LEVEL=VALUES(MENU_LEVEL),
    MENU_ORDER=VALUES(MENU_ORDER),
    USE_FLAG  =VALUES(USE_FLAG);

-- Giá trị đủ mọi ngôn ngữ vào lang (bao gồm ko)
INSERT INTO tbl_v3_menu_mgmt_lang (MENU_ID, LANG, MENU_NM, USE_FLAG) VALUES
    ('M9999', 'ko', '새 메뉴',      'Y'),
    ('M9999', 'en', 'New Menu',    'Y'),
    ('M9999', 'ja', '新メニュー',   'Y'),
    ('M9999', 'de', 'Neues Menü',  'Y')
ON DUPLICATE KEY UPDATE MENU_NM=VALUES(MENU_NM), USE_FLAG=VALUES(USE_FLAG);
```

**Cuối file patch (BẮT BUỘC — mọi file patch phải có):**
```sql
CALL sp_reconcile_menu_base_lang();
```

### 6.5. Safety net & verify

- **Safety net:** khi app boot, chạy reconcile 1 lần (kèm DB advisory lock nếu multi-instance) để đề phòng patch quên `CALL`.
- **Verify sau patch:**
  - `SELECT COUNT(*) FROM tbl_v3_menu_mgmt_lang WHERE LANG = @base` phải = 0.
  - Random check vài menuId: main.MENU_NM = giá trị base mới nhất từ patch.

---

## 7. Kế hoạch phát triển theo priority

| Priority | Việc cần làm | Ghi chú |
|---|---|---|
| **P0** (base=ko, không ảnh hưởng) | (1) Init config `system.default.language`. (2) Verify `CommonUtil.getLang()` đọc từ `SystemLanguageProvider`. | Deploy an toàn — hành vi không đổi khi base=`ko`. |
| **P1** (core) | (1) Thêm COALESCE + `useFlag='Y'` filter + `menuLang` coalesce cho `/list`, `/{menuId}`, `/init`, `/get-as-tree` (5.3). (2) Branch update trong `/update` (5.5). (3) Guard base trong 3 API `-multilingual` (5.5). (4) UNION ALL cho `/get-multilingual-list` (5.4). | Fix bug null `/init` + bug `/get-as-tree` trả sai khi USE_FLAG='N' cùng lúc. |
| **P1 (DB)** | (1) Tạo `sp_reconcile_menu_base_lang`. (2) Migration 1 lần. (3) Update quy tắc viết patch DML (6.4). | |
| **P2** (quốc tế) | Verify với deploy có base ≠ ko (Nhật, Đức…). Dashboard/log báo bản dịch thiếu. | |
| **P3** (verify) | Verify việc user đổi ngôn ngữ (`/user/update-language`) refresh session ngay. | Existing gap. |
| **P3** (chờ confirm) | `/get-awx-menu-list` — COALESCE + dedup. **Hoãn** cho tới khi confirm được API còn dùng bởi client nào (xem Open Question 4). Nếu là legacy → deprecate luôn thay vì sửa. | UI admin-be không có màn nào call → không phải path người dùng thấy trực tiếp. |

---

## 8. Test checklist

- [ ] Base = `ko`: sau khi deploy P0, menu list/tree/sidebar không đổi so với trước.
- [ ] User đổi sang `en` → menu list, detail, `/init`, `/get-as-tree` đều hiển thị theo `en`, thiếu thì fallback `ko`.
- [ ] `/init`: menu không có bản dịch `en` phải trả `menuNm != null` (fallback về main).
- [ ] `/init`: response field `menuLang != null` cho mọi menu (kể cả khi thiếu bản dịch) → FE không ẩn menu.
- [ ] Set `USE_FLAG='N'` cho bản dịch lang.de của 1 menu → user DE mở list/detail/tree/sidebar: menu vẫn hiển thị với giá trị main (fallback), không mất khỏi UI.
- [ ] `/get-as-tree`: khi USE_FLAG='N' hoặc thiếu bản dịch → trả về giá trị main (không trả bản lang đã ẩn).
- [ ] Multilingual admin: user hiện tại bị loại khỏi danh sách; ngôn ngữ base có mặt (data từ main).
- [ ] Insert/update multilingual với `LANG = base` → route sang main; bảng lang không có record base.
- [ ] Delete multilingual với `LANG = base` → HTTP 400 (chỉ test qua Postman vì UI không có button Delete).
- [ ] Patch DML mới: chạy xong → `SELECT COUNT lang WHERE LANG=@base = 0`; chạy lại → không lỗi (idempotent).
- [ ] Migration 1 lần: sau khi chạy, `LANG=ko` không còn ở lang; bản Hàn được bảo toàn ở main.
- [ ] Deploy với base = `ja` (mô phỏng khách Nhật): system dùng `ja` làm gốc, không có chỗ nào hard-code `ko`.

---

## 9. Câu hỏi cần trao đổi PM/team

| # | Câu hỏi | Người raise | Status |
|---|---|---|---|
| 1 | Cần UI cho SAdmin để trigger reconcile procedure hay chỉ cần `CALL` cuối mỗi patch là đủ? | Dev | Open |
| 2 | `USE_FLAG` ở bảng đa ngữ có ý nghĩa gì (ẩn menu theo ngôn ngữ?) — cần confirm để không xử lý sai trong reconcile. | Dev | **Closed** — confirmed `USE_FLAG='N'` = ẩn bản dịch → mọi read query cần LEFT JOIN kèm `ml.useFlag='Y'` để fallback về main. Reconcile procedure KHÔNG promote USE_FLAG. |
| 3 | Đổi `system.default.language` sau khi hệ thống đã chạy (nâng cấp bản Hàn thành bản Nhật) có nằm trong scope không? Nếu có → cần re-migration flow. | Dev | Open |
| 4 | `/get-awx-menu-list` **hiện tại UI admin-be không có màn nào call**. Cần confirm: (a) API này có còn dùng bởi client khác (portal, external...) không? (b) Nếu là legacy → có được deprecate luôn thay vì sửa? (c) Nếu vẫn dùng → có màn hình nào chủ ý dùng multiple row per lang không? | Dev | Open |
| 5 | `GET /menu/{menuId}` nhận `lang` qua query param, header, hay Principal? Thống nhất convention. | Dev | Open |
| 6 | Màn Multilingual có cho phép user không phải base sửa dòng base language không? (5.5 route về main, nhưng UI có show button edit trên dòng base?) | Dev | Open |
| 7 | `/delete-multilingual` — UI admin-be không có button Delete → API này còn cần thiết không? Có deprecate không, hay giữ để client khác dùng? | Dev | Open |

---

## 10. File/code liên quan

**Backend files:**
- `interfaces/menu/controller/MenuController.java` — 10 endpoint đã liệt kê.
- `business/menu/service/MenuServiceImpl.java`, `MenuService.java` — logic branch + guard.
- `business/mymenu/service/MyMenuServiceImpl.java` — pattern COALESCE tham khảo.
- `domain/menu/repository/MenuRepository.java` — sửa `retrieveMenuPage`, `retrieveMenuDetail`, `retrieveMenuTreeList` (thêm COALESCE + `useFlag='Y'` filter).
- `domain/menu/repository/MenuLangRepository.java` — thêm `retrieveCombinedMenuLangList` UNION ALL cho `/get-multilingual-list`.
- `domain/menu/repository/MenuQueryDslRepositoryImpl.java` — sửa `retrieveMenuList` (COALESCE menuNm/menuDesc/menuLang; JOIN với `useFlag='Y'` + `menuLang=userLang` trong ON).
- `domain/menu/entity/Menu.java`, `MenuManagementLang.java` — không đổi DDL.
- `common/config/SystemLanguageProvider.java` — verify wire.
- `foundation/framework/common/util/CommonUtil.java` — thay hard-code `"ko"`.
- `domain/code/repository/CodeLangRepository.java` (`retrieveCombinedCmlCmnCodeList`) — reference pattern UNION ALL.

**DB/Patch files:**
- `portal-backend/schema/awx/latest/*_dml_*.sql` — target patch DML.
- Sinh 3 file mới: config init, reconcile procedure, migration 1 lần.

---

## Ghi chú song song

R26015 song song có 1 nhánh áp dụng đa ngữ cho **Common Code** — thiết kế Phương án B tương tự. Đề nghị đồng bộ 2 nhánh: dùng chung `system.default.language`, chung pattern reconcile, chung quy tắc viết patch DML. Tham khảo file thiết kế Common Code (nếu có) trước khi bắt đầu implement.
