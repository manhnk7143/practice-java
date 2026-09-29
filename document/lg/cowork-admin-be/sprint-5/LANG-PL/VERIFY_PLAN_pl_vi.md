# PLAN — Kiểm tra bản dịch tiếng Ba Lan (`pl`) đã insert

> Dev khác đã chạy tool (AI gen, chưa kiểm duyệt) insert `pl` vào `tbl_cmn_code_lang` và `tbl_dctnr_mgmt`. Cần audit: **thiếu bản dịch** và **sai ngôn ngữ** (Anh/Hàn lẫn Ba Lan).

## 1. Cách làm

Lấy các bản ghi **`en`** làm danh sách chuẩn "cái gì phải có bản dịch". Với mỗi key trong danh sách đó:

1. Lấy **bản gốc tiếng Hàn** (`tbl_cmn_code` cho common code; dòng `LANG='ko'` cho dictionary) làm nguồn dịch, kèm bản **`en`** để đối chiếu nghĩa.
2. Tôi **dịch lại KO → PL** làm bản đối chiếu.
3. So với bản `pl` đang có trong DB → kết luận: `OK` / `MISSING` / `WRONG` (kèm bản sửa).

Không cần bộ query heuristic — mọi loại lỗi đều lộ khi đặt cạnh bản dịch chuẩn.

## 2. Phân công

| Ai | Việc |
|---|---|
| **Bro** | Chạy [sql/verify_export.sql](sql/verify_export.sql) → export 2 CSV (UTF-8) gửi tôi. Sau đó apply `fix_pl.sql`, restart app, spot-check. |
| **Tôi** | Dịch lại toàn bộ từ tiếng Hàn, đối chiếu từng dòng, trả `findings_pl.md` + `fix_pl.sql`. |

## 3. Dữ liệu cần export

| File | Nguồn | Cột |
|---|---|---|
| `export_cmn_code.csv` | key có `en` trong `tbl_cmn_code_lang` | `CODE_TYPE, CODE_ID, value_ko, desc_ko, value_en, desc_en, value_pl, desc_pl, opt1..opt7 (ko), opt1..opt7 (pl)` |
| `export_dctnr.csv` | key có `en` trong `tbl_dctnr_mgmt` | `DCTNR_CODE, label_ko, label_en, label_pl` |

`value_pl` = NULL → `MISSING`. Cột `OPT_CODE_*` export để tôi xác nhận tool không "dịch" nhầm giá trị cấu hình.

## 4. Tiêu chí tôi đối chiếu

| Bảng | Kiểu text | Tôi kiểm |
|---|---|---|
| `tbl_cmn_code_lang` | Label ngắn hiển thị màn hình, data multilingual | Đúng nghĩa với bản Hàn; là cụm danh từ, không Title Case; thuật ngữ nhất quán; giá trị data (`Y`/`N`, mã, `OPT_CODE_*`) không bị dịch |
| `tbl_dctnr_mgmt` | Message lỗi/alert API, câu hoàn chỉnh | Đúng nghĩa; placeholder `{0}` `{1}` giữ đúng; **cú pháp `MessageFormat` hợp lệ** (`'` phải là `''`, `{` phải theo sau bởi số, ngoặc cân); văn phong thống nhất; đúng sắc thái lỗi/cảnh báo/thành công |

> `tbl_dctnr_mgmt` được compile thành `java.text.MessageFormat` lúc preload, **không có try/catch** ([DapDatabaseMessageSource.java:157](../../admin-be/src/main/java/com/lgcns/essential/framework/message/DapDatabaseMessageSource.java#L157)). 1 dòng `pl` sai cú pháp (vd `{nazwa}`) = hỏng preload toàn bộ message mọi ngôn ngữ lúc app start. Tôi sẽ soi kỹ phần này.

## 5. Output của tôi

- `findings_pl.md` — `Bảng | Key | KO gốc | PL hiện tại | PL đề xuất | Kết luận (OK / MISSING / WRONG-<lý do>)`
- `fix_pl.sql` — `INSERT` cho `MISSING`, `UPDATE` cho `WRONG`, chỉ chạm dòng `LANG='pl'`, có transaction.
- Glossary KO/PL đã chốt (dùng lại cho lần sau).

## 6. Sau khi apply fix

- **Restart app** (dictionary được cache preload) → xem log start-up không có exception từ `MessageFormat`.
- Chạy lại `verify_export.sql`, mục **COUNT** → số `pl` = số `en` cả 2 bảng.
- Spot-check: vài màn có dropdown/common code với `Accept-Language: pl`; cố tình gây 2–3 lỗi API để xem message tiếng Ba Lan, placeholder đã thay giá trị.

## 7. Lưu ý

- Chọn `en` làm chuẩn (đã thử `ja`: GAP = 167 key common code + 37 key dictionary không có `ja`, quá lớn). Mục **GAP** trong `verify_export.sql` đếm số key có `ja`/`de` nhưng không có `en` — nếu > 0 thì bro quyết có gộp thêm không.
- Thống nhất với dev kia: fix chạy **sau** tool, tránh bị tool ghi đè.
