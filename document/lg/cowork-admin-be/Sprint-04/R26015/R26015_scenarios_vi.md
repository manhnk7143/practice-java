# R26015 — Scenario mô tả hành vi sau khi apply Plan B

> **Bối cảnh dùng chung cho toàn bộ scenario:**
> - Hệ thống hỗ trợ 4 ngôn ngữ: `ko`, `en`, `ja`, `de`.
> - Ngôn ngữ gốc (`system.default.language`) = `ko` (bản cài đặt trong nước, Hàn Quốc).
> - Bảng dữ liệu:
>   - `tbl_v3_menu_mgmt` (main) — không có cột `LANG`, luôn lưu giá trị **ngôn ngữ gốc** (`ko`).
>   - `tbl_v3_menu_mgmt_lang` — chỉ lưu **các ngôn ngữ khác** ngôn ngữ gốc (bất biến: không tồn tại record `LANG='ko'`).
> - Dữ liệu mẫu:
>   - Menu `M001`: main `환경설정` — có bản dịch `en='Settings'`, `ja='設定'`, chưa có `de`.
>   - Menu `M002`: main `도움말` — chưa có bản dịch nào (chỉ có `ko` trong main).
>   - Menu `M003` (mới thêm sau patch): main `프롬프트` — có `en='Prompt'`, `ja='プロンプト'`, `de='Eingabeaufforderung'`.
> - Actor:
>   - **Bảo (VN, login ngôn ngữ `en`)** — quản trị viên tại Việt Nam, dùng UI tiếng Anh.
>   - **Min-Jun (KR, login ngôn ngữ `ko`)** — quản trị viên Hàn.
>   - **Kenji (JP, login ngôn ngữ `ja`)** — quản trị viên Nhật.

---

## Scenario 1 — Menu List hiển thị theo ngôn ngữ của user

**Actor:** Bảo (`en`).
**Ngữ cảnh:** Bảo login xong, click sidebar `Basic Information → Menu` để mở màn Menu List (như screenshot bro gửi).
**Steps:**
1. Bảo mở Menu List.
2. Bảo gõ `Set` vào ô Search Name, bấm Search.

**Behavior:**

| | Trước khi sửa | Sau khi sửa |
|---|---|---|
| Cột Name khi load list | `환경설정`, `도움말`, `프롬프트` (Hàn, dù đang UI tiếng Anh) | `Settings`, `도움말` (fallback vì `M002` chưa có `en`), `Prompt` |
| Search `Set` | Không tìm ra `M001` (vì query LIKE trên main = `환경설정`, không match `Set`) | Ra `M001 → Settings` (LIKE trên giá trị đã COALESCE) |

**Trích requirement:**
> B안 §4.4: *"POST /list: AS-IS menuNm=메인 단독 → TO-BE COALESCE(lang[사용자], 메인) 폴백 추가"*
> B안 §5.3: *"WHERE ( :menuNm IS NULL OR COALESCE(ml.menuNm, m.menuNm) LIKE CONCAT('%', :menuNm, '%') )"*

**Cách resolve / test:**
- File: `MenuRepository.java` — JPQL `retrieveMenuPage` LEFT JOIN `MenuManagementLang ml ON ml.menuId = m.menuId AND ml.menuLang = :lang`; SELECT dùng `COALESCE(ml.menuNm, m.menuNm)` cho cả `menuNm` và `menuDesc`; WHERE clause search cũng COALESCE.
- File: `MenuServiceImpl.retrieveMenuList` — lấy `:lang` từ `CommonUtil.getLang()`.
- Test: Login Bảo (`en`) → mở list → verify cột Name mixed `Settings` + `도움말`; search `Set` ra `M001`.

---

## Scenario 2 — Menu Detail đồng bộ với List

**Actor:** Bảo (`en`).
**Ngữ cảnh:** Bảo đang ở màn Menu List (Scenario 1), click vào tên `Settings` để mở popup/màn detail.
**Steps:**
1. Bảo click hyperlink `Settings` ở dòng `M001`.

**Behavior:**

| | Trước khi sửa | Sau khi sửa |
|---|---|---|
| Field `Name` ở màn detail | `환경설정` (Hàn — lệch với list vừa nãy `Settings`) | `Settings` (đồng bộ list) |
| Field `Description` | Chuỗi tiếng Hàn từ main | Chuỗi tiếng Anh từ `tbl_v3_menu_mgmt_lang.MENU_DESC` (fallback tiếng Hàn nếu chưa dịch) |
| API request | `GET /v1/api/menu/M001` (không truyền `lang`) | `GET /v1/api/menu/M001` (BE tự lấy `lang=en` từ Principal/CommonUtil) |

**Trích requirement:**
> B안 §4.4: *"GET /{menuId}: AS-IS 메인 단독, lang 미수신 → TO-BE lang 파라미터 + 폴백 추가"*
> B안 §4.3: *"목록·상세 항상 동일 언어"*

**Cách resolve / test:**
- File: `MenuController.java` — endpoint `GET /{menuId}` nhận optional query param `lang`; fallback `CommonUtil.getLang()`.
- File: `MenuRepository.retrieveMenuDetail` — thêm param `:lang`, LEFT JOIN lang, COALESCE `menuNm` và `menuDesc`.
- Test: Từ list Bảo click `Settings` → popup detail ra `Name = Settings`, `Description` bằng tiếng Anh (hoặc fallback Hàn nếu chưa dịch).

---

## Scenario 3 — Update Menu bằng ngôn ngữ khác base (không đụng main)

**Actor:** Bảo (`en`).
**Ngữ cảnh:** Bảo ở màn Detail của `M001` (đang xem tiếng Anh), muốn đổi label thành `Preferences`.
**Steps:**
1. Bảo sửa Name → `Preferences`, bấm Save.
2. Ngay sau đó, Min-Jun (`ko`) login và mở Menu List.

**Behavior:**

| | Trước khi sửa | Sau khi sửa |
|---|---|---|
| DB update | `UPDATE tbl_v3_menu_mgmt SET MENU_NM='Preferences' WHERE MENU_ID='M001'` → chèn tiếng Anh vào main | `INSERT ... ON DUPLICATE KEY UPDATE tbl_v3_menu_mgmt_lang (MENU_ID='M001', LANG='en', MENU_NM='Preferences')`; main giữ nguyên `환경설정` |
| Min-Jun (`ko`) mở list | Thấy `Preferences` (bị Bảo ghi đè main) → sai | Vẫn thấy `환경설정` (main không đổi) |
| Kenji (`ja`) mở list | Thấy `Preferences` (main bị hỏng) | Vẫn thấy `設定` (bản `ja` trong lang không đổi) |

**Trích requirement:**
> B안 §5.5: *"내 언어 = ko(기준언어) → tbl_v3_menu_mgmt (main) UPDATE. en/ja/de → tbl_v3_menu_mgmt_lang (그 언어) UPSERT, main 불변"*
> B안 §5.5: *"en/ja 사용자의 수정은 tbl_v3_menu_mgmt_lang 으로 → main(기준언어) 오염 없음"*

**Cách resolve / test:**
- File: `MenuServiceImpl.updateMenu` — thêm branch:
  - Nếu `userLang == systemLanguageProvider.getBaseLanguage()` → UPDATE main (behavior cũ).
  - Ngược lại → `menuLangRepository.upsert(menuId, userLang, menuNm, menuDesc)`, không đụng main.
- Test: Bảo (`en`) đổi `M001 → Preferences` → SELECT main phải vẫn là `환경설정`; SELECT lang WHERE (M001, en) = `Preferences`. Login Min-Jun (`ko`) vẫn thấy `환경설정`.

---

## Scenario 4 — Update Menu bằng ngôn ngữ base (backward-compat)

**Actor:** Min-Jun (`ko`).
**Ngữ cảnh:** Min-Jun ở màn Detail của `M001` (đang xem tiếng Hàn), muốn đổi label thành `설정`.
**Steps:**
1. Min-Jun sửa Name → `설정`, bấm Save.
2. Bảo (`en`) mở list ngay sau đó.

**Behavior:**

| | Trước khi sửa | Sau khi sửa |
|---|---|---|
| DB update | `UPDATE tbl_v3_menu_mgmt SET MENU_NM='설정'` (đúng) | Y hệt trước — `UPDATE tbl_v3_menu_mgmt SET MENU_NM='설정'` |
| Bảng lang | Không đụng | Không đụng |
| Bảo (`en`) mở list | Thấy `환경설정` hoặc `설정` (tuỳ code cũ) | Thấy `Settings` (vì lang(en) vẫn có `Settings` — không bị ảnh hưởng bởi update từ Min-Jun) |

**Trích requirement:**
> B안 §5.5 (bảng): *"ko (기준언어) → tbl_v3_menu_mgmt (main) UPDATE"*

**Cách resolve / test:**
- Cùng chỗ sửa với Scenario 3 — nhánh `if (userLang == baseLang)` phải giữ hành vi cũ.
- Test: SELECT main sau khi Min-Jun save = `설정`; SELECT lang WHERE (M001, ko) = 0 record (bất biến). Bảo (`en`) vẫn thấy `Settings`.

---

## Scenario 5 — Sidebar menu (LNB) hiển thị đúng ngôn ngữ + không duplicate row

**Actor:** Bảo (`en`).
**Ngữ cảnh:** Bảo mới login, hệ thống gọi `/get-awx-menu-list` để dựng sidebar bên trái (Home / Board / User / System / Basic Information / Menu / Menu Group…).
**Steps:**
1. Frontend gọi `POST /v1/api/menu/get-awx-menu-list`.

**Behavior:**

| | Trước khi sửa | Sau khi sửa |
|---|---|---|
| Ngôn ngữ hiển thị | `홈`, `게시판`, `사용자`… (đọc main, không quan tâm `en`) | `Home`, `Board`, `User`… (đọc COALESCE với `lang=en`) |
| Số row/menu | 1 menu ra nhiều row do join theo nhiều LANG mà không lọc | Đúng 1 row/menu (join với `ML.LANG=:lang` + `SELECT DISTINCT`) |

**Trích requirement:**
> B안 §2 (code thực tế): *"get-awx-menu-list: 다국어 미반영 + row 중복 우려"*
> B안 §4.4: *"get-awx-menu-list: 메인 + row 분기 → COALESCE + 언어 단일화(dedup)"*

**Cách resolve / test:**
- File: `MenuRepository.retrieveAwxMenuList` — native SQL: `LEFT JOIN tbl_v3_menu_mgmt_lang ML ON ML.MENU_ID = MAIN.MENU_ID AND ML.LANG = :lang`, SELECT `COALESCE(ML.MENU_NM, MAIN.MENU_NM)`, thêm `DISTINCT`.
- Test: `curl` API với `lang=en` → JSON không có menu nào lặp `menuId`; menu chưa dịch `en` vẫn ra tên Hàn từ main.

---

## Scenario 6 — Fix bug null của `/init` (permission menu)

**Actor:** Bảo (`en`).
**Ngữ cảnh:** Bảo login xong. FE gọi `/menu/init` để lấy danh sách menu Bảo có quyền, dựng menu tree.
**Steps:**
1. FE gọi `POST /v1/api/menu/init`.
2. Trong danh sách có menu `M002` — chưa có bản dịch `en`.

**Behavior:**

| | Trước khi sửa | Sau khi sửa |
|---|---|---|
| `menuNm` của `M002` | `null` (query đọc thuần `tblMenuManagementLang.menuNm`, không có record `en` → null) | `도움말` (fallback về main) |
| Sidebar hiển thị `M002` | Ô trống / dòng thiếu label / có thể FE crash | Hiển thị `도움말` — user hiểu là "menu này chưa dịch, đang show tạm base" |

**Trích requirement:**
> B안 §2: *"/init 권한메뉴: 다국어 단독, 폴백 없음 → 번역 없으면 menuNm이 null (잠재 버그)"*
> B안 §4.4: *"TO-BE COALESCE(lang, 메인) 으로 null 버그 수정"*

**Cách resolve / test:**
- File: `MenuQueryDslRepositoryImpl.retrieveMenuList` — join với ON clause (không phải WHERE) để menu không có bản dịch vẫn xuất hiện; SELECT `Expressions.stringTemplate("COALESCE({0}, {1})", tblMenuManagementLang.menuNm, menu.menuNm)`.
- Test: DB có menu `M002` chưa dịch `en` → gọi `/init` với `lang=en` → response `M002.menuNm='도움말'` (không null).

---

## Scenario 7 — Thêm bản dịch cho ngôn ngữ khác base (happy path)

**Actor:** Kenji (`ja`) — nhưng đang ở màn Multilingual admin, thêm bản `de` cho menu `M001`.
**Ngữ cảnh:** Kenji mở màn Multilingual của `M001`, bấm "Add translation", chọn language = `de`, gõ `Einstellungen`, Save.
**Steps:**
1. FE gọi `POST /v1/api/menu/insert-multilingual` với body `{ menuId: 'M001', lang: 'de', menuNm: 'Einstellungen' }`.

**Behavior:**

| | Trước khi sửa | Sau khi sửa |
|---|---|---|
| Case 1 — `lang='de'` (non-base) | `INSERT INTO tbl_v3_menu_mgmt_lang (M001, de, 'Einstellungen')` | Y hệt — insert vào bảng lang |
| Case 2 — nếu FE lỡ cho chọn `lang='ko'` (base) | Insert `(M001, ko, ...)` vào bảng lang → sinh record trùng với main → vi phạm bất biến, tiềm ẩn lỗi | BE guard: chặn không cho insert `ko` vào bảng lang, tự động route sang UPDATE `tbl_v3_menu_mgmt.MENU_NM`. Bảng lang không có record `ko`. |

**Trích requirement:**
> B안 §4.1: *"불변식: 다국어 테이블에 LANG = 기준언어 레코드 상시 없음"*
> B안 §5.5 (API 요약): *"편집 언어가 ko(기준언어)면 main 라우팅"*

**Cách resolve / test:**
- File: `MenuServiceImpl.insertMenuLang` — đầu method kiểm tra `if (input.getLang().equals(baseLang))` → gọi helper `applyMenuLangInputToMain(input)` (UPDATE main), return; ngược lại insert bảng lang.
- Test: (1) POST với `lang='de'` → check bảng lang có record. (2) POST với `lang='ko'` → check bảng lang KHÔNG có record `ko`, bảng main được UPDATE.

---

## Scenario 8 — Sửa bản base từ màn Multilingual (route về main)

**Actor:** Bảo (`en`).
**Ngữ cảnh:** Legacy state (A안 cũ) — record `ko` của `M001` tồn tại ở **cả main và lang** (`환경설정`). Bảo mở màn Multilingual của `M001`, danh sách chưa có logic loại trừ ngôn ngữ user → hiển thị đủ 3 dòng có trong bảng lang: `ko`, `en`, `ja` (không có `de` vì dữ liệu mẫu của `M001` chưa insert `de`). Bảo click dòng `ko`, sửa `환경설정` → `환경 설정`.
**Steps:**
1. FE gọi `POST /v1/api/menu/update-multilingual` với body `{ menuId: 'M001', lang: 'ko', menuNm: '환경 설정' }`.

**Behavior:**

| | Trước khi sửa | Sau khi sửa |
|---|---|---|
| Xử lý DB | UPDATE bảng lang WHERE (M001, ko). **Không đụng main** → main vẫn `환경설정` cũ | Guard `lang == baseLang` → UPDATE `tbl_v3_menu_mgmt SET MENU_NM='환경 설정'`. Lang không đụng |
| Min-Jun (`ko`) mở list sau đó | Không thấy update — vì list đọc main (bug inconsistency) | Thấy `환경 설정` (đúng) |

**Trích requirement:**
> B안 §5.4: *"비기준언어(en/ja) 사용자도 이 화면의 ko 행에서 기준언어(한국어) 메뉴명을 편집 가능(→ main)"*

**Cách resolve / test:**
- File: `MenuServiceImpl.updateMenuLang` — cùng pattern guard như Scenario 7.
- Test: Bảo edit dòng `ko` → SELECT main WHERE M001 phải = `환경 설정`; sau reconcile → SELECT lang WHERE (M001, ko) = 0 record.

---

## Scenario 9 — Không cho xóa bản base

**Actor:** Bảo (`en`).
**Ngữ cảnh:** Trên màn Multilingual của `M001`, Bảo click nút xóa ở dòng `ko`.
**Steps:**
1. FE gọi `POST /v1/api/menu/delete-multilingual` với body `{ menuId: 'M001', lang: 'ko' }`.

**Behavior:**

| | Trước khi sửa | Sau khi sửa |
|---|---|---|
| Kết quả DELETE | Được phép — nhưng vì lang table không có record `ko` → 0 row (silent no-op). Nếu vô ý mở rộng để DELETE main → mất data gốc. | BE reject với error `BAD_REQUEST: Cannot delete base language row` — không cho phép xóa. |
| UI | Có thể loading rồi refresh — người dùng tưởng đã xóa | Hiển thị popup lỗi rõ ràng |

**Trích requirement:**
> B안 §4.1: *"tbl_v3_menu_mgmt_lang = 기준언어를 제외한 언어만 상시 보관"* (⇒ không có thao tác xóa base từ bảng lang, và cũng không được xóa main từ màn multilingual)

**Cách resolve / test:**
- File: `MenuServiceImpl.deleteMenuLang` — đầu method: `if (input.getLang().equals(baseLang)) throw new BusinessException(BAD_REQUEST, "Cannot delete base-language menu translation");`.
- Test: POST delete với `lang='ko'` → response 400. POST với `lang='ja'` → xóa OK.

---

## Scenario 10 — Danh sách bản dịch loại trừ ngôn ngữ user (`get-multilingual-list`)

**Actor:** Bảo (`en`).
**Ngữ cảnh:** Bảo click nút "Manage translations" ở màn detail của `M001`.
**Steps:**
1. FE gọi `POST /v1/api/menu/get-multilingual-list` với `{ menuId: 'M001' }`.

**Behavior:**

| | Trước khi sửa | Sau khi sửa |
|---|---|---|
| Response cho user Bảo (`en`) | 4 dòng: `ko/en/ja/de` — trong đó `en` là ngôn ngữ Bảo đang edit ở màn detail → dư thừa/confused | 3 dòng: `ko` (source từ main), `ja` (source từ lang), `de` (source từ lang). Loại `en`. |
| Response cho Kenji (`ja`) | 4 dòng | 3 dòng: `ko`, `en`, `de` (loại `ja`) |
| Response cho Min-Jun (`ko`) | 4 dòng | 3 dòng: `en`, `ja`, `de` (loại `ko` — cũng đúng vì `ko` không tồn tại trong lang, đang được Min-Jun edit ở main) |

**Trích requirement:**
> B안 §4.3: *"다국어 관리 화면: 사용자 현재 언어를 제외한 나머지 지원언어 표시. 기준언어 행은 main 에서, 나머지는 lang 에서 소싱"*
> B안 §5.4 (bảng): user `en` → `ko, ja, de`; user `ja` → `ko, en, de`; user `ko` → `en, ja, de`.

**Cách resolve / test:**
- File: `MenuLangRepository.retrieveMenuLangList` — thêm param `:excludeLang`, WHERE `AND ml.menuLang <> :excludeLang`.
- File: `MenuServiceImpl.retrieveMenuLangList` — truyền `excludeLang = CommonUtil.getLang()`; sau khi query lang, prepend dòng base (lấy từ `menuRepository.findByMenuId`) khi `userLang != baseLang` và chỉ ở trang đầu (`page == 0`) để không lệch phân trang; `totalElements + 1`.
- Test: 3 user (`en`/`ja`/`ko`) login khác nhau → verify response đúng bảng behavior ở trên.

---

## Scenario 11 — Deploy sang khách hàng Nhật (base = ja)

**Actor:** SAdmin (installer), sau đó Kenji (`ja`) và Bảo (`en`).
**Ngữ cảnh:** Team release bản admin-be cho khách hàng Nhật. Trong file init:
```sql
INSERT INTO tbl_configuration_mgmt (CONFIG_TYPE, CONFIG_KEY, CONFIG_VALUE)
VALUES ('properties', 'system.default.language', 'ja');
```
**Steps:**
1. Deploy hệ thống cho khách Nhật.
2. Kenji login `ja` → mở Menu List.
3. Bảo login `en` → mở Menu List.

**Behavior:**

| | Trước khi sửa | Sau khi sửa |
|---|---|---|
| Hard-code `"ko"` trong `CommonUtil.getLang()` | Vẫn còn — nếu user không set ngôn ngữ, fallback về `ko` (sai — khách Nhật không dùng Hàn) | Không còn — fallback về `SystemLanguageProvider.getBaseLanguage() = 'ja'` |
| Kenji mở list | Cần fallback `ko` nếu chưa dịch `ja` (không phù hợp) | Đọc thẳng main = `ja` (không cần fallback) |
| Bảo mở list | Fallback về Hàn nếu thiếu `en` | Fallback về Nhật (main) — nhất quán với base thực của hệ thống |

**Trích requirement:**
> B안 §5.1: *"tbl_configuration_mgmt (CONFIG_KEY='system.default.language', 조회 전용) + 공통 SystemLanguageProvider"*
> B안 §5.2: *"CommonUtil.getLang() fallback 'ko' → 기준언어 접근자"*

**Cách resolve / test:**
- File: `SystemLanguageProvider` — đọc `CONFIG_KEY='system.default.language'` từ `tbl_configuration_mgmt`, cache in-memory (đã có sẵn — không cần sửa).
- File: `CommonUtil.getLang()` — fallback cuối cùng gọi `systemLanguageProvider.getBaseLanguage()` (đã wire sẵn, không hard-code `"ko"`).
- Test: Đổi `CONFIG_VALUE` sang `ja`, restart app, login user không set ngôn ngữ → verify `CommonUtil.getLang() = 'ja'`.

---

## Scenario 12 — Patch DML định kỳ với reconcile procedure

**Actor:** Team release (DBA / SAdmin).
**Ngữ cảnh:** Sprint kế tiếp cần thêm menu `M004 = 'AI Studio'` (all 4 languages), sửa tên `M001 → '환경 관리'`.
**Steps:**
1. Team viết file patch `20260901_dml_menu.sql`:
   ```sql
   -- Thêm menu mới (structure vào main, values vào lang cho ALL languages)
   INSERT INTO tbl_v3_menu_mgmt (MENU_ID, MENU_NM, MENU_LEVEL, ...) VALUES ('M004', '(temp)', 2, ...)
     ON DUPLICATE KEY UPDATE MENU_LEVEL=VALUES(MENU_LEVEL);

   INSERT INTO tbl_v3_menu_mgmt_lang (MENU_ID, LANG, MENU_NM) VALUES
     ('M004', 'ko', 'AI 스튜디오'),
     ('M004', 'en', 'AI Studio'),
     ('M004', 'ja', 'AIスタジオ'),
     ('M004', 'de', 'AI Studio')
   ON DUPLICATE KEY UPDATE MENU_NM=VALUES(MENU_NM);

   -- Đổi tên M001 (all languages)
   INSERT INTO tbl_v3_menu_mgmt_lang (MENU_ID, LANG, MENU_NM) VALUES
     ('M001', 'ko', '환경 관리'),
     ('M001', 'en', 'Environment Management'),
     ('M001', 'ja', '環境管理')
   ON DUPLICATE KEY UPDATE MENU_NM=VALUES(MENU_NM);

   -- BẮT BUỘC: reconcile cuối file
   CALL sp_reconcile_menu_base_lang();
   ```
2. Chạy patch. Sau đó chạy lại patch (test idempotent).

**Behavior:**

| | Trước khi có procedure | Sau khi có procedure |
|---|---|---|
| Sau khi INSERT lang | Bảng lang có 4 record cho `M004` (bao gồm `ko`), vi phạm bất biến | 4 record insert xong → procedure promote `ko` lên main, xóa `ko` khỏi lang → còn 3 record `en/ja/de` |
| Chạy lại patch lần 2 | Có thể lỗi hoặc double-write | Idempotent — ON DUPLICATE KEY + procedure delete → không sinh side-effect |
| USE_FLAG của main | Có thể bị ghi đè bởi giá trị `USE_FLAG` của record `ko` trong lang | Procedure KHÔNG promote `USE_FLAG` (chỉ MENU_NM/MENU_DESC) → main giữ USE_FLAG cấu trúc |

**Trích requirement:**
> B안 §6.1: *"MENU_NM/MENU_DESC는 전 언어(ko 포함)를 tbl_v3_menu_mgmt_lang 에 UPSERT. tbl_v3_menu_mgmt 의 값 컬럼은 직접 확정하지 않음 (재조정이 파생)"*
> B안 §6.2 (full SP code) + comment: *"USE_FLAG(메뉴 사용여부)는 언어 속성이 아니므로 승격 대상 아님(메인 값 유지)"*

**Cách resolve / test:**
- File: `src/main/resources/db/migration/R26015/R26015_02_sp_reconcile_menu_base_lang.sql` — CREATE PROCEDURE với 2 statement: UPDATE main SET MENU_NM/MENU_DESC = lang WHERE LANG=@baseLang; DELETE FROM lang WHERE LANG=@baseLang.
- File: `R26015_03_migrate_existing_menu_data.sql` — chạy 1 lần seed bản `ko` từ main sang lang cho data cũ, rồi CALL procedure.
- Test:
  1. Chạy patch → `SELECT COUNT(*) FROM tbl_v3_menu_mgmt_lang WHERE LANG='ko'` = 0.
  2. Chạy lại patch → không lỗi, kết quả y hệt.
  3. Verify `M004` main.MENU_NM = `AI 스튜디오` (promoted), `M001` main.MENU_NM = `환경 관리`.
  4. Bảo (`en`) mở list → thấy `AI Studio`, `Environment Management`.

---

## Bảng tổng hợp (quick reference)

| # | Endpoint / Chỗ sửa | User-visible change | File sửa chính |
|---|---|---|---|
| 1 | `POST /menu/list` | List hiển thị + search theo ngôn ngữ user | `MenuRepository.retrieveMenuPage` |
| 2 | `GET /menu/{menuId}` | Detail nhất quán với list | `MenuController.get`, `MenuRepository.retrieveMenuDetail` |
| 3 | `POST /menu/update` (non-base) | Không đụng main khi user ≠ base | `MenuServiceImpl.updateMenu` |
| 4 | `POST /menu/update` (base) | Behavior cũ giữ nguyên (backward-compat) | `MenuServiceImpl.updateMenu` |
| 5 | `POST /menu/get-awx-menu-list` | LNB đúng ngôn ngữ, không duplicate | `MenuRepository.retrieveAwxMenuList` |
| 6 | `POST /menu/init` | Fix bug `menuNm=null` | `MenuQueryDslRepositoryImpl.retrieveMenuList` |
| 7 | `POST /menu/insert-multilingual` | Guard base language | `MenuServiceImpl.insertMenuLang` |
| 8 | `POST /menu/update-multilingual` | Guard + route base về main | `MenuServiceImpl.updateMenuLang` |
| 9 | `POST /menu/delete-multilingual` | Chặn xóa base | `MenuServiceImpl.deleteMenuLang` |
| 10 | `POST /menu/get-multilingual-list` | Loại trừ ngôn ngữ user + prepend base row | `MenuLangRepository.retrieveMenuLangList`, `MenuServiceImpl.retrieveMenuLangList` |
| 11 | `SystemLanguageProvider` + `CommonUtil.getLang()` | Không hard-code `"ko"`, đọc từ config | Đã có sẵn — verify wiring |
| 12 | Patch DML + reconcile SP | Idempotent, tự động preserve invariant | 3 file SQL trong `db/migration/R26015/` |
