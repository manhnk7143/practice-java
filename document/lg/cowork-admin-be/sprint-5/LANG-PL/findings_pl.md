# Kết quả review bản dịch tiếng Ba Lan (`pl`) — DB `awx_portal` (DEV)

> Ngày review: 2026-09-14. Chỉ chạy `SELECT`, không sửa dữ liệu.
> Lô insert chính: `FIRST_REG_USER = 1000001`, ngày **2026-09-01** (2498 dòng `tbl_cmn_code_lang` + 1941 dòng `tbl_dctnr_mgmt`), sau đó lác đác thêm tới 14/09.

---

## 1. Kết luận chính

**Áp dụng cho CẢ HAI bảng** — cùng một tool, cùng một cơ chế lỗi.

**Bản dịch `pl` hiện tại không dùng được ở mức production.** Tool không phải AI dịch câu — phần lớn là **thay thế từ theo từ điển** (word-substitution): thay các từ có trong glossary vào giữa câu tiếng Anh, từ không có thì để nguyên, không chia cách/giống/số. Một phần nhỏ trong `tbl_dctnr_mgmt` (message mới: `alert.message.*`, `awx.hub.gallery.*`, `awx.admin.*`) được dịch đúng thật.

Bằng chứng điển hình (EN → PL hiện tại):

**`tbl_cmn_code_lang`** (label màn hình):

| Key | EN | PL hiện tại |
|---|---|---|
| `CONFIGKEY/artifact.download.max.file.count` | Maximum number of files allowed for artifact download | **Maksymalna liczba of pliki allowed for artefakt pobierz** |
| `CONFIGKEY/unuser.lock.period` | Period to lock inactive user accounts | **Period to lock nieaktywne użytkownik accounts** |
| `COUNTRY/ZZ` | Country Code | **Country Kod** |
| `EVENT_SOURCE/SERVICEGATEWAY` | Service Gateway | **Usługa Brama** |
| `MODELREG/TRAIN` (desc) | 모델 평가/확정 관리 메뉴에서… | **Tłumaczenie** (= chữ "Bản dịch" — rác AI) |

**`tbl_dctnr_mgmt`** (message lỗi/alert):

| Key | EN | PL hiện tại |
|---|---|---|
| `user.password.changeRequired` | The password is the same as the system's initial password. Please change your password. | **The hasło is the same as the system's initial hasło. Please zmiana your hasło.** |
| `msg.212.percontactad` | You don't have permission. Please contact the administrator. | **You don't have uprawnienie.** Skontaktuj się z administratorem. |
| `awx.hub.endpoint.error.017` | Failed to delete resource in Studio API. | **Nie udało się usuń zasób in Studio API.** |
| `dlp.973.imgsavesuccess` | successfully saved image | **pomyślnie saved obraz** |
| `common.err.xss`, `kl.102.model.err`… | (gốc ko) | **Tłumaczenie** (rác AI, 4 dòng) |

Ngược lại, dịch đúng (`tbl_dctnr_mgmt`): `awx.hub.gallery.agent.err.013` → *Serwer agenta jest tymczasowo niedostępny. Spróbuj ponownie za chwilę. Żądany adres URL: {0}* ✔; `awx.admin.nodevalueinvalid` → *Nieprawidłowe dane. Używaj tylko liter (a-z), cyfr (0-9), kropki (.) i myślnika (-).* ✔

---

## 2. Số liệu tổng hợp (đã loại dữ liệu rác)

> **Rác đã loại, không truy vấn nữa:** `CODE_TYPE` test của dev (`baotest`, `namtest`, `awx.dev.test`, `TEST-CODE-*`…), gốc `[UNTRANSLATED]`, dòng `pl` mồ côi không có gốc trong `tbl_cmn_code`, `LANG` rác (`''`, `fr`, `kor`, `korean`, `vi`, `vie`), dictionary rỗng hoặc không có `ko`. Bộ lọc nằm sẵn trong [sql/verify_export.sql](sql/verify_export.sql).

### 2.1. `tbl_cmn_code_lang` — 2487 dòng `pl` hợp lệ

| Nhóm | Số dòng | Ghi chú |
|---|---|---|
| **Copy nguyên `en`, gốc tiếng Hàn đã có bản `en`** | **768** | Chưa dịch. `COUNTRY` 215 (`Afghanistan` → phải là `Afganistan`), `EVENT_ACTION` 20, `RUNSTSTYPE` 17, `DAYOFWEEK`/`WEEK`/`WEEKCODE` 22 (`Mon` → `pon.`), `TRACE_DUR` 9 (`1 hour ago` → `1 godzinę temu`)… |
| Giống `en` nhưng gốc `ko` cũng là tiếng Anh | 423 | Phần lớn chấp nhận được (`Base Model`, `AWS`, `GPU`) — cần review tay vì có lẫn `Studio Admin`, `Image`… |
| **Nửa Anh nửa Ba Lan** (có từ nối tiếng Anh) | 88 value + 131 desc | Word-substitution, phải dịch lại |
| "Trông Ba Lan" nhưng thực ra thay-từ | ước ~40–50% của phần còn lại | `Country Kod`, `Plik Hash Creation Status`, `Zdarzenie Level`, `Train dane`, `Company kod`… — bộ lọc SQL không bắt được, chỉ đọc tay mới thấy |
| `desc_pl` bằng **tiếng Đức** | 10 | Tool lấy `de` làm nguồn rồi copy: `Abrechnung`, `Verwendete Menge`, `Token-Berechnungsbasisdatum`, `Streaming für Prompt aktivieren` |
| Rác AI (`desc_pl = Tłumaczenie`) | 4 | |
| **Thiếu `pl`** (có `en`, có bản gốc) | **39** | Xem mục 3.1 |
| `value_pl` rỗng | 6 | |
| Chứa Hangul / tiếng Nhật / rác markdown | 0 | ✔ |

### 2.2. `tbl_dctnr_mgmt` — 1925 dòng `pl` hợp lệ

| Nhóm | Số dòng | Ghi chú |
|---|---|---|
| **Nửa Anh nửa Ba Lan** | **840 / 1925** | Gần một nửa |
| Copy nguyên `en` | 203 | |
| `'` đơn lẻ (vi phạm escape `MessageFormat`) | 12 | **Có sẵn từ `en`**, không do tool. Không có `{` sai → **không có nguy cơ crash preload** ✔ |
| Placeholder `{n}` lệch / ngoặc không cân | 0 | ✔ |
| **Thiếu `pl`** (có `en` + `ko`) | 23 | |

Phân bố chất lượng theo prefix (`mixed` = chắc chắn hỏng; `looks_ok` là **ước tính lạc quan**, thực tế thấp hơn):

| Prefix | Tổng | = en | mixed | looks_ok |
|---|---|---|---|---|
| `awx.hub` | 403 | 48 | 165 | 190 |
| `alert.title` | 188 | 0 | 1 | 187 (nhiều dòng kiểu `Usługa Aktualizacja Sukces` — thay-từ nhưng lọt lọc) |
| `llm.ops` | 148 | 20 | 102 | 26 |
| `alert.message` | 146 | 6 | 52 | 88 |
| `inference.runhist` | 72 | 2 | 62 | 8 |
| `llm.flow` | 36 | 2 | 33 | 1 |
| `llmops.dataset` | 16 | 0 | 16 | 0 |
| `inference.message` | 18 | 0 | 17 | 1 |

---

## 3. Danh sách chi tiết

### 3.1. Thiếu `pl` trong `tbl_cmn_code_lang` (39, đã loại rác)

`ATFT_CODE/AGENT_GATEWAY`, `ATFT_CODE/ZZ`, `AWXBIZCD/AD,CA,HB`, `COMP/DAP`, `dap.node.gpu/true,false`, `DATAMODALTP/01`, `DTSVLDTRSN/01–04`, `DTSVLDTTASK/00–03`, `EVENT_ACTION/KEYREQCANCEL`, `GATEWAY_TYPE/LLM,MCP,ZZ`, `R_MCP_IDENTITY_HEADER_LEVEL/OFF,OPTIONAL,REQUIRED,ZZ` (tạo 11/09, sau tool), `SUBCATEGORY/BASE_MODEL,GATEWAY_MAP,USER_VOLUME`, `awx.nodelabel.type/valueA,valueB`, `awx.node.gpu/v2`, `AERHISTTYPE/nam1`.

Các dòng "en không có pl" còn lại là **dữ liệu test của dev** (`baotest*`, `namtest*`, `awx.dev.test`, `TEST-CODE-*`, `[UNTRANSLATED]`…) — đã loại khỏi mọi query, không dịch.

### 3.2. `desc_pl` bị copy tiếng Đức (10) — ví dụ

`BUSINESSTY/BILLING` → `Abrechnung`, `BUSINESSTY/USING` → `Verwendete Menge`, `CONFIGKEY/externalservice.token.base.day` → `Token-Berechnungsbasisdatum`, `CONFIGKEY/prompt.stream.yn` → `Streaming für Prompt aktivieren`.

### 3.3. Tên ngôn ngữ (`CODE_TYPE='LANG'`)

| | ko | en | ja | de | pl |
|---|---|---|---|---|---|
| Dòng `pl` | 폴란드어 ✔ | Polish ✔ | ポーランド語 ✔ | **Polieren ✘** (= "đánh bóng"; phải là `Polnisch`) | Polski ✔ |
| Tên các ngôn ngữ bằng `pl` | Koreański, Angielski, Japoński, Niemiecki, Polski | | | | ✔ (viết hoa chấp nhận được trong dropdown) |
| `LANG/ZZ` (tên nhóm) | | Language code | | | **Language kod ✘** |

---

## 4. Lỗi dữ liệu nguồn phát hiện tiện thể (không do tool `pl`)

| Vị trí | Vấn đề |
|---|---|
| `tbl_cmn_code` `GATEWAY_TYPE/MCP` | `CODE_VALUE` ko = `LLM 게이트웨이` — sai, phải là `MCP 게이트웨이` (bản `en` đúng: `MCP Gateway`) |
| `tbl_cmn_code_lang` `AWXBIZCD/CA` lang=`en` | `CODE_VALUE` = `공통 Admin` (tiếng Hàn nằm trong bản en) |
| `tbl_cmn_code_lang.LANG` | Có giá trị rác: `''` (3 dòng), `fr` (1), `ko` (51 — code có nhánh xử lý riêng cho ko, cần xác nhận cố ý) |
| `tbl_dctnr_mgmt.LANG` | Rác: `kor` (1), `korean` (2), `vi` (2), `vie` (1) |
| `tbl_cmn_code_lang` | ~120 dòng `en` là test data của dev (`baotest`, `namtest`, `TEST-CODE-*`…) nằm lẫn dữ liệu thật |
| `tbl_dctnr_mgmt` en | 12 message có `'` đơn lẻ trong `MessageFormat` (vd `useYn must be 'Y' or 'N'.`) → dấu nháy bị nuốt khi render có args |

---

## 5. Khuyến nghị

1. **Không vá từng dòng.** Với >60% dòng hỏng theo cùng một cơ chế, sửa lẻ tẻ tốn hơn dịch lại. Nên **dịch lại toàn bộ** từ bản gốc `ko` (đối chiếu `en`), sinh `UPDATE` ghi đè toàn bộ `LANG='pl'`, giữ lại những dòng đã đúng.
2. **Phạm vi dịch lại** (ước tính):
   - `tbl_cmn_code_lang`: ~2060 dòng = 2487 hợp lệ − 423 thuật ngữ tiếng Anh giữ nguyên (cần review tay) — value + desc; cộng 39 dòng thiếu.
   - `tbl_dctnr_mgmt`: 1925 dòng hợp lệ — message, có placeholder; cộng 23 dòng thiếu.
3. **Trước khi dịch lại, dọn nguồn**: sửa 2 lỗi `ko`/`en` ở mục 4, thống nhất xử lý test data và giá trị `LANG` rác — nếu không bản `pl` mới sẽ kế thừa lỗi.
4. **Chốt glossary trước** (Cluster → Klaster, Dataset → Zbiór danych, Inference → Wnioskowanie, Approval → Zatwierdzenie, Training → Trenowanie…) để `tbl_cmn_code_lang` và `tbl_dctnr_mgmt` gọi cùng một tên.
5. Với dev chạy tool: hỏi xem tool có 2 mode không (word-substitution vs AI) — vì `alert.message.*` mới dịch đúng còn phần cũ thì không; nếu chỉ chạy lại mode AI cho phần cũ là xong thì rẻ hơn.
6. Fix nhanh có thể làm ngay, độc lập với việc dịch lại: `LANG/pl` de = `Polnisch`; `LANG/ZZ` pl = `Kod języka`; xoá 4 dòng `Tłumaczenie`; sửa `GATEWAY_TYPE/MCP` ko.

---

## 6. Query tái lập

Toàn bộ số liệu trên tái lập được bằng [sql/verify_export.sql](sql/verify_export.sql) (export + count + gap) và các query thống kê trong [sql/review_stats.sql](sql/review_stats.sql).
