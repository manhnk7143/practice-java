# Thêm ngôn ngữ mới vào hệ thống — flow rút gọn

Áp dụng cho BA / Tester / Dev. Ví dụ dùng mã `xx` (thay bằng `pl`, `de`…). Toàn bộ script mẫu của lần làm `pl` nằm trong `sprint-5/LANG-PL`.

## Chữ hiển thị nằm ở 6 chỗ

| Nguồn | Chứa gì | Lưu ý |
|---|---|---|
| `tbl_cmn_code` | Bản gốc **tiếng Hàn** của common code; `CODE_TYPE='LANG'` = danh sách ngôn ngữ | Bảng driving, không dịch |
| `tbl_cmn_code_lang` | Bản dịch common code theo `LANG` | Thiếu → fallback tiếng Hàn |
| `tbl_dctnr_mgmt` | Message lỗi/alert API, mail, **header Excel**, mô tả config | Preload lúc start → **Apply ở màn Dictionary** (hoặc restart nếu nhiều pod) sau khi sửa |
| `tbl_v3_menu_mgmt` | Bản gốc **tiếng Hàn** của menu (`MENU_NM`, `MENU_DESC`) | Bảng driving, không dịch — cùng mô hình với `tbl_cmn_code` |
| `tbl_v3_menu_mgmt_lang` | Bản dịch menu theo `LANG` (`MENU_ID + LANG`) | BA duyệt đầu tiên; thiếu → fallback |
| FE i18n (code) | Label/grid/button trên màn hình | Dev FE làm, dùng chung glossary |

Đổi ngôn ngữ để test: avatar → *System Settings* → chọn → **Update** → **Update** (dialog xác nhận). Lưu theo tài khoản → test xong trả về English.

---

## Bước 1 — BA chốt trước khi dịch (0,5 ngày)
- Mã ngôn ngữ + tên hiển thị trong các ngôn ngữ đã có.
- **Glossary**: từ giữ tiếng Anh (AI Service, Hub, Studio, Flow, Job, Quota, Super/Admin/General User…), từ bắt buộc dịch và dịch thế nào (Cluster, Dataset, Training, Inference, Notice, Approval, Common code…). Chốt muộn = sửa lại nhiều lô.

## Bước 2 — Dev đăng ký ngôn ngữ (0,5 giờ)

```sql
-- bản gốc (tiếng Hàn), copy cột chung từ dòng 'en'
INSERT INTO tbl_cmn_code (CODE_TYPE, CODE_ID, CODE_VALUE, CODE_ORDER, CODE_DESC, UPPER_CODE_TYPE, UPPER_CODE_ID, OPT_CODE_ONE, OPT_CODE_TWO, OPT_CODE_THREE, OPT_CODE_FOUR, OPT_CODE_FIVE, OPT_CODE_SIXE, OPT_CODE_SEVEN, USE_FLAG, INFO_MODI_YN, PLATFORM_CODE, DISPLAY_YN, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME)
SELECT 'LANG', 'xx', '<tên tiếng Hàn>', <thứ tự mới>, '<tên tiếng Hàn>', UPPER_CODE_TYPE, UPPER_CODE_ID, OPT_CODE_ONE, OPT_CODE_TWO, OPT_CODE_THREE, OPT_CODE_FOUR, OPT_CODE_FIVE, OPT_CODE_SIXE, OPT_CODE_SEVEN, USE_FLAG, INFO_MODI_YN, PLATFORM_CODE, DISPLAY_YN, '1000001', NOW(), '1000001', NOW()
FROM tbl_cmn_code WHERE CODE_TYPE = 'LANG' AND CODE_ID = 'en';
-- tên hiển thị của 'xx' trong từng ngôn ngữ đã có (en/ja/de/… và chính xx): INSERT tbl_cmn_code_lang tương tự
```
Quy ước: dữ liệu do quy trình chèn dùng `FIRST_REG_USER = LAST_UPD_USER = '1000001'`; dòng `1000001` là dữ liệu hệ thống, không phải rác.

## Bước 3 — Dev trích xuất data cần dịch (1 giờ)

Nguyên tắc: **`en` là chuẩn "cái gì phải có"**, **`ko` là nguồn nghĩa**. Bỏ rác test. Xuất 3 file CSV/JSON, mỗi dòng: `key | ko | en | (ngôn ngữ khác nếu có)`.

```sql
-- 3a. Common code
SELECT e.CODE_TYPE, e.CODE_ID, c.CODE_VALUE AS ko, c.CODE_DESC AS ko_desc, e.CODE_VALUE AS en, e.CODE_DESC AS en_desc,
       c.OPT_CODE_ONE, c.OPT_CODE_TWO, c.OPT_CODE_THREE, c.OPT_CODE_FOUR, c.OPT_CODE_FIVE, c.OPT_CODE_SIXE, c.OPT_CODE_SEVEN, c.USE_FLAG, c.INFO_MODI_YN
FROM tbl_cmn_code_lang e
JOIN tbl_cmn_code c ON c.CODE_TYPE = e.CODE_TYPE AND c.CODE_ID = e.CODE_ID
WHERE e.LANG = 'en'
  AND NOT EXISTS (SELECT 1 FROM tbl_cmn_code_lang p WHERE p.CODE_TYPE = e.CODE_TYPE AND p.CODE_ID = e.CODE_ID AND p.LANG = 'xx')
  AND NOT (c.FIRST_REG_USER <> '1000001'
           AND (e.CODE_TYPE REGEXP '(?i)test|bao|nam|dev|kjy|snl|key_0|haotest|^123$|^0813'
                OR c.CODE_VALUE LIKE '%UNTRANSLATED%' OR c.CODE_VALUE LIKE '[TRANSLATED%'))
ORDER BY e.CODE_TYPE, e.CODE_ID;

-- 3b. Dictionary (message / header Excel)
SELECT e.DCTNR_CODE, k.LABLE_NM AS ko, e.LABLE_NM AS en
FROM tbl_dctnr_mgmt e
JOIN tbl_dctnr_mgmt k ON k.DCTNR_CODE = e.DCTNR_CODE AND k.LANG = 'ko'
WHERE e.LANG = 'en' AND TRIM(e.LABLE_NM) <> ''
  AND NOT EXISTS (SELECT 1 FROM tbl_dctnr_mgmt p WHERE p.DCTNR_CODE = e.DCTNR_CODE AND p.LANG = 'xx')
  AND e.DCTNR_CODE NOT LIKE 'com.test%'
ORDER BY e.DCTNR_CODE;

-- 3c. Menu (bản gốc tiếng Hàn ở tbl_v3_menu_mgmt, bản dịch ở tbl_v3_menu_mgmt_lang)
SELECT e.MENU_ID, m.MENU_NM AS ko, m.MENU_DESC AS ko_desc, e.MENU_NM AS en, e.MENU_DESC AS en_desc, m.USE_FLAG
FROM tbl_v3_menu_mgmt_lang e
JOIN tbl_v3_menu_mgmt m ON m.MENU_ID = e.MENU_ID
WHERE e.LANG = 'en'
  AND NOT EXISTS (SELECT 1 FROM tbl_v3_menu_mgmt_lang p WHERE p.MENU_ID = e.MENU_ID AND p.LANG = 'xx')
ORDER BY m.MENU_LEVEL, m.MENU_ORDER;
```
Quy mô tham khảo (`pl`): ~2.500 common code, ~1.950 dictionary, ~100 menu. Chạy bằng MCP MariaDB (chỉ SELECT) hoặc DBeaver → export.

## Bước 4 — Dịch bằng AI (2–3 ngày, phần lớn là review)

Cách dùng AI cho hiệu quả (rút từ lần `pl`):

1. **Đưa đủ ngữ cảnh mỗi dòng**: `key + ko + en`. AI dịch theo nghĩa `ko`, dùng `en` để hiểu; không đưa mỗi `en` (mất nghĩa gốc).
2. **Đưa glossary + quy tắc vào prompt** một lần, dùng lại cho mọi lô:
   - Dịch theo ngữ pháp đích (biến cách, trật tự từ), không ghép từ kiểu tiếng Anh (`Projekt Nazwa` ✗ → `Nazwa projektu` ✓).
   - Giữ nguyên placeholder `{0}`, `%s`, `&nbsp;`, `<br>`, `\n`; giữ key kỹ thuật (`max_requests`, `llm.ops.eval.*`).
   - `tbl_dctnr_mgmt`: **không dùng dấu `'` lẻ, không thêm `{ }`** (MessageFormat → app không start).
   - Header Excel: dùng đúng từ ngữ FE đang hiển thị.
3. **Chia lô 200–500 dòng**, mỗi lô AI trả về đúng format `[key, giá trị]` (JSON) để script sinh SQL, không copy tay.
4. **Không dùng tool dịch thay-từ** (kết quả `pl` ban đầu: 60% sai kiểu `Usługa Creation Błąd`). Không kiểm chứng bằng Google dịch ngược — Google chấp nhận cả câu sai ngữ pháp.
5. **AI tự kiểm tra sau khi dịch** (script): placeholder khớp `en`, không có `'` lẻ, không sót từ nối tiếng Anh (`the|of|while|please|is|are|has|for|and|or|not`), không trùng key, đủ 100% key.
6. Người biết ngôn ngữ review theo lô; AI sửa theo comment và sinh lại SQL.

## Bước 5 — Dev đưa vào DB (1 giờ)

Sinh SQL từ file dịch (script node, mẫu `scratchpad/gen_batch*.mjs`):

```sql
-- common code: chèn đủ cột chung với tbl_cmn_code
INSERT INTO tbl_cmn_code_lang (CODE_TYPE, CODE_ID, LANG, CODE_VALUE, CODE_DESC, OPT_CODE_ONE, OPT_CODE_TWO, OPT_CODE_THREE, OPT_CODE_FOUR, OPT_CODE_FIVE, OPT_CODE_SIXE, OPT_CODE_SEVEN, USE_YN, INFO_MODI_YN, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME)
VALUES ('CODE_TYPE', 'CODE_ID', 'xx', '<dịch>', '<dịch desc>', <opt1..7 từ bản gốc>, '<USE_FLAG gốc>', '<INFO_MODI_YN gốc>', '1000001', NOW(), '1000001', NOW());
-- menu: USE_FLAG lấy từ bản gốc
INSERT INTO tbl_v3_menu_mgmt_lang (MENU_ID, LANG, MENU_NM, MENU_DESC, USE_FLAG, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME)
VALUES ('MENU_ID', 'xx', '<dịch>', '<dịch desc>', '<USE_FLAG gốc>', '1000001', NOW(), '1000001', NOW());
-- dictionary
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME)
VALUES ('key', 'xx', '<dịch>', '1000001', NOW(), '1000001', NOW());
-- sửa sau review
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '<mới>', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'key' AND LANG = 'xx';
```
Chạy trên dev → **Apply ở màn Dictionary** (reload cache; restart nếu nhiều pod). Lỗi MessageFormat (dấu `'` lẻ, `{ }` lạ) sẽ lộ ngay khi Apply hoặc khi message đó được gọi.

## Bước 6 — Kiểm tra đủ & đúng (1 ngày)

```sql
-- GAP phải = 0 (chạy cho 3 bảng, cùng điều kiện rác như bước 3)
SELECT CAST(COUNT(*) AS CHAR) AS gap FROM tbl_dctnr_mgmt e
WHERE e.LANG = 'en' AND TRIM(e.LABLE_NM) <> ''
  AND NOT EXISTS (SELECT 1 FROM tbl_dctnr_mgmt p WHERE p.DCTNR_CODE = e.DCTNR_CODE AND p.LANG = 'xx');

-- Bắt dịch kém: = en nguyên văn, hoặc lẫn từ nối tiếng Anh
SELECT p.DCTNR_CODE, e.LABLE_NM AS en, p.LABLE_NM AS xx
FROM tbl_dctnr_mgmt p JOIN tbl_dctnr_mgmt e ON e.DCTNR_CODE = p.DCTNR_CODE AND e.LANG = 'en'
WHERE p.LANG = 'xx'
  AND (p.LABLE_NM = e.LABLE_NM
       OR p.LABLE_NM REGEXP '(^|[^a-z])(the|of|while|please|is|are|has|been|for|and|or|not|cannot|failed|error)([^a-z]|$)');

-- Placeholder lệch so với en
SELECT p.DCTNR_CODE FROM tbl_dctnr_mgmt p JOIN tbl_dctnr_mgmt e ON e.DCTNR_CODE = p.DCTNR_CODE AND e.LANG = 'en'
WHERE p.LANG = 'xx' AND (LENGTH(p.LABLE_NM) - LENGTH(REPLACE(p.LABLE_NM, '{', ''))) <> (LENGTH(e.LABLE_NM) - LENGTH(REPLACE(e.LABLE_NM, '{', '')));
```
Cái SQL không bắt được (thay-từ giữ trật tự tiếng Anh, sai glossary) → đọc tay theo lô, AI hỗ trợ đối chiếu `ko/en`. Đầu ra: `fix/batchN_*.md` (bảng đối chiếu + UPDATE).

## Bước 7 — Tester check trên UI (0,5 ngày)
- Đổi ngôn ngữ, đi hết menu, chụp chỗ còn tiếng Anh/Hàn.
- **Header Excel** (11 API download, key từ `@ExcelHeader` / `getMessage("...")` trong `*ServiceImpl`): tải file ở ngôn ngữ mới, so header với DB (phải khớp 100%) và với header grid FE (từ ngữ phải giống). Có script Playwright + Excel COM sẵn (`ui_collect.mjs`, `read_headers.ps1`, `compare_excel.mjs`); kết quả mẫu: `excel_headers_pl.md`.
- Chỗ không sửa được bằng data → ticket cho dev: chuỗi cứng trong `@ExcelHeader("GPU")`, code ghép `getMessage(a) + "ID"`, template upload user hard-code.
- Thử vài API lỗi: message đúng ngôn ngữ, placeholder được điền.
- Trả UI về English.

## Bước 8 — Vòng review với BA
BA duyệt menu trước (ít, thấy đầu tiên) → thuật ngữ chốt ở menu lan vào dictionary/common code → Dev sinh lô UPDATE → chạy → restart → Tester check lại. Script idempotent, dùng lại cho staging/prod.

## Checklist
- **BA**: glossary trước khi dịch; duyệt menu; duyệt lô; chốt Sửa BE/FE cho header Excel.
- **Dev BE**: đăng ký `LANG/xx`; trích xuất (bước 3); sinh SQL từ file AI; không `'` lẻ trong dctnr; Apply (Dictionary); sửa chuỗi cứng nếu được yêu cầu.
- **Dev FE**: bundle i18n `xx` cùng glossary; sửa nhãn BA đánh dấu "Sửa FE".
- **Tester**: GAP = 0; đi hết menu; header Excel khớp DB + FE; message lỗi; trả UI về English.

## File tham chiếu (`sprint-5/LANG-PL`)
`sql/verify_export.sql`, `sql/review_stats.sql`, `sql/missing_pl.sql` (SQL) · `findings_pl.md` (audit) · `missing_pl_review.md` (INSERT) · `fix/batch1..7_*.md` (UPDATE) · `excel_headers_pl.md` (header Excel ↔ UI).

Ước lượng: ~4.500 dòng ≈ **5–7 ngày công**, chủ yếu là dịch + review; SQL/script tái sử dụng gần như toàn bộ.
