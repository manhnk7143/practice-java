# Bản ghi thiếu `pl` — danh sách review trước khi insert

> Nguồn: [sql/missing_pl.sql](sql/missing_pl.sql), chạy 2026-09-14 trên DEV. Dịch từ `ko` (gốc), đối chiếu `en`.
> Script INSERT: mục **M4** cuối [sql/missing_pl.sql](sql/missing_pl.sql) — `FIRST_REG_USER`/`LAST_UPD_USER` = `1000001`, `*_TIME` = `NOW()`; chỉ insert dòng chưa có (`NOT EXISTS`); `tbl_cmn_code_lang` dùng `INSERT ... SELECT` từ `tbl_cmn_code` để copy đủ cột chung (`OPT_CODE_ONE..SEVEN`, `INFO_MODI_YN`, `USE_YN` ← `USE_FLAG`).

## 1. `tbl_cmn_code_lang` — thiếu 41 dòng: **33 dòng cần insert**, 8 dòng là test data (bỏ qua)

> **Quy tắc rác (đã chốt):** `FIRST_REG_USER = '1000001'` là hệ thống insert → **không phải rác**, dù tên trông như test. Rác = tên giống test **VÀ** bản gốc do user khác tạo. Đã xác minh bằng M3 trong `sql/missing_pl.sql`: 8 dòng bỏ dưới đây đều do user khác tạo (`1000049`, `10004497`, `1000023`, `10004776`, `10000054`).

### 1.1. Bỏ qua — test data của dev (bản gốc không do `1000001` tạo)

| CODE_TYPE | CODE_ID | ko | en | base_reg_user |
|---|---|---|---|---|
| `AERHISTTYPE` | `nam1` | TEST2 | TEST2 | 10004776 |
| `awx.check.label` | `bao-test` | bao-test | bao-test-en | 1000049 |
| `awx.node.gpu` | `v2` | ko text | en text | 10004497 |
| `awx.node.gpu` | `ZZ` | true | true (desc: test label) | 1000049 |
| `awx.nodelabel.type` | `valueA` / `valueB` / `ZZ` | valueA / valueB / 노드라벨타입 | valueA / valueB / nodelabelType | 1000023 |
| `QRTZJOPGRP` | `DEVTEST` | value default | dev-test-eng | 10000054 |

### 1.2. Cần insert — 33 dòng, bản dịch đề xuất

| CODE_TYPE | CODE_ID | value_ko | value_en | **value_pl** | desc_ko | **desc_pl** |
|---|---|---|---|---|---|---|
| `ANLYTP` | `ZZ` | M_분석유형 | M_AnalysisType | **M_Typ analizy** | M_분석유형 | **M_Typ analizy** |
| `ATFT_CODE` | `ZZ` | ATFT 유형 | ATFT Type | **Typ ATFT** | – | – |
| `ATFT_CODE` | `AGENT_GATEWAY` | MCP 게이트웨이 | MCP Gateway | **Brama MCP** | – | – |
| `AWXBIZCD` | `CA` | 공통 Admin | 공통 Admin ⚠ | **Wspólny Admin** | AWX업무코드 - 공통 Admin | **Kod biznesowy AWX – Wspólny Admin** |
| `AWXBIZCD` | `AD` | Studio Admin | Studio Admin | **Studio Admin** | AWX업무코드 - Studio Admin | **Kod biznesowy AWX – Studio Admin** |
| `AWXBIZCD` | `HB` | Hub | Hub | **Hub** | AWX업무코드 - Hub | **Kod biznesowy AWX – Hub** |
| `COMP` | `DAP` | CNS_DAP | CNS_DAP | **CNS_DAP** | – | – |
| `dap.node.gpu` | `ZZ` | GPU 사용가능 | Available GPU | **Dostępność GPU** | – | – |
| `dap.node.gpu` | `true` | 가능(true) | true | **Dostępne** | – | – |
| `dap.node.gpu` | `false` | 불가능(false) | false | **Niedostępne** | – | – |
| `DATAMODALTP` | `01` | Image | Image | **Obraz** | Modality - Image | **Modalność – Obraz** |
| `DTSVLDTRSN` | `01` | Missing Image | Missing Image | **Brak obrazu** | 참조 이미지 누락 | **Brak obrazu referencyjnego** |
| `DTSVLDTRSN` | `02` | Zero-byte File | Zero-byte File | **Plik zerowy** | 0바이트 파일 | **Plik o rozmiarze 0 bajtów** |
| `DTSVLDTRSN` | `03` | Format Mismatch | Format Mismatch | **Niezgodność formatu** | 이미지 포맷 불일치 | **Niezgodność formatu obrazu** |
| `DTSVLDTRSN` | `04` | Check Error | Check Error | **Błąd sprawdzania** | 점검 중 시스템 오류 | **Błąd systemu podczas sprawdzania** |
| `DTSVLDTTASK` | `00` | running | Running | **W trakcie** | validation 실행중 | **Walidacja w toku** |
| `DTSVLDTTASK` | `01` | pass | Pass | **Zaliczono** | validation 성공 | **Walidacja zakończona pomyślnie** |
| `DTSVLDTTASK` | `02` | fail | Fail | **Niezaliczono** | validation 실패 | **Walidacja nie powiodła się** |
| `DTSVLDTTASK` | `03` | error | Error | **Błąd** | validation 작업에러 | **Błąd zadania walidacji** |
| `EVENT_ACTION` | `KEYREQCANCEL` | 키요청 취소 | Key Request Cancel | **Anulowanie żądania klucza** | 키요청 취소 | **Anulowanie żądania klucza** |
| `GATEWAY_TYPE` | `ZZ` | 게이트웨이 유형 | Gateway Type | **Typ bramy** | – | – |
| `GATEWAY_TYPE` | `LLM` | LLM 게이트웨이 | LLM Gateway | **Brama LLM** | – | – |
| `GATEWAY_TYPE` | `MCP` | LLM 게이트웨이 ⚠ | MCP Gateway | **Brama MCP** | – | – |
| `PODPHASE` | `ZZ` | 위상 코드 | Phase | **Faza** | 위상 코드 | **Faza** |
| `R_MCP_IDENTITY_HEADER_LEVEL` | `ZZ` | Identity Header Level | Identity Header Level | **Poziom nagłówka tożsamości** | Identity Header Level | **Poziom nagłówka tożsamości** |
| `R_MCP_IDENTITY_HEADER_LEVEL` | `OFF` | OFF | Off | **Wył.** | No user identity forwarding | **Bez przekazywania tożsamości użytkownika** |
| `R_MCP_IDENTITY_HEADER_LEVEL` | `OPTIONAL` | Optional | Optional | **Opcjonalne** | Forward email, groups, user_id and roles | **Przekazywanie adresu e-mail, grup, user_id i ról** |
| `R_MCP_IDENTITY_HEADER_LEVEL` | `REQUIRED` | Required | Required | **Wymagane** | Forward email and groups | **Przekazywanie adresu e-mail i grup** |
| `SNL_LABELCHECK` | `ZZ` | 라벨체크테스트(0715) | LABELCHECK-EN | **Test sprawdzania etykiet (0715)** | test | **test** |
| `SNL_LABELCHECK` | `TRUE` | true check | true check | **true check** | – | – |
| `SUBCATEGORY` | `BASE_MODEL` | Base Model | Base Model | **Model bazowy** | Base Model | **Model bazowy** |
| `SUBCATEGORY` | `GATEWAY_MAP` | Gateway Map | Gateway Map | **Mapa bram** | Gateway Map | **Mapa bram** |
| `SUBCATEGORY` | `USER_VOLUME` | User Volume | User Volume | **Wolumin użytkownika** | User Volume | **Wolumin użytkownika** |

⚠ Lỗi nguồn (không sửa trong script này, nhưng nên sửa riêng): `AWXBIZCD/CA` bản `en` = `공통 Admin` (tiếng Hàn); `GATEWAY_TYPE/MCP` bản `ko` = `LLM 게이트웨이` (phải là `MCP 게이트웨이`).

Quy ước thuật ngữ đã dùng (giữ nhất quán khi dịch lại toàn bộ sau này): Gateway → **brama**, Dataset → **zbiór danych**, Validation → **walidacja**, Volume → **wolumin**, Base Model → **model bazowy**. Tên riêng giữ nguyên: `Hub`, `Studio Admin`, `CNS_DAP`, `MCP`, `LLM`, `ATFT`.

## 2. `tbl_dctnr_mgmt` — thiếu 23 dòng: 1 dòng là test data (bỏ qua), 22 dòng cần dịch → trong đó 8 dòng đã có người insert lúc 13:02 ngày 14/09 → **còn 14 dòng cần insert**

Tất cả đều là message tạo **sau 01/09** (ngày tool chạy) hoặc tool bỏ sót; không có placeholder `{n}`, không có `'` → an toàn với `MessageFormat`.

> ⚠ **DB đang được sửa song song.** Lúc 13:02–13:03 ngày 14/09, user `1000001` đã insert `pl` cho 8 dòng `awx.builder.multimodal.*` (bản dịch đúng, nhất quán với đề xuất dưới). Script M4 trong `sql/missing_pl.sql` dùng `NOT EXISTS` nên **không ghi đè** 8 dòng này; khi chạy sẽ chỉ insert **14** dòng còn lại (có thể ít hơn nếu tiếp tục có người insert). Nên thống nhất với dev kia ai insert phần nào để khỏi làm trùng.

Đã có `pl` (không cần insert nữa): `asset.duplicated.name`, `asset.file.required`, `asset.frameimage.required`, `asset.in.use`, `asset.not.found`, `asset.required.parameter`, `asset.unsupported.format`, `file.not.found`.

### 2.1. Bỏ qua

| DCTNR_CODE | ko | en | Lý do |
|---|---|---|---|
| `com.test2` | test update | 2 | test |

### 2.2. Bản dịch đề xuất — 22 dòng (14 dòng chưa có `pl` + 8 dòng đã có, để đối chiếu)

| DCTNR_CODE | label_ko | label_en | **label_pl** |
|---|---|---|---|
| `awx.builder.multimodal.asset.duplicated.name` | 이미 사용중인 파일명입니다. | This file name is already in use. | **Ta nazwa pliku jest już używana.** |
| `awx.builder.multimodal.asset.file.required` | 파일은 필수 항목입니다. | The file is required. | **Plik jest wymagany.** |
| `awx.builder.multimodal.asset.frameimage.required` | 동영상 등록 시 frame image는 필수 항목입니다. | Frame images are required when registering a video. | **Podczas rejestrowania wideo obraz klatki (frame image) jest wymagany.** |
| `awx.builder.multimodal.asset.in.use` | 프롬프트에서 사용중인 파일은 삭제할 수 없습니다. | A file used by a prompt cannot be deleted. | **Nie można usunąć pliku używanego w prompcie.** |
| `awx.builder.multimodal.asset.not.found` | 파일을 찾을 수 없습니다. | The file could not be found. | **Nie znaleziono pliku.** |
| `awx.builder.multimodal.asset.required.parameter` | 필수 입력값이 누락되었습니다. | A required value is missing. | **Brak wymaganej wartości.** |
| `awx.builder.multimodal.asset.unsupported.format` | 지원하는 파일 형식이 아닙니다. (jpg, png, mp4, mov, mp3) | This is not a supported file format. (jpg, png, mp4, mov, mp3) | **Nieobsługiwany format pliku. (jpg, png, mp4, mov, mp3)** |
| `awx.builder.multimodal.file.exceed.max.size` | 파일은 최대 5MB를 초과할 수 없습니다. | Files must not exceed 5MB. | **Plik nie może przekraczać 5 MB.** |
| `awx.builder.multimodal.file.not.found` | 업로드된 파일을 찾을 수 없습니다. | The uploaded file could not be found. | **Nie znaleziono przesłanego pliku.** |
| `awx.builder.multimodal.file.type.mismatch` | 같은 유형의 파일으로만 교체할 수 있습니다. | You can only replace with files of the same type. | **Plik można zastąpić tylko plikiem tego samego typu.** |
| `awx.hub.agentcatalog.error.card.invalid` | 에이전트 카드에 접근할 수 없거나 유효하지 않습니다. | The agent card is unreachable or invalid. | **Karta agenta jest niedostępna lub nieprawidłowa.** |
| `awx.hub.agentcatalog.error.endpoint.alreadyRegistered` | 이미 카탈로그에 등록된 엔드포인트입니다. | This endpoint is already registered in the catalog. | **Ten endpoint jest już zarejestrowany w katalogu.** |
| `awx.hub.agentcatalog.error.endpoint.cluster.mismatch` | 엔드포인트가 카탈로그와 다른 클러스터/프로젝트에 속해 있습니다. | The endpoint belongs to a different cluster/project than the catalog. | **Endpoint należy do innego klastra/projektu niż katalog.** |
| `awx.hub.agentcatalog.error.name.exists` | 같은 이름의 카탈로그가 이미 존재합니다. | A catalog with this name already exists. | **Katalog o tej nazwie już istnieje.** |
| `awx.hub.agentcatalog.error.notfound` | 에이전트 카탈로그를 찾을 수 없습니다. | Agent catalog not found. | **Nie znaleziono katalogu agentów.** |
| `awx.hub.agentcatalog.error.phase.invalid` | 현재 카탈로그/등록 상태에서는 허용되지 않는 작업입니다. | The operation is not allowed in the current catalog/registration phase. | **Operacja jest niedozwolona w bieżącym stanie katalogu/rejestracji.** |
| `configdesc.system.default.language` | 설치된 국가의 시스템 기준 언어입니다. 읽기 전용입니다. | System default language of the installed country. Read-only. | **Domyślny język systemu dla kraju instalacji. Tylko do odczytu.** |
| `err.theme.oneThemeMustBeEnabled` | 최소 하나의 테마가 활성화되어야 합니다. | At least one theme must be enabled | **Co najmniej jeden motyw musi być włączony.** |
| `msg.dataset.cancel.deploy.partial` | 배포 취소가 완료되었습니다. 권한이 없어서 일부 리소스를 취소할 수 없었습니다. | Deployment cancellation completed. Some resources could not be cancelled because you do not have permission. | **Anulowanie wdrożenia zakończone. Niektórych zasobów nie można było anulować z powodu braku uprawnień.** |
| `msg.dataset.delete.partial` | 삭제가 완료되었습니다. 일부 리소스는 권한이 없어 삭제할 수 없습니다. | Delete Successfully. Some resources could not be deleted because you do not have permission. | **Usuwanie zakończone. Niektórych zasobów nie można było usunąć z powodu braku uprawnień.** |
| `msg.dataset.deploy.partial` | 배포가 성공적으로 완료되었습니다. 권한이 부족하여 일부 리소스를 배포할 수 없습니다. | Deploy Successfully. Some resources could not be deployed because you do not have permission. | **Wdrożenie zakończone pomyślnie. Niektórych zasobów nie można było wdrożyć z powodu braku uprawnień.** |
| `msg.dataset.operation.partial` | 작업이 완료되었습니다. 권한이 없어서 일부 리소스를 처리할 수 없습니다. | Operation completed. Some resources could not be processed because you do not have permission. | **Operacja zakończona. Niektórych zasobów nie można było przetworzyć z powodu braku uprawnień.** |

---

## 3. Lệnh INSERT

> **Quy tắc ko = en → pl = en (không dịch)**: 16 INSERT đã đặt `CODE_VALUE` = `en`: `DTSVLDTTASK/00`: W trakcie → Running; `DTSVLDTTASK/01`: Zaliczono → Pass; `DTSVLDTTASK/02`: Niezaliczono → Fail; `DTSVLDTTASK/03`: Błąd → Error; `R_MCP_IDENTITY_HEADER_LEVEL/OFF`: Wył. → Off; `DATAMODALTP/01`: Obraz → Image; `DTSVLDTRSN/01`: Brak obrazu → Missing Image; `DTSVLDTRSN/02`: Plik zerowy → Zero-byte File; `DTSVLDTRSN/03`: Niezgodność formatu → Format Mismatch; `DTSVLDTRSN/04`: Błąd sprawdzania → Check Error; `R_MCP_IDENTITY_HEADER_LEVEL/ZZ`: Poziom nagłówka tożsamości → Identity Header Level; `R_MCP_IDENTITY_HEADER_LEVEL/OPTIONAL`: Opcjonalne → Optional; `R_MCP_IDENTITY_HEADER_LEVEL/REQUIRED`: Wymagane → Required; `SUBCATEGORY/BASE_MODEL`: Model bazowy → Base Model; `SUBCATEGORY/GATEWAY_MAP`: Mapa bram → Gateway Map; `SUBCATEGORY/USER_VOLUME`: Wolumin użytkownika → User Volume.


- `FIRST_REG_USER` / `LAST_UPD_USER` = `'1000001'`, `FIRST_REG_TIME` / `LAST_UPD_TIME` = `NOW()`.
- `tbl_cmn_code_lang`: các cột chung với `tbl_cmn_code` (`OPT_CODE_ONE..SEVEN`, `INFO_MODI_YN`, `USE_YN` ← `USE_FLAG`) lấy **đúng giá trị của dòng gốc** (query 14/09) — dòng gốc dùng `''` thì giữ `''`, `NULL` thì giữ `NULL`. Riêng `ANLYTP/ZZ` gốc có `INFO_MODI_YN = ''`, giữ nguyên.
- PK là `(CODE_TYPE, CODE_ID, LANG)` / `(DCTNR_CODE, LANG)` → dòng nào đã tồn tại sẽ báo duplicate key, bỏ qua dòng đó là được. 8 dòng `awx.builder.multimodal.*` đã có `pl` (mục 2) — không đưa vào đây.

### 3.1. `tbl_cmn_code_lang` — 33 dòng (+1 `SPAN_KIND/MCP` phát hiện 16/09)

> Script đã chuyển sang [fix/batch12_insert_missing_pl.md](fix/batch12_insert_missing_pl.md) mục 1 — ⏳ chưa chạy.

### 3.2. `tbl_dctnr_mgmt` — 14 dòng

> Script đã chuyển sang [fix/batch12_insert_missing_pl.md](fix/batch12_insert_missing_pl.md) mục 2 — ✅ đã có trong DB từ 15/09 15:02 (kiểm 16/09), không chạy lại.

Sau khi chạy `tbl_dctnr_mgmt`: bấm **Apply** ở màn Dictionary (`POST /dictionary/apply`) để reload cache; `tbl_cmn_code_lang` không cần.
