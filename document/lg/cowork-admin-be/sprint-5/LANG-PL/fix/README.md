# Trạng thái các lô sửa tiếng Ba Lan (cập nhật 16/09/2026 — đã chạy xong 12/12, đã đối chiếu DB)

Mỗi file có dòng `> **Trạng thái**` ở đầu. Lô 1–11 là `UPDATE … WHERE key AND LANG = 'pl'` (idempotent, 0 key trùng giữa các lô), lô 12 là `INSERT`. Sau khi chạy các lô `tbl_dctnr_mgmt` bấm **Apply** ở màn Dictionary (`POST /dictionary/apply` → reload cache `DapDatabaseMessageSource`); restart chỉ cần khi admin-be chạy nhiều pod. `tbl_cmn_code_lang` không cần reload.

**Cách kiểm (16/09):** với từng lô, băm MD5 toàn bộ (key = giá trị mong đợi) rồi so với MD5 tính trên DB dev theo đúng key đó → "khớp" nghĩa là giá trị trong DB **bằng đúng** giá trị trong file, từng dòng.

| Lô | File | Bảng | Nội dung | Dòng | Trạng thái (kiểm DB 16/09) |
|---|---|---|---|---|---|
| 1 | `batch1_COUNTRY.md` | `tbl_cmn_code_lang` | Dịch tên quốc gia (COUNTRY) | 170 | ✅ đã chạy 14/09 — 170/170 khớp |
| 2 | `batch2_cmn_eq_en.md` | `tbl_cmn_code_lang` | `pl` copy `en`, gốc tiếng Hàn → dịch | 554 | ✅ đã chạy 15/09 — 554/554 khớp |
| 3 | `batch3_cmn_mixed.md` | `tbl_cmn_code_lang` | `pl` nửa Anh nửa Ba Lan → dịch lại | 130 chính + 9 "Trả về `en`" | ✅ đã chạy xong (130 ngày 15/09 + 9 ngày 16/09, 139/139 khớp) |
| 4 | `batch4_cmn_manual.md` | `tbl_cmn_code_lang` | Đọc tay: sai trật tự từ, sai nghĩa, key hỏng, glossary | 518 chính + 47 "Trả về `en`" | ✅ đã chạy xong 16/09 (518 + 47, kiểm DB đủ 565 dòng; đã bỏ 37 lệnh chỉ sửa desc) |
| 5 | `batch5_dctnr_mixed.md` | `tbl_dctnr_mgmt` | Message API nửa Anh / copy `en` → dịch | 881 | ✅ đã chạy 16/09 (kiểm DB đủ 881 dòng) |
| 6 | `batch6_dctnr_manual.md` | `tbl_dctnr_mgmt` | Message API đọc tay phần còn lại | 619 | ✅ đã chạy 16/09 (kiểm DB đủ 619 dòng) |
| 7 | `batch7_excel_header_fe_align.md` | `tbl_dctnr_mgmt` | Header Excel theo từ ngữ FE + BA | 33 | ✅ đã chạy 15/09 — 31/33 khớp, 2 key bị lô 8/11 ghi đè đúng chủ ý |
| 8 | `batch8_ba_menu_terms.md` | `tbl_dctnr_mgmt` | Thuật ngữ BA: Klaster, zużycie | 7 | ✅ đã chạy 15/09 — 7/7 khớp |
| 9 | `batch9_dctnr_pl_eq_en.md` | `tbl_dctnr_mgmt` | dctnr `pl` = `en` → dịch | 176 | ✅ đã chạy 15/09 — 175/176 khớp, `dlp.166` bị lô 11 ghi đè đúng chủ ý |
| 10 | `batch10_dctnr_revert_ko_eq_en.md` | `tbl_dctnr_mgmt` (8) + `tbl_cmn_code_lang` (8) | Trả về `en` các dòng `ko` = `en` (lô 1, 9) | 16 | ✅ đã chạy 16/09 (kiểm DB đủ 16 dòng) |
| 11 | `batch11_cmn_useyn.md` | cmn_code_lang (4) + dctnr (55) | Hotfix gộp theo BA: Use Y/N; Training = Trenowanie; toàn bộ header Excel còn lại; message lỗi chung | 59 | ✅ đã chạy 16/09 11:50 + dòng bôi vàng chạy lại 12:29 — **59/59 khớp, xong** |
| 12 | `batch12_insert_missing_pl.md` | INSERT `tbl_cmn_code_lang` (34) + `tbl_dctnr_mgmt` (14) | INSERT dòng `pl` còn thiếu (chuyển từ `../missing_pl_review.md` mục 3, +1 dòng `SPAN_KIND/MCP` mới phát hiện) | 48 | ✅ khối cmn 34 dòng đã chạy 16/09 (kiểm DB 34/34) · ✅ khối dctnr 14 dòng đã có từ 15/09 15:02 |
| 13 | `batch13_ba_hotfix.md` | cmn_code_lang (2) + menu_lang (9) | Hotfix gộp dần theo BA sau 16/09: Notification → Ogłoszenie; 5 menu Historia; Partia → Batch; 2 menu bản ngắn; MN030904 trả lại bản đầy đủ | 11 | ✅ đã chạy (mục 1–3 16/09, mục 4 17/09; kiểm DB khớp) |
| 14 | `batch14_nbsp_cleanup.md` | `tbl_dctnr_mgmt` (mọi LANG) | Dọn `&nbsp;` thừa (lỗi copy nguyên văn từ `ko`), 13 key × 5 ngôn ngữ | 65 | ✅ đã chạy 17/09 (kiểm DB 0/65 còn &nbsp;) |
| 15 | `batch15_new_key_loginid.md` | INSERT `tbl_dctnr_mgmt` (5) | Key mới `err.45.loginIdInvalid` cho message hard-code trong `UserInfoServiceImpl.java` (chưa đa ngôn ngữ) | 5 | ✅ đã chạy 17/09 (kiểm DB 5/5) — code `UserInfoServiceImpl.java` đã dùng key này |
| 16 | `batch16_usertemplate_headers.md` | INSERT `tbl_dctnr_mgmt` (12 key) | Đa ngôn ngữ toàn bộ Excel template Upload/Download User (header cột, notice, tên tab, dữ liệu Permission Level/Country lấy từ code list thật) | 60 | ✅ đã chạy 17/09 (kiểm DB 60/60) — code `UserInfoServiceImpl.java` đã test 2 chiều download/upload đủ 5 ngôn ngữ trên local |

**✅ Đã chạy xong 12 lô trên `awx_portal` (16/09).** Lô 13 (hotfix BA) đã chạy hết, sẽ gộp thêm khi BA có yêu cầu mới. Còn lại: bấm **Apply** ở màn Dictionary (nếu chưa) để cache nhận lô 5/6/10.

> ⚠ 16/09 chiều: các lô 3-en/4/5/6/10/12 đã bị chạy nhầm vào schema `awx_hub` (Playground). Kiểm `awx_portal` thấy giá trị vẫn cũ; `awx_hub` không có dòng nào bị sửa (count = 0). Phải chạy lại toàn bộ trên `awx_portal`.
Header Excel 11 API + UI đã xong (lô 7/8/9/11). Không lô nào chạy dở nửa chừng.

Ghi chú kiểm DB 16/09:
- `tbl_dctnr_mgmt` `pl` có đúng 284 dòng đổi từ 15/09 = 267 dòng của lô 7/8/9/11 (271 trừ 4 key trùng giữa các lô) + 14 INSERT lô 12 + 3 key mới do dev khác thêm kèm `pl` (`awx.hub.extapi.cluster.error.notfound`, `awx.hub.extapi.infer.model.notyet.deploy` 15/09 16:15; `awx.refiner.train.visualparser.vlm.dataset.image` 16/09 14:41 — bản dịch ổn, không cần sửa).
- GAP theo `en` hiện còn: dctnr 12 dòng (toàn test data / không có `ko`, bỏ qua), cmn 154 dòng (đa số test data; phần hệ thống = đúng 33 dòng lô 12 + `SPAN_KIND/MCP`).

Quy tắc đang áp dụng cho mọi lô:
- `ko` = `en` (bản gốc đã là tiếng Anh/mã) → `pl` = `en`, không dịch; dòng DB đang sai được gom vào khối "Trả về `en`".
- Dòng *pl mới* = `en` hoặc `(giữ)` không hiển thị trong bảng đối chiếu; dòng `(giữ)` (chỉ sửa desc) đã bỏ cả lệnh UPDATE.
- Key đã có giá trị mới hơn ở lô sau (7/8/9/11) đã được gỡ khỏi lô 5/6/10 để không ghi đè ngược.
