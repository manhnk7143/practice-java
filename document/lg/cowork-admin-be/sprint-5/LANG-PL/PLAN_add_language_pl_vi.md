# PLAN — Thêm ngôn ngữ Ba Lan (`pl`): script DB

> Task **data-only**. Không sửa code. Deliverable = 1 bộ script SQL.
>
> Đã verify trên source: hệ thống lấy danh sách ngôn ngữ từ `tbl_cmn_code` (`CODE_TYPE='LANG'`), locale resolve động theo header `Accept-Language`, và query đọc common code dùng `LEFT JOIN + COALESCE` fallback về `tbl_cmn_code` → **bản ghi không dịch vẫn hiển thị nguyên tiếng Hàn, không bị mất khỏi UI**. Nên chỉ cần insert dữ liệu là đủ.

---

## 1. Bộ script cần tạo

| File | Nội dung |
|---|---|
| `01_register_lang_pl.sql` | Đăng ký `pl` vào `tbl_cmn_code` (`CODE_TYPE='LANG'`) |
| `02_lang_display_names.sql` | Tên hiển thị ngôn ngữ (2 chiều) trong `tbl_cmn_code_lang` |
| `03_translate_pl.sql` | Bản dịch KO→PL cho common code đủ điều kiện (file chính) |
| `99_verify.sql` / `99_rollback.sql` | Kiểm tra + gỡ |

Đặt tại `src/main/resources/db/migration/<TICKET_ID>/` (theo convention thư mục `db/migration/R26015` có sẵn trong repo).

---

## 2. Quy tắc lọc — phần quan trọng nhất

**Nguyên tắc: lấy chính dữ liệu đa ngữ đang có làm danh sách trắng.** Nếu một `(CODE_TYPE, CODE_ID)` đã từng được dịch sang **bất kỳ ngôn ngữ nào** (`en` / `ja` / `de`…) thì nó là text hiển thị → dịch sang `pl`. Nếu chưa có ngôn ngữ nào dịch → đó là key kỹ thuật / text tiếng Anh giữ nguyên → bỏ qua.

Cách này thay cho việc đoán bằng heuristic (dấu `_`, ký tự Hangul): quyết định "code nào cần dịch" đã được các ngôn ngữ trước xác lập, mình chỉ bám theo cho nhất quán.

| Rule | Điều kiện | Lý do |
|---|---|---|
| R1 | **Tồn tại ít nhất 1 bản ghi `(CODE_TYPE, CODE_ID)` trong `tbl_cmn_code_lang`** (LANG bất kỳ) | Danh sách trắng — code đã được dịch cho ngôn ngữ khác |
| R2 | Chưa có `(CODE_TYPE, CODE_ID, 'pl')` | Chạy lại nhiều lần vẫn an toàn (idempotent) |

> ⚠️ **Thứ tự chạy bắt buộc: query 2.1 phải chạy TRƯỚC script 01.**
> Vì không loại `CODE_TYPE='LANG'` nữa, query 2.1 sẽ bao gồm luôn nhóm ngôn ngữ (`한국어`, `영어`, `일본어`, `독일어` → `koreański`, `angielski`, `japoński`, `niemiecki`) — tức **phần (b) của script 02 đã nằm sẵn trong file 03**. Nếu chạy query sau script 01 thì dòng `LANG/pl` vừa insert cũng bị cuốn vào nguồn dịch → đụng PK với script 02.
> Khi dịch, **để riêng nhóm `CODE_TYPE='LANG'` ra** và dùng endonym chuẩn tiếng Ba Lan (bảng ở mục 4), đừng dịch nghĩa đen từ tiếng Hàn.

### 2.1. Query trích xuất nguồn dịch

Kèm luôn bản `en` (và `ja`/`de` nếu cần) làm tham chiếu cho người dịch:

```sql
SELECT c.CODE_TYPE,
       c.CODE_ID,
       c.CODE_VALUE            AS code_value_ko,
       c.CODE_DESC             AS code_desc_ko,
       en.CODE_VALUE           AS code_value_en,   -- tham chieu khi dich
       en.CODE_DESC            AS code_desc_en,
       (SELECT GROUP_CONCAT(x.LANG ORDER BY x.LANG)
          FROM tbl_cmn_code_lang x
         WHERE x.CODE_TYPE = c.CODE_TYPE AND x.CODE_ID = c.CODE_ID) AS existing_langs
FROM tbl_cmn_code c
LEFT JOIN tbl_cmn_code_lang en
       ON en.CODE_TYPE = c.CODE_TYPE AND en.CODE_ID = c.CODE_ID AND en.LANG = 'en'
WHERE EXISTS (                                                     -- R1
        SELECT 1 FROM tbl_cmn_code_lang l
        WHERE l.CODE_TYPE = c.CODE_TYPE AND l.CODE_ID = c.CODE_ID)
  AND NOT EXISTS (                                                 -- R2
        SELECT 1 FROM tbl_cmn_code_lang p
        WHERE p.CODE_TYPE = c.CODE_TYPE AND p.CODE_ID = c.CODE_ID
          AND p.LANG = 'pl')
ORDER BY c.CODE_TYPE, c.CODE_ORDER, c.CODE_ID;
```

### 2.2. Query liệt kê bản ghi bị loại (gửi BA review trước khi dịch)

```sql
SELECT c.CODE_TYPE, c.CODE_ID, c.CODE_VALUE, c.CODE_DESC
FROM tbl_cmn_code c
WHERE NOT EXISTS (
        SELECT 1 FROM tbl_cmn_code_lang l
        WHERE l.CODE_TYPE = c.CODE_TYPE AND l.CODE_ID = c.CODE_ID)
ORDER BY c.CODE_TYPE, c.CODE_ID;
```

### 2.3. ⚠️ Cần chạy trước để kiểm tra chất lượng danh sách trắng

Rule mới phụ thuộc hoàn toàn vào độ đầy đủ của dữ liệu `en/ja/de` đang có. Rủi ro: một common code **tiếng Hàn thêm về sau, chưa ai dịch sang ngôn ngữ nào** → sẽ bị bỏ sót oan. Query dưới liệt kê đúng nhóm đó — nếu ra 0 dòng thì rule an toàn tuyệt đối; nếu ra vài dòng thì đưa BA quyết có dịch bổ sung không:

```sql
SELECT c.CODE_TYPE, c.CODE_ID, c.CODE_VALUE, c.CODE_DESC
FROM tbl_cmn_code c
WHERE c.CODE_VALUE REGEXP '[가-힣ㄱ-ㅎㅏ-ㅣ]'      -- van la tieng Han
  AND NOT EXISTS (                                 -- nhung chua co ban dich nao
        SELECT 1 FROM tbl_cmn_code_lang l
        WHERE l.CODE_TYPE = c.CODE_TYPE AND l.CODE_ID = c.CODE_ID);
```

Chiều ngược lại — code đã có bản dịch nhưng `CODE_VALUE` gốc trông như key kỹ thuật (dữ liệu cũ có thể lỡ tay) — cũng nên liếc qua trước khi dịch:

```sql
SELECT DISTINCT c.CODE_TYPE, c.CODE_ID, c.CODE_VALUE, en.CODE_VALUE AS en_value
FROM tbl_cmn_code c
JOIN tbl_cmn_code_lang l ON l.CODE_TYPE = c.CODE_TYPE AND l.CODE_ID = c.CODE_ID
LEFT JOIN tbl_cmn_code_lang en
       ON en.CODE_TYPE = c.CODE_TYPE AND en.CODE_ID = c.CODE_ID AND en.LANG = 'en'
WHERE c.CODE_VALUE NOT REGEXP '[가-힣ㄱ-ㅎㅏ-ㅣ]';
```

---

## 3. Script 01 — Đăng ký ngôn ngữ `pl`

`CODE_VALUE` ở bảng gốc phải là **tiếng Hàn**:

```sql
INSERT INTO tbl_cmn_code
 (CODE_TYPE, CODE_ID, CODE_VALUE, CODE_ORDER, CODE_DESC,
  USE_FLAG, INFO_MODI_YN, DISPLAY_YN,
  FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME)
SELECT 'LANG', 'pl', '폴란드어',
       (SELECT COALESCE(MAX(CODE_ORDER), 0) + 1 FROM tbl_cmn_code x WHERE x.CODE_TYPE = 'LANG'),
       'Polish', 'Y', 'Y', 'Y',
       'SYSTEM', NOW(3), 'SYSTEM', NOW(3)
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM tbl_cmn_code WHERE CODE_TYPE = 'LANG' AND CODE_ID = 'pl');
```

> Trước khi chạy, xem `SELECT * FROM tbl_cmn_code WHERE CODE_TYPE='LANG'` — nếu các bản ghi `en/ja/de` có dùng `OPT_CODE_*` để lưu meta (locale code, cờ default…) thì phải điền tương ứng cho `pl`.

---

## 4. Script 02 — Tên hiển thị ngôn ngữ (2 chiều)

**(a) Tên "Ba Lan" trong các ngôn ngữ đang có** — `CODE_TYPE='LANG'`, `CODE_ID='pl'`:

| LANG | CODE_VALUE |
|---|---|
| `en` | `Polish` |
| `ja` | `ポーランド語` |
| `de` | `Polnisch` |
| `pl` | `polski` |

**(b) Tên các ngôn ngữ đang có, viết bằng tiếng Ba Lan** — `LANG='pl'`:

| CODE_ID | CODE_VALUE (pl) |
|---|---|
| `ko` | `koreański` |
| `en` | `angielski` |
| `ja` | `japoński` |
| `de` | `niemiecki` |
| `pl` | `polski` |

> **Phần (b) giờ đã nằm trong file 03** — do query 2.1 không còn loại `CODE_TYPE='LANG'`, các dòng `ko/en/ja/de` sẽ tự xuất hiện trong nguồn dịch. Bảng trên dùng làm **giá trị chuẩn để ghi đè lại khi dịch**: khi gặp nhóm `CODE_TYPE='LANG'` trong file dịch, điền đúng endonym ở đây thay vì dịch nghĩa đen từ `한국어 / 영어 / 일본어 / 독일어`.
> Phần (b) **bắt buộc phải có**, nếu thiếu thì dropdown chọn ngôn ngữ ở màn multilingual rơi vào fallback `Locale.getDisplayLanguage()` (kết quả kém ổn định).
> Riêng dòng `(CODE_TYPE='LANG', CODE_ID='pl', LANG='pl') = 'polski'` **không** do query 2.1 sinh ra (vì lúc chạy query thì `pl` chưa tồn tại trong `tbl_cmn_code`) → phải giữ ở script 02, nằm sẵn trong phần (a).
> Danh sách `ko/en/ja/de` ở trên là giả định — lấy danh sách thật bằng `SELECT CODE_ID FROM tbl_cmn_code WHERE CODE_TYPE='LANG'` rồi sinh đủ cặp.

Vậy **script 02 chỉ còn phần (a)** (4 dòng), phần (b) merge vào file 03.

---

## 5. Script 03 — Bản dịch KO→PL

### 5.1. Quy tắc dịch

1. **Không dịch** tên riêng / thuật ngữ sản phẩm: `AWX`, `GPU`, `CPU`, `Kubernetes`, `Keycloak`, `NodePort`, `Jupyter`, tên model, tên cloud provider.
2. Giữ nguyên placeholder `{0}`, `%s`, `\n` nếu có.
3. **Giới hạn độ dài:** `CODE_VALUE ≤ 128`, `CODE_DESC ≤ 512`. Tiếng Ba Lan thường dài hơn tiếng Hàn 1.5–2× → phải check trước khi sinh SQL.
4. **Lập glossary trước** để cùng 1 từ Hàn không ra 2 bản dịch khác nhau:

   | KO | EN (tham chiếu) | PL |
   |---|---|---|
   | 사용 여부 | Use status | Status użycia |
   | 승인 | Approval | Zatwierdzenie |
   | 분석과제 | Analysis project | Projekt analityczny |
   | 클러스터 | Cluster | Klaster |
   | 자원 / 리소스 | Resource | Zasób |
   | 권한 | Permission | Uprawnienie |
   | 삭제 여부 | Deletion status | Status usunięcia |

5. **Đối chiếu bản `en` đang có** trong `tbl_cmn_code_lang` khi dịch thuật ngữ chuyên ngành — bản `en` đáng tin hơn là dịch thẳng KO→PL.
6. Xuất CSV trung gian `CODE_TYPE, CODE_ID, CODE_VALUE_KO, CODE_VALUE_PL, CODE_DESC_KO, CODE_DESC_PL` → cho BA/native duyệt **trước khi** sinh SQL.

### 5.2. Mẫu INSERT

```sql
INSERT INTO tbl_cmn_code_lang
 (CODE_TYPE, CODE_ID, LANG, CODE_VALUE, CODE_DESC,
  OPT_CODE_ONE, OPT_CODE_TWO, OPT_CODE_THREE, OPT_CODE_FOUR,
  OPT_CODE_FIVE, OPT_CODE_SIXE, OPT_CODE_SEVEN,
  USE_YN, INFO_MODI_YN,
  FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME)
VALUES
 ('<TYPE>', '<ID>', 'pl', '<VALUE_PL>', '<DESC_PL>',
  NULL, NULL, NULL, NULL, NULL, NULL, NULL,
  'Y', 'Y',
  'SYSTEM', NOW(3), 'SYSTEM', NOW(3))
ON DUPLICATE KEY UPDATE
  CODE_VALUE    = VALUES(CODE_VALUE),
  CODE_DESC     = VALUES(CODE_DESC),
  LAST_UPD_USER = 'SYSTEM',
  LAST_UPD_TIME = NOW(3);
```

Lưu ý khi sinh file:
- Cột NOT NULL bắt buộc: `USE_YN`, `INFO_MODI_YN`, `FIRST_REG_USER/TIME`, `LAST_UPD_USER/TIME`.
- `OPT_CODE_*` mặc định `NULL`. Chạy query dưới để xem `en/ja/de` có copy `OPT_CODE_*` không — nhiều màn đọc `OPT_CODE_*` như dữ liệu cấu hình chứ không phải text, nếu có thì phải copy y hệt:

  ```sql
  SELECT LANG, COUNT(*) AS cnt,
         SUM(OPT_CODE_ONE IS NOT NULL) AS opt1_filled,
         SUM(CODE_DESC   IS NOT NULL) AS desc_filled
  FROM tbl_cmn_code_lang GROUP BY LANG;
  ```
- Escape dấu `'` trong text Ba Lan.
- File UTF-8 **không BOM**; chạy `SET NAMES utf8mb4;` ở đầu script (ký tự `ą ć ę ł ń ó ś ź ż` dễ mojibake).
- Chia lô ~300–500 dòng/file nếu số lượng lớn.

---

## 6. Script 99 — Verify

```sql
-- 6.1 Độ phủ theo từng ngôn ngữ (pl phải >= en, vì pl phủ hợp của mọi ngôn ngữ)
SELECT LANG, COUNT(*) AS cnt FROM tbl_cmn_code_lang GROUP BY LANG ORDER BY LANG;

-- 6.2 Bản ghi đủ điều kiện (đã có bản dịch ngôn ngữ khác) nhưng thiếu pl  -> kỳ vọng 0 dòng
SELECT DISTINCT l.CODE_TYPE, l.CODE_ID, c.CODE_VALUE AS ko_value
FROM tbl_cmn_code_lang l
JOIN tbl_cmn_code c ON c.CODE_TYPE = l.CODE_TYPE AND c.CODE_ID = l.CODE_ID
WHERE NOT EXISTS (
        SELECT 1 FROM tbl_cmn_code_lang p
        WHERE p.CODE_TYPE = l.CODE_TYPE AND p.CODE_ID = l.CODE_ID AND p.LANG = 'pl');

-- 6.3 Bản ghi pl insert nhầm (không ngôn ngữ nào khác có)  -> kỳ vọng 0 dòng
SELECT p.CODE_TYPE, p.CODE_ID, p.CODE_VALUE
FROM tbl_cmn_code_lang p
WHERE p.LANG = 'pl'
  AND NOT EXISTS (
        SELECT 1 FROM tbl_cmn_code_lang o
        WHERE o.CODE_TYPE = p.CODE_TYPE AND o.CODE_ID = p.CODE_ID AND o.LANG <> 'pl');

-- 6.3b Bản ghi pl mồ côi: không có dòng gốc trong tbl_cmn_code  -> kỳ vọng 0 dòng
SELECT p.CODE_TYPE, p.CODE_ID FROM tbl_cmn_code_lang p
LEFT JOIN tbl_cmn_code c ON c.CODE_TYPE = p.CODE_TYPE AND c.CODE_ID = p.CODE_ID
WHERE p.LANG = 'pl' AND c.CODE_ID IS NULL;

-- 6.4 Còn sót tiếng Hàn trong bản pl (dịch thiếu)
SELECT CODE_TYPE, CODE_ID, CODE_VALUE, CODE_DESC
FROM tbl_cmn_code_lang
WHERE LANG='pl' AND (CODE_VALUE REGEXP '[가-힣]' OR CODE_DESC REGEXP '[가-힣]');

-- 6.5 Tràn độ dài
SELECT CODE_TYPE, CODE_ID FROM tbl_cmn_code_lang
WHERE LANG='pl' AND (CHAR_LENGTH(CODE_VALUE) > 128 OR CHAR_LENGTH(CODE_DESC) > 512);
```

**Verify trên UI:** gọi API với header `Accept-Language: pl` → common code ra tiếng Ba Lan; common code **bị skip** (vd `ACCOUNT_EMAIL`) phải trả về giá trị gốc chứ không rỗng; dropdown ngôn ngữ có option "polski".

---

## 7. Script 99 — Backup & Rollback

```sql
-- Backup trước khi chạy
CREATE TABLE tbl_cmn_code_lang_bak_<yyyymmdd> AS SELECT * FROM tbl_cmn_code_lang;
CREATE TABLE tbl_cmn_code_bak_<yyyymmdd>      AS SELECT * FROM tbl_cmn_code;

-- Rollback
DELETE FROM tbl_cmn_code_lang WHERE LANG = 'pl';
DELETE FROM tbl_cmn_code      WHERE CODE_TYPE = 'LANG' AND CODE_ID = 'pl';
```

---

## 8. Cần nói với BA (không nằm trong script này)

Nếu chỉ insert `tbl_cmn_code_lang`, UI sẽ **lẫn lộn** Ba Lan / Hàn, vì còn các nguồn text đa ngữ khác. Nên raise sớm để BA quyết có mở ticket riêng:

| Nguồn | Vị trí | Hệ quả nếu bỏ qua |
|---|---|---|
| Message lỗi / alert API (DB) | `tbl_dctnr_mgmt` (cột `LANG`) — render qua `DapDatabaseMessageSource` (MessageFormat) | Message lỗi API không có bản `pl` |
| Message lỗi API | `src/main/resources/messages/message-admin_{ko,en}.properties` | Cần thêm file `_pl` (~20 dòng) |
| Các bảng `*_lang` khác | `tbl_notice_lang`, menu, `AnlyEnvMgmtLang`, `LLMComCodeLang` | Notice / menu / môi trường phân tích không có `pl` |
| FE i18n bundle | repo Admin FE / Portal FE | UI không render `pl` |

---

## 9. Checklist

- [ ] Chạy 2 query mục 2.3 — chốt danh sách trắng có bị hổng không
- [ ] Hỏi BA: scope mục 8 có thuộc ticket này không
- [ ] Lấy danh sách ngôn ngữ thật (`CODE_TYPE='LANG'`) + khảo sát `OPT_CODE_*` của `en/ja/de`
- [ ] Export CSV nguồn dịch + CSV danh sách skip → BA duyệt danh sách skip
- [ ] Lập glossary KO→PL
- [ ] Dịch + validate độ dài + native review CSV
- [ ] Sinh 01 / 02 / 03 .sql
- [ ] Backup → chạy DEV → chạy verify 6.1–6.5 → test UI với `Accept-Language: pl`
- [ ] STG → PRD

---

## 10. Việc cần bro cung cấp để mình sinh script thật

Mình chưa kết nối được DB (không có MCP/credential trong workspace này). Để sinh ra 3 file SQL hoàn chỉnh, cần 1 trong 2:

1. **Export CSV** kết quả của query mục 2.1 (+ `SELECT CODE_ID, CODE_VALUE FROM tbl_cmn_code WHERE CODE_TYPE='LANG'`), hoặc
2. **Dump** bảng `tbl_cmn_code`.

Có dữ liệu là mình dịch + sinh script + tự chạy hết các query verify.
