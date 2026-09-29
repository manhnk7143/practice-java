> **Trạng thái (17/09):** ✅ đã chạy 17/09 13:09 (kiểm DB: 0/65 dòng còn `&nbsp;`, mẫu đúng) — nhớ bấm **Apply** ở màn Dictionary.

# Lô 14 — Dọn `&nbsp;` thừa trong `tbl_dctnr_mgmt` (cả 5 ngôn ngữ) — ✅ đã chạy 17/09

> **Bối cảnh:** phát hiện khi rà PL. `ko` gốc dùng `{0}&nbsp;번째` (chèn `&nbsp;` để tách số với chữ đếm thứ tự kiểu Hàn). Khi dịch sang `de/en/ja/pl`, `&nbsp;` bị **copy nguyên văn** thay vì bỏ đi hoặc thay bằng dấu cách thường — sai với mọi ngôn ngữ đích:
> - `en`: `{0}&nbsp;th` → hiện ra `5 th` thay vì đúng `5th` (hậu tố số thứ tự phải dính liền).
> - `pl`: câu đã viết lại kiểu "w wierszu {0}" (ở dòng {0}) nên không cần khoảng trắng đặc biệt nữa, `&nbsp;` chỉ còn là rác.
> - 2 dòng `msg.140.perlvrow`, `msg.141.sperlvrow` (mọi ngôn ngữ) còn bị cụt câu: `...{0}&nbsp;.` (thiếu từ "ROW"/hàng ở `en`/`pl`).
>
> **Phạm vi lô này:** chỉ thay `&nbsp;` (mã HTML) bằng **1 dấu cách thường**, không viết lại câu — sửa nhanh lỗi hiển thị "hiện chữ &nbsp; ra màn hình". Việc viết lại câu cho đúng ngữ pháp từng ngôn ngữ (đặc biệt `en` thiếu "th" dính liền, `pl`/`en` thiếu "ROW" ở 2 dòng cụt câu) cần lô riêng, có thể ngoài phạm vi Polish task này — đề xuất báo lại nhóm phụ trách `en/de/ja/ko`.
>
> Ảnh hưởng: **13 key × 5 ngôn ngữ = 65 dòng** trong `tbl_dctnr_mgmt`. Sau khi chạy bấm **Apply** ở màn Dictionary.

## Trước / sau (minh hoạ bằng `pl`, 13 dòng — `de/en/ja/ko` cùng key cũng được sửa bởi câu UPDATE bên dưới)

| DCTNR_CODE | Trước (pl) | Sau |
|---|---|---|
| `msg.1010.comcodeident` | ID kodu ogólnego w wierszu {0}&nbsp;jest polem wymaganym. | ID kodu ogólnego w wierszu {0} jest polem wymaganym. |
| `msg.1012.comcodereent` | Wartość kodu ogólnego w wierszu {0}&nbsp;jest polem wymaganym. | Wartość kodu ogólnego w wierszu {0} jest polem wymaganym. |
| `msg.129.ustareq` | Status użycia w wierszu {0}&nbsp;jest polem wymaganym. | Status użycia w wierszu {0} jest polem wymaganym. |
| `msg.131.emailidreq` | ID e-mail w wierszu {0}&nbsp;jest polem wymaganym. | ID e-mail w wierszu {0} jest polem wymaganym. |
| `msg.132.emailidexdinput` | ID e-mail w wierszu {0}&nbsp;przekracza dozwoloną liczbę znaków. | ID e-mail w wierszu {0} przekracza dozwoloną liczbę znaków. |
| `msg.133.emailiddup` | ID e-mail w wierszu {0}&nbsp;jest zduplikowany | ID e-mail w wierszu {0} jest zduplikowany |
| `msg.134.unamereq` | Nazwa użytkownika w wierszu {0}&nbsp;jest polem wymaganym. | Nazwa użytkownika w wierszu {0} jest polem wymaganym. |
| `msg.135.unameexd` | Nazwa użytkownika w wierszu {0}&nbsp;przekracza dozwoloną liczbę znaków. | Nazwa użytkownika w wierszu {0} przekracza dozwoloną liczbę znaków. |
| `msg.136.perlvreq` | Kod poziomu uprawnień w wierszu {0}&nbsp;jest polem wymaganym. | Kod poziomu uprawnień w wierszu {0} jest polem wymaganym. |
| `msg.137.perentinv` | Uprawnienie wprowadzone w wierszu {0}&nbsp;ma nieprawidłowy kod uprawnienia. | Uprawnienie wprowadzone w wierszu {0} ma nieprawidłowy kod uprawnienia. |
| `msg.139.emailidrow` | ID e-mail w wierszu {0}&nbsp;już istnieje. | ID e-mail w wierszu {0} już istnieje. |
| `msg.140.perlvrow` | Brak uprawnień do zapisania poziomu uprawnień w wierszu {0}&nbsp;. | Brak uprawnień do zapisania poziomu uprawnień w wierszu {0}. _(⚠ vẫn cụt câu, đã trim khoảng trắng thừa trước dấu chấm — xem ghi chú)_ |
| `msg.141.sperlvrow` | Brak uprawnień do zapisania poziomu uprawnień podrzędnych w wierszu {0}&nbsp;. | Brak uprawnień do zapisania poziomu uprawnień podrzędnych w wierszu {0}. _(⚠ vẫn cụt câu)_ |

> `en`/`de`/`ja`/`ko` cũng đổi tương tự (chỉ thay `&nbsp;` → dấu cách, không đụng thứ tự từ) — ví dụ `en`: `The {0}&nbsp;th email ID...` → `The {0} th email ID...` (vẫn còn tách rời "th", cần lô riêng để ghép dính — không thuộc phạm vi lô này).

## Lệnh UPDATE (1 câu, tác động 65 dòng — mọi LANG)

> Dùng `REPLACE` động thay vì liệt kê từng dòng: thay `&nbsp;` bằng 1 dấu cách, sau đó gộp khoảng trắng thừa ngay trước dấu chấm câu (chỉ áp dụng cho các dòng vừa sửa, không ảnh hưởng dòng khác). Idempotent — chạy lại không đổi gì (không còn `&nbsp;` nữa thì `WHERE` không khớp).

```sql
SET NAMES utf8mb4;

UPDATE tbl_dctnr_mgmt
   SET LABLE_NM = REPLACE(REPLACE(LABLE_NM, '&nbsp;', ' '), ' .', '.'),
       LAST_UPD_USER = '1000001',
       LAST_UPD_TIME = NOW()
 WHERE LABLE_NM LIKE '%&nbsp;%';
```
