# LANG-PL — bộ script gộp để chạy STG (1 lần, trạng thái cuối)

> Sinh ngày 17/09 từ 16 lô trong `../fix/batch1..16` (không sửa file gốc). Mỗi key/ngôn ngữ chỉ còn **đúng 1 câu lệnh** với giá trị sau cùng — không còn chuỗi INSERT rồi UPDATE đè nhiều lần.

## Thứ tự chạy

| # | File | Nội dung | Số lệnh |
|---|---|---|---|
| 1 | `01_tbl_cmn_code_lang.sql` | 34 INSERT (`INFO_MODI_YN = 'Y'` — theo yêu cầu anh 김성모) + 1.432 UPDATE | 1.466 |
| 2 | `02_tbl_dctnr_mgmt.sql` | 79 INSERT + 1.767 UPDATE + 1 lệnh dọn `&nbsp;` (lô 14, idempotent) | 1.847 |
| 3 | `03_tbl_v3_menu_mgmt_lang.sql` | 21 UPDATE menu (19 `pl` + 2 `de`) | 21 |

Chạy trên schema **`awx_portal`** (không phải `awx_hub`), kết nối **utf8mb4** (file không có `SET NAMES`/comment — thuần lệnh). Chạy xong vào màn **Dictionary → Apply** để dev server nạp lại `tbl_dctnr_mgmt` (`tbl_cmn_code_lang` và menu không cần).

## Cách gộp

- Nguồn = **"lô 0"** (`tools/extra_pre_batches.sql` — 16 lệnh menu lấy từ Confluence *Polish Language Application*, đã chạy dev 01/09 & 14/09, trước mọi lô) + 16 lô `../fix`. Trích toàn bộ ```` ```sql ```` theo đúng thứ tự 0→16, mô phỏng tuần tự vào bộ nhớ theo khoá chính (`CODE_TYPE+CODE_ID+LANG` / `DCTNR_CODE+LANG` / `MENU_ID+LANG`), lệnh sau ghi đè lệnh trước → xuất trạng thái cuối. Script: `tools/consolidate.mjs`.
- 3.344 lệnh gốc → 3.319 lệnh cuối (25 lệnh bị gộp vì cùng key bị sửa nhiều lần, vd menu `MN030904` lô 13 mục 2→3→4, hay các key lô 7 bị lô 8/11 sửa lại theo BA).
- Key được INSERT ở lô 12/15/16 rồi UPDATE sau đó → gộp giá trị cuối thẳng vào INSERT.
- Lệnh dọn `&nbsp;` (lô 14, `WHERE LABLE_NM LIKE '%&nbsp;%'`) giữ nguyên cuối file 02 vì nó còn sửa 52 dòng có sẵn trong DB không thuộc lô nào; 13 dòng thuộc các lô đã được áp REPLACE sẵn vào giá trị cuối.
- Giá trị giữ nguyên chuỗi gốc (kể cả `\n`, `NULL`) — MariaDB tự xử lý escape như khi chạy lô cũ.

## Đã verify với DB dev (17/09)

So checksum (CRC32 theo bucket, rồi từng dòng khi lệch) giữa trạng thái mô phỏng và `awx_portal` dev — nơi cả 16 lô đã chạy xong:

| Bảng | Số dòng | Kết quả |
|---|---|---|
| `tbl_cmn_code_lang` (`CODE_VALUE` + `CODE_DESC`) | 1.466 | khớp 100% |
| `tbl_dctnr_mgmt` (`LABLE_NM`) | 1.846 | khớp 100% |
| `tbl_v3_menu_mgmt_lang` | 21 | khớp 100% |

## Đối chiếu với Confluence *Polish Language Application* (page 1639956330, v4) — 17/09

508 lệnh trên page: 457 trùng final; **47 lệnh page có giá trị cũ hơn** (lô 8/10/11 sau đó đã sửa lại theo rule `ko=en` / BA chốt — DB dev đang giữ giá trị final, không phải giá trị page); **16 lệnh menu chỉ có trên page** → đã bổ sung vào file 03 (mục "lô 0"). Không có key `tbl_cmn_code_lang` / `tbl_dctnr_mgmt` nào trên page mà final thiếu.

## Lưu ý trước khi chạy STG

- **Tiền đề:** các dòng `LANG='pl'` phải đã tồn tại trên STG (bộ 1.432 + 1.767 UPDATE chỉ sửa dòng có sẵn, không tạo mới). Nếu STG chưa có ngôn ngữ `pl`, phải chạy bước tạo ngôn ngữ (`../sql/01..03_*.sql`, `../FLOW_add_new_language.md`) trước.
- 113 INSERT dùng `INSERT ... ON DUPLICATE KEY UPDATE`: key chưa có → chèn mới; key đã có → ghi đè cột nội dung (`CODE_VALUE/CODE_DESC/USE_YN/INFO_MODI_YN` hoặc `LABLE_NM`) + `LAST_UPD_*`, giữ nguyên `FIRST_REG_*`. Không bao giờ fail vì duplicate PK.
- Toàn bộ `LAST_UPD_USER = '1000001'`, `LAST_UPD_TIME = NOW()`; toàn bộ script idempotent — chạy lại nhiều lần vẫn cho cùng kết quả.
