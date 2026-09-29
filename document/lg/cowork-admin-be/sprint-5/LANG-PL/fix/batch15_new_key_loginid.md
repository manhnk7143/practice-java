# Lô 15 — Key mới `err.45.loginIdInvalid` (message hard-code trong `UserInfoServiceImpl.java`) — ✅ đã chạy 17/09

> **Bối cảnh:** `UserInfoServiceImpl.java` L858, L954, L1098 đang `throw new ApiException(HttpStatus.BAD_REQUEST, "The loginId does not match the generation rules.")` — truyền thẳng câu tiếng Anh làm message, không qua key `tbl_dctnr_mgmt` nên **không đa ngôn ngữ** (mọi user thấy tiếng Anh, kể cả set `pl`).
> Rule thật sự (`LoginIdValidator`): dài 3–255 ký tự, không chứa khoảng trắng/ký tự đặc biệt `<>&"'$%!#?§,;:*~/\|^=[]{}()`, chỉ dùng bảng chữ Latin.
> Số thứ tự `err.N` kế tiếp: DB hiện cao nhất là `err.44.keycloakFederationUserPassword` → dùng **`err.45.loginIdInvalid`**.

> **Trạng thái (17/09):** ✅ đã chạy (kiểm DB 5/5 ngôn ngữ khớp) — nhớ bấm **Apply**. Code vẫn cần sửa 3 dòng trong `UserInfoServiceImpl.java` để dùng key này (xem cuối file).

## INSERT `tbl_dctnr_mgmt` — 5 ngôn ngữ

| LANG | LABLE_NM |
|---|---|
| ko | 로그인 ID가 생성 규칙에 맞지 않습니다. |
| en | The loginId does not match the generation rules. |
| de | Die Login-ID entspricht nicht den Generierungsregeln. |
| ja | ログインIDが生成規則に一致しません。 |
| pl | Login nie spełnia reguł generowania. |

```sql
SET NAMES utf8mb4;

INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('err.45.loginIdInvalid', 'ko', '로그인 ID가 생성 규칙에 맞지 않습니다.', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('err.45.loginIdInvalid', 'en', 'The loginId does not match the generation rules.', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('err.45.loginIdInvalid', 'de', 'Die Login-ID entspricht nicht den Generierungsregeln.', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('err.45.loginIdInvalid', 'ja', 'ログインIDが生成規則に一致しません。', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('err.45.loginIdInvalid', 'pl', 'Login nie spełnia reguł generowania.', '1000001', NOW(), '1000001', NOW());
```

> Sau khi chạy bấm **Apply** ở màn Dictionary. **Chưa đủ** — code vẫn đang truyền thẳng câu tiếng Anh, cần sửa `UserInfoServiceImpl.java` 3 chỗ (L858, L954, L1098) từ:
> `throw new ApiException(HttpStatus.BAD_REQUEST, "The loginId does not match the generation rules.");`
> sang:
> `throw new ApiException(HttpStatus.BAD_REQUEST, "err.45.loginIdInvalid");`
> thì message mới thực sự đa ngôn ngữ. Báo t nếu muốn t sửa code luôn.
