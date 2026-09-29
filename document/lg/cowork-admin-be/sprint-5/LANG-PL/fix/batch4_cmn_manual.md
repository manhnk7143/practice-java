# Lô 4 — `tbl_cmn_code_lang` — đọc tay phần còn lại (1520 dòng → 699 UPDATE, 821 dòng đã đúng)

> **Trạng thái (16/09):** ✅ đã chạy xong toàn bộ trên `awx_portal` 16/09 — khối "Lệnh UPDATE" 518 dòng + khối "Trả về `en`" 47 dòng (kiểm DB: đúng 565 dòng đổi).
> **Đã tách 4 key sang lô 11** (USEYN theo đề xuất BA): `USEYN/Y`, `USEYN/ZZ`, `APRVUSEYN/Y`, `PJTDPLYSTTS/USE`.

> **Quy tắc ko = en → pl = en (không dịch)**: 62 dòng đã sửa lệnh UPDATE về giá trị `en` (bảng đối chiếu đánh dấu `_(= en)_`): `ANLYTP/02` → giữ `Speech and Natural Language Processing`, `ANLYTP/03` → giữ `Recommender System`, `ANLYTP/06` → giữ `BigData Analysis`, `ANNOT_TYPE/PLAN` → giữ `Planning`, `APRVTASK/08` → giữ `Reindexing`, `ATFT_TYPE/AGENT_GATEWAY` → giữ `Service Gateway`, `AUTOSCALE/ZZ` → giữ `Auto Scaling Metric`, `BATCHJOBTP/ZZ` → giữ `Batch Job Type`, `CONFIGKEY/admin.url.from.portal` → giữ `Portal Admin URL(Internal)`, `CONFIGKEY/quartz.job.timeout` → giữ `Quartz Job Timeout`, `CONFIGKEY/portal.admin.url` → giữ `Portal Admin URL(External)`, `DTSYNTHMETRC/DTSYNTHMETRC01` → giữ `Faithfulness`, `DTSYNTHMETRC/DTSYNTHMETRC02` → giữ `Overall Quality`, `EVALLBCOL/EVALLBCOL05` → giữ `Context Length`, `EVALTARGETTP/ZZ` → giữ `Evaluation Target Type`, `EVENT_SOURCE/AUTOEVAL` → giữ `Auto Evaluation`, `FWTYPE/AGENT_GATEWAY` → giữ `Service Gateway`, `HTTP_ROUTE_TYPE/DEFAULT` → giữ `Default`, `INSPTY/SGMT` → giữ `Segmentation`, `INSPTY/DETC` → giữ `Detection`, `KL_PRMPT_TP/G` → giữ `Generate`, `KL_PRMPT_TP/Q` → giữ `Question Rebuild`, `KL_PRMPT_TP/T` → giữ `Translate`, `KL_PRMPT_TP/QT` → giữ `Question Rebuild & Translate`, `LLMEVALTP/ZZ` → giữ `LLM Evaluation Type`, `LLMHEVARUNTP/ZZ` → giữ `Human Evaluation Inference Environment`, `LLMHEVCOLTP/LLMHEVCOLTP01` → giữ `Question`, `LLMHEVCOLTP/LLMHEVCOLTP02` → giữ `Context`, `LLMHEVCOLTP/LLMHEVCOLTP05` → giữ `Etc.`, `LLMHEVPRSTAT/ZZ` → giữ `Human Evaluation Progress Status`, `LLMHYPPARAM/ZZ` → giữ `LLMOps Hyper Parameter`, `LLMINFTP/LLMINFTP09` → giữ `Parser App`, `LLMOPSREQ/PARAM_JOB_02` → giữ `Analysis Env`, `LLMSUBMDLTP/LAYOUT` → giữ `Layout Detection`, `LLMSUBMDLTP/VLM` → giữ `Vision-Language Model`, `LLMTECH/ZZ` → giữ `Fine Tuning Techniques`, `LLMTRAINBOOL/ZZ` → giữ `Train Parameter Boolean`, `LLMTRAINCLSF/SFT` → giữ `Scorer Training`, `LVMHYPPARAM/ZZ` → giữ `LVMOps Hyper Parameter`, `MDLSUBTP/ZZ` → giữ `Model Sub Type`, `METERING_ENV/COLLECTION` → giữ `Collection`, `MODELMETA/MODELMETA0601` → giữ `Text`, `MODELMETA/MODELMETA0402` → giữ `Tool Use`, `MODELMETAGRP/MODELMETAGRP01` → giữ `Modality`, `MODELMETATP/MODELMETATP04` → giữ `Capability`, `MODELMKR/MK4` → giữ `User Model`, `MODELREG/RETRAIN` → giữ `Train`, `PFTYPE/ZZ` → giữ `Platform`, `QRTZEXECSTAT/ZZ` → giữ `Quartz Job Execution Status`, `QRTZJOPGRP/ZZ` → giữ `Quartz Job Group`, `QRTZMISFCRON/ZZ` → giữ `Quartz Cron Trigger Misfire Instruction`, `QRTZMISFSIMP/ZZ` → giữ `Quartz Simple Trigger Misfire Instruction`, `REFMDLTP/ZZ` → giữ `Reference Model Type`, `ROUTE_STGY_TYPE/SUBDOMAIN` → giữ `Host Based`, `ROUTE_STGY_TYPE/PATH` → giữ `Path Based`, `TRNHISTCOL/ZZ` → giữ `Train History Column`, `TRNHISTCOL/TRNHISTCOL23` → giữ `Evaluation Metric`, `TRNHISTCOL/TRNHISTCOL24` → giữ `Evaluation Value`, `USERCONNPT/ADM` → giữ `Admin`, `DLPJOBSTAS/16`, `INFSCHSTAT/16`, `KLJOBSTAS/16` → giữ `Unknown`.
> **Quy tắc "pl mới = en → bỏ khỏi bảng"**: (mở rộng) mọi dòng có cột *pl mới* = `en` đã bỏ khỏi bảng, kể cả khi *desc_pl mới* vẫn dịch — lệnh UPDATE của các dòng đó vẫn giữ nguyên trong khối SQL; 103 dòng có mọi cột về `en` đã bỏ khỏi bảng đối chiếu; 19 dòng DB đã = `en` → bỏ luôn lệnh UPDATE; 84 dòng DB đang là bản thay-từ sai (vd `Partia Zadanie Typ`) → giữ lệnh trong khối riêng **"Trả về en"** cuối file.
> **Quy tắc "pl mới = (giữ) → bỏ"**: 74 dòng chỉ sửa `CODE_DESC` (value giữ nguyên) đã bỏ khỏi bảng và bỏ luôn lệnh UPDATE.

> Đây là nhóm SQL không bắt được: `pl` đã có dấu Ba Lan, không lẫn từ nối tiếng Anh, nhưng nhiều dòng là thay-từ (`Zdarzenie Akcja`, `Usługa Brama`, `Model Typ`, `Analiza Środowisko Żądanie Status`…). Tôi đọc toàn bộ 1.520 dòng, đối chiếu `ko` (gốc) + `en`; dòng nào đúng thì giữ, sai thì sửa.
> `CODE_VALUE` sửa 588 dòng, `CODE_DESC` sửa 576 dòng. Ô `(giữ)` = không đụng cột đó.

**Các nhóm lỗi tiêu biểu đã sửa:**
- Thay-từ giữ nguyên trật tự tiếng Anh → đảo về trật tự Ba Lan: `Model Typ` → `Typ modelu`, `Zdarzenie Źródło Typ` → `Typ źródła zdarzenia`, `Wnioskowanie Usługa Mode` → `Tryb usługi wnioskowania`.
- `Deweloperskie` dùng lẻ (tính từ không có danh từ) → `Środowisko deweloperskie` / `Rozwój` tuỳ ngữ cảnh.
- Key kỹ thuật bị dịch nhầm → khôi phục: `KLSEARCHRSLT` `zawartość`→`content`, `źródło`→`source`, `doc_reg_data`→`doc_reg_date`; `LLMEVALTP` desc `llm.ops.ocena.*` → `llm.ops.eval.*` (35 dòng); `DATAREG` desc `zestaw danych.etykieta.*` → `dataset.label.*`; `SGMT_THRHOLD` `Set_Pixel_Liczba` → `Set_Pixel_Count`; `CLSPRTKEY/ENV_ENDPOINT_SYSAUTH_INFER` → giữ nguyên key như quy tắc ban đầu.
- Rác `Tłumaczenie` ở desc: `EVAL02/ZZ`, `MODELREG/TRAIN`, `MODELREG/UNITMODEL` → dịch thật.
- Sai nghĩa: `PLATTY/INF` (`추론` = wnioskowanie) bị dịch `Wdrożenie`; `ANLYPROC/04` (`개발` = rozwój) bị dịch `Deweloperskie`; `DLPNODETP/INF` `Operation` → `Usługa`.
- Thống nhất glossary: Service Gateway → `Brama usług`; Batch → `zadanie wsadowe` (`Partia` là "lô hàng", sai ngữ cảnh); Fine-tuning → `Dostrajanie`; `Fail` (kết quả) → `Niepowodzenie`, `Error` → `Błąd`.
- Tên role/product giữ tiếng Anh: `Super User`, `Admin User`, `General User`, `AI Service`, `User Image`, `Apps`, `Collection`, `Validation Loss` (đi cùng `Train Loss`).
- `NODESTAT/ZZ` (`ko` = `test`) là rác nguồn → bỏ qua.

## Bảng đối chiếu (chỉ các dòng thay đổi)

| CODE_TYPE | CODE_ID | ko | en | pl hiện tại | **pl mới** | desc_pl hiện tại | **desc_pl mới** |
|---|---|---|---|---|---|---|---|
| `ANLYENVREQ` | `ZZ` | 분석환경생성요청상태 | Analysis Environment Request Status | Analiza Środowisko Żądanie Status | **Status żądania środowiska analitycznego** | Analiza Środowisko Żądanie Status | **Status żądania środowiska analitycznego** |
| `ANLYENVSTAT` | `ZZ` | 분석환경생성상태 | Analysis Environment K8s Status | Analiza Środowisko K8s Status | **Status K8s środowiska analitycznego** | Analiza Środowisko K8s Status | **Status K8s środowiska analitycznego** |
| `ANLYENVSTAT` | `TERMINATE` | 처리중 | Terminate | Zakończ | **Kończenie** | – | (giữ) |
| `ANLYPROC` | `04` | 개발 | Development | Deweloperskie | **Rozwój** | System Deweloperskie | **Rozwój systemu** |
| `ANLYPROC` | `22` | 데이터 수집/연동 | Data Prep | Dane Prep | **Przygotowanie danych** | Dane Kolekcja/Preparation | **Zbieranie/przygotowanie danych** |
| `APRVREQSTAT` | `ZZ` | 승인요청상태코드 | Approval status code | Zatwierdzenie status kod | **Kod statusu żądania zatwierdzenia** | – | (giữ) |
| `APRVTARGET` | `ZZ` | 승인대상구분 | Approval target | Zatwierdzenie target | **Obiekt zatwierdzenia** | – | (giữ) |
| `APRVTARGET` | `IF` | 추론환경 | Inference environment | Wnioskowanie środowisko | **Środowisko wnioskowania** | – | (giữ) |
| `APRVTARGET` | `IW` | 추론스케줄링 | Inference Scheduling | Wnioskowanie Scheduling | **Harmonogramowanie wnioskowania** | – | (giữ) |
| `APRVTASK` | `ZZ` | 승인업무상세 | Approval operation detail | Zatwierdzenie operation szczegóły | **Szczegóły operacji zatwierdzenia** | – | (giữ) |
| `APRVTASK` | `03` | 엔드포인트변경 | Change Endpoint | Zmiana Endpoint | **Zmiana endpointu** | – | (giữ) |
| `APRVTASK` | `07` | 서비스전환 | Change Service | Zmiana Usługa | **Zmiana usługi** | – | (giữ) |
| `APRVTASK` | `14` | 배포 취소 | Cancel Deploy | Anuluj Wdróż | **Anuluj wdrożenie** | – | (giữ) |
| `APRVUSEYN` | `Y` | 사용 | Use | Użycie | **Używane** | Used | **Używane** |
| `AUTHLV` | `ZZ` | 사용자 권한 등급 | User permission level | Użytkownik uprawnienie level | **Poziom uprawnień użytkownika** | Użytkownik uprawnienie level, application / rejestracja akcja uprawnienie | **Poziom uprawnień użytkownika; uprawnienia do akcji wnioskowania/rejestracji** |
| `BATCHSTAT` | `ZZ` | 배치상태 | Deployment status | Wdrożenie status | **Status zadania wsadowego** | – | (giữ) |
| `BATCHSTAT` | `FAIL` | 실패 | Failed | FAIL | **Niepowodzenie** | – | (giữ) |
| `BLUR_IMG_VAL` | `ZZ` | 블러 이미지 옵션 | Blur image value | Blur obraz wartość | **Opcje rozmytych obrazów** | Blur obraz wartość | **Opcje rozmytych obrazów** |
| `BUSINESSTY` | `PRJ` | 분석과제 | Analysis Tasks | Analiza Tasks | **Projekty analityczne** | – | (giữ) |
| `CATEGORY` | `INFERENCE` | 아티팩트 서빙 | Artifact Serving | Artefakt Serving | **Serving artefaktów** | Artefakt Serving | **Serving artefaktów** |
| `CATEGORY` | `ATFT` | 아티팩트 배포관리 | Artifact Deployment | Artefakt Wdrożenie | **Wdrażanie artefaktów** | Artefakt Wdrożenie | **Wdrażanie artefaktów** |
| `CLSPRTKEY` | `ENV_ENDPOINT_SYSAUTH_INFER` | ENV_ENDPOINT_SYSAUTH_INFER | Inference endpoint system authentication enabled | Uwierzytelnianie systemowe punktu końcowego inferencji włączone | **ENV_ENDPOINT_SYSAUTH_INFER** | – | (giữ) |
| `COMP` | `ZZ` | 회사코드 | Company code | Company kod | **Kod firmy** | Company informacje identification kod such as company, klient company | **Kod identyfikujący firmę, np. firmę macierzystą lub klienta** |
| `CONFIGKEY` | `approval.yn` | 승인 사용 여부 | Use approval | Użycie zatwierdzenie | **Używaj zatwierdzania** | Użycie zatwierdzenie | **Używaj zatwierdzania** |
| `CONFIGKEY` | `artifact.download.max.scan.duration.ms` | 아티팩트 다운로드 시작 전 파일 스캔에 허용되는 최대 시간(밀리초) | Maximum file scan duration before artifact download starts (milliseconds) | Maksymalna plik scan duration before artefakt pobierz starts (milliseconds) | **Maksymalny czas skanowania plików przed rozpoczęciem pobierania artefaktu (ms)** | – | (giữ) |
| `CONFIGKEY` | `connection.connect.timeout` | 연결 최대 시간(초) | Connection timeout (seconds) | Połączenie limit czasu (seconds) | **Limit czasu połączenia (s)** | Połączenie limit czasu (seconds) | **Limit czasu połączenia (s)** |
| `CONFIGKEY` | `connection.keep.alive.duration` | 유휴 커넥션 유지 시간(초) | Connection keep-alive duration (seconds) | Połączenie keep-alive duration (seconds) | **Czas utrzymania bezczynnego połączenia (s)** | Połączenie keep-alive duration (seconds) | **Czas utrzymania bezczynnego połączenia (s)** |
| `CONFIGKEY` | `connection.pool.max.idle` | 최대 유휴 커넥션 수 | Maximum idle connections | Maksymalna idle connections | **Maksymalna liczba bezczynnych połączeń** | Maksymalna idle connections | **Maksymalna liczba bezczynnych połączeń** |
| `CONFIGKEY` | `connection.read.timeout` | 응답 대기 시간(초) | Read timeout (seconds) | Odczyt limit czasu (seconds) | **Limit czasu odczytu (s)** | Odczyt limit czasu (seconds) | **Limit czasu odczytu (s)** |
| `CONFIGKEY` | `connection.write.timeout` | 요청 전송 시간(초) | Write timeout (seconds) | Write limit czasu (seconds) | **Limit czasu zapisu (s)** | Write limit czasu (seconds) | **Limit czasu zapisu (s)** |
| `CONFIGKEY` | `dataset.snapshot.req.yn` | Dataset 스냅샷 필수여부 | Dataset Snapshot Required | Zestaw danych Snapshot Required | **Wymagany snapshot zbioru danych** | – | (giữ) |
| `CONFIGKEY` | `email.from.address` | 메일 발신자 주소 | Sender email address | Poczta Sender Adres | **Adres e-mail nadawcy** | – | (giữ) |
| `CONFIGKEY` | `file.upload.yn` | 파일 업로드 허용 여부 | File upload enable YN | Plik prześlij włącz YN | **Zezwalaj na przesyłanie plików** | – | (giữ) |
| `CONFIGKEY` | `image.save.call.timeout` | 이미지 저장 요청 전체 최대 시간(분) | Image save request call timeout (minutes) | Obraz zapisz żądanie wywołanie limit czasu (minutes) | **Maksymalny łączny czas żądania zapisu obrazu (min)** | – | (giữ) |
| `CONFIGKEY` | `image.save.connect.timeout` | 이미지 저장 요청 연결 최대 시간(분) | Image save request connect timeout (minutes) | Obraz zapisz żądanie connect limit czasu (minutes) | **Limit czasu połączenia żądania zapisu obrazu (min)** | – | (giữ) |
| `CONFIGKEY` | `image.save.read.timeout` | 이미지 저장 요청 응답 대기 시간(분) | Image save request read timeout (minutes) | Obraz zapisz żądanie odczyt limit czasu (minutes) | **Limit czasu oczekiwania na odpowiedź żądania zapisu obrazu (min)** | – | (giữ) |
| `CONFIGKEY` | `image.save.write.timeout` | 이미지 저장 요청 전송 시간(분) | Image save request write timeout (minutes) | Obraz zapisz żądanie write limit czasu (minutes) | **Limit czasu wysyłania żądania zapisu obrazu (min)** | – | (giữ) |
| `CONFIGKEY` | `jobpipe.maxNumDigit` | Jobpipeline 최대 자리수 | Job pipeline max digits | Zadanie pipeline maks. digits | **Maksymalna liczba cyfr Job pipeline** | Zadanie pipeline maks. digits | **Maksymalna liczba cyfr Job pipeline** |
| `CONFIGKEY` | `keycloak.clientAuth.useYn` | 클라이언트 인증 사용 여부 | Client Authentication Enabled | Klient Uwierzytelnianie Włączone | **Uwierzytelnianie klienta włączone** | – | (giữ) |
| `CONFIGKEY` | `keycloak.federated.providerId` | Keycloak IDP 기본 설정 | Keycloak IDP default setting | Keycloak IDP default ustawienie | **Domyślne ustawienie IDP Keycloak** | Keycloak IDP default ustawienie | **Domyślne ustawienie IDP Keycloak** |
| `CONFIGKEY` | `keycloak.syncUser.default.billDeptCd` | Keycloak 사용자 청구부서(공통코드) 기본 설정 | Keycloak user billing department default (common code) | Keycloak użytkownik rozliczenia department default (wspólne kod) | **Domyślny dział rozliczeniowy użytkownika Keycloak (kod wspólny)** | Keycloak użytkownik rozliczenia department default (wspólne kod) | **Domyślny dział rozliczeniowy użytkownika Keycloak (kod wspólny)** |
| `CONFIGKEY` | `keycloak.syncUser.default.countryCd` | Keycloak 사용자 국가(공통코드) 기본 설정 | Keycloak user country default (common code) | Keycloak użytkownik country default (wspólne kod) | **Domyślny kraj użytkownika Keycloak (kod wspólny)** | Keycloak użytkownik country default (wspólne kod) | **Domyślny kraj użytkownika Keycloak (kod wspólny)** |
| `CONFIGKEY` | `keycloak.syncUser.default.locale` | Keycloak 사용자 언어 기본 설정 | Keycloak user language default | Keycloak użytkownik language default | **Domyślny język użytkownika Keycloak** | Keycloak użytkownik language default | **Domyślny język użytkownika Keycloak** |
| `CONFIGKEY` | `keycloak.syncUser.default.timeZone` | Keycloak 사용자 타임존(공통코드) 기본 설정 | Keycloak user timezone default (common code) | Keycloak użytkownik timezone default (wspólne kod) | **Domyślna strefa czasowa użytkownika Keycloak (kod wspólny)** | Keycloak użytkownik timezone default (wspólne kod) | **Domyślna strefa czasowa użytkownika Keycloak (kod wspólny)** |
| `CONFIGKEY` | `keycloak.syncUser.default.userAuthCd` | Keycloak 사용자 권한등급(공통코드) 기본 설정 | Keycloak user authorization level default (common code) | Keycloak użytkownik authorization level default (wspólne kod) | **Domyślny poziom uprawnień użytkownika Keycloak (kod wspólny)** | Keycloak użytkownik authorization level default (wspólne kod) | **Domyślny poziom uprawnień użytkownika Keycloak (kod wspólny)** |
| `CONFIGKEY` | `keycloak.syncUser.default.userCompCd` | Keycloak 사용자 소속회사(공통코드) 기본 설정 | Keycloak user company default (common code) | Keycloak użytkownik company default (wspólne kod) | **Domyślna firma użytkownika Keycloak (kod wspólny)** | Keycloak użytkownik company default (wspólne kod) | **Domyślna firma użytkownika Keycloak (kod wspólny)** |
| `CONFIGKEY` | `keycloak.syncUser.default.userDeptNm` | Keycloak 사용자 부서 기본 설정 | Keycloak user department default | Keycloak użytkownik department default | **Domyślny dział użytkownika Keycloak** | Keycloak użytkownik department default | **Domyślny dział użytkownika Keycloak** |
| `CONFIGKEY` | `keycloak.syncUser.default.userPhone` | Keycloak 사용자 연락처 기본 설정 | Keycloak user phone default | Keycloak użytkownik phone default | **Domyślny numer telefonu użytkownika Keycloak** | Keycloak użytkownik phone default | **Domyślny numer telefonu użytkownika Keycloak** |
| `CONFIGKEY` | `keycloak.syncUser.pull.useYn` | Keycloak 사용자 동기화 여부(pull) | Keycloak user synchronization (pull) enabled | Keycloak użytkownik synchronization (pull) włączone | **Synchronizacja użytkowników Keycloak (pull) włączona** | Keycloak użytkownik synchronization (pull) włączone | **Synchronizacja użytkowników Keycloak (pull) włączona** |
| `CONFIGKEY` | `linklogin.use.default` | SLO(link-login) 사용 여부 | Use default SLO(link-login) | Użycie default SLO(link-login) | **Używaj domyślnego SLO (link-login)** | – | (giữ) |
| `CONFIGKEY` | `login.multilogin.prevent` | 중복로그인 방지 여부 | Prevent duplicate login | Prevent duplikat login | **Zapobiegaj wielokrotnemu logowaniu** | Prevent duplikat login | **Zapobiegaj wielokrotnemu logowaniu** |
| `CONFIGKEY` | `loginpage.use.default` | 기본 로그인 페이지 사용 여부 | Use default login page | Użycie default login page | **Używaj domyślnej strony logowania** | – | (giữ) |
| `CONFIGKEY` | `logo.logoVersion` | 로고 버전 표시여부(Y/N) | Display Logo Version(Y/N) | Wyświetl Logo Wersja(Y/N) | **Wyświetlanie wersji logo (Y/N)** | – | (giữ) |
| `CONFIGKEY` | `mail` | 메일 발송 기능 사용 | Enable Mail Sending | Włącz Poczta Sending | **Włącz wysyłanie poczty** | Włącz wysyłanie poczty funkcja | **Włącz funkcję wysyłania poczty** |
| `CONFIGKEY` | `mail.authentication.id` | 메일 인증 아이디 | Mail Authentication ID | Poczta Uwierzytelnianie ID | **Identyfikator uwierzytelniania poczty** | – | (giữ) |
| `CONFIGKEY` | `mail.authentication.password` | 메일 인증 비밀번호 | Mail Authentication Password | Poczta Uwierzytelnianie Hasło | **Hasło uwierzytelniania poczty** | – | (giữ) |
| `CONFIGKEY` | `notice.data.share.yn` | 공지사항 데이터 공유 여부 | Enable notice data sharing | Włącz powiadomienie dane sharing | **Włącz udostępnianie danych ogłoszeń** | Włącz powiadomienie dane sharing | **Włącz udostępnianie danych ogłoszeń** |
| `CONFIGKEY` | `notify.data.share.yn` | 알림 데이터 공유 | Enable notification data sharing | Włącz notification dane sharing | **Włącz udostępnianie danych powiadomień** | Włącz notification dane sharing | **Włącz udostępnianie danych powiadomień** |
| `CONFIGKEY` | `portal.use.v2event` | V2 운영이벤트 조회 여부 | Use V2 Operational Event | Użycie V2 Operational Zdarzenie | **Używaj zdarzeń operacyjnych V2** | – | (giữ) |
| `CONFIGKEY` | `quartz.job.create.enable.yn` | Quartz Job 등록 활성화 여부(Y/N) | Enable Quartz Job creation (Y/N) | Włącz Quartz Zadanie creation (Y/N) | **Włącz tworzenie Quartz Job (Y/N)** | Włącz Quartz Zadanie creation (Y/N) | **Włącz tworzenie Quartz Job (Y/N)** |
| `CONFIGKEY` | `quartz.job.package` | Quartz Job 패키지 경로 | Quartz Job package path | Quartz Zadanie package ścieżka | **Ścieżka pakietu Quartz Job** | Quartz Zadanie package ścieżka | **Ścieżka pakietu Quartz Job** |
| `CONFIGKEY` | `refiner.model.file.extension.whitelist` | Refiner 모델 파일 확장자 허용 목록 | Refiner  Model File Extension Whitelist | Refiner  Model Plik Extension Whitelist | **Lista dozwolonych rozszerzeń plików modelu Refiner** | – | (giữ) |
| `CONFIGKEY` | `theme.darkhole.yn` | 다크홀 테마 적용 | Apply darkhole theme | Zastosuj darkhole theme | **Zastosuj motyw darkhole** | Zastosuj darkhole theme | **Zastosuj motyw darkhole** |
| `CONFIGKEY` | `theme.orbitblue.yn` | 오르빗블루 테마 적용 | Apply orbitblue theme | Zastosuj orbitblue theme | **Zastosuj motyw orbitblue** | Zastosuj orbitblue theme | **Zastosuj motyw orbitblue** |
| `CONFIGKEY` | `user.loginId.yn` | 로그인 ID 사용 여부 | Login ID Enabled | Login ID Włączone | **Identyfikator logowania włączony** | – | (giữ) |
| `CONFIGKEY` | `kl.category.level` | Knowledge Lake 분류체계 최대 레벨 (초기 설정 후 변경 불가) | Knowledge Lake classification hierarchy maximum level (cannot be changed after initial setup) | Knowledge Lake klasyfikacja hierarchy maksymalna level (nie może być zmieniono after initial setup) | **Maksymalny poziom hierarchii klasyfikacji Knowledge Lake (nie można zmienić po początkowej konfiguracji)** | KL kategoria ścieżka maks. level | **Maksymalny poziom ścieżki kategorii KL** |
| `CONFIGKEY` | `quartz.schedule.acquired.timeout` | Quartz Job 실행 예정 대기 허용 시간 | Quartz Job maximum pending time before execution | Quartz Zadanie maksymalna oczekuje czas before wykonanie | **Maksymalny czas oczekiwania Quartz Job na wykonanie** | – | (giữ) |
| `CONFIGKEY` | `quartz.schedule.heartbeat.timeout` | Quartz Job Heartbeat 최대 허용 간격 | Quartz Job maximum allowed heartbeat interval | Quartz Zadanie maksymalna allowed heartbeat interwał | **Maksymalny dopuszczalny odstęp heartbeat Quartz Job** | – | (giữ) |
| `CONFIGKEY` | `training.reserve.period.maximum.limit` | 학습스케줄 예약 가능 기간 제한 (일) | Training reservation period limit (days) | Trenowanie rezerwacja period limit (days) | **Limit okresu rezerwacji harmonogramu trenowania (dni)** | – | (giữ) |
| `CONTPLATTY` | `BDP` | 빅데이터 분석 플랫폼 | Bigdata analysis platform | Bigdata analiza platform | **Platforma analizy Big Data** | Bigdata analiza platform | **Platforma analizy Big Data** |
| `CONTPLATTY` | `ZZ` | 계약서비스유형 | Contract Service type | Contract Usługa typ | **Typ usługi kontraktowej** | AI/Big dane/Analiza usługa | **Usługa AI / Big Data / analizy** |
| `CONTPLATTY` | `AIP` | AI 분석 플랫폼 | AI analysis platform | AI analiza platform | **Platforma analizy AI** | AI analiza platform | **Platforma analizy AI** |
| `CONTPLATTY` | `BAS` | 분석서비스 | Analysis service | Analiza usługa | **Usługa analizy** | Analiza usługa | **Usługa analizy** |
| `COPYSTAT` | `ZZ` | 복사상태코드 | Copy Status | Kopiuj Status | **Status kopiowania** | Kopiuj Status | **Status kopiowania** |
| `DATACLSF` | `ZZ` | M_데이터분류 | Data Classification | Dane Klasyfikacja | **M_Klasyfikacja danych** | Dane Klasyfikacja | **Klasyfikacja danych** |
| `DATACLSF` | `98` | 이미지 (라벨링) | Image (Labeling) | Obraz (Labeling) | **Obraz (etykietowanie)** | – | (giữ) |
| `DATACLSF` | `96` | 이미지(캡션) | Image (Caption) | Obraz (Caption) | **Obraz (podpis)** | Obraz (Caption) | **Obraz (podpis)** |
| `DATACOLVALID` | `ZZ` | 데이터셋 컬럼 유효성 검증 유형 | Dataset Column Validation Type | Zestaw danych Column Walidacja Typ | **Typ walidacji kolumn zbioru danych** | Zestaw danych Column Walidacja Typ | **Typ walidacji kolumn zbioru danych** |
| `DATACOLVALID` | `DATAVALID01` | Scorer 데이터셋 유효성 검증 | Scorer Dataset Validation | Scorer Zestaw danych Walidacja | **Walidacja zbioru danych Scorer** | Scorer Zestaw danych Walidacja | **Walidacja zbioru danych Scorer** |
| `DATAMETA` | `ZZ` | 데이터셋메타정보 | DataSet Meta Data | zestaw danych Meta Dane | **Metadane zbioru danych** | zestaw danych Meta Dane | **Metadane zbioru danych** |
| `DATAMETATP` | `ZZ` | 데이터셋메타정보유형 | DataSet Meta Data Type | zestaw danych Meta Dane Typ | **Typ metadanych zbioru danych** | zestaw danych Meta Dane Typ | **Typ metadanych zbioru danych** |
| `DATAMETATP` | `DATAMETATP03` | 모델유형 | Model Type | Model Typ | **Typ modelu** | Model Typ | **Typ modelu** |
| `DATAREG` | `LOCAL` | 로컬데이터 업로드 | Upload local data | Prześlij local dane | **Przesyłanie danych lokalnych** | zestaw danych.etykieta.localData | **dataset.label.localData** _(= en)_ |
| `DATAREG` | `NAS` | 분석환경 내 데이터 복사 | Copy data from Analysis Environment | Kopiuj dane z Analiza Środowisko | **Kopiowanie danych ze środowiska analitycznego** | zestaw danych.etykieta.analysisEnvironment | **dataset.label.analysisEnvironment** _(= en)_ |
| `DATAREG` | `JOB` | Job 실행결과 데이터 복사 | Copy data from Job Result | Kopiuj dane z Zadanie Wynik | **Kopiowanie danych z wyniku zadania** | zestaw danych.etykieta.learningEnvironment | **dataset.label.learningEnvironment** _(= en)_ |
| `DATAREG` | `PAXATA` | PAXATA 파일 | Paxata Files | Paxata Pliki | **Pliki Paxata** | Wybierz paxata pliki | **Wybierz pliki Paxata** |
| `DATAREG` | `EXTNAS` | 외부저장소 데이터 복사 | Copy data from External NAS | Kopiuj dane z Zewnętrzne NAS | **Kopiowanie danych z zewnętrznego NAS** | – | (giữ) |
| `DATASTATUS` | `01` | 폴더생성실패 | Failed(Folder Creation) | Błąd(Folder Creation) | **Błąd (tworzenie folderu)** | Błąd(Folder Creation) | **Błąd (tworzenie folderu)** |
| `DATASTATUS` | `02` | 파일업로드실패 | Failed(File Upload) | Błąd(Plik Prześlij) | **Błąd (przesyłanie pliku)** | Błąd(Plik Prześlij) | **Błąd (przesyłanie pliku)** |
| `DATASTATUS` | `03` | K8s생성연동실패 | Failed(K8s Creation Interface) | Błąd(K8s Creation Interface) | **Błąd (integracja tworzenia K8s)** | Błąd(K8s Creation Interface) | **Błąd (integracja tworzenia K8s)** |
| `DATASTATUS` | `05` | K8s삭제연동실패 | Failed(K8s Deletion Interface) | Błąd(K8s Usuwanie Interface) | **Błąd (integracja usuwania K8s)** | Błąd(K8s Usuwanie Interface) | **Błąd (integracja usuwania K8s)** |
| `DATASTATUS` | `07` | 생성중 | processing | przetwarzanie | **Tworzenie** | przetwarzanie | **Tworzenie** |
| `DATASTATUS` | `11` | 파일업로드중 | Processing(File Upload) | Przetwarzanie(Plik Prześlij) | **Przetwarzanie (przesyłanie pliku)** | Przetwarzanie(Plik Prześlij) | **Przetwarzanie (przesyłanie pliku)** |
| `DATASYNTHTP` | `ZZ` | 데이터셋 합성 유형 | Dataset Synthesis Type | Zestaw danych Synthesis Typ | **Typ syntezy zbioru danych** | Zestaw danych Synthesis Typ | **Typ syntezy zbioru danych** |
| `DATASYTHSTAT` | `ZZ` | 데이터셋 합성 상태 | Dataset Synthesis Status | Zestaw danych Synthesis Status | **Status syntezy zbioru danych** | Zestaw danych Synthesis Status | **Status syntezy zbioru danych** |
| `DATASYTHSTEP` | `ZZ` | 데이터셋 합성 실행 단계 | Dataset Synthesis Step | Zestaw danych Synthesis Step | **Etap syntezy zbioru danych** | Zestaw danych Synthesis Step | **Etap syntezy zbioru danych** |
| `DATASYTHSTEP` | `DATASYTHSTEP01` | Parsing | Parsed | Parsed | **Sparsowano** | Parsed | **Sparsowano** |
| `DATASYTHSTEP` | `DATASYTHSTEP04` | 질문 생성 | Instruction Generated | Instrukcja Generated | **Wygenerowano instrukcje** | Instrukcja Generated | **Wygenerowano instrukcje** |
| `DATASYTHSTEP` | `DATASYTHSTEP05` | 질문 필터링 | Instruction Filtered | Instrukcja Filtered | **Przefiltrowano instrukcje** | Instrukcja Filtered | **Przefiltrowano instrukcje** |
| `DATASYTHSTEP` | `DATASYTHSTEP06` | 답변 생성 | Output Generated | Wyjście Generated | **Wygenerowano odpowiedzi** | Wyjście Generated | **Wygenerowano odpowiedzi** |
| `DBCLSTYPE` | `ZZ` | DB클러스터 유형 | DB Cluster Type | DB Cluster Typ | **Typ klastra DB** | DB Cluster Typ | **Typ klastra DB** |
| `DEPLOY_MODEL` | `ZZ` | 비전 배포 모델 유형 | Vision Deploy Model Type | Vision Wdróż Model Typ | **Typ modelu wdrożenia wizyjnego** | Vision Wdróż Model Typ | **Typ modelu wdrożenia wizyjnego** |
| `DEVENVTP` | `ZZ` | 개발환경 유형 | Development Environment Type | Deweloperskie Środowisko Typ | **Typ środowiska deweloperskiego** | Deweloperskie Środowisko Typ | **Typ środowiska deweloperskiego** |
| `DLFRAMEWK` | `ZZ` | 비전 학습 딥러닝 프레임워크 | Vision training framework | Vision trenowanie framework | **Framework trenowania wizyjnego** | Vision trenowanie framework | **Framework trenowania wizyjnego** |
| `DLPDPLYREQ` | `COPY_REQUEST` | 복사요청 | Copy Request | Kopiuj Żądanie | **Żądanie kopiowania** | – | (giữ) |
| `DLPDPLYREQ` | `COPY_SUCCESS` | 복사요청[성공] | Copy Request[Success] | Kopiuj Żądanie[Sukces] | **Żądanie kopiowania [sukces]** | – | (giữ) |
| `DLPDPLYREQ` | `COPY_FAILED` | 복사요청[실패] | Copy Request[Fail] | Kopiuj Żądanie[Błąd] | **Żądanie kopiowania [błąd]** | – | (giữ) |
| `DLPDPLYSTTS` | `TERMINATE` | 처리중 | Terminate | Zakończ | **Kończenie** | Zakończ | **Kończenie** |
| `DLPJOB` | `USER` | 사용자정의 | User defined | Użytkownik defined | **Zdefiniowane przez użytkownika** | Użytkownik defined | **Zdefiniowane przez użytkownika** |
| `DLPJOB` | `HVD_LEA` | Horovod-학습&검증 | Horovod-Training/Validation | Horovod-Training/Walidacja | **Horovod – trenowanie/walidacja** | Horovod-Training/Walidacja | **Horovod – trenowanie/walidacja** |
| `DLPJOB` | `HVD_VER` | Horovod-학습&검증&평가 | Horovod-Training/Validation/Evaluation | Horovod-Training/Walidacja/Ocena | **Horovod – trenowanie/walidacja/ocena** | Horovod-Training/Walidacja/Ocena | **Horovod – trenowanie/walidacja/ocena** |
| `DLPJOBSTAS` | `01` | 폴더생성실패 | Failed(Folder Creation) | Błąd(Folder Creation) | **Błąd (tworzenie folderu)** | Błąd(Folder Creation) | **Błąd (tworzenie folderu)** |
| `DLPJOBSTAS` | `02` | param 생성실패 | Failed(Param Creation) | Błąd(Param Creation) | **Błąd (tworzenie param)** | Błąd(Param Creation) | **Błąd (tworzenie param)** |
| `DLPJOBSTAS` | `03` | 요청실패 | Failed(Request) | Błąd(Żądanie) | **Błąd (żądanie)** | Błąd(Żądanie) | **Błąd (żądanie)** |
| `DLPJOBSTAS` | `13` | 실행실패 | Failed(Execution) | Błąd(Wykonanie) | **Błąd (wykonanie)** | Błąd(Wykonanie) | **Błąd (wykonanie)** |
| `DLPJOBSTAS` | `99` | 서버오류 | Server error | Server błąd | **Błąd serwera** | Server błąd | **Błąd serwera** |
| `DLPNODETP` | `PROJECT-DEV` | 프로젝트-개발환경 | Project Development | Projekt Deweloperskie | **Projekt – środowisko deweloperskie** | Projekt Deweloperskie | **Projekt – środowisko deweloperskie** |
| `DLPNODETP` | `PROJECT-INF` | 프로젝트-서비스 | Project Service | Projekt Usługa | **Projekt – usługa** | Projekt Usługa | **Projekt – usługa** |
| `DLPNODETP` | `PROJECT-TRAIN` | 프로젝트-학습 | Project Training | Projekt Trenowanie | **Projekt – trenowanie** | Projekt Trenowanie | **Projekt – trenowanie** |
| `DLPNODETP` | `DEV` | 개발환경 | Development | Deweloperskie | **Środowisko deweloperskie** | Deweloperskie | **Środowisko deweloperskie** |
| `DLPNODETP` | `INF` | 서비스 | Service | Operation | **Usługa** | Operation | **Usługa** |
| `DLPPRJSTTS` | `ZZ` | M_분석과제상태 | Project Status | Projekt Status | **M_Status projektu** | – | (giữ) |
| `DLPPRJSTTS` | `DIRCRE` | 폴더생성실패 | Failed to create directory | Nie udało się utwórz katalog | **Błąd tworzenia katalogu** | – | (giữ) |
| `DLPPRJSTTS` | `ANLYENVDEL` | 분석환경삭제실패 | Failed to delete AnlyEnv | Nie udało się usuń AnlyEnv | **Błąd usuwania środowiska analitycznego** | – | (giữ) |
| `DLPPRJSTTS` | `DIRDEL` | 폴더삭제실패 | Failed to delete directory | Nie udało się usuń katalog | **Błąd usuwania katalogu** | – | (giữ) |
| `DPLY01` | `ZZ` | 모델 배포방식 | Model Deployment Method | Model Wdrożenie Method | **Metoda wdrożenia modelu** | Model Wdrożenie Method | **Metoda wdrożenia modelu** |
| `DTSYNTHMETRC` | `ZZ` | 데이터셋 합성 메트릭 | Dataset Synthesis Metric | Zestaw danych Synthesis Metryka | **Metryka syntezy zbioru danych** | Zestaw danych Synthesis Metryka | **Metryka syntezy zbioru danych** |
| `DTSYNTHMODE` | `ZZ` | 데이터셋 합성 모드 | Dataset Synthesis Mode | Zestaw danych Synthesis Mode | **Tryb syntezy zbioru danych** | Zestaw danych Synthesis Mode | **Tryb syntezy zbioru danych** |
| `ENV` | `DEV` | 개발환경 | Development | Deweloperskie | **Środowisko deweloperskie** | Deweloperskie | **Środowisko deweloperskie** |
| `ERRTRAIN` | `ZZ` | 비전학습오류코드 | Vision Trai error code | Vision Trai błąd kod | **Kod błędu trenowania wizyjnego** | Vision Trai błąd kod | **Kod błędu trenowania wizyjnego** |
| `ERRTRAIN` | `ERRTRAIN003` | 이미지 불일치 | Image Discrepancy | Obraz Discrepancy | **Niezgodność obrazu** | Błąd During Learning | **Błąd podczas trenowania** |
| `ERRTRAIN` | `ERRTRAIN004` | 오류발생 | Error Occurred | Błąd Occurred | **Wystąpił błąd** | Błąd During Learning | **Błąd podczas trenowania** |
| `ERRTRAIN` | `ERRTRAIN005` | 학습서버 통신오류 | Learning Server Communication Error | Learning Server Communication Błąd | **Błąd komunikacji z serwerem trenowania** | Błąd During Learning | **Błąd podczas trenowania** |
| `ERRTRAIN` | `ERRTRAIN008` | 이미지 전처리 파일 오류 | Image Preprocess | Obraz Preprocess | **Błąd pliku przetwarzania wstępnego obrazu** | Błąd During Learning | **Błąd podczas trenowania** |
| `ERRTRAINREQ` | `ZZ` | 학습요청 오류코드 | Train Request error code | Train Żądanie błąd kod | **Kod błędu żądania trenowania** | Train Żądanie błąd kod | **Kod błędu żądania trenowania** |
| `ERRTRAINREQ` | `ERRREQ003` | 학습서버 통신오류 | Learning Server Communication Error | Learning Server Communication Błąd | **Błąd komunikacji z serwerem trenowania** | Learning Żądanie Błąd | **Błąd żądania trenowania** |
| `ERRTRAINREQ` | `ERRREQ005` | 모델파일 복사 실패 | Model File Copy Failed | Model Plik Kopiuj Błąd | **Błąd kopiowania pliku modelu** | Learning Żądanie Błąd | **Błąd żądania trenowania** |
| `ERRTRAINREQ` | `ERRREQ006` | 데이터 분배 또는 이미지 목록 파일생성 실패 | Train Image Allocation or List Creation Failed | Train Obraz Allocation lub Lista Creation Błąd | **Błąd podziału danych lub tworzenia listy obrazów** | Learning Żądanie Błąd | **Błąd żądania trenowania** |
| `ERRTRAINREQ` | `ERRREQ007` | 학습요청 json 파일 생성 실패 | Request json file Creating Failed | Żądanie json plik Creating Błąd | **Błąd tworzenia pliku json żądania** | Żądanie json plik Creating Błąd | **Błąd tworzenia pliku json żądania** |
| `ERRTRAINREQ` | `ERRREQ008` | MLDL 학습 등록 실패 | MLDL Train Creating Failed | MLDL Train Creating Błąd | **Błąd rejestracji trenowania MLDL** | MLDL Train Creating Błąd | **Błąd rejestracji trenowania MLDL** |
| `ERRTRAINREQ` | `ERRREQ009` | MLDL 학습 스케줄 등록 실패 | MLDL Train Schedule Creating Failed | MLDL Train Harmonogram Creating Błąd | **Błąd rejestracji harmonogramu trenowania MLDL** | MLDL Train Harmonogram Creating Błąd | **Błąd rejestracji harmonogramu trenowania MLDL** |
| `ERRTRAINREQ` | `ERRREQ010` | MLDL 분석과제 Quota 초과 | MLDL Project Quota exceeded | MLDL Projekt Quota exceeded | **Przekroczono quota projektu MLDL** | MLDL Projekt Quota exceeded | **Przekroczono quota projektu MLDL** |
| `EVAL01` | `ZZ` | 비전 평가상태코드 | Vision Evaluation status code | Vision Ocena status kod | **Kod statusu oceny wizyjnej** | Vision Ocena status kod | **Kod statusu oceny wizyjnej** |
| `EVAL01` | `EVAL01001` | 평가사전작업 | No Target | Preprocessing | **Przygotowanie oceny** | – | (giữ) |
| `EVAL01` | `EVAL01005` | 평가요청에러 | Request Failed | Żądanie Błąd | **Błąd żądania oceny** | – | (giữ) |
| `EVAL02` | `ZZ` | 비전 평가상태상세코드 | Evaluation Detail Status | Ocena Szczegóły Status | **Szczegółowy kod statusu oceny wizyjnej** | Tłumaczenie | **Szczegółowy kod statusu oceny wizyjnej** |
| `EVAL02` | `00` | 결과저장중 | Saving result | Saving wynik | **Zapisywanie wyniku** | Saving wynik | **Zapisywanie wyniku** |
| `EVAL02` | `01` | 파라미터오류 | Paramters error | Paramters błąd | **Błąd parametrów** | Paramters błąd | **Błąd parametrów** |
| `EVAL02` | `09` | 기타오류 | Unknown error | Unknown błąd | **Nieznany błąd** | Unknown błąd | **Nieznany błąd** |
| `EVALDIVCD` | `ZZ` | 평가구분코드 | Evaluation Classification Code | Ocena Klasyfikacja Kod | **Kod klasyfikacji oceny** | Ocena Klasyfikacja Kod | **Kod klasyfikacji oceny** |
| `EVALDIVCD` | `BENCHMARK` | Benchmark 평가 | Benchmark Evaluation | Benchmark Ocena | **Ocena Benchmark** | Benchmark Ocena | **Ocena Benchmark** |
| `EVALDIVCD` | `CUSTOM` | Custom 평가 | Custom Evaluation | Custom Ocena | **Ocena Custom** | Custom Ocena | **Ocena Custom** |
| `EVALDIVCD` | `AISERVICE` | AI Service 평가 | AI Service Evaluation | AI Usługa Ocena | **Ocena AI Service** | AI Usługa Ocena | **Ocena AI Service** |
| `EVALDIVCD` | `DATASET` | Dataset 평가 | Dataset Evaluation | Zestaw danych Ocena | **Ocena zbioru danych** | Zestaw danych Ocena | **Ocena zbioru danych** |
| `EVALLBCOL` | `ZZ` | 평가 리더보드 컬럼 | Evaluation Leaderboard Column | Ocena Leaderboard Column | **Kolumna tablicy wyników oceny** | Ocena Leaderboard Column | **Kolumna tablicy wyników oceny** |
| `EVALLBCOL` | `EVALLBCOL02` | 모델구분 | Model Type | Model Typ | **Typ modelu** | Model Typ | **Typ modelu** |
| `EVALLBCOL` | `EVALLBCOL04` | 모델크기 | Model Size | Model Rozmiar | **Rozmiar modelu** | Model Rozmiar | **Rozmiar modelu** |
| `EVALPRESET` | `ZZ` | 평가 Preset | Evaluation Preset | Ocena Preset | **Preset oceny** | Ocena Preset | **Preset oceny** |
| `EVALTARGETTP` | `EVALTARGETTP01` | LLM 평가 | LLM Evaluation | LLM Ocena | **Ocena LLM** | LLM Ocena | **Ocena LLM** |
| `EVALTARGETTP` | `EVALTARGETTP02` | AI Service 평가 | AI Service Evaluation | AI Usługa Ocena | **Ocena AI Service** | AI Usługa Ocena | **Ocena AI Service** |
| `EVALTARGETTP` | `EVALTARGETTP03` | 데이터셋 평가 | Dataset Evaluation | Zestaw danych Ocena | **Ocena zbioru danych** | Zestaw danych Ocena | **Ocena zbioru danych** |
| `EVALTARGETTP` | `EVALTARGETTP04` | Embedding 평가 | Embedding Evaluation | Embedding Ocena | **Ocena Embedding** | Embedding Ocena | **Ocena Embedding** |
| `EVALTARGETTP` | `EVALTARGETTP05` | Reranker 평가 | Reranker Evaluation | Reranker Ocena | **Ocena Reranker** | Reranker Ocena | **Ocena Reranker** |
| `EVENT_ACTION` | `ZZ` | 운영이벤트기능구분 | Event Action | Zdarzenie Akcja | **Akcja zdarzenia** | Zdarzenie Akcja | **Akcja zdarzenia** |
| `EVENT_ACTION` | `NA` | 승인요청 | Approval Request | Zatwierdzenie Żądanie | **Żądanie zatwierdzenia** | Zatwierdzenie Żądanie | **Żądanie zatwierdzenia** |
| `EVENT_ACTION` | `AR` | 승인완료 | Approval Complete | Zatwierdzenie Zakończ | **Zatwierdzono** | Zatwierdzenie Zakończ | **Zatwierdzono** |
| `EVENT_ACTION` | `RR` | 승인반려 | Approval Rejected | Zatwierdzenie Odrzucono | **Odrzucono zatwierdzenie** | Zatwierdzenie Odrzucono | **Odrzucono zatwierdzenie** |
| `EVENT_ACTION` | `COLLECTION` | 수집 | Collection | Kolekcja | **Zbieranie** | Kolekcja | **Zbieranie** |
| `EVENT_ACTION` | `DEPLOY` | 배포 | 배포 | Deployed | **Wdrożenie** | Deployed | **Wdrożenie** |
| `EVENT_ACTION` | `SHARE` | 공유 | share | udostępnij | **Udostępnienie** | udostępnij | **Udostępnienie** |
| `EVENT_ACTION` | `PRODREADY` | 허브등록 | Hub Registration | Artefakt Wdrożenie | **Rejestracja w Hub** | Artefakt Wdrożenie | **Rejestracja w Hub** |
| `EVENT_ACTION` | `KEYREQ` | 키요청 | Key Request | Dane uwierzytelniające Uprawnienie Żądanie | **Żądanie klucza** | Dane uwierzytelniające Uprawnienie Żądanie | **Żądanie klucza** |
| `EVENT_ACTION` | `CHANGE` | 상태 변경 | Status Change | Status Zmiana | **Zmiana statusu** | Status Zmiana | **Zmiana statusu** |
| `EVENT_ACTION` | `KEYREG` | 키등록 | Key Registration | Dane uwierzytelniające Uprawnienie Rejestracja | **Rejestracja klucza** | Dane uwierzytelniające Uprawnienie Rejestracja | **Rejestracja klucza** |
| `EVENT_ACTION` | `CHECKFAIL` | 상태 조회 실패 | Status Check Failed | Status Check Błąd | **Błąd sprawdzania statusu** | Status Check Błąd | **Błąd sprawdzania statusu** |
| `EVENT_LEVEL` | `ZZ` | 운영이벤트레벨 | Event Level | Zdarzenie Level | **Poziom zdarzenia** | Zdarzenie Level | **Poziom zdarzenia** |
| `EVENT_LEVEL` | `INFO` | 정보 | Informative | Informacje | **Informacja** | Informacje | **Informacja** |
| `EVENT_SOURCE` | `ZZ` | 운영이벤트영역 | Event Source Type | Zdarzenie Źródło Typ | **Typ źródła zdarzenia** | Zdarzenie Źródło Typ | **Typ źródła zdarzenia** |
| `EVENT_SOURCE` | `ANLYENV` | 개발환경 | Development Environment | Deweloperskie Środowisko | **Środowisko deweloperskie** | Analiza Środowisko | **Środowisko analityczne** |
| `EVENT_SOURCE` | `DSUPLOADFILTER` | 데이터셋 업로드 | Dataset upload | Zestaw danych prześlij | **Przesyłanie zbioru danych** | – | (giữ) |
| `EVENT_SOURCE` | `DSEXTRACT` | 데이터셋 추출 | Dataset Extraction | Zestaw danych Extraction | **Wyodrębnianie zbioru danych** | – | (giữ) |
| `EVENT_SOURCE` | `IMAGE` | F/W이미지 | F/W Image | F/W Obraz | **Obraz F/W** | F/W Obraz | **Obraz F/W** |
| `EVENT_SOURCE` | `HUMANEVAL` | Human 평가 | Human Evaluation | Ludzka Ocena | **Ocena ludzka** | – | (giữ) |
| `EVENT_SOURCE` | `BATCH` | 배치 | Batch | Partia | **Zadanie wsadowe** | Partia | **Zadanie wsadowe** |
| `EVENT_SOURCE` | `INFERSCH` | 추론스케줄링 | Inference Scheduling | Wnioskowanie Scheduling | **Harmonogramowanie wnioskowania** | Wnioskowanie Scheduling | **Harmonogramowanie wnioskowania** |
| `EVENT_SOURCE` | `SERVING` | Operation - 운영 | Production Serving | Produkcyjne Serving | **Serving produkcyjny** | Wnioskowanie Serving | **Serving wnioskowania** |
| `EVENT_SOURCE` | `SERVICEGATEWAY` | 서비스 게이트웨이 | Service Gateway | Usługa Brama | **Brama usług** | Usługa Brama | **Brama usług** |
| `EVENT_TYPE` | `ZZ` | 운영이벤트유형 | Event Type | Zdarzenie Typ | **Typ zdarzenia** | Zdarzenie Typ | **Typ zdarzenia** |
| `EVENT_TYPE` | `API_CALL` | 내부API호출 | Internal API Call | Internal API Wywołanie | **Wywołanie wewnętrznego API** | Internal API Wywołanie | **Wywołanie wewnętrznego API** |
| `EVENT_TYPE` | `FAIL` | 실패 | Fail | Błąd | **Niepowodzenie** | Błąd | **Niepowodzenie** |
| `EVTPROSTTS` | `01` | 이벤트발생 | Event occurrence | Zdarzenie occurrence | **Wystąpienie zdarzenia** | Zdarzenie occurrence | **Wystąpienie zdarzenia** |
| `EVTPROSTTS` | `ZZ` | 이벤트처리상태 | Event processing status | Zdarzenie przetwarzanie status | **Status przetwarzania zdarzenia** | Zdarzenie przetwarzanie status | **Status przetwarzania zdarzenia** |
| `EVTPROSTTS` | `04` | 조치완료 | Action complete | Akcja zakończ | **Działanie zakończone** | Akcja zakończ | **Działanie zakończone** |
| `EXPRSVCTP` | `ZZ` | 체험서비스종류코드 | Experience service type code | Experience usługa typ kod | **Kod typu usługi demonstracyjnej** | Experience usługa typ kod | **Kod typu usługi demonstracyjnej** |
| `EXT_ACCESS_STATUS` | `ZZ` | 접속 카드 상태 | Access Status | Dostęp Status | **Status dostępu** | Dostęp Status | **Status dostępu** |
| `EXT_ACCESS_TYPE` | `ZZ` | 외부 접속 유형 | Access Type | Dostęp Typ | **Typ dostępu** | Dostęp Typ | **Typ dostępu** |
| `EXT_ACCESS_TYPE` | `EXTPORT` | 외부 포트 | External Port | Zewnętrzne Port | **Port zewnętrzny** | Zewnętrzne Port | **Port zewnętrzny** |
| `FAQTY` | `ZZ` | FAQ유형 | Faq type | Faq typ | **Typ FAQ** | AI/Big dane/Analiza usługa | **Usługa AI / Big Data / analizy** |
| `FAQTY` | `DATASET` | 데이터셋 | DataSet | zestaw danych | **Zbiór danych** | – | (giữ) |
| `FAQTY` | `ENV` | 분석환경 | Analysis env. | Analiza środowisko. | **Środowisko analityczne** | – | (giữ) |
| `FAQTY` | `PLATFORM` | 플랫폼생성 | Platform Create | Platform Utwórz | **Tworzenie platformy** | Platform Utwórz | **Tworzenie platformy** |
| `FTCTGR` | `SAFETY` | 유해정보 | Safety | Bezpieczeństwo | **Treści szkodliwe** | – | (giữ) |
| `FTCTGR` | `ZZ` | 필터 카테고리 | Filter Category | Filtr Kategoria | **Kategoria filtra** | – | (giữ) |
| `FTLLMASCOPE` | `ZZ` | 필터 LLM 적용 범위 | Filter LLM Application Scope | Filtr LLM Application Scope | **Zakres stosowania filtra LLM** | – | (giữ) |
| `FTMTYPE` | `ZZ` | 필터 방식 타입 | Filter Method Type | Filtr Method Typ | **Typ metody filtrowania** | – | (giữ) |
| `GEN_FLW_TYPE` | `ZZ` | AIService Flow 유형 | AIService Flow category | AIService Flow kategoria | **Kategoria AIService Flow** | AIService Flow kategoria | **Kategoria AIService Flow** |
| `GEN_FLW_TYPE` | `4` | 고객서비스 | Customer Service | Customer Usługa | **Obsługa klienta** | Customer Usługa | **Obsługa klienta** |
| `HTTP_ROUTE_TYPE` | `ZZ` | Route 유형 | Route Type | Route Typ | **Typ Route** | Route Typ | **Typ Route** |
| `HW_TYPE` | `ZZ` | 비전 추론 HW 유형 | Vision inference HW type | Vision wnioskowanie HW typ | **Typ sprzętu wnioskowania wizyjnego** | Vision wnioskowanie HW typ | **Typ sprzętu wnioskowania wizyjnego** |
| `IMG01` | `ZZ` | 이미지 유형 | Image type | Obraz typ | **Typ obrazu** | Obraz typ | **Typ obrazu** |
| `IMGGRP_CONFM` | `ZZ` | Detection 이미지 그룹 확정 시 Validation 여부 | Detection Validation Y/N | Detection Walidacja Y/N | **Walidacja przy zatwierdzaniu grupy obrazów Detection** | Detection Walidacja Y/N | **Walidacja przy zatwierdzaniu grupy obrazów Detection** |
| `IMGMAPINFO` | `ZZ` | F/W이미지매핑정보 | F/W Image Mapping Info | F/W Obraz Mapowanie Info | **Mapowanie obrazów F/W** | F/W Obraz Mapowanie Info | **Mapowanie obrazów F/W** |
| `IMGMAPINFO` | `AGENT_DEFAULT` | Agent 평가 기본 | Agent Eval Default | Agent Ocena Default | **Domyślny – ocena Agent** | Agent Ocena Default | **Domyślny – ocena Agent** |
| `IMGMAPINFO` | `SECURE_DEFAULT` | 보안 기본 | Secure Eval Default | Secure Ocena Default | **Domyślny – ocena bezpieczeństwa** | Secure Ocena Default | **Domyślny – ocena bezpieczeństwa** |
| `IMGSLCTTP` | `ZZ` | 비전 학습 이미지 선택 방법 | Vision Image select type | Vision Obraz wybierz typ | **Sposób wyboru obrazów do trenowania wizyjnego** | Vision Obraz wybierz typ | **Sposób wyboru obrazów do trenowania wizyjnego** |
| `IMGSLCTTP` | `MANUAL` | 학습/검증/평가 이미지 각각 선택 | Select each Training/verification/evaluation image | Wybierz each Trenowanie/verification/ocena obraz | **Wybór osobno obrazów do trenowania/walidacji/oceny** | Obraz Selection Typ | **Typ wyboru obrazów** |
| `IMGTPCD` | `ZZ` | 이미지 타입 코드 | Image type code | Obraz typ kod | **Kod typu obrazu** | Obraz typ kod | **Kod typu obrazu** |
| `IMGTY` | `COMN` | 공통 | common | wspólne | **Wspólne** | wspólne | **Wspólne** |
| `IMGTY` | `USER` | 커스텀(사용자) | custom(user) | custom(użytkownik) | **Niestandardowy (użytkownik)** | custom(użytkownik) | **Niestandardowy (użytkownik)** |
| `IMGUSG` | `DEV` | 개발/학습 | Development / Training | Deweloperskie / Trenowanie | **Rozwój / trenowanie** | Deweloperskie / Trenowanie | **Rozwój / trenowanie** |
| `IMGUSG` | `ZZ` | 이미지용도 | Image Purpose | Obraz Purpose | **Przeznaczenie obrazu** | Obraz Purpose | **Przeznaczenie obrazu** |
| `INFERENVSTAT` | `ZZ` | 추론환경생성상태 | Inference Env. Status | Wnioskowanie Środowisko. Status | **Status środowiska wnioskowania** | Wnioskowanie Środowisko Creation Status | **Status tworzenia środowiska wnioskowania** |
| `INFERMODSTAT` | `ZZ` | 추론모델생성상태 | Inference Model Status | Wnioskowanie Model Status | **Status modelu wnioskowania** | Wnioskowanie Model Creation Status | **Status tworzenia modelu wnioskowania** |
| `INFERREPLICA` | `ZZ` | 추론환경REPLICA갯수 | Inference env. replica | Wnioskowanie środowisko. replica | **Liczba replik środowiska wnioskowania** | Wnioskowanie środowisko. replica | **Liczba replik środowiska wnioskowania** |
| `INFERRUNRST` | `ZZ` | 추론환경실행결과 | Inference Env. Exe. Result | Wnioskowanie Środowisko. Exe. Wynik | **Wynik wykonania środowiska wnioskowania** | Wnioskowanie Środowisko Wykonanie Wynik | **Wynik wykonania środowiska wnioskowania** |
| `INFSCHSTAT` | `01` | 폴더생성실패 | Failed(Directory) | Błąd(Katalog) | **Błąd (katalog)** | Nie udało się utwórz katalog | **Błąd tworzenia katalogu** |
| `INFSCHSTAT` | `02` | param 생성실패 | Failed(Param.json) | Błąd(Param.json) | **Błąd (param.json)** | Nie udało się utwórz param.json | **Błąd tworzenia param.json** |
| `INFSCHSTAT` | `13` | 실행실패 | Failed(Execution) | Błąd(Wykonanie) | **Błąd (wykonanie)** | Błąd podczas wykonanie | **Błąd podczas wykonania** |
| `INFSCHSTAT` | `99` | 서버오류 | Server error | Server błąd | **Błąd serwera** | Server błąd | **Błąd serwera** |
| `INFSVCMODE` | `ZZ` | 추론서비스모드 | Inference Service Mode | Wnioskowanie Usługa Mode | **Tryb usługi wnioskowania** | Wnioskowanie Usługa Mode | **Tryb usługi wnioskowania** |
| `INFSVCMODE` | `PROD` | 운영 | Production | Prod | **Produkcja** | Prod | **Produkcja** |
| `INFUSAGE` | `ZZ` | 추론서빙환경 | Inference Serving Environment | Wnioskowanie Serving Środowisko | **Środowisko serwowania wnioskowania** | – | (giữ) |
| `INFUSAGE` | `TEST` | 테스트환경 | Test Environment | Test Środowisko | **Środowisko testowe** | – | (giữ) |
| `INFUSAGE` | `PROD` | 운영환경 | Production Environment | Produkcyjne Środowisko | **Środowisko produkcyjne** | – | (giữ) |
| `INFUSAGE` | `BOTH` | 범용환경 | General Environment | General Środowisko | **Środowisko ogólne** | – | (giữ) |
| `INSPTY` | `ZZ` | 비전 학습 분석 유형 | Vision Inspection type | Vision Inspection typ | **Typ inspekcji trenowania wizyjnego** | Vision Inspection typ | **Typ inspekcji trenowania wizyjnego** |
| `INSTCATEGORY` | `ZZ` | 인스턴스 카테고리 | Instance Category | Instance Kategoria | **Kategoria instancji** | Instance Kategoria | **Kategoria instancji** |
| `ISSUETP` | `001` | 범위관리 | Scope management | Scope zarządzanie | **Zarządzanie zakresem** | Scope zarządzanie | **Zarządzanie zakresem** |
| `ISSUETP` | `002` | 일정관리 | schedule management | harmonogram zarządzanie | **Zarządzanie harmonogramem** | harmonogram zarządzanie | **Zarządzanie harmonogramem** |
| `ISSUETP` | `003` | 원가관리 | cost management | cost zarządzanie | **Zarządzanie kosztami** | cost zarządzanie | **Zarządzanie kosztami** |
| `ISSUETP` | `004` | 품질관리 | Quality Management | Quality Zarządzanie | **Zarządzanie jakością** | Quality Zarządzanie | **Zarządzanie jakością** |
| `ISSUETP` | `005` | 인원관리 | personnel Management | personnel Zarządzanie | **Zarządzanie personelem** | Personnel Zarządzanie | **Zarządzanie personelem** |
| `ISSUETP` | `007` | 리스크관리 | risk management | risk zarządzanie | **Zarządzanie ryzykiem** | risk zarządzanie | **Zarządzanie ryzykiem** |
| `ISSUETP` | `008` | 조달관리 | procurement management | procurement zarządzanie | **Zarządzanie zaopatrzeniem** | procurement zarządzanie | **Zarządzanie zaopatrzeniem** |
| `ISSUETP` | `009` | 데이터 | data | dane | **Dane** | dane | **Dane** |
| `JOBUSAGE` | `ZZ` | JOB용도 | Job Usage | Zadanie Użycie | **Przeznaczenie zadania** | Zadanie Użycie | **Przeznaczenie zadania** |
| `JOBUSAGE` | `DOWNLOAD` | 모델등록 | Model Registration | Model Rejestracja | **Rejestracja modelu** | Model Rejestracja | **Rejestracja modelu** |
| `JOBUSAGE` | `SYNTHESIS` | 데이터셋합성 | Synthesis Dataset | Synthesis Zestaw danych | **Synteza zbioru danych** | Synthesis Zestaw danych | **Synteza zbioru danych** |
| `KLAUTHGRPTP` | `ZZ` | KL권한그룹유형 | KL Auth group Type | KL Uwierzytelnianie grupa Typ | **Typ grupy uprawnień KL** | KL Uwierzytelnianie grupa Typ | **Typ grupy uprawnień KL** |
| `KLBATCHPERID` | `ZZ` | KL-배치주기 | kl_batch_cycle | kl_partia_cycle | **Cykl batcha KL** | KL-Batch Cycle | **Cykl batcha KL** |
| `KLBATCHPERID` | `D` | 일 | day | dzień | **dzień** | dzień | **dzień** |
| `KLBATCHPERID` | `MD` | 월(특정일) | month_specific_day | month_specific_dzień | **miesiąc (wybrany dzień)** | Month (specific dzień) | **Miesiąc (wybrany dzień)** |
| `KLCHKPROG` | `ZZ` | 청커제공유형 | Chunker Offer Type | Chunker Offer Typ | **Typ udostępniania chunkera** | Chunker Offer Typ | **Typ udostępniania chunkera** |
| `KLCHKTYPE` | `ZZ` | 청커유형 | Chunker Type | Chunker Typ | **Typ chunkera** | Chunker Typ | **Typ chunkera** |
| `KLDELREQTYPE` | `CATEGORY` | 분류체계삭제 | Category | Kategoria | **Usunięcie kategorii** | – | (giữ) |
| `KLDOCATTR` | `03` | 문서 사용자 Meta(임베딩용) | Doc User Meta | Doc Użytkownik Meta | **Metadane użytkownika dokumentu (do embeddingu)** | – | (giữ) |
| `KLJOBSTAS` | `01` | 폴더생성실패 | Failed(Folder Creation) | Błąd(Folder Creation) | **Błąd (tworzenie folderu)** | Błąd(Folder Creation) | **Błąd (tworzenie folderu)** |
| `KLJOBSTAS` | `02` | param 생성실패 | Failed(Param Creation) | Błąd(Param Creation) | **Błąd (tworzenie param)** | Błąd(Param Creation) | **Błąd (tworzenie param)** |
| `KLJOBSTAS` | `03` | 요청실패 | Failed(Request) | Błąd(Żądanie) | **Błąd (żądanie)** | Błąd(Żądanie) | **Błąd (żądanie)** |
| `KLJOBSTAS` | `17` | 데이터적재중 | Saving Data | Saving Dane | **Zapisywanie danych** | Saving Dane | **Zapisywanie danych** |
| `KLJOBSTAS` | `99` | 서버오류 | Server error | Server błąd | **Błąd serwera** | Server błąd | **Błąd serwera** |
| `KLLOADTYPE` | `ZZ` | KL_적재방식 | KL load type | KL load typ | **Typ ładowania KL** | KL load typ | **Typ ładowania KL** |
| `KLLOADTYPE` | `CHANGE` | 변경적재 | change_load | zmiana_load | **Ładowanie zmian** | Zmiana Load | **Ładowanie zmian** |
| `KLPARCUSTYPE` | `ZZ` | Custom파서유형 | Custom Parser Type | Custom Parser Typ | **Typ parsera niestandardowego** | Custom Parser Typ | **Typ parsera niestandardowego** |
| `KLPARPROG` | `ZZ` | 파서제공유형 | Parser Provided Type | Parser Provided Typ | **Typ udostępniania parsera** | Parser Provided Typ | **Typ udostępniania parsera** |
| `KLPARTYPE` | `ZZ` | 파서유형 | Parser Type | Parser Typ | **Typ parsera** | Parser Typ | **Typ parsera** |
| `KLPARTYPE` | `EXTENSION` | 기본확장 | Basic Extension | Podstawowe Extension | **Rozszerzenie podstawowe** | Podstawowe Extension(OCR) | **Parser z rozszerzeniem podstawowym (OCR)** |
| `KLPARTYPE` | `LLM` | 이미지(LLM) | Image(LLM) | Obraz(LLM) | **Obraz (LLM)** | Obraz(LLM) Parser | **Parser obrazów (LLM)** |
| `KLPIPELINE01` | `KLPIPELINE01006` | 데이터적재중 | Saving Data | Saving Dane | **Zapisywanie danych** | Saving Dane | **Zapisywanie danych** |
| `KLPROCESSCNT` | `ZZ` | KL_프로세스수 | Pipeline default process count | Pipeline default proces liczba | **Domyślna liczba procesów pipeline** | Pipeline proces liczba | **Domyślna liczba procesów pipeline** |
| `KLSEARCHFLT` | `ZZ` | KL 검색화면 Filter 항목 | KL Search filter item | KL Wyszukiwanie filtr item | **Elementy filtra ekranu wyszukiwania KL** | KL Wyszukiwanie filtr item | **Elementy filtra ekranu wyszukiwania KL** |
| `KLSEARCHRSLT` | `ZZ` | KL 검색화면 결과 display 항목 | KL search screen result display items | KL wyszukiwanie screen wynik wyświetl items | **Elementy wyświetlane w wynikach wyszukiwania KL** | KL wyszukiwanie screen wynik wyświetl items | **Elementy wyświetlane w wynikach wyszukiwania KL** |
| `LABELTP` | `ZZ` | 라벨 유형 | Label Type | Etykieta Typ | **Typ etykiety** | – | (giữ) |
| `LANG` | `ZZ` | 언어코드 | Language code | Language kod | **Kod języka** | Language kod | **Kod języka** |
| `LLMDATASLCT` | `ZZ` | 데이터 선택 방법 | Data select type | Dane wybierz typ | **Sposób wyboru danych** | Dane wybierz typ | **Sposób wyboru danych** |
| `LLMDATASLCT` | `MANUAL` | 학습/검증 데이터 각각 선택 | Select each Training/verification data | Wybierz each Trenowanie/verification dane | **Wybór osobno danych do trenowania/walidacji** | Wybierz each Trenowanie/verification dane | **Wybór osobno danych do trenowania/walidacji** |
| `LLMDATASTAT` | `ZZ` | LLM 데이터셋 생성 상태 | Dataset Generation Status | Zestaw danych Generowanie Status | **Status generowania zbioru danych LLM** | Zestaw danych Generowanie Status | **Status generowania zbioru danych LLM** |
| `LLMDATASTAT` | `LLMDATASTAT05` | 데이터셋확정 | Dataset Confirmed | Zestaw danych Confirmed | **Zbiór danych potwierdzony** | Zestaw danych Confirmed | **Zbiór danych potwierdzony** |
| `LLMDATATP` | `ZZ` | 데이터 타입 | Data type | Dane typ | **Typ danych** | Dane typ | **Typ danych** |
| `LLMDATATP` | `LLMDATATP01` | 학습/검증 데이터 | Train/Verification data | Train/Verification dane | **Dane do trenowania/walidacji** | Train/Verification dane | **Dane do trenowania/walidacji** |
| `LLMDATATP` | `LLMDATATP02` | 학습 데이터 | Train data | Train dane | **Dane do trenowania** | Train dane | **Dane do trenowania** |
| `LLMDATATP` | `LLMDATATP03` | 검증 데이터 | Verification data | Verification dane | **Dane do walidacji** | Verification dane | **Dane do walidacji** |
| `LLMDPLYSTAT` | `ZZ` | LLMOps Foundation 모델 배포 상태 | LLMOps Foundation Model Deploy Status | LLMOps Foundation Model Wdróż Status | **Status wdrożenia modelu Foundation LLMOps** | LLMOps Foundation Model Wdróż Status | **Status wdrożenia modelu Foundation LLMOps** |
| `LLMDUPLSTAT` | `ZZ` | LLMOps 모델 복제 상태 | LLMOps Model Duplicate Status | LLMOps Model Duplikat Status | **Status duplikowania modelu LLMOps** | LLMOps Model Duplikat Status | **Status duplikowania modelu LLMOps** |
| `LLMDUPSTDTL` | `ZZ` | LLMOps 모델 복제 상태 상세 | LLMOps Model Duplicate Status Detail | LLMOps Model Duplikat Status Szczegóły | **Szczegóły statusu duplikowania modelu LLMOps** | LLMOps Model Duplikat Status Szczegóły | **Szczegóły statusu duplikowania modelu LLMOps** |
| `LLMDUPSTDTL` | `LLMDUPSTDTL01` | Base(Foundation) 모델 복제 | Base(Foundation) Model Duplicate | Base(Foundation) Model Duplikat | **Duplikowanie modelu Base (Foundation)** | Base(Foundation) Model Duplikat | **Duplikowanie modelu Base (Foundation)** |
| `LLMDUPSTDTL` | `LLMDUPSTDTL02` | Base 모델 복제 | Base Model Duplicate | Base Model Duplikat | **Duplikowanie modelu Base** | Base Model Duplikat | **Duplikowanie modelu Base** |
| `LLMDUPSTDTL` | `LLMDUPSTDTL03` | Adapter 모델 복제 | Adapter Model Duplicate | Adapter Model Duplikat | **Duplikowanie modelu Adapter** | Adapter Model Duplikat | **Duplikowanie modelu Adapter** |
| `LLMEVALDATA` | `CUSTOM` | 데이터셋 선택하여 평가 | User Datasets | Użytkownik Datasets | **Zbiory danych użytkownika** | Evaluate z użytkownik Datasets | **Ocena z użyciem wybranego zbioru danych** |
| `LLMEVALSTAT` | `ZZ` | LLM Evaluation 상태 코드 | Evaluation status | Ocena status | **Status oceny** | Ocena status | **Status oceny** |
| `LLMEVALTPGRP` | `ZZ` | 평가유형그룹 | Evaluation Type Group | Ocena Typ Grupa | **Grupa typów oceny** | Ocena Typ Grupa | **Grupa typów oceny** |
| `LLMEVALTPGRP` | `LLMEVALTPGRP01` | 논리 및 수학적 사고력 | Logical and Mathematical Reasoning | Logical i Mathematical Reasoning | **Rozumowanie logiczne i matematyczne** | – | (giữ) |
| `LLMEVALTPGRP` | `LLMEVALTPGRP02` | 문맥 이해 및 응용 추론 | Contextual Inference | Contextual Wnioskowanie | **Wnioskowanie kontekstowe** | – | (giữ) |
| `LLMEVALTPGRP` | `LLMEVALTPGRP03` | 종합 지식 및 언어 이해 | Knowledge and Language | Knowledge i Language | **Wiedza i język** | – | (giữ) |
| `LLMEVALTPGRP` | `LLMEVALTPGRP05` | 지시이행 | Instruction Following | Instrukcja Following | **Wykonywanie instrukcji** | – | (giữ) |
| `LLMEVALTPGRP` | `LLMEVALTPGRP07` | 도구활용 | Tool Usage | Narzędzie Użycie | **Użycie narzędzi** | – | (giữ) |
| `LLMEXTERR` | `LLMEXTERR01` | 시스템 처리 오류 | System Processing Error | System Przetwarzanie Błąd | **Błąd przetwarzania systemowego** | An uncategorized wyjątek lub transient system błąd occurred | **Wystąpił niesklasyfikowany wyjątek lub przejściowy błąd systemu** |
| `LLMEXTSTAT` | `ZZ` | LLM 데이터셋 추출 상태 | LLM Dataset Extraction Status | LLM Zestaw danych Extraction Status | **Status wyodrębniania zbioru danych LLM** | LLM Zestaw danych Extraction Status | **Status wyodrębniania zbioru danych LLM** |
| `LLMEXTSTAT` | `LLMEXTSTAT03` | 추출실패 | Failed to extract | Nie udało się extract | **Błąd wyodrębniania** | Nie udało się extract | **Błąd wyodrębniania** |
| `LLMHEVALTP` | `LLMHEVALTP01` | 단일 평가 | Single Evaluation | Single Ocena | **Ocena pojedyncza** | Single Ocena | **Ocena pojedyncza** |
| `LLMHEVALTP` | `LLMHEVALTP02` | 비교 평가 | Comparison Evaluation | Comparison Ocena | **Ocena porównawcza** | Comparison Ocena | **Ocena porównawcza** |
| `LLMHEVARUNTP` | `LLMHEVARUNTP02` | 운영 환경 API 호출하기 | Call API (Production) | Wywołanie API (Produkcyjne) | **Wywołanie API (produkcja)** | Wywołanie API (Produkcyjne) | **Wywołanie API (produkcja)** |
| `LLMHEVARUNTP` | `LLMHEVARUNTP03` | 로컬에서 실행하기 | Run Locally | Uruchom Locally | **Uruchom lokalnie** | Uruchom Locally | **Uruchom lokalnie** |
| `LLMHEVMLDTP` | `LLMHEVMLDTP01` | 외부 API 모델 | External API Model | Zewnętrzne API Model | **Model zewnętrznego API** | Zewnętrzne API Model | **Model zewnętrznego API** |
| `LLMHEVPRSTAT` | `LLMHEVPRSTAT01` | 평가 알람 제공 | Evaluation Notification Sent | Ocena Notification Sent | **Wysłano powiadomienie o ocenie** | Ocena Notification Sent | **Wysłano powiadomienie o ocenie** |
| `LLMHEVPRSTAT` | `LLMHEVPRSTAT02` | 평가 알람 확인 | Evaluation Notification Checked | Ocena Notification Checked | **Sprawdzono powiadomienie o ocenie** | Ocena Notification Checked | **Sprawdzono powiadomienie o ocenie** |
| `LLMHEVPRSTAT` | `LLMHEVPRSTAT03` | 평가 시작 | Evaluation Started | Ocena Uruchomiono | **Rozpoczęto ocenę** | Ocena Uruchomiono | **Rozpoczęto ocenę** |
| `LLMHEVPRSTAT` | `LLMHEVPRSTAT04` | 평가 완료 | Evaluation Completed | Ocena Ukończono | **Zakończono ocenę** | Ocena Ukończono | **Zakończono ocenę** |
| `LLMHPGRP` | `ZZ` | 하이퍼파라미터 그룹 코드 | Hyperparameter Group Code | Hyperparameter Grupa Kod | **Kod grupy hiperparametrów** | Hyperparameter Grupa Kod | **Kod grupy hiperparametrów** |
| `LLMHPGRP` | `LLMHPGRP03` | 학습 모델 평가 및 저장 | Training Model Evaluation and Saving | Trenowanie Model Ocena i Saving | **Ocena i zapis trenowanego modelu** | Trenowanie Model Ocena i Saving | **Ocena i zapis trenowanego modelu** |
| `LLMHPGRP` | `LLMHPGRP04` | 학습 수행 | Training Execution | Trenowanie Wykonanie | **Wykonanie trenowania** | Trenowanie Wykonanie | **Wykonanie trenowania** |
| `LLMHYPPARAM` | `LLMHYPPARAM_02_12` | early stopping에서 고려하는 최소 모델 성능 지표 개선량  | Minimum model performance metric improvement considered by early stopping | Minimum model performance metryka improvement considered przez early stopping | **Minimalna poprawa metryki wydajności modelu uwzględniana przez early stopping** | llm.ops.train.LLMHYPPARAM_02_12 | (giữ) |
| `LLMHYPPARAM` | `LLMHYPPARAM_03_4` | 평가 메트릭 | Evaluation Metric | Ocena Metryka | **Metryka oceny** | llm.ops.train.LLMHYPPARAM_03_4 | (giữ) |
| `LLMINFTP` | `ZZ` | 추론구분 | Inference Type | Wnioskowanie Typ | **Typ wnioskowania** | Wnioskowanie Typ | **Typ wnioskowania** |
| `LLMINFTP` | `LLMINFTP01` | 추론 앱(Gunicorn) | Inference App(Gunicorn) | Wnioskowanie Aplikacja(Gunicorn) | **Aplikacja wnioskowania (Gunicorn)** | Wnioskowanie Aplikacja(Gunicorn) | **Aplikacja wnioskowania (Gunicorn)** |
| `LLMINFTP` | `LLMINFTP02` | 추론 앱(API) | Inference App(API) | Wnioskowanie Aplikacja(API) | **Aplikacja wnioskowania (API)** | Wnioskowanie Aplikacja(API) | **Aplikacja wnioskowania (API)** |
| `LLMINFTP` | `LLMINFTP03` | 추론 앱(vLLM) | Inference App(vLLM) | Wnioskowanie Aplikacja(vLLM) | **Aplikacja wnioskowania (vLLM)** | Wnioskowanie Aplikacja(vLLM) | **Aplikacja wnioskowania (vLLM)** |
| `LLMINFTP` | `LLMINFTP04` | vLLM 추론 서버 | vLLM Inference Server | vLLM Wnioskowanie Server | **Serwer wnioskowania vLLM** | vLLM Wnioskowanie Server | **Serwer wnioskowania vLLM** |
| `LLMINFTP` | `LLMINFTP05` | vLLM 추론 서버(LoRA) | vLLM Inference Server(LoRA) | vLLM Wnioskowanie Server(LoRA) | **Serwer wnioskowania vLLM (LoRA)** | vLLM Wnioskowanie Server(LoRA) | **Serwer wnioskowania vLLM (LoRA)** |
| `LLMINFTP` | `LLMINFTP06` | 추론 앱(TEI) | Inference App(TEI) | Wnioskowanie Aplikacja(TEI) | **Aplikacja wnioskowania (TEI)** | Wnioskowanie Aplikacja(TEI) | **Aplikacja wnioskowania (TEI)** |
| `LLMINFTP` | `LLMINFTP07` | TEI 추론 서버 | TEI Inference Server | TEI Wnioskowanie Server | **Serwer wnioskowania TEI** | TEI Wnioskowanie Server | **Serwer wnioskowania TEI** |
| `LLMINFTP` | `LLMINFTP08` | Keylook 추론 서버 | Keylook Inference Server | Keylook Wnioskowanie Server | **Serwer wnioskowania Keylook** | Keylook Wnioskowanie Server | **Serwer wnioskowania Keylook** |
| `LLMINFTP` | `LLMINFTP12` | Furiosa-LLM 추론 서버 | Furiosa-LLM Inference Server | Furiosa-LLM Wnioskowanie Server | **Serwer wnioskowania Furiosa-LLM** | Furiosa-LLM Wnioskowanie Server | **Serwer wnioskowania Furiosa-LLM** |
| `LLMMDLPARAM` | `ZZ` | LLMOps Model Parameter | LLMOps Hyper Parameter | LLMOps Hyper Parametr | **Parametry modelu LLMOps** | LLMOps Hyper Parametr | **Parametry modelu LLMOps** |
| `LLMMODELTP` | `ZZ` | 파인튜닝 모델 유형 | Fine-Tuning Model Type | Fine-Tuning Model Typ | **Typ modelu dostrajania** | Fine-Tuning Model Typ | **Typ modelu dostrajania** |
| `LLMMTRGRP` | `ZZ` | LLM 미터링 통계 기준 | LLM Metering Stats Group | LLM Pomiar Stats Grupa | **Kryterium statystyk pomiaru LLM** | – | (giữ) |
| `LLMODELSCH` | `MODELNM` | 모델명 | Model name | Model nazwa | **Nazwa modelu** | Model nazwa | **Nazwa modelu** |
| `LLMREGSTAT` | `ZZ` | Base 모델 등록 상태 | Base Model Registration Status | Base Model Rejestracja Status | **Status rejestracji modelu bazowego** | Base Model Rejestracja Status | **Status rejestracji modelu bazowego** |
| `LLMREGSTAT` | `LLMREGSTAT02` | 모델등록요청에러 | Request Failed | Żądanie Błąd | **Błąd żądania rejestracji** | Żądanie Błąd | **Błąd żądania rejestracji** |
| `LLMTECHGROUP` | `ZZ` | 학습기법그룹 | Train Techniques Group | Train Techniques Grupa | **Grupa technik trenowania** | Train Techniques Grupa | **Grupa technik trenowania** |
| `LLMTRAINCLSF` | `ZZ` | 학습 분류 | Fine Tuning Classification | Fine Tuning Klasyfikacja | **Klasyfikacja dostrajania** | Fine Tuning Klasyfikacja | **Klasyfikacja dostrajania** |
| `LLMTUNINGTP` | `ZZ` | 학습방법 | Training method | Trenowanie method | **Metoda trenowania** | Trenowanie method | **Metoda trenowania** |
| `LLMUSREVALTP` | `LLMUSREVALTP01` | 배치 추론 후 LLM을 활용한 평가 | Evaluation using LLM after batch inference | Ocena using LLM after partia wnioskowanie | **Ocena z użyciem LLM po wnioskowaniu wsadowym** | Ocena using LLM after partia wnioskowanie | **Ocena z użyciem LLM po wnioskowaniu wsadowym** |
| `LLMUSREVALTP` | `LLMUSREVALTP02` | 배치 추론 | Batch inference | Partia wnioskowanie | **Wnioskowanie wsadowe** | Partia wnioskowanie | **Wnioskowanie wsadowe** |
| `LLMUSREVALTP` | `LLMUSREVALTP03` | LLM을 활용한 평가 | Evaluation using LLM | Ocena using LLM | **Ocena z użyciem LLM** | Ocena using LLM | **Ocena z użyciem LLM** |
| `LVMDATATP` | `ZZ` | 데이터 타입 | Data type | Dane typ | **Typ danych** | Dane typ | **Typ danych** |
| `LVMDATATP` | `LVMDATATP01` | 학습/검증 데이터 | Train/Verification data | Train/Verification dane | **Dane do trenowania/walidacji** | Train/Verification dane | **Dane do trenowania/walidacji** |
| `LVMDATATP` | `LVMDATATP02` | 학습 데이터 | Train data | Train dane | **Dane do trenowania** | Train dane | **Dane do trenowania** |
| `LVMDATATP` | `LVMDATATP03` | 검증 데이터 | Verification data | Verification dane | **Dane do walidacji** | Verification dane | **Dane do walidacji** |
| `LVMHYPPARAM` | `LVMHYPPARAM_01_1` | 기본 모델 형식 | Base Model Type | Base Model Typ | **Typ modelu bazowego** | Base Model Typ | **Typ modelu bazowego** |
| `LVMHYPPARAM` | `LVMHYPPARAM_01_3` | 검증시 사용하는 프롬프트 | Validation Prompt | Walidacja Prompt | **Prompt walidacji** | Walidacja Prompt | **Prompt walidacji** |
| `LVMHYPPARAM` | `LVMHYPPARAM_01_5` | 클래스 이름 | Class Name | Class Nazwa | **Nazwa klasy** | Class Nazwa | **Nazwa klasy** |
| `LVMHYPPARAM` | `LVMHYPPARAM_01_6` | 출력 이름 | Output Name | Wyjście Nazwa | **Nazwa wyjścia** | Wyjście Nazwa | **Nazwa wyjścia** |
| `LVMHYPPARAM` | `LVMHYPPARAM_01_7` | 배치 크기 | Batch Size | Partia Rozmiar | **Rozmiar batcha** | Partia Rozmiar | **Rozmiar batcha** |
| `LVMMDLPARAM` | `ZZ` | LVMOps Model Parameter | LVMOps Hyper Parameter | LVMOps Hyper Parametr | **Parametry modelu LVMOps** | LVMOps Hyper Parametr | **Parametry modelu LVMOps** |
| `LVMODELSCH` | `MODELNM` | 이름순 | Model name | Model nazwa | **Nazwa modelu** | Model nazwa | **Nazwa modelu** |
| `LVMTRAIN01` | `ZZ` | LVM Fine Tuning 상태 코드 | LVM Fine Tuning Status Code | LVM Fine Tuning Status Kod | **Kod statusu dostrajania LVM** | LVM Fine Tuning Status Kod | **Kod statusu dostrajania LVM** |
| `LVMTUNINGTP` | `ZZ` | 학습방법 | Training method | Trenowanie method | **Metoda trenowania** | Trenowanie method | **Metoda trenowania** |
| `MCPSRVCTGR` | `ZZ` | MCP Server 유형 | MCP Server category | MCP Server kategoria | **Kategoria MCP Server** | MCP Server kategoria | **Kategoria MCP Server** |
| `MCPSRVCTGR` | `4` | 고객서비스 | Customer Service | Customer Usługa | **Obsługa klienta** | Customer Usługa | **Obsługa klienta** |
| `MDLDASHTYPE` | `ZZ` | 모델대시보드타입 | Model Dashboard Type | Model Dashboard Typ | **Typ dashboardu modelu** | Model Dashboard Typ | **Typ dashboardu modelu** |
| `MEMBERAUTH` | `ZZ` | 분석과제역할레벨 | Project Member Role Auth Level | Projekt Member Role Uwierzytelnianie Level | **Poziom uprawnień roli członka projektu** | Projekt Member Role Uwierzytelnianie Level | **Poziom uprawnień roli członka projektu** |
| `METERINGZONE` | `DEV` | 개발 | Development | Deweloperskie | **Rozwój** | Deweloperskie | **Rozwój** |
| `METERING_ENV` | `DEV` | 개발 | Development | Deweloperskie | **Rozwój** | Deweloperskie | **Rozwój** |
| `MNLTY` | `USRGUD` | 사용자가이드 | User guide | Użytkownik przewodnik | **Przewodnik użytkownika** | Użytkownik przewodnik | **Przewodnik użytkownika** |
| `MNLTY` | `ZZ` | 매뉴얼구분 | Manual classification | Manual klasyfikacja | **Klasyfikacja podręczników** | Manual klasyfikacja | **Klasyfikacja podręczników** |
| `MODELCLASS` | `ZZ` | 비전 학습 유형 | Vision training type | Vision trenowanie typ | **Typ trenowania wizyjnego** | Vision trenowanie typ | **Typ trenowania wizyjnego** |
| `MODELMETA` | `ZZ` | 모델메타정보 | Model Meta Data | Model Meta Dane | **Metadane modelu** | Model Meta Dane | **Metadane modelu** |
| `MODELMETAGRP` | `ZZ` | 모델메타정보대그룹 | Model Meta Data Group | Model Meta Dane Grupa | **Grupa metadanych modelu** | Model Meta Dane Grupa | **Grupa metadanych modelu** |
| `MODELMETAGRP` | `MODELMETAGRP02` | 모델 활용 범위 설정 | Model Usage Scope | Model Użycie Scope | **Zakres zastosowania modelu** | Model Użycie Scope | **Zakres zastosowania modelu** |
| `MODELMETATP` | `ZZ` | 모델메타정보유형 | Model Meta Data Type | Model Meta Dane Typ | **Typ metadanych modelu** | Model Meta Dane Typ | **Typ metadanych modelu** |
| `MODELMKR` | `ZZ` | 비전 학습 모델 메이커 | Vision training model maker | Vision trenowanie model maker | **Producent modelu trenowania wizyjnego** | Vision trenowanie model maker | **Producent modelu trenowania wizyjnego** |
| `MODELOPT01` | `ZZ` | 비전 모델변환상태 | Vision Model Convert status code | Vision Model Convert status kod | **Kod statusu konwersji modelu wizyjnego** | Vision Model Convert status kod | **Kod statusu konwersji modelu wizyjnego** |
| `MODELOPT01` | `MODELOPT01002` | 모델변환요청에러 | Request Failed | Żądanie Błąd | **Błąd żądania konwersji** | Żądanie Błąd | **Błąd żądania konwersji** |
| `MODELREG` | `OFFLINE` | 직접 업로드 | Upload | Prześlij | **Bezpośrednie przesłanie** | Model Regist | **Przesłanie z menu zarządzania rejestracją modeli** |
| `MODELREG` | `TRAIN` | 모델확정 | Confirm Model | Potwierdź Model | **Potwierdzenie modelu** | Tłumaczenie | **Podniesienie wersji po zakończeniu oceny potwierdzonego modelu w menu oceny/potwierdzania modeli** |
| `MODELSTATUS` | `01` | 폴더생성전 삭제실패 | Failed(Delete before Folder Creation) | Błąd(Usuń before Folder Creation) | **Błąd (usuwanie przed utworzeniem folderu)** | Błąd(Usuń before Folder Creation) | **Błąd (usuwanie przed utworzeniem folderu)** |
| `MODELSTATUS` | `02` | 폴더생성실패 | Failed(Folder Creation) | Błąd(Folder Creation) | **Błąd (tworzenie folderu)** | Błąd(Folder Creation) | **Błąd (tworzenie folderu)** |
| `MODELSTATUS` | `03` | 복사실패 | Failed(Copy) | Błąd(Kopiuj) | **Błąd (kopiowanie)** | Błąd(Kopiuj) | **Błąd (kopiowanie)** |
| `MODELSTATUS` | `04` | json생성실패 | Failed(Params File Creation) | Błąd(Params Plik Creation) | **Błąd (tworzenie pliku parametrów)** | Błąd(Params Plik Creation) | **Błąd (tworzenie pliku parametrów)** |
| `MODELSTATUS` | `06` | 폴더삭제실패 | Failed(Folder Delete) | Błąd(Folder Usuń) | **Błąd (usuwanie folderu)** | Błąd(Folder Usuń) | **Błąd (usuwanie folderu)** |
| `MODELTY` | `ZZ` | 비전 학습 모델유형 | Vision training model type | Vision trenowanie model typ | **Typ modelu trenowania wizyjnego** | Vision trenowanie model typ | **Typ modelu trenowania wizyjnego** |
| `MODELTYPE` | `ZZ` | 모델유형 | Model Type | Model Typ | **Typ modelu** | – | (giữ) |
| `MODEL_OPT_TP` | `ZZ` | TensorRT 최적화 유형 | TensorRT Optimization Type | TensorRT Optimization Typ | **Typ optymalizacji TensorRT** | TensorRT Optimization Typ | **Typ optymalizacji TensorRT** |
| `NOTIFYDTL` | `ZZ` | 알림유형상세코드 | Notification operation code | Notification operation kod | **Szczegółowy kod typu powiadomienia** | – | (giữ) |
| `NOTIFYDTL` | `RST` | 예약시작 | Scheduled start | Zaplanowane start | **Zaplanowany start** | – | (giữ) |
| `NOTIFYDTL` | `RSP` | 예약정지 | Scheduled stop | Zaplanowane stop | **Zaplanowane zatrzymanie** | – | (giữ) |
| `NOTIFYDTL` | `RER` | 예약오류 | Schedule error | Harmonogram błąd | **Błąd harmonogramu** | – | (giữ) |
| `NOTIFYDTL` | `DQL` | 디스크 Quota 사용량 도달 알림 | Disk Quota Usage Reach Notification | Disk Quota Użycie Reach Notification | **Powiadomienie o osiągnięciu limitu quota dysku** | – | (giữ) |
| `NOTIFYMETHOD` | `MSGCENTER` | 메시지센터 | Message Center | Komunikat Center | **Centrum wiadomości** | – | (giữ) |
| `NOTIFYTYPE` | `ZZ` | 알림유형코드 | Notification category code | Notification kategoria kod | **Kod kategorii powiadomienia** | – | (giữ) |
| `NOTIFYTYPE` | `IT` | 모델테스트 | Inference test | Wnioskowanie test | **Test wnioskowania** | – | (giữ) |
| `NOTIFYTYPE` | `IF` | 추론서비스 | Inference environment | Wnioskowanie środowisko | **Środowisko wnioskowania** | – | (giữ) |
| `OPTEVTTY` | `ZZ` | 운영이벤트유형 | Operational event type | Operational zdarzenie typ | **Typ zdarzenia operacyjnego** | Operational zdarzenie typ | **Typ zdarzenia operacyjnego** |
| `OPTEVTTY` | `STE` | 기동정지이벤트 | Start/Stop event | Start/Stop zdarzenie | **Zdarzenie uruchomienia/zatrzymania** | Start/Stop zdarzenie | **Zdarzenie uruchomienia/zatrzymania** |
| `PARMTY` | `ZZ` | 파라미터유형 | Parameter Type | Parametr Typ | **Typ parametru** | Parametr Typ | **Typ parametru** |
| `PERSONAL_AGENT_ACTION` | `TERMINATE` | 종료 요청 | Terminate | Zakończ | **Żądanie zakończenia** | – | (giữ) |
| `PJTDPLYSTTS` | `ZZ` | 분석과제상태표시 | Project Display Status | Projekt Wyświetl Status | **Status wyświetlania projektu** | Projekt Wyświetl Status | **Status wyświetlania projektu** |
| `PJTDPLYSTTS` | `USE` | 사용 | Use | Użycie | **Używane** | Użycie | **Używane** |
| `PKGHISTTYPE` | `ZZ` | 추론패키지이력유형 | Inference Package Hist. Tp | Wnioskowanie Package Hist. Tp | **Typ historii pakietu wnioskowania** | Reasoning Package Historia Typ | **Typ historii pakietu wnioskowania** |
| `PKGIMGSTAT` | `ZZ` | 추론이미지파일상태 | Docker Image File Status | Docker Obraz Plik Status | **Status pliku obrazu Docker** | Docker Obraz Plik Status | **Status pliku obrazu Docker** |
| `PKGOPENTP` | `ZZ` | 추론패키지공개범위 | Inference Package Disclosure | Wnioskowanie Package Disclosure | **Zakres udostępniania pakietu wnioskowania** | Wnioskowanie Package Disclosure | **Zakres udostępniania pakietu wnioskowania** |
| `PKGSTAT` | `CMP` | 생성완료 | Complete | Zakończ | **Ukończono** | Zakończ | **Ukończono** |
| `PLATTY` | `ZZ` | 서비스구분 | Service classification | Usługa klasyfikacja | **Klasyfikacja usług** | – | (giữ) |
| `PLATTY` | `BIGDATA` | 빅데이터 분석 플랫폼 | Bigdata analysis platform | Bigdata analiza platform | **Platforma analizy Big Data** | Bigdata analiza platform | **Platforma analizy Big Data** |
| `PLATTY` | `AIANL` | AI 분석 플랫폼 | AI analysis platform | AI analiza platform | **Platforma analizy AI** | AI analiza platform | **Platforma analizy AI** |
| `PLATTY` | `DATASET` | 데이터셋 | DataSet | zestaw danych | **Zbiór danych** | – | (giữ) |
| `PLATTY` | `ANAL` | 분석서비스 | Analysis service | Analiza usługa | **Usługa analizy** | Analiza usługa | **Usługa analizy** |
| `PLATTY` | `ENV` | 분석환경 | Analysis env. | Analiza środowisko. | **Środowisko analityczne** | – | (giữ) |
| `PLATTY` | `INF` | 추론 | Deployment | Wdrożenie | **Wnioskowanie** | – | (giữ) |
| `PROBEACTION` | `ZZ` | Probe 실행 방법 | Probe Action Type | Probe Akcja Typ | **Typ akcji Probe** | – | (giữ) |
| `PROMPTCTGR` | `ZZ` | Prompt 카테고리 유형 | prompt category | prompt kategoria | **Kategoria promptu** | prompt kategoria | **Kategoria promptu** |
| `PROMPTCTGR` | `9` | Context 생성 | Generate Context | Generuj Context | **Generowanie kontekstu** | Generuj Context | **Generowanie kontekstu** |
| `PROMPTCTGR` | `10` | 질문 생성 | Generate Instruction | Generuj Instrukcja | **Generowanie instrukcji** | Generuj Instrukcja | **Generowanie instrukcji** |
| `PROMPTCTGR` | `11` | 답변 생성 | Generate Answer | Generuj Odpowiedź | **Generowanie odpowiedzi** | Generuj Odpowiedź | **Generowanie odpowiedzi** |
| `PROMPTTYPE` | `ZZ` | Prompt 타입 | prompt type | prompt typ | **Typ promptu** | prompt typ | **Typ promptu** |
| `QRTZJOPGRP` | `ANLYENV` | 개발환경 | Development Environment | Deweloperskie Środowisko | **Środowisko deweloperskie** | Deweloperskie Środowisko | **Środowisko deweloperskie** |
| `QRTZJOPGRP` | `ANLYRESERVE` | 개발환경 예약 | Development Reserve | Deweloperskie Rezerwacja | **Rezerwacja środowiska deweloperskiego** | Deweloperskie Rezerwacja | **Rezerwacja środowiska deweloperskiego** |
| `QRTZJOPGRP` | `TRAINSCH` | 학습 스케줄 | Train Schedule | Train Harmonogram | **Harmonogram trenowania** | Train Harmonogram | **Harmonogram trenowania** |
| `QRTZJOPGRP` | `TRAINRESULT` | 학습 결과 | Train Result | Train Wynik | **Wynik trenowania** | Train Wynik | **Wynik trenowania** |
| `QRTZJOPGRP` | `INFERRESULT` | 서비스결과 | Service Result | Usługa Wynik | **Wynik usługi** | Usługa Wynik | **Wynik usługi** |
| `QRTZJOPGRP` | `RESMETER` | 리소스 미터링 | Resource Metering | Zasób Pomiar | **Pomiar zasobów** | Zasób Pomiar | **Pomiar zasobów** |
| `QRTZJOPGRP` | `EVENT` | 운영이벤트 | Event | Zdarzenie | **Zdarzenie operacyjne** | Zdarzenie | **Zdarzenie operacyjne** |
| `QRTZJOPGRP` | `INFERSCH` | 서비스 스케줄링 | Service Scheduling | Usługa Scheduling | **Harmonogramowanie usługi** | Usługa Scheduling | **Harmonogramowanie usługi** |
| `QRTZJOPGRP` | `FWIMGSAVE` | F/W 이미지 저장 | F/W Image Save | F/W Obraz Zapisz | **Zapis obrazu F/W** | F/W Obraz Zapisz | **Zapis obrazu F/W** |
| `REFMDLTP` | `REFMDLTP03` | 외부 API | External API Model | Zewnętrzne API Model | **Model zewnętrznego API** | Zewnętrzne API Model | **Model zewnętrznego API** |
| `REFMDLTP` | `REFMDLTP04` | 공통 코드 | Common Code | Wspólne Kod | **Kod wspólny** | Wspólne Kod | **Kod wspólny** |
| `REGUSERAUTH` | `ZZ` | 등록자확인여부 | Reg User Level | Reg Użytkownik Level | **Poziom weryfikacji rejestrującego** | Reg Użytkownik Level | **Poziom weryfikacji rejestrującego** |
| `REPLYSTAT` | `Y` | 완료 | complete | zakończ | **Zakończono** | zakończ | **Zakończono** |
| `ROUTE_ST_TP` | `ZZ` | 라우팅 전략 유형 타입 | Routing Strategy Type | Routing Strategy Typ | **Typ strategii routingu** | Routing Strategy Typ | **Typ strategii routingu** |
| `RSVCYCLE` | `ZZ` | 예약주기 | Reservation Cycle 1 | Rezerwacja Cycle | **Cykl rezerwacji** | – | (giữ) |
| `RSVEXCLDYN` | `ZZ` | 예약예외여부 | Reservation Exclusion Status | Rezerwacja Exclusion Status | **Status wykluczenia z rezerwacji** | – | (giữ) |
| `RSVHISTRSLT` | `ZZ` | 예약이력결과 | Reservation History Result | Rezerwacja Historia Wynik | **Wynik historii rezerwacji** | – | (giữ) |
| `RSVHISTTYPE` | `ZZ` | 예약이력유형 | Reservation History Type | Rezerwacja Historia Typ | **Typ historii rezerwacji** | – | (giữ) |
| `RSVSTATUS` | `ZZ` | 예약상태 | Reservation Status | Rezerwacja Status | **Status rezerwacji** | – | (giữ) |
| `RSVTARGET` | `ZZ` | 예약대상유형 | Reservation Target Type | Rezerwacja Target Typ | **Typ obiektu rezerwacji** | – | (giữ) |
| `RSVTARGET` | `AER` | 개발환경 | Development | Deweloperskie | **Środowisko deweloperskie** | – | (giữ) |
| `RSVTARGET` | `INF` | 추론서비스 | Inference Serving | Wnioskowanie Serving | **Serving wnioskowania** | – | (giữ) |
| `RULE_MATCH_TYPE` | `ZZ` | Route Rule 매치 유형 | Matching Type | Matching Typ | **Typ dopasowania** | Matching Typ | **Typ dopasowania** |
| `RUNLOCTYPE` | `AE` | 분석환경 | Analysis Env. | Analiza Środowisko. | **Środowisko analityczne** | Analiza Środowisko | **Środowisko analityczne** |
| `RUNRSTTYPE` | `PROCESS` | 진행중 | Process | Proces | **W toku** | – | (giữ) |
| `RUNRSTTYPE` | `FAIL` | 실패 | Fail | Błąd | **Niepowodzenie** | – | (giữ) |
| `RUNSTSTYPE` | `IMGSAVE` | 현재 이미지 저장 | Save current image | Zapisz current obraz | **Zapisz bieżący obraz** | – | (giữ) |
| `RUNSTSTYPE` | `CUSTOMIMGSAVE` | 커스텀 이미지 저장 | Save custom image | Zapisz custom obraz | **Zapisz obraz niestandardowy** | – | (giữ) |
| `SCHHISTRSLT` | `FAIL` | 실패 | Fail | Błąd | **Niepowodzenie** | – | (giữ) |
| `SOLUTIONTYPE` | `ZZ` | Solution 유형 | Solution Type | Solution Typ | **Typ rozwiązania** | Solution Typ | **Typ rozwiązania** |
| `STD_NDLABEL` | `ZZ` | 표준 노드 라벨 | Standard Node Label | Standardowe Węzeł Etykieta | **Standardowa etykieta węzła** | – | (giữ) |
| `SUBCATEGORY` | `ATFT_GALLERY` | 아티팩트 갤러리 | Artifact Gallery | Artefakt Galeria | **Galeria artefaktów** | Artefakt Galeria | **Galeria artefaktów** |
| `SUBCATEGORY` | `ATFT_STAGE` | 아티팩트 스테이징 | Artifact Staging | Artefakt Staging | **Staging artefaktów** | Artefakt Staging | **Staging artefaktów** |
| `SUBCATEGORY` | `VMIMAGE` | VM이미지 | VM Image | VM Obraz | **Obraz VM** | – | (giữ) |
| `SUBCATEGORY` | `ATFT_PROD` | 아티팩트 운영 | Artifact Production | Artefakt Produkcyjne | **Produkcja artefaktów** | Artefakt Produkcyjne Phase | **Etap wdrożenia produkcyjnego artefaktów** |
| `SUBCATEGORY` | `ENV` | 개발환경 | Environment | Środowisko | **Środowisko deweloperskie** | – | (giữ) |
| `SUBCATEGORY` | `KL_PIPEDOC` | 파이프라인 문서관리 | Pipeline Document | Pipeline Dokument | **Dokumenty pipeline** | Pipeline Dokument | **Dokumenty pipeline** |
| `SUBCATEGORY` | `TUNINGMODEL` | Fine-Tuned Model | TUNINGMODEL | TUNINGMODEL | **Model dostrojony** | – | (giữ) |
| `SUBCATEGORY` | `INFERWORKFLOW` | 추론스케줄링 | Inference Scheduling | Wnioskowanie Scheduling | **Harmonogramowanie wnioskowania** | – | (giữ) |
| `SUBCATEGORY` | `INFERSCHEDULE` | 추론스케줄링-실행스케줄 | Inference Scheduling Execution | Wnioskowanie Scheduling Wykonanie | **Harmonogramowanie wnioskowania – harmonogram wykonania** | – | (giữ) |
| `SUBCATEGORY` | `TRAINING` | Fine-Tuning | TRAINING | TRAINING | **Dostrajanie** | – | (giữ) |
| `SUBCATEGORY` | `TRAINENV` | Code-Based Training | TRAINENV | TRAINENV | **Trenowanie oparte na kodzie** | – | (giữ) |
| `SUBCATEGORY` | `EVALUATION` | Automated Evaluation | EVALUATION | EVALUATION | **Ocena automatyczna** | – | (giữ) |
| `SUBCATEGORY` | `ROUTER_CONFIG` | 라우터 설정 | Router Configuration | Router Konfiguracja | **Konfiguracja routera** | Router Konfiguracja | **Konfiguracja routera** |
| `SUBCATEGORY` | `HUMANEVAL` | Human Evaluation | HUMANEVAL | HUMANEVAL | **Ocena ludzka** | – | (giữ) |
| `SUBCATEGORY` | `AGCONFIG` | Service Gateway 설정 | Service Gateway Configuration | Usługa Brama Konfiguracja | **Konfiguracja bramy usług** | Usługa Brama Konfiguracja | **Konfiguracja bramy usług** |
| `SUBCATEGORY` | `MODEL_GROUP` | 모델 그룹 | Model Group | Model Grupa | **Grupa modeli** | Model Grupa | **Grupa modeli** |
| `SVCGRP` | `01` | 빅데이터분석 | BigData Analysis | BigData Analiza | **Analiza Big Data** | BigData Analiza | **Analiza Big Data** |
| `SVCTYPE` | `ZZ` | 서비스 유형 | Service Type | Usługa Typ | **Typ usługi** | Usługa Typ | **Typ usługi** |
| `SYNTHPARAM` | `ZZ` | 합성 파라미터 | Synthesis Parameter | Synthesis Parametr | **Parametr syntezy** | Synthesis Parametr | **Parametr syntezy** |
| `SYNTHPARAMGR` | `ZZ` | 합성 파라미터 그룹 | Synthesis Parameter Group | Synthesis Parametr Grupa | **Grupa parametrów syntezy** | Synthesis Parametr Grupa | **Grupa parametrów syntezy** |
| `SYNTHPARAMGR` | `SYNTHPARAMGR01` | 유사도 기반 필터링 | Similarity-based Filtering | Similarity-based Filtrowanie | **Filtrowanie oparte na podobieństwie** | – | (giữ) |
| `SYNTHPARAMGR` | `SYNTHPARAMGR02` | 데이터 생성 수량 설정 | Data Generation Quantity Setting | Dane Generowanie Quantity Ustawienie | **Ustawienie liczby generowanych danych** | – | (giữ) |
| `SYNTHPARAMGR` | `SYNTHPARAMGR03` | 유사도 기반 필터링 | Similarity-based Filtering | Similarity-based Filtrowanie | **Filtrowanie oparte na podobieństwie** | – | (giữ) |
| `SYNTHPARAMGR` | `SYNTHPARAMGR04` | Overall Quality 평가 상세 설정 | Overall Quality Evaluation Config | Overall Quality Ocena Konfiguracja | **Szczegółowe ustawienia oceny Overall Quality** | Overall Quality Ocena Konfiguracja | **Szczegółowe ustawienia oceny Overall Quality** |
| `SYNTHPARAMGR` | `SYNTHPARAMGR05` | SFT 생성 데이터 형식 | SFT Data Format | SFT Dane Format | **Format danych generowanych SFT** | SFT Dane Format | **Format danych generowanych SFT** |
| `SYNTHPARAMTP` | `ZZ` | 데이터셋 합성 파라미터 유형 | Dataset Synthesis Parameter Type | Zestaw danych Synthesis Parametr Typ | **Typ parametru syntezy zbioru danych** | Zestaw danych Synthesis Parametr Typ | **Typ parametru syntezy zbioru danych** |
| `SYNTHPARAMTP` | `SYNTHPARAMTP03` | 생성방식 | Generation Mode | Generowanie Mode | **Tryb generowania** | Generowanie Mode | **Tryb generowania** |
| `TIMCNT` | `ZZ` | 비전 최소 평가 이미지 갯수 | Vision Minimum Test image | Vision Minimum Test obraz | **Minimalna liczba obrazów oceny wizyjnej** | Vision Minimum Test obraz | **Minimalna liczba obrazów oceny wizyjnej** |
| `TRAIN01` | `ZZ` | 비전 학습상태코드 | Vision Train status code | Vision Train status kod | **Kod statusu trenowania wizyjnego** | Vision Train status kod | **Kod statusu trenowania wizyjnego** |
| `TRAIN01` | `TRAIN01008` | 사전작업실패 | Processing Failed | Przetwarzanie Błąd | **Błąd przetwarzania wstępnego** | Learning Status | **Status trenowania** |
| `TRAIN01` | `TRAIN01009` | 사전작업완료 | Processing Completed | Przetwarzanie Ukończono | **Przetwarzanie wstępne zakończone** | Learning Status | **Status trenowania** |
| `TRAINARTSTAT` | `ZZ` | 학습결과물상태 | Train Artifact Status | Train Artefakt Status | **Status artefaktu trenowania** | Train Artefakt Status | **Status artefaktu trenowania** |
| `TRNHISTCOL` | `TRNHISTCOL01` | 학습일 | Training Date | Trenowanie Data | **Data trenowania** | Trenowanie Data | **Data trenowania** |
| `TRNHISTCOL` | `TRNHISTCOL02` | 학습명 | Training Name | Trenowanie Nazwa | **Nazwa trenowania** | Trenowanie Nazwa | **Nazwa trenowania** |
| `TRNHISTCOL` | `TRNHISTCOL03` | 학습상태 | Training Status | Trenowanie Status | **Status trenowania** | Trenowanie Status | **Status trenowania** |
| `TRNHISTCOL` | `TRNHISTCOL04` | 모델 유형 | Model Type | Model Typ | **Typ modelu** | Model Typ | **Typ modelu** |
| `TRNHISTCOL` | `TRNHISTCOL08` | 확정 모델명 | Confirmed Model Name | Confirmed Model Nazwa | **Nazwa potwierdzonego modelu** | Confirmed Model Nazwa | **Nazwa potwierdzonego modelu** |
| `TRNHISTCOL` | `TRNHISTCOL09` | 학습 기법 | Training Method | Trenowanie Method | **Metoda trenowania** | Trenowanie Method | **Metoda trenowania** |
| `TRNHISTCOL` | `TRNHISTCOL10` | 학습 데이터 | Training Data | Trenowanie Dane | **Dane trenowania** | Trenowanie Dane | **Dane trenowania** |
| `TRNMODELTP` | `ZZ` | 학습 모델 유형 | Train Model Type | Train Model Typ | **Typ modelu trenowania** | Train Model Typ | **Typ modelu trenowania** |
| `TRNMODELTP` | `TRNMODELTP03` | 외부 API 모델 | External API Model | Zewnętrzne API Model | **Model zewnętrznego API** | Zewnętrzne API Model | **Model zewnętrznego API** |
| `TRNRSLTSTAT` | `ZZ` | 스케줄실행상태 | Job Result Status | Zadanie Wynik Status | **Status wykonania harmonogramu** | – | (giữ) |
| `TRNRSLTSTAT` | `5` | 실패/오류 | Failed/Error | Błąd/Błąd | **Niepowodzenie/Błąd** | – | (giữ) |
| `USERAUTH` | `ZZ` | 사용자권한레벨 | User Auth Level | Użytkownik Uwierzytelnianie Level | **Poziom uprawnień użytkownika** | Użytkownik Uwierzytelnianie Level | **Poziom uprawnień użytkownika** |
| `USERAUTH` | `GU` | 모든 사용자 가능 | All User | Wszystkie Użytkownik | **Wszyscy użytkownicy** | Wszystkie Użytkownik | **Wszyscy użytkownicy** |
| `USERCONNPT` | `ZZ` | 사용자접속포탈 | User Connection Portal | Użytkownik Połączenie Portal | **Portal połączenia użytkownika** | Użytkownik Połączenie Portal | **Portal połączenia użytkownika** |
| `USERCONNTY` | `ZZ` | 사용자접속유형 | user connection type | użytkownik połączenie typ | **Typ połączenia użytkownika** | użytkownik połączenie typ | **Typ połączenia użytkownika** |
| `USERCONNTY` | `F` | 로그인실패 | login fail | login błąd | **Błąd logowania** | login błąd | **Błąd logowania** |
| `USEYN` | `ZZ` | 사용여부 | Use status | Użycie status | **Status użycia** | Użycie status | **Status użycia** |
| `USEYN` | `Y` | 사용 | Use | Użycie | **Używane** | Użycie | **Używane** |
| `VERIFYDTL` | `ZZ` | 검증유형 | Verification Detail Code | Verification Szczegóły Kod | **Szczegółowy kod weryfikacji** | Verification Szczegóły Kod | **Szczegółowy kod weryfikacji** |
| `VERIFYDTL` | `VERIFYDTL01` | 유효하지 않은 파일 확장자 | Invalid file extension | Invalid plik extension | **Nieprawidłowe rozszerzenie pliku** | Invalid plik extension | **Nieprawidłowe rozszerzenie pliku** |
| `VERIFYDTL` | `VERIFYDTL02` | 해시 검증 실패 (파일 목록 불일치) | Hash verification failed (mismatch file list) | Hash verification niepowodzenie (mismatch plik lista) | **Weryfikacja hasha nie powiodła się (niezgodna lista plików)** | Hash verification niepowodzenie (mismatch plik lista) | **Weryfikacja hasha nie powiodła się (niezgodna lista plików)** |
| `VERIFYDTL` | `VERIFYDTL03` | 해시 검증 실패 (해시 값 불일치) | Hash verification failed (mismatch hash) | Hash verification niepowodzenie (mismatch hash) | **Weryfikacja hasha nie powiodła się (niezgodna wartość hasha)** | Hash verification niepowodzenie (mismatch hash) | **Weryfikacja hasha nie powiodła się (niezgodna wartość hasha)** |
| `VERIFYDTL` | `VERIFYDTL99` | 해시 검증 실패 (오류. 관리자에게 문의하세요) | Hash verification failed (error. Please contact the administrator.) | Hash verification niepowodzenie (błąd. Skontaktuj się z administratorem.) | **Weryfikacja hasha nie powiodła się (błąd – skontaktuj się z administratorem)** | Hash verification niepowodzenie (błąd. Skontaktuj się z administratorem.) | **Weryfikacja hasha nie powiodła się (błąd – skontaktuj się z administratorem)** |
| `VERIFYREQCD` | `ZZ` | 검증요청코드 | Verification Request Code | Verification Żądanie Kod | **Kod żądania weryfikacji** | Verification Żądanie Kod | **Kod żądania weryfikacji** |
| `VERIFYREQCD` | `CUSTOM` | Foundation 모델등록(Custom) | Foundation Model Registration(Custom) | Foundation Model Rejestracja(Custom) | **Rejestracja modelu Foundation (Custom)** | Foundation Model Rejestracja(Custom) | **Rejestracja modelu Foundation (Custom)** |
| `VERIFYREQCD` | `FLOW` | AI Service 분석환경 | AI Service Analysis Environment | AI Usługa Analiza Środowisko | **Środowisko analityczne AI Service** | AI Usługa Analiza Środowisko | **Środowisko analityczne AI Service** |
| `VERIFYREQCD` | `INFOPS` | LLMOps 추론모델 | LLMOps Inference Model | LLMOps Wnioskowanie Model | **Model wnioskowania LLMOps** | LLMOps Wnioskowanie Model | **Model wnioskowania LLMOps** |
| `VERIFYTYPE` | `ZZ` | 검증유형 | Verification Type | Verification Typ | **Typ weryfikacji** | Verification Typ | **Typ weryfikacji** |
| `VERIFYTYPE` | `VERIFYTYPE01` | 데이터셋 해시 검증 | Dataset Hash Verification | Zestaw danych Hash Verification | **Weryfikacja hasha zbioru danych** | Zestaw danych Hash Verification | **Weryfikacja hasha zbioru danych** |
| `VISIONREQ` | `ZZ` | 비전 학습 요청 정보 | Vision training request config | Vision trenowanie żądanie konfiguracja | **Konfiguracja żądania trenowania wizyjnego** | Vision trenowanie żądanie konfiguracja | **Konfiguracja żądania trenowania wizyjnego** |
| `VISIONTFVER` | `ZZ` | 비전 학습 프레임워크 상세 | Vision training framework detail | Vision trenowanie framework szczegóły | **Szczegóły frameworka trenowania wizyjnego** | Vision trenowanie framework szczegóły | **Szczegóły frameworka trenowania wizyjnego** |
| `VMODELSTAT` | `VMODELSTAT04` | 배포취소 | Deploy Canceled | Wdróż Canceled | **Anulowano wdrożenie** | Wdróż Canceled | **Anulowano wdrożenie** |
| `ZONETYPE` | `ZZ` | 분석환경생성ZONE | Analysis Environment Zone | Analiza Środowisko Zone | **Strefa środowiska analitycznego** | Analiza Środowisko Zone | **Strefa środowiska analitycznego** |
| `ZONETYPE` | `DEV` | 개발 | Development | Deweloperskie | **Rozwój** | Deweloperskie | **Rozwój** |

## Lệnh UPDATE (518 dòng) — ✅ đã chạy 16/09

```sql
SET NAMES utf8mb4;

UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Status żądania środowiska analitycznego', CODE_DESC = 'Status żądania środowiska analitycznego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ANLYENVREQ' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Status K8s środowiska analitycznego', CODE_DESC = 'Status K8s środowiska analitycznego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ANLYENVSTAT' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kończenie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ANLYENVSTAT' AND CODE_ID = 'TERMINATE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Rozwój', CODE_DESC = 'Rozwój systemu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ANLYPROC' AND CODE_ID = '04' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przygotowanie danych', CODE_DESC = 'Zbieranie/przygotowanie danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ANLYPROC' AND CODE_ID = '22' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Speech and Natural Language Processing', CODE_DESC = 'Przetwarzanie mowy i języka naturalnego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ANLYTP' AND CODE_ID = '02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Recommender System', CODE_DESC = 'System rekomendacji', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ANLYTP' AND CODE_ID = '03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'BigData Analysis', CODE_DESC = 'Analiza Big Data', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ANLYTP' AND CODE_ID = '06' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kod statusu żądania zatwierdzenia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'APRVREQSTAT' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Obiekt zatwierdzenia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'APRVTARGET' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Środowisko wnioskowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'APRVTARGET' AND CODE_ID = 'IF' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Harmonogramowanie wnioskowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'APRVTARGET' AND CODE_ID = 'IW' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Szczegóły operacji zatwierdzenia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'APRVTASK' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zmiana endpointu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'APRVTASK' AND CODE_ID = '03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zmiana usługi', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'APRVTASK' AND CODE_ID = '07' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Anuluj wdrożenie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'APRVTASK' AND CODE_ID = '14' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Service Gateway', CODE_DESC = 'Brama usług', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ATFT_TYPE' AND CODE_ID = 'AGENT_GATEWAY' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Super User', CODE_DESC = 'Pełne uprawnienia do obsługi systemu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'AUTHLV' AND CODE_ID = 'SAU' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Poziom uprawnień użytkownika', CODE_DESC = 'Poziom uprawnień użytkownika; uprawnienia do akcji wnioskowania/rejestracji', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'AUTHLV' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Admin User', CODE_DESC = 'Pełne uprawnienia do obsługi systemu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'AUTHLV' AND CODE_ID = 'AU' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'General User', CODE_DESC = 'Ogólne uprawnienia odczytu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'AUTHLV' AND CODE_ID = 'GU' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Status zadania wsadowego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'BATCHSTAT' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Niepowodzenie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'BATCHSTAT' AND CODE_ID = 'FAIL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Opcje rozmytych obrazów', CODE_DESC = 'Opcje rozmytych obrazów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'BLUR_IMG_VAL' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Projekty analityczne', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'BUSINESSTY' AND CODE_ID = 'PRJ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Serving artefaktów', CODE_DESC = 'Serving artefaktów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CATEGORY' AND CODE_ID = 'INFERENCE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wdrażanie artefaktów', CODE_DESC = 'Wdrażanie artefaktów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CATEGORY' AND CODE_ID = 'ATFT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'ENV_ENDPOINT_SYSAUTH_INFER', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CLSPRTKEY' AND CODE_ID = 'ENV_ENDPOINT_SYSAUTH_INFER' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kod firmy', CODE_DESC = 'Kod identyfikujący firmę, np. firmę macierzystą lub klienta', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COMP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Używaj zatwierdzania', CODE_DESC = 'Używaj zatwierdzania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'approval.yn' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Maksymalny czas skanowania plików przed rozpoczęciem pobierania artefaktu (ms)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'artifact.download.max.scan.duration.ms' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Limit czasu połączenia (s)', CODE_DESC = 'Limit czasu połączenia (s)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'connection.connect.timeout' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Czas utrzymania bezczynnego połączenia (s)', CODE_DESC = 'Czas utrzymania bezczynnego połączenia (s)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'connection.keep.alive.duration' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Maksymalna liczba bezczynnych połączeń', CODE_DESC = 'Maksymalna liczba bezczynnych połączeń', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'connection.pool.max.idle' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Limit czasu odczytu (s)', CODE_DESC = 'Limit czasu odczytu (s)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'connection.read.timeout' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Limit czasu zapisu (s)', CODE_DESC = 'Limit czasu zapisu (s)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'connection.write.timeout' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wymagany snapshot zbioru danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'dataset.snapshot.req.yn' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Adres e-mail nadawcy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'email.from.address' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zezwalaj na przesyłanie plików', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'file.upload.yn' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Maksymalny łączny czas żądania zapisu obrazu (min)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'image.save.call.timeout' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Limit czasu połączenia żądania zapisu obrazu (min)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'image.save.connect.timeout' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Limit czasu oczekiwania na odpowiedź żądania zapisu obrazu (min)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'image.save.read.timeout' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Limit czasu wysyłania żądania zapisu obrazu (min)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'image.save.write.timeout' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Maksymalna liczba cyfr Job pipeline', CODE_DESC = 'Maksymalna liczba cyfr Job pipeline', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'jobpipe.maxNumDigit' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Uwierzytelnianie klienta włączone', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'keycloak.clientAuth.useYn' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Domyślne ustawienie IDP Keycloak', CODE_DESC = 'Domyślne ustawienie IDP Keycloak', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'keycloak.federated.providerId' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Domyślny dział rozliczeniowy użytkownika Keycloak (kod wspólny)', CODE_DESC = 'Domyślny dział rozliczeniowy użytkownika Keycloak (kod wspólny)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'keycloak.syncUser.default.billDeptCd' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Domyślny kraj użytkownika Keycloak (kod wspólny)', CODE_DESC = 'Domyślny kraj użytkownika Keycloak (kod wspólny)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'keycloak.syncUser.default.countryCd' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Domyślny język użytkownika Keycloak', CODE_DESC = 'Domyślny język użytkownika Keycloak', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'keycloak.syncUser.default.locale' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Domyślna strefa czasowa użytkownika Keycloak (kod wspólny)', CODE_DESC = 'Domyślna strefa czasowa użytkownika Keycloak (kod wspólny)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'keycloak.syncUser.default.timeZone' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Domyślny poziom uprawnień użytkownika Keycloak (kod wspólny)', CODE_DESC = 'Domyślny poziom uprawnień użytkownika Keycloak (kod wspólny)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'keycloak.syncUser.default.userAuthCd' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Domyślna firma użytkownika Keycloak (kod wspólny)', CODE_DESC = 'Domyślna firma użytkownika Keycloak (kod wspólny)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'keycloak.syncUser.default.userCompCd' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Domyślny dział użytkownika Keycloak', CODE_DESC = 'Domyślny dział użytkownika Keycloak', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'keycloak.syncUser.default.userDeptNm' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Domyślny numer telefonu użytkownika Keycloak', CODE_DESC = 'Domyślny numer telefonu użytkownika Keycloak', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'keycloak.syncUser.default.userPhone' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Synchronizacja użytkowników Keycloak (pull) włączona', CODE_DESC = 'Synchronizacja użytkowników Keycloak (pull) włączona', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'keycloak.syncUser.pull.useYn' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Używaj domyślnego SLO (link-login)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'linklogin.use.default' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zapobiegaj wielokrotnemu logowaniu', CODE_DESC = 'Zapobiegaj wielokrotnemu logowaniu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'login.multilogin.prevent' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Używaj domyślnej strony logowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'loginpage.use.default' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wyświetlanie wersji logo (Y/N)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'logo.logoVersion' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Włącz wysyłanie poczty', CODE_DESC = 'Włącz funkcję wysyłania poczty', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'mail' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Identyfikator uwierzytelniania poczty', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'mail.authentication.id' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Hasło uwierzytelniania poczty', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'mail.authentication.password' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Włącz udostępnianie danych ogłoszeń', CODE_DESC = 'Włącz udostępnianie danych ogłoszeń', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'notice.data.share.yn' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Włącz udostępnianie danych powiadomień', CODE_DESC = 'Włącz udostępnianie danych powiadomień', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'notify.data.share.yn' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Używaj zdarzeń operacyjnych V2', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'portal.use.v2event' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Włącz tworzenie Quartz Job (Y/N)', CODE_DESC = 'Włącz tworzenie Quartz Job (Y/N)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'quartz.job.create.enable.yn' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ścieżka pakietu Quartz Job', CODE_DESC = 'Ścieżka pakietu Quartz Job', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'quartz.job.package' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Lista dozwolonych rozszerzeń plików modelu Refiner', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'refiner.model.file.extension.whitelist' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zastosuj motyw darkhole', CODE_DESC = 'Zastosuj motyw darkhole', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'theme.darkhole.yn' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zastosuj motyw orbitblue', CODE_DESC = 'Zastosuj motyw orbitblue', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'theme.orbitblue.yn' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Identyfikator logowania włączony', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'user.loginId.yn' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Maksymalny poziom hierarchii klasyfikacji Knowledge Lake (nie można zmienić po początkowej konfiguracji)', CODE_DESC = 'Maksymalny poziom ścieżki kategorii KL', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'kl.category.level' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Maksymalny czas oczekiwania Quartz Job na wykonanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'quartz.schedule.acquired.timeout' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Maksymalny dopuszczalny odstęp heartbeat Quartz Job', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'quartz.schedule.heartbeat.timeout' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Limit okresu rezerwacji harmonogramu trenowania (dni)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'training.reserve.period.maximum.limit' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Platforma analizy Big Data', CODE_DESC = 'Platforma analizy Big Data', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONTPLATTY' AND CODE_ID = 'BDP' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ usługi kontraktowej', CODE_DESC = 'Usługa AI / Big Data / analizy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONTPLATTY' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Platforma analizy AI', CODE_DESC = 'Platforma analizy AI', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONTPLATTY' AND CODE_ID = 'AIP' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Usługa analizy', CODE_DESC = 'Usługa analizy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONTPLATTY' AND CODE_ID = 'BAS' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Status kopiowania', CODE_DESC = 'Status kopiowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COPYSTAT' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'M_Klasyfikacja danych', CODE_DESC = 'Klasyfikacja danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATACLSF' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Obraz (etykietowanie)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATACLSF' AND CODE_ID = '98' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Obraz (podpis)', CODE_DESC = 'Obraz (podpis)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATACLSF' AND CODE_ID = '96' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ walidacji kolumn zbioru danych', CODE_DESC = 'Typ walidacji kolumn zbioru danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATACOLVALID' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Walidacja zbioru danych Scorer', CODE_DESC = 'Walidacja zbioru danych Scorer', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATACOLVALID' AND CODE_ID = 'DATAVALID01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Metadane zbioru danych', CODE_DESC = 'Metadane zbioru danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATAMETA' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ metadanych zbioru danych', CODE_DESC = 'Typ metadanych zbioru danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATAMETATP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ modelu', CODE_DESC = 'Typ modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATAMETATP' AND CODE_ID = 'DATAMETATP03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przesyłanie danych lokalnych', CODE_DESC = 'dataset.label.localData', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATAREG' AND CODE_ID = 'LOCAL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kopiowanie danych ze środowiska analitycznego', CODE_DESC = 'dataset.label.analysisEnvironment', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATAREG' AND CODE_ID = 'NAS' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kopiowanie danych z wyniku zadania', CODE_DESC = 'dataset.label.learningEnvironment', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATAREG' AND CODE_ID = 'JOB' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Pliki Paxata', CODE_DESC = 'Wybierz pliki Paxata', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATAREG' AND CODE_ID = 'PAXATA' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kopiowanie danych z zewnętrznego NAS', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATAREG' AND CODE_ID = 'EXTNAS' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd (tworzenie folderu)', CODE_DESC = 'Błąd (tworzenie folderu)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATASTATUS' AND CODE_ID = '01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd (przesyłanie pliku)', CODE_DESC = 'Błąd (przesyłanie pliku)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATASTATUS' AND CODE_ID = '02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd (integracja tworzenia K8s)', CODE_DESC = 'Błąd (integracja tworzenia K8s)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATASTATUS' AND CODE_ID = '03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd (integracja usuwania K8s)', CODE_DESC = 'Błąd (integracja usuwania K8s)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATASTATUS' AND CODE_ID = '05' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Tworzenie', CODE_DESC = 'Tworzenie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATASTATUS' AND CODE_ID = '07' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przetwarzanie (przesyłanie pliku)', CODE_DESC = 'Przetwarzanie (przesyłanie pliku)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATASTATUS' AND CODE_ID = '11' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ syntezy zbioru danych', CODE_DESC = 'Typ syntezy zbioru danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATASYNTHTP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Status syntezy zbioru danych', CODE_DESC = 'Status syntezy zbioru danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATASYTHSTAT' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Etap syntezy zbioru danych', CODE_DESC = 'Etap syntezy zbioru danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATASYTHSTEP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Sparsowano', CODE_DESC = 'Sparsowano', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATASYTHSTEP' AND CODE_ID = 'DATASYTHSTEP01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wygenerowano instrukcje', CODE_DESC = 'Wygenerowano instrukcje', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATASYTHSTEP' AND CODE_ID = 'DATASYTHSTEP04' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przefiltrowano instrukcje', CODE_DESC = 'Przefiltrowano instrukcje', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATASYTHSTEP' AND CODE_ID = 'DATASYTHSTEP05' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wygenerowano odpowiedzi', CODE_DESC = 'Wygenerowano odpowiedzi', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATASYTHSTEP' AND CODE_ID = 'DATASYTHSTEP06' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ klastra DB', CODE_DESC = 'Typ klastra DB', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DBCLSTYPE' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ modelu wdrożenia wizyjnego', CODE_DESC = 'Typ modelu wdrożenia wizyjnego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DEPLOY_MODEL' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ środowiska deweloperskiego', CODE_DESC = 'Typ środowiska deweloperskiego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DEVENVTP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Framework trenowania wizyjnego', CODE_DESC = 'Framework trenowania wizyjnego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLFRAMEWK' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Żądanie kopiowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPDPLYREQ' AND CODE_ID = 'COPY_REQUEST' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Żądanie kopiowania [sukces]', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPDPLYREQ' AND CODE_ID = 'COPY_SUCCESS' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Żądanie kopiowania [błąd]', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPDPLYREQ' AND CODE_ID = 'COPY_FAILED' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kończenie', CODE_DESC = 'Kończenie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPDPLYSTTS' AND CODE_ID = 'TERMINATE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zdefiniowane przez użytkownika', CODE_DESC = 'Zdefiniowane przez użytkownika', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPJOB' AND CODE_ID = 'USER' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Horovod – trenowanie/walidacja', CODE_DESC = 'Horovod – trenowanie/walidacja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPJOB' AND CODE_ID = 'HVD_LEA' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Horovod – trenowanie/walidacja/ocena', CODE_DESC = 'Horovod – trenowanie/walidacja/ocena', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPJOB' AND CODE_ID = 'HVD_VER' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd (tworzenie folderu)', CODE_DESC = 'Błąd (tworzenie folderu)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPJOBSTAS' AND CODE_ID = '01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd (tworzenie param)', CODE_DESC = 'Błąd (tworzenie param)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPJOBSTAS' AND CODE_ID = '02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd (żądanie)', CODE_DESC = 'Błąd (żądanie)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPJOBSTAS' AND CODE_ID = '03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd (wykonanie)', CODE_DESC = 'Błąd (wykonanie)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPJOBSTAS' AND CODE_ID = '13' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd serwera', CODE_DESC = 'Błąd serwera', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPJOBSTAS' AND CODE_ID = '99' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Projekt – środowisko deweloperskie', CODE_DESC = 'Projekt – środowisko deweloperskie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPNODETP' AND CODE_ID = 'PROJECT-DEV' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Projekt – usługa', CODE_DESC = 'Projekt – usługa', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPNODETP' AND CODE_ID = 'PROJECT-INF' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Projekt – trenowanie', CODE_DESC = 'Projekt – trenowanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPNODETP' AND CODE_ID = 'PROJECT-TRAIN' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Środowisko deweloperskie', CODE_DESC = 'Środowisko deweloperskie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPNODETP' AND CODE_ID = 'DEV' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Usługa', CODE_DESC = 'Usługa', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPNODETP' AND CODE_ID = 'INF' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'M_Status projektu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPPRJSTTS' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd tworzenia katalogu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPPRJSTTS' AND CODE_ID = 'DIRCRE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd usuwania środowiska analitycznego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPPRJSTTS' AND CODE_ID = 'ANLYENVDEL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd usuwania katalogu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPPRJSTTS' AND CODE_ID = 'DIRDEL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Metoda wdrożenia modelu', CODE_DESC = 'Metoda wdrożenia modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DPLY01' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Metryka syntezy zbioru danych', CODE_DESC = 'Metryka syntezy zbioru danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DTSYNTHMETRC' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Tryb syntezy zbioru danych', CODE_DESC = 'Tryb syntezy zbioru danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DTSYNTHMODE' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Środowisko deweloperskie', CODE_DESC = 'Środowisko deweloperskie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ENV' AND CODE_ID = 'DEV' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kod błędu trenowania wizyjnego', CODE_DESC = 'Kod błędu trenowania wizyjnego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ERRTRAIN' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Niezgodność obrazu', CODE_DESC = 'Błąd podczas trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ERRTRAIN' AND CODE_ID = 'ERRTRAIN003' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wystąpił błąd', CODE_DESC = 'Błąd podczas trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ERRTRAIN' AND CODE_ID = 'ERRTRAIN004' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd komunikacji z serwerem trenowania', CODE_DESC = 'Błąd podczas trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ERRTRAIN' AND CODE_ID = 'ERRTRAIN005' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd pliku przetwarzania wstępnego obrazu', CODE_DESC = 'Błąd podczas trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ERRTRAIN' AND CODE_ID = 'ERRTRAIN008' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kod błędu żądania trenowania', CODE_DESC = 'Kod błędu żądania trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ERRTRAINREQ' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd komunikacji z serwerem trenowania', CODE_DESC = 'Błąd żądania trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ERRTRAINREQ' AND CODE_ID = 'ERRREQ003' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd kopiowania pliku modelu', CODE_DESC = 'Błąd żądania trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ERRTRAINREQ' AND CODE_ID = 'ERRREQ005' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd podziału danych lub tworzenia listy obrazów', CODE_DESC = 'Błąd żądania trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ERRTRAINREQ' AND CODE_ID = 'ERRREQ006' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd tworzenia pliku json żądania', CODE_DESC = 'Błąd tworzenia pliku json żądania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ERRTRAINREQ' AND CODE_ID = 'ERRREQ007' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd rejestracji trenowania MLDL', CODE_DESC = 'Błąd rejestracji trenowania MLDL', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ERRTRAINREQ' AND CODE_ID = 'ERRREQ008' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd rejestracji harmonogramu trenowania MLDL', CODE_DESC = 'Błąd rejestracji harmonogramu trenowania MLDL', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ERRTRAINREQ' AND CODE_ID = 'ERRREQ009' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przekroczono quota projektu MLDL', CODE_DESC = 'Przekroczono quota projektu MLDL', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ERRTRAINREQ' AND CODE_ID = 'ERRREQ010' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kod statusu oceny wizyjnej', CODE_DESC = 'Kod statusu oceny wizyjnej', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVAL01' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przygotowanie oceny', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVAL01' AND CODE_ID = 'EVAL01001' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd żądania oceny', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVAL01' AND CODE_ID = 'EVAL01005' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Szczegółowy kod statusu oceny wizyjnej', CODE_DESC = 'Szczegółowy kod statusu oceny wizyjnej', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVAL02' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zapisywanie wyniku', CODE_DESC = 'Zapisywanie wyniku', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVAL02' AND CODE_ID = '00' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd parametrów', CODE_DESC = 'Błąd parametrów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVAL02' AND CODE_ID = '01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Nieznany błąd', CODE_DESC = 'Nieznany błąd', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVAL02' AND CODE_ID = '09' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kod klasyfikacji oceny', CODE_DESC = 'Kod klasyfikacji oceny', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVALDIVCD' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ocena Benchmark', CODE_DESC = 'Ocena Benchmark', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVALDIVCD' AND CODE_ID = 'BENCHMARK' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ocena Custom', CODE_DESC = 'Ocena Custom', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVALDIVCD' AND CODE_ID = 'CUSTOM' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ocena AI Service', CODE_DESC = 'Ocena AI Service', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVALDIVCD' AND CODE_ID = 'AISERVICE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ocena zbioru danych', CODE_DESC = 'Ocena zbioru danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVALDIVCD' AND CODE_ID = 'DATASET' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kolumna tablicy wyników oceny', CODE_DESC = 'Kolumna tablicy wyników oceny', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVALLBCOL' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ modelu', CODE_DESC = 'Typ modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVALLBCOL' AND CODE_ID = 'EVALLBCOL02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Rozmiar modelu', CODE_DESC = 'Rozmiar modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVALLBCOL' AND CODE_ID = 'EVALLBCOL04' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Preset oceny', CODE_DESC = 'Preset oceny', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVALPRESET' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ocena LLM', CODE_DESC = 'Ocena LLM', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVALTARGETTP' AND CODE_ID = 'EVALTARGETTP01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ocena AI Service', CODE_DESC = 'Ocena AI Service', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVALTARGETTP' AND CODE_ID = 'EVALTARGETTP02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ocena zbioru danych', CODE_DESC = 'Ocena zbioru danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVALTARGETTP' AND CODE_ID = 'EVALTARGETTP03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ocena Embedding', CODE_DESC = 'Ocena Embedding', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVALTARGETTP' AND CODE_ID = 'EVALTARGETTP04' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ocena Reranker', CODE_DESC = 'Ocena Reranker', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVALTARGETTP' AND CODE_ID = 'EVALTARGETTP05' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Akcja zdarzenia', CODE_DESC = 'Akcja zdarzenia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_ACTION' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Żądanie zatwierdzenia', CODE_DESC = 'Żądanie zatwierdzenia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_ACTION' AND CODE_ID = 'NA' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zatwierdzono', CODE_DESC = 'Zatwierdzono', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_ACTION' AND CODE_ID = 'AR' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Odrzucono zatwierdzenie', CODE_DESC = 'Odrzucono zatwierdzenie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_ACTION' AND CODE_ID = 'RR' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zbieranie', CODE_DESC = 'Zbieranie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_ACTION' AND CODE_ID = 'COLLECTION' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wdrożenie', CODE_DESC = 'Wdrożenie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_ACTION' AND CODE_ID = 'DEPLOY' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Udostępnienie', CODE_DESC = 'Udostępnienie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_ACTION' AND CODE_ID = 'SHARE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Rejestracja w Hub', CODE_DESC = 'Rejestracja w Hub', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_ACTION' AND CODE_ID = 'PRODREADY' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Żądanie klucza', CODE_DESC = 'Żądanie klucza', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_ACTION' AND CODE_ID = 'KEYREQ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zmiana statusu', CODE_DESC = 'Zmiana statusu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_ACTION' AND CODE_ID = 'CHANGE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Rejestracja klucza', CODE_DESC = 'Rejestracja klucza', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_ACTION' AND CODE_ID = 'KEYREG' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd sprawdzania statusu', CODE_DESC = 'Błąd sprawdzania statusu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_ACTION' AND CODE_ID = 'CHECKFAIL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Poziom zdarzenia', CODE_DESC = 'Poziom zdarzenia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_LEVEL' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Informacja', CODE_DESC = 'Informacja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_LEVEL' AND CODE_ID = 'INFO' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ źródła zdarzenia', CODE_DESC = 'Typ źródła zdarzenia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_SOURCE' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Środowisko deweloperskie', CODE_DESC = 'Środowisko analityczne', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_SOURCE' AND CODE_ID = 'ANLYENV' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przesyłanie zbioru danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_SOURCE' AND CODE_ID = 'DSUPLOADFILTER' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wyodrębnianie zbioru danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_SOURCE' AND CODE_ID = 'DSEXTRACT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Obraz F/W', CODE_DESC = 'Obraz F/W', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_SOURCE' AND CODE_ID = 'IMAGE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ocena ludzka', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_SOURCE' AND CODE_ID = 'HUMANEVAL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zadanie wsadowe', CODE_DESC = 'Zadanie wsadowe', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_SOURCE' AND CODE_ID = 'BATCH' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Harmonogramowanie wnioskowania', CODE_DESC = 'Harmonogramowanie wnioskowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_SOURCE' AND CODE_ID = 'INFERSCH' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Serving produkcyjny', CODE_DESC = 'Serving wnioskowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_SOURCE' AND CODE_ID = 'SERVING' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Brama usług', CODE_DESC = 'Brama usług', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_SOURCE' AND CODE_ID = 'SERVICEGATEWAY' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ zdarzenia', CODE_DESC = 'Typ zdarzenia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_TYPE' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wywołanie wewnętrznego API', CODE_DESC = 'Wywołanie wewnętrznego API', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_TYPE' AND CODE_ID = 'API_CALL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Niepowodzenie', CODE_DESC = 'Niepowodzenie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_TYPE' AND CODE_ID = 'FAIL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wystąpienie zdarzenia', CODE_DESC = 'Wystąpienie zdarzenia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVTPROSTTS' AND CODE_ID = '01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Status przetwarzania zdarzenia', CODE_DESC = 'Status przetwarzania zdarzenia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVTPROSTTS' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Działanie zakończone', CODE_DESC = 'Działanie zakończone', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVTPROSTTS' AND CODE_ID = '04' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kod typu usługi demonstracyjnej', CODE_DESC = 'Kod typu usługi demonstracyjnej', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EXPRSVCTP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Status dostępu', CODE_DESC = 'Status dostępu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EXT_ACCESS_STATUS' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ dostępu', CODE_DESC = 'Typ dostępu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EXT_ACCESS_TYPE' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Port zewnętrzny', CODE_DESC = 'Port zewnętrzny', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EXT_ACCESS_TYPE' AND CODE_ID = 'EXTPORT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ FAQ', CODE_DESC = 'Usługa AI / Big Data / analizy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'FAQTY' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zbiór danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'FAQTY' AND CODE_ID = 'DATASET' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Środowisko analityczne', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'FAQTY' AND CODE_ID = 'ENV' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Tworzenie platformy', CODE_DESC = 'Tworzenie platformy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'FAQTY' AND CODE_ID = 'PLATFORM' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Treści szkodliwe', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'FTCTGR' AND CODE_ID = 'SAFETY' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kategoria filtra', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'FTCTGR' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zakres stosowania filtra LLM', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'FTLLMASCOPE' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ metody filtrowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'FTMTYPE' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Service Gateway', CODE_DESC = 'Brama usług', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'FWTYPE' AND CODE_ID = 'AGENT_GATEWAY' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kategoria AIService Flow', CODE_DESC = 'Kategoria AIService Flow', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'GEN_FLW_TYPE' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Obsługa klienta', CODE_DESC = 'Obsługa klienta', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'GEN_FLW_TYPE' AND CODE_ID = '4' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ Route', CODE_DESC = 'Typ Route', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'HTTP_ROUTE_TYPE' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ sprzętu wnioskowania wizyjnego', CODE_DESC = 'Typ sprzętu wnioskowania wizyjnego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'HW_TYPE' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ obrazu', CODE_DESC = 'Typ obrazu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'IMG01' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Walidacja przy zatwierdzaniu grupy obrazów Detection', CODE_DESC = 'Walidacja przy zatwierdzaniu grupy obrazów Detection', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'IMGGRP_CONFM' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Mapowanie obrazów F/W', CODE_DESC = 'Mapowanie obrazów F/W', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'IMGMAPINFO' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Domyślny – ocena Agent', CODE_DESC = 'Domyślny – ocena Agent', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'IMGMAPINFO' AND CODE_ID = 'AGENT_DEFAULT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Domyślny – ocena bezpieczeństwa', CODE_DESC = 'Domyślny – ocena bezpieczeństwa', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'IMGMAPINFO' AND CODE_ID = 'SECURE_DEFAULT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Sposób wyboru obrazów do trenowania wizyjnego', CODE_DESC = 'Sposób wyboru obrazów do trenowania wizyjnego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'IMGSLCTTP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wybór osobno obrazów do trenowania/walidacji/oceny', CODE_DESC = 'Typ wyboru obrazów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'IMGSLCTTP' AND CODE_ID = 'MANUAL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kod typu obrazu', CODE_DESC = 'Kod typu obrazu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'IMGTPCD' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wspólne', CODE_DESC = 'Wspólne', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'IMGTY' AND CODE_ID = 'COMN' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Niestandardowy (użytkownik)', CODE_DESC = 'Niestandardowy (użytkownik)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'IMGTY' AND CODE_ID = 'USER' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Rozwój / trenowanie', CODE_DESC = 'Rozwój / trenowanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'IMGUSG' AND CODE_ID = 'DEV' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przeznaczenie obrazu', CODE_DESC = 'Przeznaczenie obrazu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'IMGUSG' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Status środowiska wnioskowania', CODE_DESC = 'Status tworzenia środowiska wnioskowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFERENVSTAT' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Status modelu wnioskowania', CODE_DESC = 'Status tworzenia modelu wnioskowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFERMODSTAT' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Liczba replik środowiska wnioskowania', CODE_DESC = 'Liczba replik środowiska wnioskowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFERREPLICA' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wynik wykonania środowiska wnioskowania', CODE_DESC = 'Wynik wykonania środowiska wnioskowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFERRUNRST' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd (katalog)', CODE_DESC = 'Błąd tworzenia katalogu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFSCHSTAT' AND CODE_ID = '01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd (param.json)', CODE_DESC = 'Błąd tworzenia param.json', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFSCHSTAT' AND CODE_ID = '02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd (wykonanie)', CODE_DESC = 'Błąd podczas wykonania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFSCHSTAT' AND CODE_ID = '13' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd serwera', CODE_DESC = 'Błąd serwera', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFSCHSTAT' AND CODE_ID = '99' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Tryb usługi wnioskowania', CODE_DESC = 'Tryb usługi wnioskowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFSVCMODE' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Produkcja', CODE_DESC = 'Produkcja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFSVCMODE' AND CODE_ID = 'PROD' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Środowisko serwowania wnioskowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFUSAGE' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Środowisko testowe', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFUSAGE' AND CODE_ID = 'TEST' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Środowisko produkcyjne', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFUSAGE' AND CODE_ID = 'PROD' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Środowisko ogólne', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFUSAGE' AND CODE_ID = 'BOTH' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ inspekcji trenowania wizyjnego', CODE_DESC = 'Typ inspekcji trenowania wizyjnego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INSPTY' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Segmentation', CODE_DESC = 'Typ inspekcji', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INSPTY' AND CODE_ID = 'SGMT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Detection', CODE_DESC = 'Typ inspekcji', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INSPTY' AND CODE_ID = 'DETC' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kategoria instancji', CODE_DESC = 'Kategoria instancji', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INSTCATEGORY' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zarządzanie zakresem', CODE_DESC = 'Zarządzanie zakresem', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ISSUETP' AND CODE_ID = '001' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zarządzanie harmonogramem', CODE_DESC = 'Zarządzanie harmonogramem', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ISSUETP' AND CODE_ID = '002' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zarządzanie kosztami', CODE_DESC = 'Zarządzanie kosztami', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ISSUETP' AND CODE_ID = '003' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zarządzanie jakością', CODE_DESC = 'Zarządzanie jakością', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ISSUETP' AND CODE_ID = '004' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zarządzanie personelem', CODE_DESC = 'Zarządzanie personelem', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ISSUETP' AND CODE_ID = '005' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zarządzanie ryzykiem', CODE_DESC = 'Zarządzanie ryzykiem', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ISSUETP' AND CODE_ID = '007' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zarządzanie zaopatrzeniem', CODE_DESC = 'Zarządzanie zaopatrzeniem', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ISSUETP' AND CODE_ID = '008' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Dane', CODE_DESC = 'Dane', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ISSUETP' AND CODE_ID = '009' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przeznaczenie zadania', CODE_DESC = 'Przeznaczenie zadania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'JOBUSAGE' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Rejestracja modelu', CODE_DESC = 'Rejestracja modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'JOBUSAGE' AND CODE_ID = 'DOWNLOAD' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Synteza zbioru danych', CODE_DESC = 'Synteza zbioru danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'JOBUSAGE' AND CODE_ID = 'SYNTHESIS' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ grupy uprawnień KL', CODE_DESC = 'Typ grupy uprawnień KL', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLAUTHGRPTP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Cykl batcha KL', CODE_DESC = 'Cykl batcha KL', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLBATCHPERID' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'dzień', CODE_DESC = 'dzień', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLBATCHPERID' AND CODE_ID = 'D' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'miesiąc (wybrany dzień)', CODE_DESC = 'Miesiąc (wybrany dzień)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLBATCHPERID' AND CODE_ID = 'MD' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ udostępniania chunkera', CODE_DESC = 'Typ udostępniania chunkera', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLCHKPROG' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ chunkera', CODE_DESC = 'Typ chunkera', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLCHKTYPE' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Usunięcie kategorii', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLDELREQTYPE' AND CODE_ID = 'CATEGORY' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Metadane użytkownika dokumentu (do embeddingu)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLDOCATTR' AND CODE_ID = '03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd (tworzenie folderu)', CODE_DESC = 'Błąd (tworzenie folderu)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLJOBSTAS' AND CODE_ID = '01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd (tworzenie param)', CODE_DESC = 'Błąd (tworzenie param)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLJOBSTAS' AND CODE_ID = '02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd (żądanie)', CODE_DESC = 'Błąd (żądanie)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLJOBSTAS' AND CODE_ID = '03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zapisywanie danych', CODE_DESC = 'Zapisywanie danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLJOBSTAS' AND CODE_ID = '17' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd serwera', CODE_DESC = 'Błąd serwera', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLJOBSTAS' AND CODE_ID = '99' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ ładowania KL', CODE_DESC = 'Typ ładowania KL', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLLOADTYPE' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ładowanie zmian', CODE_DESC = 'Ładowanie zmian', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLLOADTYPE' AND CODE_ID = 'CHANGE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ parsera niestandardowego', CODE_DESC = 'Typ parsera niestandardowego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLPARCUSTYPE' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ udostępniania parsera', CODE_DESC = 'Typ udostępniania parsera', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLPARPROG' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ parsera', CODE_DESC = 'Typ parsera', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLPARTYPE' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Rozszerzenie podstawowe', CODE_DESC = 'Parser z rozszerzeniem podstawowym (OCR)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLPARTYPE' AND CODE_ID = 'EXTENSION' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Obraz (LLM)', CODE_DESC = 'Parser obrazów (LLM)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLPARTYPE' AND CODE_ID = 'LLM' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zapisywanie danych', CODE_DESC = 'Zapisywanie danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLPIPELINE01' AND CODE_ID = 'KLPIPELINE01006' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Domyślna liczba procesów pipeline', CODE_DESC = 'Domyślna liczba procesów pipeline', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLPROCESSCNT' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Elementy filtra ekranu wyszukiwania KL', CODE_DESC = 'Elementy filtra ekranu wyszukiwania KL', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLSEARCHFLT' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Elementy wyświetlane w wynikach wyszukiwania KL', CODE_DESC = 'Elementy wyświetlane w wynikach wyszukiwania KL', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLSEARCHRSLT' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Generate', CODE_DESC = 'Generowanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KL_PRMPT_TP' AND CODE_ID = 'G' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Question Rebuild', CODE_DESC = 'Przebudowa pytania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KL_PRMPT_TP' AND CODE_ID = 'Q' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Translate', CODE_DESC = 'Tłumaczenie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KL_PRMPT_TP' AND CODE_ID = 'T' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Question Rebuild & Translate', CODE_DESC = 'Przebudowa pytania i tłumaczenie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KL_PRMPT_TP' AND CODE_ID = 'QT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ etykiety', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LABELTP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kod języka', CODE_DESC = 'Kod języka', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LANG' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Sposób wyboru danych', CODE_DESC = 'Sposób wyboru danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMDATASLCT' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wybór osobno danych do trenowania/walidacji', CODE_DESC = 'Wybór osobno danych do trenowania/walidacji', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMDATASLCT' AND CODE_ID = 'MANUAL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Status generowania zbioru danych LLM', CODE_DESC = 'Status generowania zbioru danych LLM', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMDATASTAT' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zbiór danych potwierdzony', CODE_DESC = 'Zbiór danych potwierdzony', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMDATASTAT' AND CODE_ID = 'LLMDATASTAT05' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ danych', CODE_DESC = 'Typ danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMDATATP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Dane do trenowania/walidacji', CODE_DESC = 'Dane do trenowania/walidacji', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMDATATP' AND CODE_ID = 'LLMDATATP01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Dane do trenowania', CODE_DESC = 'Dane do trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMDATATP' AND CODE_ID = 'LLMDATATP02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Dane do walidacji', CODE_DESC = 'Dane do walidacji', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMDATATP' AND CODE_ID = 'LLMDATATP03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Status wdrożenia modelu Foundation LLMOps', CODE_DESC = 'Status wdrożenia modelu Foundation LLMOps', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMDPLYSTAT' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Status duplikowania modelu LLMOps', CODE_DESC = 'Status duplikowania modelu LLMOps', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMDUPLSTAT' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Szczegóły statusu duplikowania modelu LLMOps', CODE_DESC = 'Szczegóły statusu duplikowania modelu LLMOps', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMDUPSTDTL' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Duplikowanie modelu Base (Foundation)', CODE_DESC = 'Duplikowanie modelu Base (Foundation)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMDUPSTDTL' AND CODE_ID = 'LLMDUPSTDTL01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Duplikowanie modelu Base', CODE_DESC = 'Duplikowanie modelu Base', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMDUPSTDTL' AND CODE_ID = 'LLMDUPSTDTL02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Duplikowanie modelu Adapter', CODE_DESC = 'Duplikowanie modelu Adapter', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMDUPSTDTL' AND CODE_ID = 'LLMDUPSTDTL03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zbiory danych użytkownika', CODE_DESC = 'Ocena z użyciem wybranego zbioru danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMEVALDATA' AND CODE_ID = 'CUSTOM' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Status oceny', CODE_DESC = 'Status oceny', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMEVALSTAT' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Grupa typów oceny', CODE_DESC = 'Grupa typów oceny', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMEVALTPGRP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Rozumowanie logiczne i matematyczne', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMEVALTPGRP' AND CODE_ID = 'LLMEVALTPGRP01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wnioskowanie kontekstowe', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMEVALTPGRP' AND CODE_ID = 'LLMEVALTPGRP02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wiedza i język', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMEVALTPGRP' AND CODE_ID = 'LLMEVALTPGRP03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wykonywanie instrukcji', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMEVALTPGRP' AND CODE_ID = 'LLMEVALTPGRP05' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Użycie narzędzi', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMEVALTPGRP' AND CODE_ID = 'LLMEVALTPGRP07' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd przetwarzania systemowego', CODE_DESC = 'Wystąpił niesklasyfikowany wyjątek lub przejściowy błąd systemu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMEXTERR' AND CODE_ID = 'LLMEXTERR01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Status wyodrębniania zbioru danych LLM', CODE_DESC = 'Status wyodrębniania zbioru danych LLM', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMEXTSTAT' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd wyodrębniania', CODE_DESC = 'Błąd wyodrębniania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMEXTSTAT' AND CODE_ID = 'LLMEXTSTAT03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ocena pojedyncza', CODE_DESC = 'Ocena pojedyncza', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMHEVALTP' AND CODE_ID = 'LLMHEVALTP01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ocena porównawcza', CODE_DESC = 'Ocena porównawcza', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMHEVALTP' AND CODE_ID = 'LLMHEVALTP02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wywołanie API (produkcja)', CODE_DESC = 'Wywołanie API (produkcja)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMHEVARUNTP' AND CODE_ID = 'LLMHEVARUNTP02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Uruchom lokalnie', CODE_DESC = 'Uruchom lokalnie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMHEVARUNTP' AND CODE_ID = 'LLMHEVARUNTP03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Model zewnętrznego API', CODE_DESC = 'Model zewnętrznego API', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMHEVMLDTP' AND CODE_ID = 'LLMHEVMLDTP01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wysłano powiadomienie o ocenie', CODE_DESC = 'Wysłano powiadomienie o ocenie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMHEVPRSTAT' AND CODE_ID = 'LLMHEVPRSTAT01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Sprawdzono powiadomienie o ocenie', CODE_DESC = 'Sprawdzono powiadomienie o ocenie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMHEVPRSTAT' AND CODE_ID = 'LLMHEVPRSTAT02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Rozpoczęto ocenę', CODE_DESC = 'Rozpoczęto ocenę', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMHEVPRSTAT' AND CODE_ID = 'LLMHEVPRSTAT03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zakończono ocenę', CODE_DESC = 'Zakończono ocenę', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMHEVPRSTAT' AND CODE_ID = 'LLMHEVPRSTAT04' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kod grupy hiperparametrów', CODE_DESC = 'Kod grupy hiperparametrów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMHPGRP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ocena i zapis trenowanego modelu', CODE_DESC = 'Ocena i zapis trenowanego modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMHPGRP' AND CODE_ID = 'LLMHPGRP03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wykonanie trenowania', CODE_DESC = 'Wykonanie trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMHPGRP' AND CODE_ID = 'LLMHPGRP04' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Minimalna poprawa metryki wydajności modelu uwzględniana przez early stopping', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMHYPPARAM' AND CODE_ID = 'LLMHYPPARAM_02_12' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Metryka oceny', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMHYPPARAM' AND CODE_ID = 'LLMHYPPARAM_03_4' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ wnioskowania', CODE_DESC = 'Typ wnioskowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMINFTP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Aplikacja wnioskowania (Gunicorn)', CODE_DESC = 'Aplikacja wnioskowania (Gunicorn)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMINFTP' AND CODE_ID = 'LLMINFTP01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Aplikacja wnioskowania (API)', CODE_DESC = 'Aplikacja wnioskowania (API)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMINFTP' AND CODE_ID = 'LLMINFTP02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Aplikacja wnioskowania (vLLM)', CODE_DESC = 'Aplikacja wnioskowania (vLLM)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMINFTP' AND CODE_ID = 'LLMINFTP03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Serwer wnioskowania vLLM', CODE_DESC = 'Serwer wnioskowania vLLM', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMINFTP' AND CODE_ID = 'LLMINFTP04' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Serwer wnioskowania vLLM (LoRA)', CODE_DESC = 'Serwer wnioskowania vLLM (LoRA)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMINFTP' AND CODE_ID = 'LLMINFTP05' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Aplikacja wnioskowania (TEI)', CODE_DESC = 'Aplikacja wnioskowania (TEI)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMINFTP' AND CODE_ID = 'LLMINFTP06' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Serwer wnioskowania TEI', CODE_DESC = 'Serwer wnioskowania TEI', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMINFTP' AND CODE_ID = 'LLMINFTP07' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Serwer wnioskowania Keylook', CODE_DESC = 'Serwer wnioskowania Keylook', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMINFTP' AND CODE_ID = 'LLMINFTP08' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Serwer wnioskowania Furiosa-LLM', CODE_DESC = 'Serwer wnioskowania Furiosa-LLM', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMINFTP' AND CODE_ID = 'LLMINFTP12' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Parametry modelu LLMOps', CODE_DESC = 'Parametry modelu LLMOps', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMMDLPARAM' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ modelu dostrajania', CODE_DESC = 'Typ modelu dostrajania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMMODELTP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kryterium statystyk pomiaru LLM', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMMTRGRP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Nazwa modelu', CODE_DESC = 'Nazwa modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMODELSCH' AND CODE_ID = 'MODELNM' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Analysis Env', CODE_DESC = 'Środowisko analityczne', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMOPSREQ' AND CODE_ID = 'PARAM_JOB_02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Status rejestracji modelu bazowego', CODE_DESC = 'Status rejestracji modelu bazowego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMREGSTAT' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd żądania rejestracji', CODE_DESC = 'Błąd żądania rejestracji', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMREGSTAT' AND CODE_ID = 'LLMREGSTAT02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Layout Detection', CODE_DESC = 'Detekcja układu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMSUBMDLTP' AND CODE_ID = 'LAYOUT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Vision-Language Model', CODE_DESC = 'Model wizyjno-językowy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMSUBMDLTP' AND CODE_ID = 'VLM' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Grupa technik trenowania', CODE_DESC = 'Grupa technik trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMTECHGROUP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Klasyfikacja dostrajania', CODE_DESC = 'Klasyfikacja dostrajania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMTRAINCLSF' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Metoda trenowania', CODE_DESC = 'Metoda trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMTUNINGTP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ocena z użyciem LLM po wnioskowaniu wsadowym', CODE_DESC = 'Ocena z użyciem LLM po wnioskowaniu wsadowym', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMUSREVALTP' AND CODE_ID = 'LLMUSREVALTP01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wnioskowanie wsadowe', CODE_DESC = 'Wnioskowanie wsadowe', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMUSREVALTP' AND CODE_ID = 'LLMUSREVALTP02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ocena z użyciem LLM', CODE_DESC = 'Ocena z użyciem LLM', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMUSREVALTP' AND CODE_ID = 'LLMUSREVALTP03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ danych', CODE_DESC = 'Typ danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LVMDATATP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Dane do trenowania/walidacji', CODE_DESC = 'Dane do trenowania/walidacji', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LVMDATATP' AND CODE_ID = 'LVMDATATP01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Dane do trenowania', CODE_DESC = 'Dane do trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LVMDATATP' AND CODE_ID = 'LVMDATATP02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Dane do walidacji', CODE_DESC = 'Dane do walidacji', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LVMDATATP' AND CODE_ID = 'LVMDATATP03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ modelu bazowego', CODE_DESC = 'Typ modelu bazowego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LVMHYPPARAM' AND CODE_ID = 'LVMHYPPARAM_01_1' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Prompt walidacji', CODE_DESC = 'Prompt walidacji', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LVMHYPPARAM' AND CODE_ID = 'LVMHYPPARAM_01_3' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Nazwa klasy', CODE_DESC = 'Nazwa klasy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LVMHYPPARAM' AND CODE_ID = 'LVMHYPPARAM_01_5' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Nazwa wyjścia', CODE_DESC = 'Nazwa wyjścia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LVMHYPPARAM' AND CODE_ID = 'LVMHYPPARAM_01_6' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Rozmiar batcha', CODE_DESC = 'Rozmiar batcha', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LVMHYPPARAM' AND CODE_ID = 'LVMHYPPARAM_01_7' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Parametry modelu LVMOps', CODE_DESC = 'Parametry modelu LVMOps', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LVMMDLPARAM' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Nazwa modelu', CODE_DESC = 'Nazwa modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LVMODELSCH' AND CODE_ID = 'MODELNM' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kod statusu dostrajania LVM', CODE_DESC = 'Kod statusu dostrajania LVM', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LVMTRAIN01' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Metoda trenowania', CODE_DESC = 'Metoda trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LVMTUNINGTP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kategoria MCP Server', CODE_DESC = 'Kategoria MCP Server', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MCPSRVCTGR' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Obsługa klienta', CODE_DESC = 'Obsługa klienta', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MCPSRVCTGR' AND CODE_ID = '4' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ dashboardu modelu', CODE_DESC = 'Typ dashboardu modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MDLDASHTYPE' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Poziom uprawnień roli członka projektu', CODE_DESC = 'Poziom uprawnień roli członka projektu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MEMBERAUTH' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Rozwój', CODE_DESC = 'Rozwój', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'METERINGZONE' AND CODE_ID = 'DEV' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Rozwój', CODE_DESC = 'Rozwój', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'METERING_ENV' AND CODE_ID = 'DEV' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przewodnik użytkownika', CODE_DESC = 'Przewodnik użytkownika', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MNLTY' AND CODE_ID = 'USRGUD' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Klasyfikacja podręczników', CODE_DESC = 'Klasyfikacja podręczników', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MNLTY' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ trenowania wizyjnego', CODE_DESC = 'Typ trenowania wizyjnego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELCLASS' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Metadane modelu', CODE_DESC = 'Metadane modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELMETA' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Grupa metadanych modelu', CODE_DESC = 'Grupa metadanych modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELMETAGRP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zakres zastosowania modelu', CODE_DESC = 'Zakres zastosowania modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELMETAGRP' AND CODE_ID = 'MODELMETAGRP02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ metadanych modelu', CODE_DESC = 'Typ metadanych modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELMETATP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Producent modelu trenowania wizyjnego', CODE_DESC = 'Producent modelu trenowania wizyjnego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELMKR' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'User Model', CODE_DESC = 'Model użytkownika', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELMKR' AND CODE_ID = 'MK4' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kod statusu konwersji modelu wizyjnego', CODE_DESC = 'Kod statusu konwersji modelu wizyjnego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELOPT01' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd żądania konwersji', CODE_DESC = 'Błąd żądania konwersji', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELOPT01' AND CODE_ID = 'MODELOPT01002' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Bezpośrednie przesłanie', CODE_DESC = 'Przesłanie z menu zarządzania rejestracją modeli', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELREG' AND CODE_ID = 'OFFLINE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Train', CODE_DESC = 'Podniesienie wersji po zakończeniu oceny modelu kandydującego w menu oceny/potwierdzania modeli', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELREG' AND CODE_ID = 'RETRAIN' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Potwierdzenie modelu', CODE_DESC = 'Podniesienie wersji po zakończeniu oceny potwierdzonego modelu w menu oceny/potwierdzania modeli', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELREG' AND CODE_ID = 'TRAIN' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd (usuwanie przed utworzeniem folderu)', CODE_DESC = 'Błąd (usuwanie przed utworzeniem folderu)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELSTATUS' AND CODE_ID = '01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd (tworzenie folderu)', CODE_DESC = 'Błąd (tworzenie folderu)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELSTATUS' AND CODE_ID = '02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd (kopiowanie)', CODE_DESC = 'Błąd (kopiowanie)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELSTATUS' AND CODE_ID = '03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd (tworzenie pliku parametrów)', CODE_DESC = 'Błąd (tworzenie pliku parametrów)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELSTATUS' AND CODE_ID = '04' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd (usuwanie folderu)', CODE_DESC = 'Błąd (usuwanie folderu)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELSTATUS' AND CODE_ID = '06' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ modelu trenowania wizyjnego', CODE_DESC = 'Typ modelu trenowania wizyjnego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELTY' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELTYPE' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ optymalizacji TensorRT', CODE_DESC = 'Typ optymalizacji TensorRT', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODEL_OPT_TP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Szczegółowy kod typu powiadomienia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'NOTIFYDTL' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zaplanowany start', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'NOTIFYDTL' AND CODE_ID = 'RST' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zaplanowane zatrzymanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'NOTIFYDTL' AND CODE_ID = 'RSP' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd harmonogramu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'NOTIFYDTL' AND CODE_ID = 'RER' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Powiadomienie o osiągnięciu limitu quota dysku', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'NOTIFYDTL' AND CODE_ID = 'DQL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Centrum wiadomości', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'NOTIFYMETHOD' AND CODE_ID = 'MSGCENTER' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kod kategorii powiadomienia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'NOTIFYTYPE' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Test wnioskowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'NOTIFYTYPE' AND CODE_ID = 'IT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Środowisko wnioskowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'NOTIFYTYPE' AND CODE_ID = 'IF' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ zdarzenia operacyjnego', CODE_DESC = 'Typ zdarzenia operacyjnego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'OPTEVTTY' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zdarzenie uruchomienia/zatrzymania', CODE_DESC = 'Zdarzenie uruchomienia/zatrzymania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'OPTEVTTY' AND CODE_ID = 'STE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ parametru', CODE_DESC = 'Typ parametru', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PARMTY' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Żądanie zakończenia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PERSONAL_AGENT_ACTION' AND CODE_ID = 'TERMINATE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Status wyświetlania projektu', CODE_DESC = 'Status wyświetlania projektu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PJTDPLYSTTS' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ historii pakietu wnioskowania', CODE_DESC = 'Typ historii pakietu wnioskowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PKGHISTTYPE' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Status pliku obrazu Docker', CODE_DESC = 'Status pliku obrazu Docker', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PKGIMGSTAT' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zakres udostępniania pakietu wnioskowania', CODE_DESC = 'Zakres udostępniania pakietu wnioskowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PKGOPENTP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ukończono', CODE_DESC = 'Ukończono', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PKGSTAT' AND CODE_ID = 'CMP' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Klasyfikacja usług', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PLATTY' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Platforma analizy Big Data', CODE_DESC = 'Platforma analizy Big Data', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PLATTY' AND CODE_ID = 'BIGDATA' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Platforma analizy AI', CODE_DESC = 'Platforma analizy AI', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PLATTY' AND CODE_ID = 'AIANL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zbiór danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PLATTY' AND CODE_ID = 'DATASET' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Usługa analizy', CODE_DESC = 'Usługa analizy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PLATTY' AND CODE_ID = 'ANAL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Środowisko analityczne', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PLATTY' AND CODE_ID = 'ENV' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wnioskowanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PLATTY' AND CODE_ID = 'INF' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ akcji Probe', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PROBEACTION' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kategoria promptu', CODE_DESC = 'Kategoria promptu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PROMPTCTGR' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Generowanie kontekstu', CODE_DESC = 'Generowanie kontekstu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PROMPTCTGR' AND CODE_ID = '9' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Generowanie instrukcji', CODE_DESC = 'Generowanie instrukcji', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PROMPTCTGR' AND CODE_ID = '10' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Generowanie odpowiedzi', CODE_DESC = 'Generowanie odpowiedzi', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PROMPTCTGR' AND CODE_ID = '11' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ promptu', CODE_DESC = 'Typ promptu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PROMPTTYPE' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Środowisko deweloperskie', CODE_DESC = 'Środowisko deweloperskie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'QRTZJOPGRP' AND CODE_ID = 'ANLYENV' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Rezerwacja środowiska deweloperskiego', CODE_DESC = 'Rezerwacja środowiska deweloperskiego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'QRTZJOPGRP' AND CODE_ID = 'ANLYRESERVE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Harmonogram trenowania', CODE_DESC = 'Harmonogram trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'QRTZJOPGRP' AND CODE_ID = 'TRAINSCH' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wynik trenowania', CODE_DESC = 'Wynik trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'QRTZJOPGRP' AND CODE_ID = 'TRAINRESULT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wynik usługi', CODE_DESC = 'Wynik usługi', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'QRTZJOPGRP' AND CODE_ID = 'INFERRESULT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Pomiar zasobów', CODE_DESC = 'Pomiar zasobów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'QRTZJOPGRP' AND CODE_ID = 'RESMETER' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zdarzenie operacyjne', CODE_DESC = 'Zdarzenie operacyjne', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'QRTZJOPGRP' AND CODE_ID = 'EVENT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Harmonogramowanie usługi', CODE_DESC = 'Harmonogramowanie usługi', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'QRTZJOPGRP' AND CODE_ID = 'INFERSCH' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zapis obrazu F/W', CODE_DESC = 'Zapis obrazu F/W', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'QRTZJOPGRP' AND CODE_ID = 'FWIMGSAVE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Model zewnętrznego API', CODE_DESC = 'Model zewnętrznego API', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'REFMDLTP' AND CODE_ID = 'REFMDLTP03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kod wspólny', CODE_DESC = 'Kod wspólny', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'REFMDLTP' AND CODE_ID = 'REFMDLTP04' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Poziom weryfikacji rejestrującego', CODE_DESC = 'Poziom weryfikacji rejestrującego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'REGUSERAUTH' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zakończono', CODE_DESC = 'Zakończono', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'REPLYSTAT' AND CODE_ID = 'Y' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ strategii routingu', CODE_DESC = 'Typ strategii routingu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ROUTE_ST_TP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Cykl rezerwacji', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RSVCYCLE' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Status wykluczenia z rezerwacji', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RSVEXCLDYN' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wynik historii rezerwacji', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RSVHISTRSLT' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ historii rezerwacji', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RSVHISTTYPE' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Status rezerwacji', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RSVSTATUS' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ obiektu rezerwacji', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RSVTARGET' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Środowisko deweloperskie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RSVTARGET' AND CODE_ID = 'AER' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Serving wnioskowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RSVTARGET' AND CODE_ID = 'INF' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ dopasowania', CODE_DESC = 'Typ dopasowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RULE_MATCH_TYPE' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Środowisko analityczne', CODE_DESC = 'Środowisko analityczne', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RUNLOCTYPE' AND CODE_ID = 'AE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'W toku', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RUNRSTTYPE' AND CODE_ID = 'PROCESS' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Niepowodzenie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RUNRSTTYPE' AND CODE_ID = 'FAIL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zapisz bieżący obraz', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RUNSTSTYPE' AND CODE_ID = 'IMGSAVE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zapisz obraz niestandardowy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RUNSTSTYPE' AND CODE_ID = 'CUSTOMIMGSAVE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Niepowodzenie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SCHHISTRSLT' AND CODE_ID = 'FAIL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ rozwiązania', CODE_DESC = 'Typ rozwiązania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SOLUTIONTYPE' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Standardowa etykieta węzła', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'STD_NDLABEL' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Galeria artefaktów', CODE_DESC = 'Galeria artefaktów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SUBCATEGORY' AND CODE_ID = 'ATFT_GALLERY' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Staging artefaktów', CODE_DESC = 'Staging artefaktów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SUBCATEGORY' AND CODE_ID = 'ATFT_STAGE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Obraz VM', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SUBCATEGORY' AND CODE_ID = 'VMIMAGE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Produkcja artefaktów', CODE_DESC = 'Etap wdrożenia produkcyjnego artefaktów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SUBCATEGORY' AND CODE_ID = 'ATFT_PROD' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Środowisko deweloperskie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SUBCATEGORY' AND CODE_ID = 'ENV' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Dokumenty pipeline', CODE_DESC = 'Dokumenty pipeline', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SUBCATEGORY' AND CODE_ID = 'KL_PIPEDOC' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Model dostrojony', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SUBCATEGORY' AND CODE_ID = 'TUNINGMODEL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Harmonogramowanie wnioskowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SUBCATEGORY' AND CODE_ID = 'INFERWORKFLOW' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Harmonogramowanie wnioskowania – harmonogram wykonania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SUBCATEGORY' AND CODE_ID = 'INFERSCHEDULE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Dostrajanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SUBCATEGORY' AND CODE_ID = 'TRAINING' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Trenowanie oparte na kodzie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SUBCATEGORY' AND CODE_ID = 'TRAINENV' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ocena automatyczna', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SUBCATEGORY' AND CODE_ID = 'EVALUATION' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Konfiguracja routera', CODE_DESC = 'Konfiguracja routera', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SUBCATEGORY' AND CODE_ID = 'ROUTER_CONFIG' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ocena ludzka', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SUBCATEGORY' AND CODE_ID = 'HUMANEVAL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Konfiguracja bramy usług', CODE_DESC = 'Konfiguracja bramy usług', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SUBCATEGORY' AND CODE_ID = 'AGCONFIG' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Grupa modeli', CODE_DESC = 'Grupa modeli', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SUBCATEGORY' AND CODE_ID = 'MODEL_GROUP' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Analiza Big Data', CODE_DESC = 'Analiza Big Data', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SVCGRP' AND CODE_ID = '01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ usługi', CODE_DESC = 'Typ usługi', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SVCTYPE' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Parametr syntezy', CODE_DESC = 'Parametr syntezy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SYNTHPARAM' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Grupa parametrów syntezy', CODE_DESC = 'Grupa parametrów syntezy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SYNTHPARAMGR' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Filtrowanie oparte na podobieństwie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SYNTHPARAMGR' AND CODE_ID = 'SYNTHPARAMGR01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ustawienie liczby generowanych danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SYNTHPARAMGR' AND CODE_ID = 'SYNTHPARAMGR02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Filtrowanie oparte na podobieństwie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SYNTHPARAMGR' AND CODE_ID = 'SYNTHPARAMGR03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Szczegółowe ustawienia oceny Overall Quality', CODE_DESC = 'Szczegółowe ustawienia oceny Overall Quality', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SYNTHPARAMGR' AND CODE_ID = 'SYNTHPARAMGR04' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Format danych generowanych SFT', CODE_DESC = 'Format danych generowanych SFT', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SYNTHPARAMGR' AND CODE_ID = 'SYNTHPARAMGR05' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ parametru syntezy zbioru danych', CODE_DESC = 'Typ parametru syntezy zbioru danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SYNTHPARAMTP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Tryb generowania', CODE_DESC = 'Tryb generowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SYNTHPARAMTP' AND CODE_ID = 'SYNTHPARAMTP03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Minimalna liczba obrazów oceny wizyjnej', CODE_DESC = 'Minimalna liczba obrazów oceny wizyjnej', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TIMCNT' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kod statusu trenowania wizyjnego', CODE_DESC = 'Kod statusu trenowania wizyjnego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRAIN01' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd przetwarzania wstępnego', CODE_DESC = 'Status trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRAIN01' AND CODE_ID = 'TRAIN01008' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przetwarzanie wstępne zakończone', CODE_DESC = 'Status trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRAIN01' AND CODE_ID = 'TRAIN01009' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Status artefaktu trenowania', CODE_DESC = 'Status artefaktu trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRAINARTSTAT' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Data trenowania', CODE_DESC = 'Data trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRNHISTCOL' AND CODE_ID = 'TRNHISTCOL01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Nazwa trenowania', CODE_DESC = 'Nazwa trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRNHISTCOL' AND CODE_ID = 'TRNHISTCOL02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Status trenowania', CODE_DESC = 'Status trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRNHISTCOL' AND CODE_ID = 'TRNHISTCOL03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ modelu', CODE_DESC = 'Typ modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRNHISTCOL' AND CODE_ID = 'TRNHISTCOL04' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Nazwa potwierdzonego modelu', CODE_DESC = 'Nazwa potwierdzonego modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRNHISTCOL' AND CODE_ID = 'TRNHISTCOL08' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Metoda trenowania', CODE_DESC = 'Metoda trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRNHISTCOL' AND CODE_ID = 'TRNHISTCOL09' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Dane trenowania', CODE_DESC = 'Dane trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRNHISTCOL' AND CODE_ID = 'TRNHISTCOL10' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ modelu trenowania', CODE_DESC = 'Typ modelu trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRNMODELTP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Model zewnętrznego API', CODE_DESC = 'Model zewnętrznego API', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRNMODELTP' AND CODE_ID = 'TRNMODELTP03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Status wykonania harmonogramu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRNRSLTSTAT' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Niepowodzenie/Błąd', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRNRSLTSTAT' AND CODE_ID = '5' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Poziom uprawnień użytkownika', CODE_DESC = 'Poziom uprawnień użytkownika', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'USERAUTH' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wszyscy użytkownicy', CODE_DESC = 'Wszyscy użytkownicy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'USERAUTH' AND CODE_ID = 'GU' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Portal połączenia użytkownika', CODE_DESC = 'Portal połączenia użytkownika', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'USERCONNPT' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ połączenia użytkownika', CODE_DESC = 'Typ połączenia użytkownika', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'USERCONNTY' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd logowania', CODE_DESC = 'Błąd logowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'USERCONNTY' AND CODE_ID = 'F' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Szczegółowy kod weryfikacji', CODE_DESC = 'Szczegółowy kod weryfikacji', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'VERIFYDTL' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Nieprawidłowe rozszerzenie pliku', CODE_DESC = 'Nieprawidłowe rozszerzenie pliku', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'VERIFYDTL' AND CODE_ID = 'VERIFYDTL01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Weryfikacja hasha nie powiodła się (niezgodna lista plików)', CODE_DESC = 'Weryfikacja hasha nie powiodła się (niezgodna lista plików)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'VERIFYDTL' AND CODE_ID = 'VERIFYDTL02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Weryfikacja hasha nie powiodła się (niezgodna wartość hasha)', CODE_DESC = 'Weryfikacja hasha nie powiodła się (niezgodna wartość hasha)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'VERIFYDTL' AND CODE_ID = 'VERIFYDTL03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Weryfikacja hasha nie powiodła się (błąd – skontaktuj się z administratorem)', CODE_DESC = 'Weryfikacja hasha nie powiodła się (błąd – skontaktuj się z administratorem)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'VERIFYDTL' AND CODE_ID = 'VERIFYDTL99' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kod żądania weryfikacji', CODE_DESC = 'Kod żądania weryfikacji', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'VERIFYREQCD' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Rejestracja modelu Foundation (Custom)', CODE_DESC = 'Rejestracja modelu Foundation (Custom)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'VERIFYREQCD' AND CODE_ID = 'CUSTOM' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Środowisko analityczne AI Service', CODE_DESC = 'Środowisko analityczne AI Service', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'VERIFYREQCD' AND CODE_ID = 'FLOW' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Model wnioskowania LLMOps', CODE_DESC = 'Model wnioskowania LLMOps', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'VERIFYREQCD' AND CODE_ID = 'INFOPS' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ weryfikacji', CODE_DESC = 'Typ weryfikacji', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'VERIFYTYPE' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Weryfikacja hasha zbioru danych', CODE_DESC = 'Weryfikacja hasha zbioru danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'VERIFYTYPE' AND CODE_ID = 'VERIFYTYPE01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Konfiguracja żądania trenowania wizyjnego', CODE_DESC = 'Konfiguracja żądania trenowania wizyjnego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'VISIONREQ' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Szczegóły frameworka trenowania wizyjnego', CODE_DESC = 'Szczegóły frameworka trenowania wizyjnego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'VISIONTFVER' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Anulowano wdrożenie', CODE_DESC = 'Anulowano wdrożenie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'VMODELSTAT' AND CODE_ID = 'VMODELSTAT04' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Strefa środowiska analitycznego', CODE_DESC = 'Strefa środowiska analitycznego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ZONETYPE' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Rozwój', CODE_DESC = 'Rozwój', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ZONETYPE' AND CODE_ID = 'DEV' AND LANG = 'pl';
```

## Trả về `en` (47 dòng — `ko` = `en`, DB đang sai) — ✅ đã chạy 16/09

> 16/09: đã bỏ 37 lệnh chỉ SET `CODE_DESC` (không đổi `CODE_VALUE`): 35 `LLMEVALTP/*`, `LLMTECH/LLMTECH01`, `SOLUTIONTYPE/GENAI_IMAGE` — theo quy tắc "chỉ sửa desc → bỏ".

`APRVTARGET/KC`, `BATCHJOBTP/ZZ`, `BATCHJOBTP/QRTZJOB`, `COMP/LGD`, `COMP/LHH`, `CONFIGKEY/admin.url.from.portal`, `CONFIGKEY/quartz.job.timeout`, `CONFIGKEY/portal.admin.url`, `EVALTARGETTP/ZZ`, `EVENT_SOURCE/AUTOEVAL`, `EXPRSVCTP/SRA`, `FWTYPE/USER_IMAGE`, `KLSEARCHRSLT/content`, `KLSEARCHRSLT/origin_doc_auth`, `KLSEARCHRSLT/doc_reg_date`, `KLSEARCHRSLT/source`, `LLMEVALTP/ZZ`, `LLMHEVALTGT/LLMHEVALTGT02`, `LLMHEVARUNTP/ZZ`, `LLMHEVPRSTAT/ZZ`, `LLMHYPPARAM/ZZ`, `LLMINFTP/LLMINFTP09`, `LLMTECH/LLMTECH03`, `LLMTECH/LLMTECH04`, `LLMTRAINBOOL/ZZ`, `LLMTRAINCLSF/SFT`, `LVMHYPPARAM/ZZ`, `MDLSUBTP/ZZ`, `METERING_ENV/TRAINING`, `METERING_ENV/COLLECTION`, `MODELMETA/MODELMETA0402`, `QRTZEXECSTAT/ZZ`, `QRTZJOPGRP/ZZ`, `QRTZMISFCRON/ZZ`, `QRTZMISFSIMP/ZZ`, `REFMDLTP/ZZ`, `ROUTE_STGY_TYPE/PATH`, `SGMT_THRHOLD/SETPIXEL`, `SGMT_THRHOLD/DEFECTBLOB`, `SUBCATEGORY/TOOLKIT`, `SUBCATEGORY/KL_ADMIN`, `SUBCATEGORY/KL_COLLECTION`, `TRNHISTCOL/ZZ`, `TRNHISTCOL/TRNHISTCOL23`, `TRNHISTCOL/TRNHISTCOL24`, `TRNHISTCOL/TRNHISTCOL25`, `USERCONNPT/ADM`

```sql
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Knowledge Config', CODE_DESC = 'Knowledge Config', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'APRVTARGET' AND CODE_ID = 'KC' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Batch Job Type', CODE_DESC = 'Batch Job Type', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'BATCHJOBTP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Quartz Job', CODE_DESC = 'Quartz Job', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'BATCHJOBTP' AND CODE_ID = 'QRTZJOB' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'LG Display', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COMP' AND CODE_ID = 'LGD' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'LG Household & Health Care', CODE_DESC = 'LG Household & Health Care', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COMP' AND CODE_ID = 'LHH' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Portal Admin URL(Internal)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'admin.url.from.portal' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Quartz Job Timeout', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'quartz.job.timeout' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Portal Admin URL(External)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'portal.admin.url' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Evaluation Target Type', CODE_DESC = 'Evaluation Target Type', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVALTARGETTP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Auto Evaluation', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_SOURCE' AND CODE_ID = 'AUTOEVAL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Smart R Analysis', CODE_DESC = 'Smart R Analysis', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EXPRSVCTP' AND CODE_ID = 'SRA' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'User Image', CODE_DESC = 'User Image', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'FWTYPE' AND CODE_ID = 'USER_IMAGE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'content', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLSEARCHRSLT' AND CODE_ID = 'content' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'origin_doc_auth', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLSEARCHRSLT' AND CODE_ID = 'origin_doc_auth' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'doc_reg_date', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLSEARCHRSLT' AND CODE_ID = 'doc_reg_date' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'source', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLSEARCHRSLT' AND CODE_ID = 'source' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'LLM Evaluation Type', CODE_DESC = 'LLM Evaluation Type', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMEVALTP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'AI Service', CODE_DESC = 'AI Service', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMHEVALTGT' AND CODE_ID = 'LLMHEVALTGT02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Human Evaluation Inference Environment', CODE_DESC = 'THuman Evaluation Inference Environment', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMHEVARUNTP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Human Evaluation Progress Status', CODE_DESC = 'Human Evaluation Progress Status', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMHEVPRSTAT' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'LLMOps Hyper Parameter', CODE_DESC = 'LLMOps Hyper Parameter', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMHYPPARAM' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Parser App', CODE_DESC = 'Parser App', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMINFTP' AND CODE_ID = 'LLMINFTP09' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Information Retrieval', CODE_DESC = 'Information Retrieval', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMTECH' AND CODE_ID = 'LLMTECH03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Information Retrieval', CODE_DESC = 'Information Retrieval', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMTECH' AND CODE_ID = 'LLMTECH04' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Train Parameter Boolean', CODE_DESC = 'Train Parameter Boolean', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMTRAINBOOL' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Scorer Training', CODE_DESC = 'Scorer Training', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMTRAINCLSF' AND CODE_ID = 'SFT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'LVMOps Hyper Parameter', CODE_DESC = 'LVMOps Hyper Parameter', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LVMHYPPARAM' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Model Sub Type', CODE_DESC = 'Model Sub Type', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MDLSUBTP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Job', CODE_DESC = 'Job', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'METERING_ENV' AND CODE_ID = 'TRAINING' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Collection', CODE_DESC = 'Collection', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'METERING_ENV' AND CODE_ID = 'COLLECTION' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Tool Use', CODE_DESC = 'Tool Use', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELMETA' AND CODE_ID = 'MODELMETA0402' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Quartz Job Execution Status', CODE_DESC = 'Quartz Job Execution Status', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'QRTZEXECSTAT' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Quartz Job Group', CODE_DESC = 'Quartz Job Group', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'QRTZJOPGRP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Quartz Cron Trigger Misfire Instruction', CODE_DESC = 'Quartz Cron Trigger Misfire Instruction', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'QRTZMISFCRON' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Quartz Simple Trigger Misfire Instruction', CODE_DESC = 'Quartz Simple Trigger Misfire Instruction', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'QRTZMISFSIMP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Reference Model Type', CODE_DESC = 'Reference Model Type', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'REFMDLTP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Path Based', CODE_DESC = 'Path Based', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ROUTE_STGY_TYPE' AND CODE_ID = 'PATH' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Set_Pixel_Count', CODE_DESC = 'Set_Pixel_Count', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SGMT_THRHOLD' AND CODE_ID = 'SETPIXEL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Defect_Blob_Count', CODE_DESC = 'Defect_Blob_Count', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SGMT_THRHOLD' AND CODE_ID = 'DEFECTBLOB' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Apps', CODE_DESC = 'Apps', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SUBCATEGORY' AND CODE_ID = 'TOOLKIT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Admin', CODE_DESC = 'Admin', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SUBCATEGORY' AND CODE_ID = 'KL_ADMIN' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Collection', CODE_DESC = 'Collection', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SUBCATEGORY' AND CODE_ID = 'KL_COLLECTION' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Train History Column', CODE_DESC = 'Train History Column', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRNHISTCOL' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Evaluation Metric', CODE_DESC = 'Evaluation Metric', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRNHISTCOL' AND CODE_ID = 'TRNHISTCOL23' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Evaluation Value', CODE_DESC = 'Evaluation Value', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRNHISTCOL' AND CODE_ID = 'TRNHISTCOL24' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Validation Loss', CODE_DESC = 'Validation Loss', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRNHISTCOL' AND CODE_ID = 'TRNHISTCOL25' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Admin', CODE_DESC = 'Admin Portal', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'USERCONNPT' AND CODE_ID = 'ADM' AND LANG = 'pl';
```
