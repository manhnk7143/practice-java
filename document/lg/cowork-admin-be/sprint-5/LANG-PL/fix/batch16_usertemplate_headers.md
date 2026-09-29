# Lô 16 — Đa ngôn ngữ toàn bộ file Excel template Upload/Download User — ✅ đã chạy 17/09

> **Trạng thái (17/09):** ✅ đã chạy (kiểm DB 60/60 dòng khớp) — nhớ bấm **Apply**. Code đã test 2 chiều trên local: download template đúng 5 ngôn ngữ, upload lại file cùng ngôn ngữ parse đúng vào `tbl_user_mgmt` (file test: `../upload-test/upload_test_<lang>.xlsx`).

> **Bối cảnh:** `UserInfoController` `/download-template` + `/upload-template` dùng chung file Excel do `UserInfoServiceImpl.createExcelUploadUser()` sinh ra (11 API download list khác đã đa ngôn ngữ qua `@ExcelHeader`, file này thì hard-code tiếng Anh/tiếng Hàn ở **nhiều chỗ**, không chỉ 11 header cột):
>
> 1. 11 header cột sheet "User List" (đã sửa ở bản trước của lô này).
> 2. Dòng notice trên cùng ("* DO NOT DELETE OR EDIT HEADER ROWS...").
> 3. Tên 5 tab sheet: User List, Permission Level, Language Code, Country Code, Time Zone Code.
> 4. Header "Code"/"Code Name" của 4 sheet tra cứu.
> 5. **Dữ liệu** sheet Permission Level: hard-code `{"CAU", "고객 Admin User"}` — sai (nửa Hàn nửa Anh, lẽ ra phải là "Manager User" theo đúng code `AUTHLV`).
> 6. **Dữ liệu** sheet Country Code: hard-code 4 nước bằng tiếng Hàn (`대한민국`, `미국`...) thay vì lấy từ bảng `COUNTRY` đã dịch đủ 5 ngôn ngữ (lô 1).
>
> **Khác biệt quan trọng so với 11 API download list kia:** đây là file **2 chiều** — header Excel không chỉ để hiển thị mà còn được `readExcel2Map()` dùng làm **key** để đọc lại dữ liệu khi upload (`userInfo.get("Email Id")`). Code đã sửa để validate đọc bằng đúng label đã dịch theo `Locale` hiện tại (`hEmailId`, `hName`, …), nên chỉ cần người dùng tải & upload trong cùng 1 phiên ngôn ngữ (thực tế luôn đúng vì 2 thao tác làm liền nhau trên cùng màn hình).
>
> Mục 5, 6 không cần thêm key riêng — sửa code gọi thẳng `codeService.retrieveCmlCmnCodeList()` lấy đúng `CODE_TYPE = 'AUTHLV'` (lọc còn `SAU/CAU/GU`, khớp 3 mã cũ) và `CODE_TYPE = 'COUNTRY'` (`USE_FLAG='Y'`, khớp đúng 4 nước `KOR/USA/JPN/CHN` đang active) — dữ liệu tự động đúng ngôn ngữ, không cần INSERT thêm. Sheet "Time Zone Code" (ẩn, chỉ để tra cứu nội bộ) giữ nguyên ID kỹ thuật (`asia/seoul`...), bỏ nhãn tiếng Hàn/Anh lộn xộn cũ vì tên vùng giờ (IANA) không dịch.
>
> Đã tận dụng lại 5 key có sẵn (dịch đủ 5 ngôn ngữ từ trước): `com.7.name`, `com.14.department`, `com.483.lang`, `com.747.countrycd` (dùng lại cho cả tên cột **và** tên tab "Country Code"), `com.753.timezone`. Còn lại **12 key mới**, đặt theo namespace `awx.admin.excel.*` đã có sẵn trong hệ thống (giống `awx.hub.observability.metering.excel.header.*`) thay vì đánh số tiếp dãy `com.N`; `awx.admin.excel.header.user.permissionLevel` dùng chung cho cả tên cột **và** tên tab "Permission Level".

## Key mới — 12 key × 5 ngôn ngữ = 60 dòng

| Key | Dùng ở đâu | ko | en | de | ja | pl |
|---|---|---|---|---|---|---|
| `awx.admin.excel.header.user.emailId` | cột | 이메일 ID | Email Id | E-Mail-ID | メールID | ID e-mail |
| `awx.admin.excel.header.user.contact` | cột | 연락처 | Contact | Kontakt | 連絡先 | Kontakt |
| `awx.admin.excel.header.user.permissionLevel` | cột + tên tab | 권한등급 | Permission Level | Berechtigungsstufe | 権限レベル | Poziom uprawnień |
| `awx.admin.excel.header.user.position` | cột | 직급 | Position | Position | 役職 | Stanowisko |
| `awx.admin.excel.header.user.mfaYn` | cột | MFA 사용 여부 | MFA Use Y/N | MFA Verwendung J/N | MFA使用有無 | Użycie MFA |
| `awx.admin.excel.header.user.useYn` | cột | 사용여부 | Use Y/N | Verwendung J/N | 使用可否 | Czy używane |
| `awx.admin.excel.header.user.code` | header sheet tra cứu | 코드 | Code | Code | コード | Kod |
| `awx.admin.excel.header.user.codeName` | header sheet tra cứu | 코드명 | Code Name | Code-Name | コード名 | Nazwa kodu |
| `awx.admin.excel.notice.user` | dòng notice | 헤더 행(1~2번째 줄)을 삭제하거나 수정하지 마세요. 권한등급 코드는 권한등급 등급표 시트를 참고하세요. | DO NOT DELETE OR EDIT HEADER ROWS (LINE 1,2). For permission Level codes, see the permission Level rating sheet. | KOPFZEILEN (ZEILE 1,2) NICHT LÖSCHEN ODER BEARBEITEN. Die Codes für die Berechtigungsstufe finden Sie im Bewertungsblatt für Berechtigungsstufen. | ヘッダー行(1〜2行目)を削除・編集しないでください。権限レベルコードは権限レベル評価シートをご確認ください。 | NIE USUWAJ ANI NIE EDYTUJ WIERSZY NAGŁÓWKA (WIERSZ 1,2). Kody poziomu uprawnień znajdziesz w arkuszu ocen poziomu uprawnień. |
| `awx.admin.excel.sheet.user.list` | tên tab | 사용자 목록 | User List | Benutzerliste | ユーザーリスト | Lista użytkowników |
| `awx.admin.excel.sheet.user.languageCode` | tên tab | 언어 코드 | Language Code | Sprachcode | 言語コード | Kod języka |
| `awx.admin.excel.sheet.user.timeZoneCode` | tên tab (ẩn) | 타임존 코드 | Time Zone Code | Zeitzonencode | タイムゾーンコード | Kod strefy czasowej |

## INSERT `tbl_dctnr_mgmt`

```sql
SET NAMES utf8mb4;

INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.emailId', 'ko', '이메일 ID', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.emailId', 'en', 'Email Id', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.emailId', 'de', 'E-Mail-ID', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.emailId', 'ja', 'メールID', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.emailId', 'pl', 'ID e-mail', '1000001', NOW(), '1000001', NOW());

INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.contact', 'ko', '연락처', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.contact', 'en', 'Contact', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.contact', 'de', 'Kontakt', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.contact', 'ja', '連絡先', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.contact', 'pl', 'Kontakt', '1000001', NOW(), '1000001', NOW());

INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.permissionLevel', 'ko', '권한등급', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.permissionLevel', 'en', 'Permission Level', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.permissionLevel', 'de', 'Berechtigungsstufe', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.permissionLevel', 'ja', '権限レベル', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.permissionLevel', 'pl', 'Poziom uprawnień', '1000001', NOW(), '1000001', NOW());

INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.position', 'ko', '직급', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.position', 'en', 'Position', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.position', 'de', 'Position', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.position', 'ja', '役職', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.position', 'pl', 'Stanowisko', '1000001', NOW(), '1000001', NOW());

INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.mfaYn', 'ko', 'MFA 사용 여부', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.mfaYn', 'en', 'MFA Use Y/N', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.mfaYn', 'de', 'MFA Verwendung J/N', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.mfaYn', 'ja', 'MFA使用有無', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.mfaYn', 'pl', 'Użycie MFA', '1000001', NOW(), '1000001', NOW());

INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.useYn', 'ko', '사용여부', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.useYn', 'en', 'Use Y/N', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.useYn', 'de', 'Verwendung J/N', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.useYn', 'ja', '使用可否', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.useYn', 'pl', 'Czy używane', '1000001', NOW(), '1000001', NOW());

INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.code', 'ko', '코드', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.code', 'en', 'Code', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.code', 'de', 'Code', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.code', 'ja', 'コード', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.code', 'pl', 'Kod', '1000001', NOW(), '1000001', NOW());

INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.codeName', 'ko', '코드명', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.codeName', 'en', 'Code Name', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.codeName', 'de', 'Code-Name', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.codeName', 'ja', 'コード名', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.header.user.codeName', 'pl', 'Nazwa kodu', '1000001', NOW(), '1000001', NOW());

INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.notice.user', 'ko', '헤더 행(1~2번째 줄)을 삭제하거나 수정하지 마세요. 권한등급 코드는 권한등급 등급표 시트를 참고하세요.', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.notice.user', 'en', 'DO NOT DELETE OR EDIT HEADER ROWS (LINE 1,2). For permission Level codes, see the permission Level rating sheet.', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.notice.user', 'de', 'KOPFZEILEN (ZEILE 1,2) NICHT LÖSCHEN ODER BEARBEITEN. Die Codes für die Berechtigungsstufe finden Sie im Bewertungsblatt für Berechtigungsstufen.', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.notice.user', 'ja', 'ヘッダー行(1〜2行目)を削除・編集しないでください。権限レベルコードは権限レベル評価シートをご確認ください。', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.notice.user', 'pl', 'NIE USUWAJ ANI NIE EDYTUJ WIERSZY NAGŁÓWKA (WIERSZ 1,2). Kody poziomu uprawnień znajdziesz w arkuszu ocen poziomu uprawnień.', '1000001', NOW(), '1000001', NOW());

INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.sheet.user.list', 'ko', '사용자 목록', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.sheet.user.list', 'en', 'User List', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.sheet.user.list', 'de', 'Benutzerliste', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.sheet.user.list', 'ja', 'ユーザーリスト', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.sheet.user.list', 'pl', 'Lista użytkowników', '1000001', NOW(), '1000001', NOW());

INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.sheet.user.languageCode', 'ko', '언어 코드', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.sheet.user.languageCode', 'en', 'Language Code', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.sheet.user.languageCode', 'de', 'Sprachcode', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.sheet.user.languageCode', 'ja', '言語コード', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.sheet.user.languageCode', 'pl', 'Kod języka', '1000001', NOW(), '1000001', NOW());

INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.sheet.user.timeZoneCode', 'ko', '타임존 코드', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.sheet.user.timeZoneCode', 'en', 'Time Zone Code', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.sheet.user.timeZoneCode', 'de', 'Zeitzonencode', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.sheet.user.timeZoneCode', 'ja', 'タイムゾーンコード', '1000001', NOW(), '1000001', NOW());
INSERT INTO tbl_dctnr_mgmt (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME) VALUES ('awx.admin.excel.sheet.user.timeZoneCode', 'pl', 'Kod strefy czasowej', '1000001', NOW(), '1000001', NOW());
```

> Sau khi chạy bấm **Apply** ở màn Dictionary. Code (`UserInfoServiceImpl.java`) **đã sửa xong** cùng lúc trong session này:
> - `createExcelUploadUser(TemplateUserInfoInput)`: toàn bộ header cột, dòng notice, tên 5 tab sheet đều lấy từ `messageSourceAccessor.getMessage(key, locale)`.
> - Dữ liệu sheet **Permission Level** lấy từ `codeService.retrieveCmlCmnCodeList(CODE_TYPE='AUTHLV')` lọc còn `SAU/CAU/GU` — hết cảnh `"CAU" → "고객 Admin User"` (nửa Hàn nửa Anh).
> - Dữ liệu sheet **Country Code** lấy từ `codeService.retrieveCmlCmnCodeList(CODE_TYPE='COUNTRY', USE_FLAG='Y')` — đúng 4 nước active, dịch đủ 5 ngôn ngữ nhờ lô 1.
> - Sheet **Time Zone Code** (ẩn) bỏ nhãn tiếng Hàn/Anh lộn xộn, giữ nguyên ID kỹ thuật cho cả 2 cột (không dịch, đúng bản chất IANA timezone id).
> - `getValidUserListFromExcel(...)`: đọc `Map` bằng đúng label đã dịch (biến `hEmailId`, `hName`, …) để upload không vỡ khi UI đang ở ngôn ngữ khác `en`.
>
> **Việc còn lại trước khi merge:** vào UI đổi ngôn ngữ (ít nhất `pl`, thêm `de`/`ja` nếu tiện) → tải template → kiểm cả 11 header cột, dòng notice, 5 tên tab, và dữ liệu 2 sheet Permission Level / Country Code hiển thị đúng ngôn ngữ, sau đó thử upload lại chính file vừa tải (đổi 1 dòng data) để xác nhận validate không báo "sai template".
