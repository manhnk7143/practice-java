# Header Excel tiếng Ba Lan — đối chiếu source `admin-be` và `tbl_dctnr_mgmt`

Mọi header Excel trong `admin-be` đều lấy qua `messageSourceAccessor.getMessage(key, locale)` → `tbl_dctnr_mgmt` (`DapDatabaseMessageSource`, preload lúc khởi động). Hai cách gọi:
- Literal `getMessage("key")` trong service download (Framework, Notice, Code, Dictionary, History, Metering, Usage, Approval).
- `@ExcelHeader("key")` trên Output model → `WorkbookUtilsImpl.getHeaderNames` (Dashboard running env, 3 sheet).

Kết quả: **118 key / 118 đã có dòng `pl`** trong DB; 103 dòng đang là bản dịch sai (thay-từ, còn sót tiếng Anh) và đã có UPDATE trong `fix/batch5_dctnr_mixed.md` + `fix/batch6_dctnr_manual.md`; 15 dòng đúng sẵn. Không cần INSERT thêm. Sau khi chạy lô 5/6 cần **Apply ở màn Dictionary** (hoặc restart nếu nhiều pod).

## 1. Theo API / màn hình (để check trên UI)

Cột *Header* liệt kê theo đúng thứ tự cột trong file Excel, giá trị là `pl` sau khi chạy lô 5/6. Trước khi chạy, UI đang hiển thị giá trị ở cột *pl hiện tại* của bảng 2.

| # | Màn hình | API | Controller | Header (theo thứ tự cột, pl sau lô 5/6) | Ghi chú |
|---|---|---|---|---|---|
| 1 | Framework | `POST /framework/download-list` | `FrameworkController.downloadAnalysisFrameworkList` | Nr · ID frameworka · Nazwa frameworka · Platforma · Typ F/W · Opis frameworka · Używany (Y/N) · Ostatnio modyfikował · Data ostatniej zmiany | |
| 2 | Notice | `POST /notice/download-list` | `NoticeController.downloadUserNoticeList` | Nr · Typ usługi · Tytuł · Publikacja · Pokaż popup · Okres powiadomienia popup · Przypięte na górze · Okres przypięcia na górze · Data i godzina utworzenia · Autor · Liczba wyświetleń | |
| 3 | Common code | `POST /code/download-list` | `CodeController.downloadCmnCodeList` | Typ kodu ogólnego · ID kodu ogólnego · Wartość (nazwa) kodu ogólnego · Kolejność · Opis kodu ogólnego · Typ nadrzędnego kodu ogólnego · Nadrzędny kod ogólny · Kod dodatkowy 1…7 · Używany (Y/N) · Kod platformy · Pierwszy modyfikujący · Data pierwszej zmiany · Ostatnio modyfikował · Data ostatniej zmiany | |
| 4 | Common code đa ngôn ngữ | `POST /code/download-multilingual-list` | `CodeController.downloadCmlCmnCodeList` | Typ kodu ogólnego · Wielojęzyczne · Typ wielojęzyczności · ID kodu ogólnego · Wartość kodu ogólnego · Opis kodu ogólnego · Kod dodatkowy 1…7 · Używany (Y/N) | |
| 5 | Dictionary | `POST /dictionary/download` | `DictionaryController.downloadDictionaryList` | Język · Nazwa właściwości · Nazwa etykiety · Pierwszy modyfikujący · Data pierwszej zmiany · Ostatnio modyfikował · Data ostatniej zmiany | |
| 6 | Login history | `POST /history/login-access/download` | `HistoryController.downloadUserConnLogList` | Nr · Data połączenia · Typ połączenia · Portal połączenia · IP połączenia · ID · E-mail · Nazwa · Firma · Dział | |
| 7 | Metering on-premise | `POST /metering/on-premise/download-list` | `ResourceMeteringController` | Firma · KlasterID · Klaster · ID projektu · Nazwa projektu · Kategoria · ID grupy · Nazwa grupy · ID środowiska · Nazwa środowiska · Żądane zasoby · CPU · GPU · Pamięć · UżytkownikID · Użytkownik · Data użycia · Czas użycia · Koszt | `KlasterID`, `UżytkownikID` do code ghép `+ "ID"` |
| 8 | Metering on-demand | `POST /metering/on-demand/download-list` | `ResourceMeteringController` | Như #7, cột người dùng = **Twórca** | |
| 9 | Resource usage – ANALYSIS | `POST /usage/download-list` | `ResourceActualUsageController.retrieveResourceMeteringUsagesForExcel` | Data wykonania · ID klastra · Nazwa klastra · Nazwa węzła · Kod projektu · Nazwa projektu · Typ środowiska · ID środowiska · Nazwa środowiska · Właściciel · Wykorzystanie GPU (%) · Przydzielono GPU (EA) · Wykorzystanie CPU (%) · Zużycie CPU (CORE) · Przydzielono CPU (CORE) · Wykorzystanie Memory (%) · Zużycie Memory (GB) · Przydzielono Memory (GB) | header đổi theo `envType` |
| 10 | Resource usage – INFERENCE | `POST /usage/download-list` | như #9 | Như #9, bỏ Kod/Nazwa projektu, thêm **Pod** trước Właściciel | |
| 11 | Resource usage – TRAINING | `POST /usage/download-list` | như #9 | Như #9, bỏ Kod/Nazwa projektu, thêm **JOB · Harmonogram** trước Właściciel | |
| 12 | Resource usage theo thời gian | `POST /usage/download-list-aggregated-by-times` | `ResourceActualUsageController.retrieveResourceUsageTimesForExcel` | ID klastra · Nazwa klastra · Nazwa węzła · Kod projektu · Nazwa projektu · Typ środowiska · ID środowiska · Nazwa środowiska · [Pod / JOB · Harmonogram · Pod tuỳ tab] · Właściciel · Przydzielono GPU (EA) · Przydzielono CPU (CORE) · Przydzielono Memory (GB) · Data rozpoczęcia użytkowania · Data zakończenia · Zużycie Zasób (Dzień) · Zużycie Zasób (Godzina) · Zużycie Zasób (Minuta) | 3 cột cuối = code ghép `dlp.1015.usage` + `dlp.366.lblresource` + đơn vị |
| 13 | Approval | `POST /approval/download-list` | `ApprovalController.downloadApprovalList` | ID zatwierdzenia · Nazwa klastra · Obiekt zatwierdzenia · Zadanie zatwierdzenia · Zatwierdzanie włączone (Y/N) · Łączna liczba etapów zatwierdzania · Ostatnio modyfikował · Data ostatniej zmiany | |
| 14 | Dashboard – Running env, sheet *Development List* | `POST /dashboard/environment/download-list-running-env` | `AdminResourceMeteringController.downloadRunningEnvQuotaList` | ID projektu · Nazwa projektu · ID środowiska deweloperskiego · Nazwa środowiska deweloperskiego · Status · GPU · CPU · Pamięć · Właściciel | `@ExcelHeader`; GENTEXT dùng `gen.label.*` (giá trị giống) |
| 15 | Dashboard – Running env, sheet *Train List* | như #14 | như #14 | ID projektu · Nazwa projektu · Harmonogram · Status wykonania harmonogramu · WorkflowID · Nazwa trenowania · JobID · Status wykonania · Kolejność wykonania · GPU · CPU · Mem · Właściciel | `WorkflowID`, `JobID`, `GPU`, `CPU`, `Mem` là chuỗi cứng, không qua dctnr |
| 16 | Dashboard – Running env, sheet *Service List* | như #14 | như #14 | ID usługi · ID usługi · Nazwa usługi · Status usługi · ID artefaktu · Wersja artefaktu · Nazwa artefaktu · GPU · CPU · Mem · Właściciel | 2 cột đầu trùng nhãn (`dlp.873` và `dlp.464` cùng = 서비스ID) |
| 17 | User template | `POST /user/download-template` | `UserInfoController.createExcelUploadUser` | Header tiếng Anh hard-code trong Java | không qua dctnr, không đổi theo ngôn ngữ |

## 2. Kết quả kiểm tra thực tế trên UI dev (`awxadmindev.awx.lgcns.com`, 2026-09-15)

Cách kiểm tra: Playwright login tài khoản test, lần lượt ở **English** rồi **Polish** (đổi qua System Settings), vào từng màn hình, đọc header của table trên màn hình và bấm nút download, mở file Excel tải về (Excel COM) đọc dòng header; so từng ô với giá trị `pl` trong `tbl_dctnr_mgmt` (cột *pl hiện tại* của bảng 3).

Kết luận: **header Excel tiếng Ba Lan tải về khớp 100% với DB** (Framework 8/8, Notice 11/11, Common code 20/20 + 14/14, Dictionary 7/7, Login history 10/10, Metering 19/19, Resource usage 6 biến thể 109/109, Approval 8/8, Running env 3 sheet 33/33) → các UPDATE trong lô 5/6 sẽ đổi đúng các header này. Header của table trên màn hình (grid) do FE i18n, không lấy từ dctnr, nên khác với header Excel — liệt kê để bro đối chiếu.

Ô in đậm trong cột *Header file Excel* = ô lệch so với DB (không có ô nào).

| # | Màn hình | Header grid trên UI (EN) | Header grid trên UI (PL) | Header file Excel tải về (PL) | Khớp DB |
|---|---|---|---|---|---|
| 1 | Framework | Framework · Platform · F/W Type · Order · Use Y/N · Actions · Language · Name · Description · Use Y/N · Last Modified By · Last Modified | Framework (F/W) · Platforma · Typ F/W · Kolejność · Czy używane · Działania · Język · Nazwa · Opis · Czy używane · Ostatnio modyfikujący · Data i czas ostatniej modyfikacji | Framework ID · Framework Nme · Platform · F/W Typ · Opis of the framework · Użycie YN · Last Modifier · Last Modified Data | 8/8 |
| 2 | Notice | Service Type · Title · Post · Pop-up · Pinned · Owner · PageViews · Actions · File Name · Size · File Name · Size | Typ usługi · Tytuł · Czy opublikowano · Opublikuj jako popup · Przypięte u góry · Autor · Wyświetlenia strony · Działania · Nazwa pliku · Rozmiar · Nazwa pliku · Rozmiar | No · Usługa Typ · Title · Post YN · Popup Show · Popup powiadomienie period · Pinned to top · Pinned to top period · Creation Data Czas · Writer · View Liczba | 11/11 |
| 3 | Common code | Code type · Code type name · ID · Value · Order · Use Y/N · Actions · Order · Value · Order · Value · Language · Type · ID · Value · Use Y/N · Order · Value · Order · Value | Typ kodu · Nazwa typu kodu · ID · Wartość · Kolejność · Czy używane · Działania · Kolejność · Wartość · Kolejność · Wartość · Język · Typ · ID · Wartość · Czy używane · Kolejność · Wartość · Kolejność · Wartość | Wspólne Kod Typ · Wspólne Kod Id · Wspólne Kod Wartość(Nazwa) · Order · Wspólne Kod Opis · Parent Wspólne Kod Typ · Parent Wspólne Kod · Additional Kod 1 · Additional Kod 2 · Additional Kod 3 · Additional Kod 4 · Additional Kod 5 · Additional Kod 6 · Additional Kod 7 · Użycie YN · Platform Kod · First Modifier · First Modify Data · Last Modifier · Last Modified Data | 20/20 |
| 4 | Common code đa ngôn ngữ (popup Multilingual) | Language · Type · ID · Value · Use Y/N | Język · Typ · ID · Wartość · Czy używane | Wspólne Kod Typ · Multilingual · Multilingual Typ · Wspólne Kod Id · Wspólne Kod Wartość · Wspólne Kod Opis · Additional Kod 1 · Additional Kod 2 · Additional Kod 3 · Additional Kod 4 · Additional Kod 5 · Additional Kod 6 · Additional Kod 7 · Użycie YN | 14/14 |
| 5 | Dictionary | Language · Property Name · Label Name | Język · Nazwa właściwości · Nazwa etykiety | Language · Property Nazwa · Lable Nazwa · First Modifier · First Modify Data · Last Modifier · Last Modified Data | 7/7 |
| 6 | Login history | Connection Date · Type · Connect Portal · IP · ID · Email · Name · Company · Department | Data i godzina połączenia · Typ połączenia · Portal dostępu · IP połączenia · ID · E-mail · Nazwa · Firma · Dział | No · Połączenie Data · Połączenie Typ · Połączenie Portal · Połączenie IP · ID · Email · Nazwa · Company · Department | 10/10 |
| 7 | Metering (cluster AWX001 = on-premise) | Cluster · Project · Category · Group · Environment · Resource Spec. · User · Date Used · Used time | Klaster · Projekt · Kategoria · Grupa · Środowisko · Żądany zasób · Użytkownik · Data użycia · Czas użycia | Company · ClusterID · Cluster · Projekt ID · Projekt Nazwa · Kategoria · Grupa Id · Grupa Nm · Środowisko Id · Środowisko Nm · Żądanie Zasób · CPU · GPU · Mem · UżytkownikID · Użytkownik · Użycie Data · Użycie czas · Cost | 19/19 |
| 8 | Metering on-demand | – | – | _(không tải được: cluster dev không có on-demand)_ | – |
| 9 | Resource usage – Development | Date · Cluster · Project · Env Type · Environment · Creator · GPU (%/EA) · CPU · Memory | Data i czas uruchomienia · Klaster · Projekt · Typ środowiska · Środowisko · Utworzone przez · GPU (%/EA) · CPU · Memory | Wykonanie Data · Cluster ID · Cluster · Węzeł Nazwa · Projekt Kod · Projekt Nazwa · Środowisko Typ · Środowisko Id · Środowisko Nm · Właściciel · GPU Użycie Rate (%) · Allocated GPU (EA) · CPU Użycie Rate (%) · CPU Użycie (CORE) · Allocated CPU (CORE) · Memory Użycie Rate (%) · Memory Użycie (GB) · Allocated Memory (GB) | 18/18 |
| 10 | Resource usage – Service | Date · Cluster · Project · Env Type · Environment · Creator · GPU (%/EA) · CPU · Memory | Data i czas uruchomienia · Klaster · Projekt · Typ środowiska · Środowisko · Utworzone przez · GPU (%/EA) · CPU · Memory | Wykonanie Data · Cluster ID · Cluster · Węzeł Nazwa · Środowisko Typ · Środowisko Id · Środowisko Nm · Pod · Właściciel · GPU Użycie Rate (%) · Allocated GPU (EA) · CPU Użycie Rate (%) · CPU Użycie (CORE) · Allocated CPU (CORE) · Memory Użycie Rate (%) · Memory Użycie (GB) · Allocated Memory (GB) | 17/17 |
| 11 | Resource usage – Training | Date · Cluster · Project · Env Type · Training Info · Environment · Creator · GPU (%/EA) · CPU · Memory | Data i czas uruchomienia · Klaster · Projekt · Typ środowiska · Informacje o treningu · Środowisko · Utworzone przez · GPU (%/EA) · CPU · Memory | Wykonanie Data · Cluster ID · Cluster · Węzeł Nazwa · Środowisko Typ · Środowisko Id · Środowisko Nm · JOB · Harmonogram · Właściciel · GPU Użycie Rate (%) · Allocated GPU (EA) · CPU Użycie Rate (%) · CPU Użycie (CORE) · Allocated CPU (CORE) · Memory Użycie Rate (%) · Memory Użycie (GB) · Allocated Memory (GB) | 18/18 |
| 12 | Resource usage theo thời gian – Development | Cluster · Project · Env Type · Environment · Creator · Allocated GPU (EA) · Allocated CPU (CORE) · Allocated Memory (GB) · Total Time Used | Klaster · Projekt · Typ środowiska · Środowisko · Utworzone przez · Przydzielone GPU (EA) · Przydzielone CPU (CORE) · Przydzielone Memory (GB) · Łączny czas użycia | Cluster ID · Cluster · Węzeł Nazwa · Projekt Kod · Projekt Nazwa · Środowisko Typ · Środowisko Id · Środowisko Nm · Pod · Właściciel · Allocated GPU (EA) · Allocated CPU (CORE) · Allocated Memory (GB) · Start Data Of Użycie · End Data · Zasób Użycie (Dzień) · Zasób Użycie (Hour) · Zasób Użycie (Minute) | 18/18 |
| 12b | Resource usage theo thời gian – Service | Cluster · Project · Env Type · Environment · Creator · Allocated GPU (EA) · Allocated CPU (CORE) · Allocated Memory (GB) · Total Time Used | Klaster · Projekt · Typ środowiska · Środowisko · Utworzone przez · Przydzielone GPU (EA) · Przydzielone CPU (CORE) · Przydzielone Memory (GB) · Łączny czas użycia | Cluster ID · Cluster · Węzeł Nazwa · Projekt Kod · Projekt Nazwa · Środowisko Typ · Środowisko Id · Środowisko Nm · Pod · Właściciel · Allocated GPU (EA) · Allocated CPU (CORE) · Allocated Memory (GB) · Start Data Of Użycie · End Data · Zasób Użycie (Dzień) · Zasób Użycie (Hour) · Zasób Użycie (Minute) | 18/18 |
| 12c | Resource usage theo thời gian – Training | Cluster · Project · Env Type · Training Info · Environment · Creator · Allocated GPU (EA) · Allocated CPU (CORE) · Allocated Memory (GB) · Total Time Used | Klaster · Projekt · Typ środowiska · Informacje o treningu · Środowisko · Utworzone przez · Przydzielone GPU (EA) · Przydzielone CPU (CORE) · Przydzielone Memory (GB) · Łączny czas użycia | Cluster ID · Cluster · Węzeł Nazwa · Projekt Kod · Projekt Nazwa · Środowisko Typ · Środowisko Id · Środowisko Nm · JOB · Harmonogram · Pod · Właściciel · Allocated GPU (EA) · Allocated CPU (CORE) · Allocated Memory (GB) · Start Data Of Użycie · End Data · Zasób Użycie (Dzień) · Zasób Użycie (Hour) · Zasób Użycie (Minute) | 20/20 |
| 13 | Approval | Company · Cluster · Target · Task · Use Y/N · ID · Name · Department | Firma · Klaster · Element zatwierdzany · Zadanie · Czy używane · ID · Nazwa · Dział | Zatwierdzenie ID · Cluster · Zatwierdzenie Target · Zatwierdzenie Task · Zatwierdzenie Użycie YN · Razem Zatwierdzenie Phase · Last Modifier · Last Modified Data | 8/8 |
| 14 | Dashboard – Running env, sheet Development List | Project · Development · Status · GPU (EA) · CPU (CORE) · Memory (GB) · Owner | Projekt · Deweloperski · Stan · GPU(EA) · CPU(core) · Memory (GB) · Właściciel | Projekt ID · Projekt Nazwa · Deweloperskie Creation ID · Deweloperskie Nazwa · Status · GPU · CPU · Mem · Właściciel | 9/9 |
| 15 | Dashboard – Running env, sheet Train List | Project · Training Schedule · Job ID · Running Status · GPU (EA) · CPU (CORE) · Memory (GB) · Owner | Projekt · Harmonogram szkolenia · Job ID · Status wykonania · GPU(EA) · CPU(core) · Memory (GB) · Właściciel | Projekt ID · Projekt Nazwa · Harmonogram · Harmonogram wykonanie status · WorkflowID · Trenowanie Nazwa · JobID · Status · Order of wykonanie · GPU · CPU · Mem · Właściciel | 13/13 |
| 16 | Dashboard – Running env, sheet Service List | Service · Status · Artifact · GPU (EA) · CPU (CORE) · Memory (GB) · Owner | Usługa · Stan · Artefakt · GPU(EA) · CPU(core) · Memory (GB) · Właściciel | Usługa ID · Usługa ID · Usługa Nazwa · Usługa Status · Artefakt ID · Artefakt Wersja · Artefakt Nazwa · GPU · CPU · Mem · Właściciel | 11/11 |
| 17 | User template |  |  | Row 1: chú thích tiếng Anh cứng; row 2 header tiếng Anh cứng (sheet User List, Permission Level, Language Code, Country Code, Time Zone Code) | n/a (không qua dctnr) |

Ghi chú:
- #8 Metering on-demand: dev chỉ có cluster on-premise (AWX001) nên không tải được file on-demand; khác biệt duy nhất so với on-premise là cột `dlp.135.lblcreationuser` (`Creator`) thay cho `dlp.246.user` (`UżytkownikID / Użytkownik`).
- #14–16 Running env: nút download xuất cả 3 sheet bất kể Env Type đang chọn, nên 3 dòng dùng chung 1 file.
- `Deweloperski`, `Usługa`, `Trening` ở dropdown Env Type và các nhãn grid là text của FE, ngoài phạm vi dctnr.
- Cột *Excel thực tế trên dev (PL)* ở bảng 3: ✓ = ô trong file tải về đúng bằng giá trị DB; "gián tiếp" = key được ghép vào chuỗi khác (`dlp.1015.usage` + `dlp.366` + đơn vị); "–" = không xuất hiện trong file nào tải được (kèm lý do).

## 3. Theo key (118 dòng)

Cột *API*: Framework / Notice / Code / Code multilingual / Dictionary / Login history / Metering on-premise, on-demand / Resource usage / Approval / Running env (`@ExcelHeader`) / GENTEXT map (key thay `dlp.71/5/6` khi platform GENTEXT). *pl mới* = giá trị sau lô 5/6, `(giữ)` = đã đúng. Cột *PL đề xuất sau review BA/FE* = giá trị cuối cùng đề xuất sau khi (a) BA chốt thuật ngữ menu (powiadomienie→ogłoszenie, Job→zadanie, usage→wykorzystanie) và (b) khớp từ ngữ với header grid FE (mục 4); `–` = giữ giá trị *pl mới*.

| # | Key | API | ko | en | pl hiện tại | pl mới (lô 5/6) | PL đề xuất sau review BA/FE | Excel thực tế trên dev (PL) |
|---|---|---|---|---|---|---|---|---|
| 1 | `analysis.search.owner` | Running env | 소유자 | Owner | Właściciel | (giữ) | – | ✓ `Właściciel` |
| 2 | `anl.248.svcCat` | Metering on-premise, Metering on-demand | 카테고리 | Category | Kategoria | (giữ) | – | ✓ `Kategoria` |
| 3 | `anl.387.runOrder` | Running env | 실행순서 | Order of execution | Order of wykonanie | **Kolejność wykonania** | – | ✓ `Order of wykonanie` |
| 4 | `awx.admin.fwtype` | Framework | F/W 유형 | F/W Type | F/W Typ | **Typ F/W** | – | ✓ `F/W Typ` |
| 5 | `awx.admin.platform` | Framework | 플랫폼 | Platform | Platform | **Platforma** | – | ✓ `Platform` |
| 6 | `big.118.resource` | Running env | 리소스 | Resource | Zasób | (giữ) | – | – @ExcelHeader trên class không được API nào export |
| 7 | `big.121.execstatus` | Running env | 실행상태 | Status | Status | **Status wykonania** | – | ✓ `Status` |
| 8 | `big.327.hour` | Resource usage | 시 | Hour | Hour | **Godzina** | – | ✓ gián tiếp: `Zasób Użycie (Hour)` |
| <mark>9</mark> | <mark>`com.10.isuse`</mark> | <mark>Framework, Code</mark> | <mark>사용여부</mark> | <mark>Use YN</mark> | <mark>Użycie YN</mark> | <mark>**Używany (Y/N)**</mark> | <mark>**Czy używane** _(FE)_</mark> | <mark>✓ `Użycie YN`</mark> |
| <mark>10</mark> | <mark>`com.100.comcdtype`</mark> | <mark>Code, Code multilingual</mark> | <mark>공통코드유형</mark> | <mark>Common Code Type</mark> | <mark>Wspólne Kod Typ</mark> | <mark>**Typ kodu ogólnego**</mark> | <mark>**Typ kodu** _(FE)_</mark> | <mark>✓ `Wspólne Kod Typ`</mark> |
| <mark>11</mark> | <mark>`com.101.comcdvalue`</mark> | <mark>Code</mark> | <mark>공통코드값(명)</mark> | <mark>Common Code Value(Name)</mark> | <mark>Wspólne Kod Wartość(Nazwa)</mark> | <mark>**Wartość (nazwa) kodu ogólnego**</mark> | <mark>**Wartość kodu (nazwa)** _(FE)_</mark> | <mark>✓ `Wspólne Kod Wartość(Nazwa)`</mark> |
| <mark>12</mark> | <mark>`com.102.comcdid`</mark> | <mark>Code, Code multilingual</mark> | <mark>공통코드ID</mark> | <mark>Common Code Id</mark> | <mark>Wspólne Kod Id</mark> | <mark>**ID kodu ogólnego**</mark> | <mark>**ID kodu** _(FE)_</mark> | <mark>✓ `Wspólne Kod Id`</mark> |
| <mark>13</mark> | <mark>`com.103.comcddesc`</mark> | <mark>Code, Code multilingual</mark> | <mark>공통코드설명</mark> | <mark>Common Code Description</mark> | <mark>Wspólne Kod Opis</mark> | <mark>**Opis kodu ogólnego**</mark> | <mark>**Opis kodu** _(FE)_</mark> | <mark>✓ `Wspólne Kod Opis`</mark> |
| <mark>14</mark> | <mark>`com.104.uppercomcdtype`</mark> | <mark>Code</mark> | <mark>상위공통코드유형</mark> | <mark>Parent Common Code Type</mark> | <mark>Parent Wspólne Kod Typ</mark> | <mark>**Typ nadrzędnego kodu ogólnego**</mark> | <mark>**Typ kodu nadrzędnego** _(FE)_</mark> | <mark>✓ `Parent Wspólne Kod Typ`</mark> |
| <mark>15</mark> | <mark>`com.105.uppercomcd`</mark> | <mark>Code</mark> | <mark>상위공통코드</mark> | <mark>Parent Common Code</mark> | <mark>Parent Wspólne Kod</mark> | <mark>**Nadrzędny kod ogólny**</mark> | <mark>**Kod nadrzędny** _(FE)_</mark> | <mark>✓ `Parent Wspólne Kod`</mark> |
| 16 | `com.106.createuser` | Code, Dictionary | 최초변경자 | First Modifier | First Modifier | **Pierwszy modyfikujący** | – | ✓ `First Modifier` |
| <mark>17</mark> | <mark>`com.107.createdate`</mark> | <mark>Code, Dictionary</mark> | <mark>최초변경일시</mark> | <mark>First Modify Date</mark> | <mark>First Modify Data</mark> | <mark>**Data pierwszej zmiany**</mark> | <mark>**Data i czas pierwszej modyfikacji** _(FE)_</mark> | <mark>✓ `First Modify Data`</mark> |
| 18 | `com.12.num` | Framework, Notice, Login history | No | No | No | **Nr** | – | ✓ `No` |
| 19 | `com.14.department` | Login history | 부서 | Department | Department | **Dział** | – | ✓ `Department` |
| 20 | `com.15.userid` | Login history | ID | ID | ID | (giữ) | – | ✓ `ID` |
| 21 | `com.152.connecttype` | Login history | 접속유형 | Connection Type | Połączenie Typ | **Typ połączenia** | – | ✓ `Połączenie Typ` |
| <mark>22</mark> | <mark>`com.153.connectdate`</mark> | <mark>Login history</mark> | <mark>접속일시</mark> | <mark>Connection Date</mark> | <mark>Połączenie Data</mark> | <mark>**Data połączenia**</mark> | <mark>**Data i godzina połączenia** _(FE)_</mark> | <mark>✓ `Połączenie Data`</mark> |
| 23 | `com.154.connectip` | Login history | 접속IP | Connection IP | Połączenie IP | **IP połączenia** | – | ✓ `Połączenie IP` |
| 24 | `com.197.title` | Notice | 제목 | Title | Title | **Tytuł** | – | ✓ `Title` |
| 25 | `com.198.writer` | Notice | 작성자 | Writer | Writer | **Autor** | – | ✓ `Writer` |
| 26 | `com.199.registerdate` | Notice, Running env | 등록일시 | Creation Date Time | Creation Data Czas | **Data i godzina utworzenia** | – | ✓ `Creation Data Czas` |
| <mark>27</mark> | <mark>`com.20.fnlmodifier`</mark> | <mark>Framework, Code, Dictionary, Approval</mark> | <mark>최종변경자</mark> | <mark>Last Modifier</mark> | <mark>Last Modifier</mark> | <mark>**Ostatnio modyfikował**</mark> | <mark>**Ostatnio modyfikujący** _(FE)_</mark> | <mark>✓ `Last Modifier`</mark> |
| <mark>28</mark> | <mark>`com.200.viewcount`</mark> | <mark>Notice</mark> | <mark>조회수</mark> | <mark>View Count</mark> | <mark>View Liczba</mark> | <mark>**Liczba wyświetleń**</mark> | <mark>**Wyświetlenia strony** _(FE)_</mark> | <mark>✓ `View Liczba`</mark> |
| 29 | `com.204.servse` | Notice | 서비스구분 | Service Type | Usługa Typ | **Typ usługi** | – | ✓ `Usługa Typ` |
| <mark>30</mark> | <mark>`com.21.fnlmoddate`</mark> | <mark>Framework, Code, Dictionary, Approval</mark> | <mark>최종변경일시</mark> | <mark>Last Modified Date</mark> | <mark>Last Modified Data</mark> | <mark>**Data ostatniej zmiany**</mark> | <mark>**Data i czas ostatniej modyfikacji** _(FE)_</mark> | <mark>✓ `Last Modified Data`</mark> |
| <mark>31</mark> | <mark>`com.216.ispost`</mark> | <mark>Notice</mark> | <mark>게시여부</mark> | <mark>Post YN</mark> | <mark>Post YN</mark> | <mark>**Publikacja**</mark> | <mark>**Czy opublikowano** _(FE)_</mark> | <mark>✓ `Post YN`</mark> |
| <mark>32</mark> | <mark>`com.298.comcodv`</mark> | <mark>Code multilingual</mark> | <mark>공통코드값</mark> | <mark>Common Code Value</mark> | <mark>Wspólne Kod Wartość</mark> | <mark>**Wartość kodu ogólnego**</mark> | <mark>**Wartość kodu** _(FE)_</mark> | <mark>✓ `Wspólne Kod Wartość`</mark> |
| 33 | `com.351.labeln` | Dictionary | 레이블명 | Lable Name | Lable Nazwa | **Nazwa etykiety** | – | ✓ `Lable Nazwa` |
| 34 | `com.38.Coname` | Metering on-premise, Metering on-demand, Running env | 회사명 | Company | Company | **Firma** | – | ✓ `Company` |
| 35 | `com.385.addc` | Code, Code multilingual | 부가코드1 | Additional Code 1 | Additional Kod 1 | **Kod dodatkowy 1** | – | ✓ `Additional Kod 1` |
| 36 | `com.386.addco` | Code, Code multilingual | 부가코드2 | Additional Code 2 | Additional Kod 2 | **Kod dodatkowy 2** | – | ✓ `Additional Kod 2` |
| 37 | `com.387.min` | Resource usage | 분 | Minute | Minute | **Minuta** | – | ✓ gián tiếp: `Zasób Użycie (Minute)` |
| 38 | `com.469.startuse` | Resource usage | 시작일자 | Start Date Of Use | Start Data Of Użycie | **Data rozpoczęcia użytkowania** | – | ✓ `Start Data Of Użycie` |
| <mark>39</mark> | <mark>`com.480.execdate`</mark> | <mark>Resource usage</mark> | <mark>실행일시</mark> | <mark>Execution Date</mark> | <mark>Wykonanie Data</mark> | <mark>**Data wykonania**</mark> | <mark>**Data i czas uruchomienia** _(FE)_</mark> | <mark>✓ `Wykonanie Data`</mark> |
| 40 | `com.483.lang` | Dictionary | 언어 | Language | Language | **Język** | – | ✓ `Language` |
| 41 | `com.5.company` | Login history | 소속회사 | Company | Company | **Firma** | – | ✓ `Company` |
| 42 | `com.551.dday` | Resource usage | 일 | Day | Dzień | (giữ) | – | ✓ gián tiếp: `Zasób Użycie (Dzień)` |
| 43 | `com.581.enddate` | Resource usage | 종료일자 | End Date | End Data | **Data zakończenia** | – | ✓ `End Data` |
| 44 | `com.595.lastmoddate` | Running env | 최종수정일시 | Last Modified Date Time | Last Modified Data Czas | **Data i godzina ostatniej zmiany** | – | – @ExcelHeader trên class không được API nào export |
| 45 | `com.6.email` | Login history | 이메일 | Email | Email | **E-mail** | – | ✓ `Email` |
| 46 | `com.663.propn` | Dictionary | 프로퍼티명 | Property Name | Property Nazwa | **Nazwa właściwości** | – | ✓ `Property Nazwa` |
| <mark>47</mark> | <mark>`com.694.multilist`</mark> | <mark>Code multilingual</mark> | <mark>다국어</mark> | <mark>Multilingual</mark> | <mark>Multilingual</mark> | <mark>**Wielojęzyczne**</mark> | <mark>**Język** _(FE)_</mark> | <mark>✓ `Multilingual`</mark> |
| <mark>48</mark> | <mark>`com.695.mutitype`</mark> | <mark>Code multilingual</mark> | <mark>다국어구분</mark> | <mark>Multilingual Type</mark> | <mark>Multilingual Typ</mark> | <mark>**Typ wielojęzyczności**</mark> | <mark>**Nazwa języka** _(FE)_</mark> | <mark>✓ `Multilingual Typ`</mark> |
| 49 | `com.7.name` | Login history | 이름 | Name | Nazwa | (giữ) | – | ✓ `Nazwa` |
| <mark>50</mark> | <mark>`com.720.usageyn`</mark> | <mark>Code multilingual</mark> | <mark>사용여부</mark> | <mark>Use YN</mark> | <mark>Użycie YN</mark> | <mark>**Używany (Y/N)**</mark> | <mark>**Czy używane** _(FE)_</mark> | <mark>✓ `Użycie YN`</mark> |
| <mark>51</mark> | <mark>`com.769.popupshow`</mark> | <mark>Notice</mark> | <mark>팝업공개</mark> | <mark>Popup Show</mark> | <mark>Popup Show</mark> | <mark>**Pokaż popup**</mark> | <mark>**Opublikuj jako popup** _(FE)_</mark> | <mark>✓ `Popup Show`</mark> |
| 52 | `com.772.addcodethree` | Code, Code multilingual | 부가코드3 | Additional Code 3 | Additional Kod 3 | **Kod dodatkowy 3** | – | ✓ `Additional Kod 3` |
| 53 | `com.773.addcodefour` | Code, Code multilingual | 부가코드4 | Additional Code 4 | Additional Kod 4 | **Kod dodatkowy 4** | – | ✓ `Additional Kod 4` |
| 54 | `com.774.addcodefive` | Code, Code multilingual | 부가코드5 | Additional Code 5 | Additional Kod 5 | **Kod dodatkowy 5** | – | ✓ `Additional Kod 5` |
| 55 | `com.775.addcodesix` | Code, Code multilingual | 부가코드6 | Additional Code 6 | Additional Kod 6 | **Kod dodatkowy 6** | – | ✓ `Additional Kod 6` |
| 56 | `com.776.addcodeseven` | Code, Code multilingual | 부가코드7 | Additional Code 7 | Additional Kod 7 | **Kod dodatkowy 7** | – | ✓ `Additional Kod 7` |
| 57 | `com.79.order` | Code | 순서 | Order | Order | **Kolejność** | – | ✓ `Order` |
| 58 | `com.827.cost` | Metering on-premise, Metering on-demand | 비용 | Cost | Cost | **Koszt** | – | ✓ `Cost` |
| <mark>59</mark> | <mark>`com.846.popupPeriod`</mark> | <mark>Notice</mark> | <mark>팝업공지기간</mark> | <mark>Popup notice period</mark> | <mark>Popup powiadomienie period</mark> | <mark>**Okres powiadomienia popup**</mark> | <mark>**Okres wyświetlania ogłoszenia** _(BA: powiadomienie→ogłoszenie; FE)_</mark> | <mark>✓ `Popup powiadomienie period`</mark> |
| <mark>60</mark> | <mark>`com.847.pinnedToTop`</mark> | <mark>Notice</mark> | <mark>상단고정</mark> | <mark>Pinned to top</mark> | <mark>Pinned to top</mark> | <mark>**Przypięte na górze**</mark> | <mark>**Przypięte u góry** _(FE)_</mark> | <mark>✓ `Pinned to top`</mark> |
| <mark>61</mark> | <mark>`com.848.pinnedPeriod`</mark> | <mark>Notice</mark> | <mark>상단고정기간</mark> | <mark>Pinned to top period</mark> | <mark>Pinned to top period</mark> | <mark>**Okres przypięcia na górze**</mark> | <mark>**Okres przypięcia u góry** _(FE)_</mark> | <mark>✓ `Pinned to top period`</mark> |
| 62 | `com.849.platformCode` | Code | 플랫폼코드 | Platform Code | Platform Kod | **Kod platformy** | – | ✓ `Platform Kod` |
| <mark>63</mark> | <mark>`com.850.connectportal`</mark> | <mark>Login history</mark> | <mark>접속포탈</mark> | <mark>Connection Portal</mark> | <mark>Połączenie Portal</mark> | <mark>**Portal połączenia**</mark> | <mark>**Portal dostępu** _(FE)_</mark> | <mark>✓ `Połączenie Portal`</mark> |
| <mark>64</mark> | <mark>`dlp.1015.allocated`</mark> | <mark>Resource usage</mark> | <mark>{0} 할당량 ({1})</mark> | <mark>Allocated {0} ({1})</mark> | <mark>Allocated {0} ({1})</mark> | <mark>**Przydzielono {0} ({1})**</mark> | <mark>**Przydzielone {0} ({1})** _(FE)_</mark> | <mark>✓ `Allocated GPU (EA)`, `Allocated CPU (CORE)`, `Allocated Memory (GB)`</mark> |
| <mark>65</mark> | <mark>`dlp.1015.usage`</mark> | <mark>Resource usage</mark> | <mark>{0} 사용량 ({1})</mark> | <mark>{0} Usage ({1})</mark> | <mark>{0} Użycie ({1})</mark> | <mark>**Zużycie {0} ({1})**</mark> | <mark>**Zużycie {0} ({1})** _(lô 8: usage = zużycie, cụm tự nhiên cho tài nguyên máy; BA menu dùng użycie → đề xuất BA đổi menu)_</mark> | <mark>✓ `CPU Użycie (CORE)`, `Memory Użycie (GB)`, `Zasób Użycie (Dzień)`, `Zasób Użycie (Hour)`, `Zasób Użycie (Minute)`</mark> |
| <mark>66</mark> | <mark>`dlp.1015.usageRate`</mark> | <mark>Resource usage</mark> | <mark>{0} 사용률 (%)</mark> | <mark>{0} Usage Rate (%)</mark> | <mark>{0} Użycie Rate (%)</mark> | <mark>**Wykorzystanie {0} (%)**</mark> | <mark>**Zużycie {0} (%)** _(đồng bộ lô 8)_</mark> | <mark>✓ `GPU Użycie Rate (%)`, `CPU Użycie Rate (%)`, `Memory Użycie Rate (%)`</mark> |
| 67 | `dlp.1016.owner` | Resource usage | 소유자 | Owner | Właściciel | (giữ) | – | ✓ `Właściciel` |
| 68 | `dlp.1017.envType` | Resource usage | 환경 타입 | Env Type | Środowisko Typ | **Typ środowiska** | – | ✓ `Środowisko Typ` |
| 69 | `dlp.1018.pod` | Resource usage | Pod | Pod | Pod | (giữ) | – | ✓ `Pod` |
| 70 | `dlp.126.lblanlyenvcreateid` | Running env | 개발환경ID | Development Creation ID | Deweloperskie Creation ID | **ID środowiska deweloperskiego** | – | ✓ `Deweloperskie Creation ID` |
| 71 | `dlp.127.lblanlyenvcreatenm` | Running env | 개발환경명 | Development Name | Deweloperskie Nazwa | **Nazwa środowiska deweloperskiego** | – | ✓ `Deweloperskie Nazwa` |
| 72 | `dlp.135.lblcreationuser` | Metering on-demand | 생성자 | Creator | Creator | **Twórca** | – | – chỉ ở Metering on-demand (dev không có cluster on-demand) |
| 73 | `dlp.164.lblquotacpu` | Metering on-premise, Metering on-demand, Running env | CPU | CPU | CPU | (giữ) | – | ✓ `CPU` |
| 74 | `dlp.165.lblquotagpu` | Metering on-premise, Metering on-demand, Running env | GPU | GPU | GPU | (giữ) | – | ✓ `GPU` |
| 75 | `dlp.166.lblquotamemory` | Metering on-premise, Metering on-demand, Running env | Mem | Mem | Mem | **Pamięć** | – | ✓ `Mem` |
| 76 | `dlp.18.anlyenvid` | Framework, Running env | 프레임워크 ID | Framework ID | Framework ID | **ID frameworka** | – | ✓ `Framework ID` |
| <mark>77</mark> | <mark>`dlp.186.lblquota`</mark> | <mark>Metering on-premise, Metering on-demand</mark> | <mark>요청자원</mark> | <mark>Request Resource</mark> | <mark>Żądanie Zasób</mark> | <mark>**Żądane zasoby**</mark> | <mark>**Żądany zasób** _(FE)_</mark> | <mark>✓ `Żądanie Zasób`</mark> |
| 78 | `dlp.19.anlyenvnm` | Framework, Running env | 프레임워크 명 | Framework Nme | Framework Nme | **Nazwa frameworka** | – | ✓ `Framework Nme` |
| 79 | `dlp.20.anlyenvdesc` | Framework | 프레임워크 설명 | Description of the framework | Opis of the framework | **Opis frameworka** | – | ✓ `Opis of the framework` |
| 80 | `dlp.214.dashboardprocesscont004` | Resource usage | JOB | JOB | JOB | (giữ) | – | ✓ `JOB` |
| 81 | `dlp.22.anlyenvimgid` | Running env | F/W 이미지ID | F/W Image ID | F/W Obraz ID | **ID obrazu F/W** | – | – @ExcelHeader trên class không được API nào export |
| 82 | `dlp.246.user` | Metering on-premise | 사용자 | User | Użytkownik | (giữ) | – | ✓ `UżytkownikID`, `Użytkownik` |
| 83 | `dlp.358.lblresgrpid` | Metering on-premise, Metering on-demand | 그룹ID | Group Id | Grupa Id | **ID grupy** | – | ✓ `Grupa Id` |
| 84 | `dlp.359.lblresgrpnm` | Metering on-premise, Metering on-demand | 그룹명 | Group Nm | Grupa Nm | **Nazwa grupy** | – | ✓ `Grupa Nm` |
| 85 | `dlp.366.lblresource` | Resource usage | 리소스 | Resource | Zasób | (giữ) | – | ✓ gián tiếp: `Zasób Użycie (…)` |
| 86 | `dlp.378.lblusagedate` | Metering on-premise, Metering on-demand | 사용일자 | Usage Date | Użycie Data | **Data użycia** | – | ✓ `Użycie Data` |
| 87 | `dlp.389.lblresenvid` | Metering on-premise, Metering on-demand, Resource usage | 환경ID | Env Id | Środowisko Id | **ID środowiska** | – | ✓ `Środowisko Id` |
| 88 | `dlp.390.lblresenvnm` | Metering on-premise, Metering on-demand, Resource usage | 환경명 | Env Nm | Środowisko Nm | **Nazwa środowiska** | – | ✓ `Środowisko Nm` |
| 89 | `dlp.394.lblaprvid` | Approval | 승인ID | Approval ID | Zatwierdzenie ID | **ID zatwierdzenia** | – | ✓ `Zatwierdzenie ID` |
| <mark>90</mark> | <mark>`dlp.397.lblaprvtarget`</mark> | <mark>Approval</mark> | <mark>승인업무대상</mark> | <mark>Approval Target</mark> | <mark>Zatwierdzenie Target</mark> | <mark>**Obiekt zatwierdzenia**</mark> | <mark>**Element zatwierdzany** _(FE)_</mark> | <mark>✓ `Zatwierdzenie Target`</mark> |
| <mark>91</mark> | <mark>`dlp.398.lblaprvtask`</mark> | <mark>Approval</mark> | <mark>승인상세업무</mark> | <mark>Approval Task</mark> | <mark>Zatwierdzenie Task</mark> | <mark>**Zadanie zatwierdzenia**</mark> | <mark>**Zadanie** _(FE)_</mark> | <mark>✓ `Zatwierdzenie Task`</mark> |
| 92 | `dlp.4.lblprojectcd` | Resource usage | 프로젝트코드 | Project Code | Projekt Kod | **Kod projektu** | – | ✓ `Projekt Kod` |
| <mark>93</mark> | <mark>`dlp.400.lblaprvuseyn`</mark> | <mark>Approval</mark> | <mark>승인사용여부</mark> | <mark>Approval Use YN</mark> | <mark>Zatwierdzenie Użycie YN</mark> | <mark>**Zatwierdzanie włączone (Y/N)**</mark> | <mark>**Czy używane** _(FE)_</mark> | <mark>✓ `Zatwierdzenie Użycie YN`</mark> |
| 94 | `dlp.413.lblAprvMaxPhase` | Approval | 총 결재 단계 | Total Approval Phase | Razem Zatwierdzenie Phase | **Łączna liczba etapów zatwierdzania** | – | ✓ `Razem Zatwierdzenie Phase` |
| 95 | `dlp.440.lblInferModelId` | Running env | 아티팩트ID | Artifact ID | Artefakt ID | **ID artefaktu** | – | ✓ `Artefakt ID` |
| 96 | `dlp.464.lblInferEnvId` | Running env | 서비스ID | Service ID | Usługa ID | **ID usługi** | – | ✓ `Usługa ID` |
| 97 | `dlp.467.lblInferModelNm` | Running env | 아티팩트명 | Artifact Name | Artefakt Nazwa | **Nazwa artefaktu** | – | ✓ `Artefakt Nazwa` |
| 98 | `dlp.468.lblInferModelVer` | Running env | 아티팩트버전 | Artifact Version | Artefakt Wersja | **Wersja artefaktu** | – | ✓ `Artefakt Wersja` |
| 99 | `dlp.497.lblInferEnvNm` | Running env | 서비스명 | Service Name | Usługa Nazwa | **Nazwa usługi** | – | ✓ `Usługa Nazwa` |
| 100 | `dlp.5.lblprojectnm` | Resource usage, Running env | 프로젝트명 | Project Name | Projekt Nazwa | **Nazwa projektu** | – | ✓ `Projekt Nazwa` |
| 101 | `dlp.527.lblInferEnvImgId` | Running env | F/W 이미지 | F/W Image | F/W Obraz | **Obraz F/W** | – | – @ExcelHeader trên class không được API nào export |
| <mark>102</mark> | <mark>`dlp.676.lblcluster`</mark> | <mark>Metering on-premise, Metering on-demand, Running env</mark> | <mark>클러스터</mark> | <mark>Cluster</mark> | <mark>Cluster</mark> | <mark>**Klaster**</mark> | <mark>_(BA: Cluster→Klaster — đã đúng ở pl mới, lô 8 lặp lại)_</mark> | <mark>✓ `ClusterID`, `Cluster`</mark> |
| <mark>103</mark> | <mark>`dlp.677.lblclusterid`</mark> | <mark>Resource usage</mark> | <mark>클러스터ID</mark> | <mark>Cluster ID</mark> | <mark>Cluster ID</mark> | <mark>**ID klastra**</mark> | <mark>_(BA: Cluster→Klaster — đã đúng ở pl mới, lô 8 lặp lại)_</mark> | <mark>✓ `Cluster ID`</mark> |
| <mark>104</mark> | <mark>`dlp.678.lblclusternm`</mark> | <mark>Resource usage, Approval</mark> | <mark>클러스터명</mark> | <mark>Cluster</mark> | <mark>Cluster</mark> | <mark>**Nazwa klastra**</mark> | <mark>_(BA: Cluster→Klaster — đã đúng ở pl mới, lô 8 lặp lại)_</mark> | <mark>✓ `Cluster`</mark> |
| 105 | `dlp.689.lblnodenm` | Resource usage | 노드명 | Node Name | Węzeł Nazwa | **Nazwa węzła** | – | ✓ `Węzeł Nazwa` |
| 106 | `dlp.71.lblprojectid` | Running env | 프로젝트ID | Project ID | Projekt ID | **ID projektu** | – | ✓ `Projekt ID` |
| <mark>107</mark> | <mark>`dlp.720.lblinfersvcstatus`</mark> | <mark>Running env</mark> | <mark>서비스 상태</mark> | <mark>Service Status</mark> | <mark>Usługa Status</mark> | <mark>**Status usługi**</mark> | <mark>**Stan usługi** _(FE)_</mark> | <mark>✓ `Usługa Status`</mark> |
| <mark>108</mark> | <mark>`dlp.737.lbltrainnm`</mark> | <mark>Running env</mark> | <mark>학습명</mark> | <mark>Training Name</mark> | <mark>Trenowanie Nazwa</mark> | <mark>**Nazwa trenowania**</mark> | <mark>**Nazwa treningu** _(FE: trening)_</mark> | <mark>✓ `Trenowanie Nazwa`</mark> |
| 109 | `dlp.873.lblinfersvcid` | Running env | 서비스ID | Service ID | Usługa ID | **ID usługi** | – | ✓ `Usługa ID` |
| 110 | `dlp.project.projectstatus` | Running env | 프로젝트상태 | Project Status | Projekt Status | **Status projektu** | – | – @ExcelHeader trên class không được API nào export |
| 111 | `gen.label.projectDesc` | GENTEXT map | 프로젝트설명 | Project Desc | Projekt Desc | **Opis projektu** | – | – chỉ khi platform GENTEXT |
| 112 | `gen.label.projectId` | GENTEXT map | 프로젝트ID | Project ID | Projekt ID | **ID projektu** | – | – chỉ khi platform GENTEXT |
| 113 | `gen.label.projectNm` | GENTEXT map | 프로젝트명 | Project Name | Projekt Nazwa | **Nazwa projektu** | – | – chỉ khi platform GENTEXT |
| <mark>114</mark> | <mark>`mdm.144.schedule`</mark> | <mark>Resource usage, Running env</mark> | <mark>스케줄</mark> | <mark>Schedule</mark> | <mark>Harmonogram</mark> | <mark>(giữ)</mark> | <mark>**Harmonogram treningu** _(FE: trening)_</mark> | <mark>✓ `Harmonogram`</mark> |
| 115 | `mdm.229.dplRegDate` | Running env | 생성일자 | Creation Date | Creation Data | **Data utworzenia** | – | – @ExcelHeader trên class không được API nào export |
| 116 | `mdm.252.scheduleExeStts` | Running env | 스케쥴 실행상태 | Schedule execution status | Harmonogram wykonanie status | **Status wykonania harmonogramu** | – | ✓ `Harmonogram wykonanie status` |
| 117 | `spm.41.useTime` | Metering on-premise, Metering on-demand | 사용시간 | Use time | Użycie czas | **Czas użycia** | – | ✓ `Użycie czas` |
| <mark>118</mark> | <mark>`train.label.status`</mark> | <mark>Running env</mark> | <mark>상태</mark> | <mark>Status</mark> | <mark>Status</mark> | <mark>(giữ)</mark> | <mark>**Stan** _(FE)_</mark> | <mark>✓ `Status`</mark> |

## 4. Đối chiếu header Excel ↔ header grid trên UI (tiếng Ba Lan)

Mục tiêu: sau khi chạy lô 5/6, header trong file Excel nên dùng **cùng từ ngữ** với header grid trên màn hình (FE i18n) để người dùng không thấy hai cách gọi cho cùng một cột. Bảng dưới ghép từng cột Excel với cột UI tương ứng (UI thường gộp nhiều cột Excel vào 1 cột, ví dụ `Projekt` = ID + Nazwa projektu).

Cột *Đề xuất* nói rõ bên nào sửa: **Sửa BE → `…`** = đổi giá trị `pl` trong `tbl_dctnr_mgmt` (lô 5/6) theo từ ngữ FE; **Sửa FE → `…`** = FE i18n nên đổi; **Sửa code BE** = không sửa được bằng data; **Giữ nguyên** = hai bên đã khớp hoặc cột không đối chiếu được (UI gộp cột / cột chỉ có trong Excel). Nguyên tắc chọn: header Excel đi theo từ ngữ FE vì FE là thứ người dùng nhìn hằng ngày; chỉ đề xuất sửa FE khi FE sai/chưa dịch.

| # | Màn hình | Cột Excel (key) | Excel(PL) hiện tại | PL mới | Cột UI (FE, PL) | Đề xuất |
|---|---|---|---|---|---|---|
| 1 | Notice | `com.12.num` | No | Nr | – | Giữ nguyên (cột chỉ có trong Excel, UI không hiển thị) |
| 2 | Notice | `com.204.servse` | Usługa Typ | Typ usługi | Typ usługi | Giữ nguyên (BE đã khớp FE) |
| 3 | Notice | `com.197.title` | Title | Tytuł | Tytuł | Giữ nguyên (BE đã khớp FE) |
| <mark>4</mark> | <mark>Notice</mark> | <mark>`com.216.ispost`</mark> | <mark>Post YN</mark> | <mark>Publikacja</mark> | <mark>Czy opublikowano</mark> | <mark>Sửa BE → `Czy opublikowano`</mark> |
| <mark>5</mark> | <mark>Notice</mark> | <mark>`com.769.popupshow`</mark> | <mark>Popup Show</mark> | <mark>Pokaż popup</mark> | <mark>Opublikuj jako popup</mark> | <mark>Sửa BE → `Opublikuj jako popup`</mark> |
| <mark>6</mark> | <mark>Notice</mark> | <mark>`com.846.popupPeriod`</mark> | <mark>Popup powiadomienie period</mark> | <mark>Okres powiadomienia popup</mark> | <mark>(filter) Okres wyświetlania ogłoszenia</mark> | <mark>Sửa BE → `Okres wyświetlania ogłoszenia`</mark> |
| <mark>7</mark> | <mark>Notice</mark> | <mark>`com.847.pinnedToTop`</mark> | <mark>Pinned to top</mark> | <mark>Przypięte na górze</mark> | <mark>Przypięte u góry</mark> | <mark>Sửa BE → `Przypięte u góry`</mark> |
| <mark>8</mark> | <mark>Notice</mark> | <mark>`com.848.pinnedPeriod`</mark> | <mark>Pinned to top period</mark> | <mark>Okres przypięcia na górze</mark> | <mark>(filter) Okres przypięcia u góry</mark> | <mark>Sửa BE → `Okres przypięcia u góry`</mark> |
| 9 | Notice | `com.199.registerdate` | Creation Data Czas | Data i godzina utworzenia | – | Giữ nguyên (cột chỉ có trong Excel, UI không hiển thị) |
| 10 | Notice | `com.198.writer` | Writer | Autor | Autor | Giữ nguyên (BE đã khớp FE) |
| <mark>11</mark> | <mark>Notice</mark> | <mark>`com.200.viewcount`</mark> | <mark>View Liczba</mark> | <mark>Liczba wyświetleń</mark> | <mark>Wyświetlenia strony</mark> | <mark>Sửa BE → `Wyświetlenia strony`</mark> |
| 12 | Framework | `dlp.18.anlyenvid` | Framework ID | ID frameworka | Framework (F/W) *(gộp ID + tên)* | Giữ nguyên (UI gộp nhiều cột Excel thành 1) |
| 13 | Framework | `dlp.19.anlyenvnm` | Framework Nme | Nazwa frameworka | Framework (F/W) | Giữ nguyên (UI gộp nhiều cột Excel thành 1) |
| 14 | Framework | `awx.admin.platform` | Platform | Platforma | Platforma | Giữ nguyên (BE đã khớp FE) |
| 15 | Framework | `awx.admin.fwtype` | F/W Typ | Typ F/W | Typ F/W | Giữ nguyên (BE đã khớp FE) |
| 16 | Framework | `dlp.20.anlyenvdesc` | Opis of the framework | Opis frameworka | (detail) Opis | Giữ nguyên (BE đã khớp FE) |
| <mark>17</mark> | <mark>Framework</mark> | <mark>`com.10.isuse`</mark> | <mark>Użycie YN</mark> | <mark>Używany (Y/N)</mark> | <mark>Czy używane</mark> | <mark>Sửa BE → `Czy używane`</mark> |
| <mark>18</mark> | <mark>Framework</mark> | <mark>`com.20.fnlmodifier`</mark> | <mark>Last Modifier</mark> | <mark>Ostatnio modyfikował</mark> | <mark>Ostatnio modyfikujący</mark> | <mark>Sửa BE → `Ostatnio modyfikujący`</mark> |
| <mark>19</mark> | <mark>Framework</mark> | <mark>`com.21.fnlmoddate`</mark> | <mark>Last Modified Data</mark> | <mark>Data ostatniej zmiany</mark> | <mark>Data i czas ostatniej modyfikacji</mark> | <mark>Sửa BE → `Data i czas ostatniej modyfikacji`</mark> |
| <mark>20</mark> | <mark>Common code + popup Multilingual</mark> | <mark>`com.100.comcdtype`</mark> | <mark>Wspólne Kod Typ</mark> | <mark>Typ kodu ogólnego</mark> | <mark>Typ kodu</mark> | <mark>Sửa BE → `Typ kodu`</mark> |
| <mark>21</mark> | <mark>Common code + popup Multilingual</mark> | <mark>`com.102.comcdid`</mark> | <mark>Wspólne Kod Id</mark> | <mark>ID kodu ogólnego</mark> | <mark>ID</mark> | <mark>Sửa BE → `ID kodu`</mark> |
| <mark>22</mark> | <mark>Common code + popup Multilingual</mark> | <mark>`com.101.comcdvalue`</mark> | <mark>Wspólne Kod Wartość(Nazwa)</mark> | <mark>Wartość (nazwa) kodu ogólnego</mark> | <mark>Wartość</mark> | <mark>Sửa BE → `Wartość kodu (nazwa)`</mark> |
| 23 | Common code + popup Multilingual | `com.79.order` | Order | Kolejność | Kolejność | Giữ nguyên (BE đã khớp FE) |
| <mark>24</mark> | <mark>Common code + popup Multilingual</mark> | <mark>`com.103.comcddesc`</mark> | <mark>Wspólne Kod Opis</mark> | <mark>Opis kodu ogólnego</mark> | <mark>(detail) Opis</mark> | <mark>Sửa BE → `Opis kodu`</mark> |
| <mark>25</mark> | <mark>Common code + popup Multilingual</mark> | <mark>`com.104.uppercomcdtype`</mark> | <mark>Parent Wspólne Kod Typ</mark> | <mark>Typ nadrzędnego kodu ogólnego</mark> | <mark>–</mark> | <mark>Sửa BE → `Typ kodu nadrzędnego`</mark> |
| <mark>26</mark> | <mark>Common code + popup Multilingual</mark> | <mark>`com.105.uppercomcd`</mark> | <mark>Parent Wspólne Kod</mark> | <mark>Nadrzędny kod ogólny</mark> | <mark>–</mark> | <mark>Sửa BE → `Kod nadrzędny`</mark> |
| 27 | Common code + popup Multilingual | `com.385/386/772…776` | Additional Kod n | Kod dodatkowy n | – | Giữ nguyên (BE đã khớp FE) |
| <mark>28</mark> | <mark>Common code + popup Multilingual</mark> | <mark>`com.10.isuse`, `com.720.usageyn`</mark> | <mark>Użycie YN</mark> | <mark>Używany (Y/N)</mark> | <mark>Czy używane</mark> | <mark>Sửa BE → `Czy używane`</mark> |
| 29 | Common code + popup Multilingual | `com.849.platformCode` | Platform Kod | Kod platformy | – | Giữ nguyên (BE đã khớp FE) |
| 30 | Common code + popup Multilingual | `com.106.createuser` | First Modifier | Pierwszy modyfikujący | – | Giữ nguyên (BE đã khớp FE) |
| <mark>31</mark> | <mark>Common code + popup Multilingual</mark> | <mark>`com.107.createdate`</mark> | <mark>First Modify Data</mark> | <mark>Data pierwszej zmiany</mark> | <mark>–</mark> | <mark>Sửa BE → `Data i czas pierwszej modyfikacji` (đồng bộ với cột ngày sửa cuối)</mark> |
| <mark>32</mark> | <mark>Common code + popup Multilingual</mark> | <mark>`com.20.fnlmodifier` / `com.21.fnlmoddate`</mark> | <mark>Last Modifier / Last Modified Data</mark> | <mark>Ostatnio modyfikował / Data ostatniej zmiany</mark> | <mark>–</mark> | <mark>Sửa BE → `Ostatnio modyfikujący` / `Data i czas ostatniej modyfikacji`</mark> |
| <mark>33</mark> | <mark>Common code + popup Multilingual</mark> | <mark>`com.298.comcodv` (multilingual)</mark> | <mark>Wspólne Kod Wartość</mark> | <mark>Wartość kodu ogólnego</mark> | <mark>Wartość</mark> | <mark>Sửa BE → `Wartość kodu`</mark> |
| <mark>34</mark> | <mark>Common code + popup Multilingual</mark> | <mark>`com.694.multilist` (multilingual)</mark> | <mark>Multilingual</mark> | <mark>Wielojęzyczne</mark> | <mark>Język</mark> | <mark>Sửa BE → `Język` (cột chứa mã ngôn ngữ `pl/en/…`)</mark> |
| <mark>35</mark> | <mark>Common code + popup Multilingual</mark> | <mark>`com.695.mutitype` (multilingual)</mark> | <mark>Multilingual Typ</mark> | <mark>Typ wielojęzyczności</mark> | <mark>–</mark> | <mark>Sửa BE → `Nazwa języka` (cột tên ngôn ngữ, UI không có cột này)</mark> |
| 36 | Dictionary | `com.483.lang` | Language | Język | Język | Giữ nguyên (BE đã khớp FE) |
| 37 | Dictionary | `com.663.propn` | Property Nazwa | Nazwa właściwości | Nazwa właściwości | Giữ nguyên (BE đã khớp FE) |
| 38 | Dictionary | `com.351.labeln` | Lable Nazwa | Nazwa etykiety | Nazwa etykiety | Giữ nguyên (BE đã khớp FE) |
| <mark>39</mark> | <mark>Dictionary</mark> | <mark>`com.106/107/20/21`</mark> | <mark>First Modifier / First Modify Data / Last Modifier / Last Modified Data</mark> | <mark>Pierwszy modyfikujący / Data pierwszej zmiany / Ostatnio modyfikował / Data ostatniej zmiany</mark> | <mark>–</mark> | <mark>Sửa BE → `Pierwszy modyfikujący` (giữ) / `Data i czas pierwszej modyfikacji` / `Ostatnio modyfikujący` / `Data i czas ostatniej modyfikacji`</mark> |
| 40 | Login history | `com.12.num` | No | Nr | – | Giữ nguyên (cột chỉ có trong Excel, UI không hiển thị) |
| <mark>41</mark> | <mark>Login history</mark> | <mark>`com.153.connectdate`</mark> | <mark>Połączenie Data</mark> | <mark>Data połączenia</mark> | <mark>Data i godzina połączenia</mark> | <mark>Sửa BE → `Data i godzina połączenia`</mark> |
| 42 | Login history | `com.152.connecttype` | Połączenie Typ | Typ połączenia | Typ połączenia | Giữ nguyên (BE đã khớp FE) |
| <mark>43</mark> | <mark>Login history</mark> | <mark>`com.850.connectportal`</mark> | <mark>Połączenie Portal</mark> | <mark>Portal połączenia</mark> | <mark>Portal dostępu</mark> | <mark>Sửa BE → `Portal dostępu`</mark> |
| 44 | Login history | `com.154.connectip` | Połączenie IP | IP połączenia | IP połączenia | Giữ nguyên (BE đã khớp FE) |
| 45 | Login history | `com.15.userid` | ID | ID | ID | Giữ nguyên (BE đã khớp FE) |
| 46 | Login history | `com.6.email` | Email | E-mail | E-mail | Giữ nguyên (BE đã khớp FE) |
| 47 | Login history | `com.7.name` | Nazwa | Nazwa | Nazwa | Giữ nguyên (BE đã khớp FE) |
| 48 | Login history | `com.5.company` | Company | Firma | Firma | Giữ nguyên (BE đã khớp FE) |
| 49 | Login history | `com.14.department` | Department | Dział | Dział | Giữ nguyên (BE đã khớp FE) |
| 50 | Metering | `com.38.Coname` | Company | Firma | – | Giữ nguyên (cột chỉ có trong Excel, UI không hiển thị) |
| 51 | Metering | `dlp.676.lblcluster` (+ID) | ClusterID / Cluster | KlasterID / Klaster | Klaster | Giữ nguyên (BE khớp FE; code ghép `ID`) |
| 52 | Metering | `dlp.71.lblprojectid` / `dlp.5.lblprojectnm` | Projekt ID / Projekt Nazwa | ID projektu / Nazwa projektu | Projekt | Giữ nguyên (UI gộp nhiều cột Excel thành 1) |
| 53 | Metering | `anl.248.svcCat` | Kategoria | Kategoria | Kategoria | Giữ nguyên (BE đã khớp FE) |
| 54 | Metering | `dlp.358.lblresgrpid` / `dlp.359.lblresgrpnm` | Grupa Id / Grupa Nm | ID grupy / Nazwa grupy | Grupa | Giữ nguyên (UI gộp nhiều cột Excel thành 1) |
| 55 | Metering | `dlp.389.lblresenvid` / `dlp.390.lblresenvnm` | Środowisko Id / Środowisko Nm | ID środowiska / Nazwa środowiska | Środowisko | Giữ nguyên (UI gộp nhiều cột Excel thành 1) |
| <mark>56</mark> | <mark>Metering</mark> | <mark>`dlp.186.lblquota`</mark> | <mark>Żądanie Zasób</mark> | <mark>Żądane zasoby</mark> | <mark>Żądany zasób</mark> | <mark>Sửa BE → `Żądany zasób`</mark> |
| 57 | Metering | `dlp.164/165/166` | CPU / GPU / Mem | CPU / GPU / Pamięć | (gộp trong Żądany zasób) | Giữ nguyên (BE đã khớp FE) |
| 58 | Metering | `dlp.246.user` (+ID) | UżytkownikID / Użytkownik | UżytkownikID / Użytkownik | Użytkownik | Giữ nguyên (BE đã khớp FE) |
| 59 | Metering | `dlp.378.lblusagedate` | Użycie Data | Data użycia | Data użycia | Giữ nguyên (BE đã khớp FE) |
| 60 | Metering | `spm.41.useTime` | Użycie czas | Czas użycia | Czas użycia | Giữ nguyên (BE đã khớp FE) |
| 61 | Metering | `com.827.cost` | Cost | Koszt | – | Giữ nguyên (cột chỉ có trong Excel, UI không hiển thị) |
| <mark>62</mark> | <mark>Resource usage</mark> | <mark>`com.480.execdate`</mark> | <mark>Wykonanie Data</mark> | <mark>Data wykonania</mark> | <mark>Data i czas uruchomienia</mark> | <mark>Sửa BE → `Data i czas uruchomienia`</mark> |
| 63 | Resource usage | `dlp.677.lblclusterid` / `dlp.678.lblclusternm` | Cluster ID / Cluster | ID klastra / Nazwa klastra | Klaster | Giữ nguyên (UI gộp nhiều cột Excel thành 1) |
| 64 | Resource usage | `dlp.689.lblnodenm` | Węzeł Nazwa | Nazwa węzła | – | Giữ nguyên (cột chỉ có trong Excel, UI không hiển thị) |
| 65 | Resource usage | `dlp.4.lblprojectcd` / `dlp.5.lblprojectnm` | Projekt Kod / Projekt Nazwa | Kod projektu / Nazwa projektu | Projekt | Giữ nguyên (UI gộp nhiều cột Excel thành 1) |
| 66 | Resource usage | `dlp.1017.envType` | Środowisko Typ | Typ środowiska | Typ środowiska | Giữ nguyên (BE đã khớp FE) |
| 67 | Resource usage | `dlp.389` / `dlp.390` | Środowisko Id / Nm | ID / Nazwa środowiska | Środowisko | Giữ nguyên (UI gộp nhiều cột Excel thành 1) |
| 68 | Resource usage | `dlp.214.dashboardprocesscont004` / `mdm.144.schedule` (Training) | JOB / Harmonogram | JOB / Harmonogram | Informacje o treningu | Giữ nguyên (UI gộp thành `Informacje o treningu`) |
| 69 | Resource usage | `dlp.1018.pod` | Pod | Pod | – | Giữ nguyên (cột chỉ có trong Excel, UI không hiển thị) |
| 70 | Resource usage | `dlp.1016.owner` | Właściciel | Właściciel | Utworzone przez | Giữ cả hai: Excel = Owner (`Właściciel`), UI = Creator (`Utworzone przez`) — khác nhau từ bản gốc `ko`, không phải lỗi dịch |
| <mark>71</mark> | <mark>Resource usage</mark> | <mark>`dlp.1015.usageRate`</mark> | <mark>{0} Użycie Rate (%)</mark> | <mark>Wykorzystanie {0} (%)</mark> | <mark>GPU (%/EA) *(gộp %/EA)*</mark> | <mark>Sửa BE → `Zużycie {0} (%)` (đồng bộ với `dlp.1015.usage`; lô 8)</mark> |
| <mark>72</mark> | <mark>Resource usage</mark> | <mark>`dlp.1015.allocated`</mark> | <mark>Allocated {0} ({1})</mark> | <mark>Przydzielono {0} ({1})</mark> | <mark>Przydzielone GPU (EA)</mark> | <mark>Sửa BE → `Przydzielone {0} ({1})`</mark> |
| <mark>73</mark> | <mark>Resource usage</mark> | <mark>`dlp.1015.usage`</mark> | <mark>{0} Użycie ({1})</mark> | <mark>Zużycie {0} ({1})</mark> | <mark>–</mark> | <mark>Sửa BE → `Zużycie {0} ({1})` (lô 8: usage = zużycie)</mark> |
| 74 | Resource usage | `com.469.startuse` / `com.581.enddate` | Start Data Of Użycie / End Data | Data rozpoczęcia użytkowania / Data zakończenia | (gộp trong Łączny czas użycia) | Giữ nguyên (BE đã khớp FE) |
| <mark>75</mark> | <mark>Resource usage</mark> | <mark>`dlp.1015.usage` + `dlp.366` + `com.551/big.327/com.387`</mark> | <mark>Zasób Użycie (Dzień/Hour/Minute)</mark> | <mark>Zużycie Zasób (Dzień/Godzina/Minuta)</mark> | <mark>Łączny czas użycia</mark> | <mark>Sửa BE → `Zużycie {0} ({1})` (lô 8: usage = zużycie)</mark> |
| 76 | Approval | `dlp.394.lblaprvid` | Zatwierdzenie ID | ID zatwierdzenia | – | Giữ nguyên (cột chỉ có trong Excel, UI không hiển thị) |
| 77 | Approval | `dlp.678.lblclusternm` | Cluster | Nazwa klastra | Klaster | Giữ nguyên (UI gộp nhiều cột Excel thành 1) |
| <mark>78</mark> | <mark>Approval</mark> | <mark>`dlp.397.lblaprvtarget`</mark> | <mark>Zatwierdzenie Target</mark> | <mark>Obiekt zatwierdzenia</mark> | <mark>Element zatwierdzany</mark> | <mark>Sửa BE → `Element zatwierdzany`</mark> |
| <mark>79</mark> | <mark>Approval</mark> | <mark>`dlp.398.lblaprvtask`</mark> | <mark>Zatwierdzenie Task</mark> | <mark>Zadanie zatwierdzenia</mark> | <mark>Zadanie</mark> | <mark>Sửa BE → `Zadanie`</mark> |
| <mark>80</mark> | <mark>Approval</mark> | <mark>`dlp.400.lblaprvuseyn`</mark> | <mark>Zatwierdzenie Użycie YN</mark> | <mark>Zatwierdzanie włączone (Y/N)</mark> | <mark>Czy używane</mark> | <mark>Sửa BE → `Czy używane`</mark> |
| 81 | Approval | `dlp.413.lblAprvMaxPhase` | Razem Zatwierdzenie Phase | Łączna liczba etapów zatwierdzania | – | Giữ nguyên (cột chỉ có trong Excel, UI không hiển thị) |
| <mark>82</mark> | <mark>Approval</mark> | <mark>`com.20` / `com.21`</mark> | <mark>Last Modifier / Last Modified Data</mark> | <mark>Ostatnio modyfikował / Data ostatniej zmiany</mark> | <mark>–</mark> | <mark>Sửa BE → `Ostatnio modyfikujący` / `Data i czas ostatniej modyfikacji`</mark> |
| 83 | Dashboard – Running env | `dlp.71` / `dlp.5` | Projekt ID / Projekt Nazwa | ID projektu / Nazwa projektu | Projekt | Giữ nguyên (UI gộp nhiều cột Excel thành 1) |
| <mark>84</mark> | <mark>Dashboard – Running env</mark> | <mark>`dlp.126.lblanlyenvcreateid` / `dlp.127.lblanlyenvcreatenm`</mark> | <mark>Deweloperskie Creation ID / Nazwa</mark> | <mark>ID / Nazwa środowiska deweloperskiego</mark> | <mark>Deweloperski</mark> | <mark>Sửa FE → `Środowisko deweloperskie` (UI đang dùng tính từ lẻ `Deweloperski`); BE giữ</mark> |
| <mark>85</mark> | <mark>Dashboard – Running env</mark> | <mark>`train.label.status`</mark> | <mark>Status</mark> | <mark>Status</mark> | <mark>Stan</mark> | <mark>Sửa BE → `Stan`</mark> |
| <mark>86</mark> | <mark>Dashboard – Running env</mark> | <mark>`dlp.165/164/166`</mark> | <mark>GPU / CPU / Mem</mark> | <mark>GPU / CPU / Pamięć</mark> | <mark>GPU(EA) / CPU(core) / Memory (GB)</mark> | <mark>Sửa FE → `Pamięć (GB)` (UI để `Memory (GB)` chưa dịch, `CPU(core)` thiếu khoảng trắng); BE giữ</mark> |
| 87 | Dashboard – Running env | `analysis.search.owner` | Właściciel | Właściciel | Właściciel | Giữ nguyên (BE đã khớp FE) |
| <mark>88</mark> | <mark>Dashboard – Running env</mark> | <mark>`mdm.144.schedule`</mark> | <mark>Harmonogram</mark> | <mark>Harmonogram</mark> | <mark>Harmonogram szkolenia</mark> | <mark>Sửa BE → `Harmonogram treningu` (chốt Training = `trening` theo FE)</mark> |
| 89 | Dashboard – Running env | `mdm.252.scheduleExeStts` | Harmonogram wykonanie status | Status wykonania harmonogramu | (gộp) | Giữ nguyên (BE đã khớp FE) |
| <mark>90</mark> | <mark>Dashboard – Running env</mark> | <mark>`dlp.737.lbltrainnm`</mark> | <mark>Trenowanie Nazwa</mark> | <mark>Nazwa trenowania</mark> | <mark>(gộp)</mark> | <mark>Sửa BE → `Nazwa treningu` (chốt Training = `trening` theo FE)</mark> |
| 91 | Dashboard – Running env | `big.121.execstatus` | Status | Status wykonania | Status wykonania | Giữ nguyên (BE đã khớp FE) |
| 92 | Dashboard – Running env | `anl.387.runOrder` | Order of wykonanie | Kolejność wykonania | – | Giữ nguyên (cột chỉ có trong Excel, UI không hiển thị) |
| 93 | Dashboard – Running env | `dlp.873` / `dlp.464` / `dlp.497` | Usługa ID / Usługa ID / Usługa Nazwa | ID usługi / ID usługi / Nazwa usługi | Usługa | Giữ nguyên (UI gộp nhiều cột Excel thành 1) |
| <mark>94</mark> | <mark>Dashboard – Running env</mark> | <mark>`dlp.720.lblinfersvcstatus`</mark> | <mark>Usługa Status</mark> | <mark>Status usługi</mark> | <mark>Stan</mark> | <mark>Sửa BE → `Stan usługi`</mark> |
| 95 | Dashboard – Running env | `dlp.440` / `dlp.468` / `dlp.467` | Artefakt ID / Wersja / Nazwa | ID / Wersja / Nazwa artefaktu | Artefakt | Giữ nguyên (UI gộp nhiều cột Excel thành 1) |
| <mark>96</mark> | <mark>Dashboard – Running env</mark> | <mark>`WorkflowID`, `JobID`, `GPU`, `CPU`, `Mem`</mark> | <mark>(chuỗi cứng)</mark> | <mark>–</mark> | <mark>Job ID, GPU(EA)…</mark> | <mark>Sửa code BE: đưa 5 chuỗi cứng trong `@ExcelHeader` vào dctnr (`ID workflow`, `ID Job`, `GPU (EA)`, `CPU (CORE)`, `Pamięć (GB)`)</mark> |

### 4.1 Tổng hợp các key BE cần đổi `PL mới` theo FE (chờ duyệt)

| Key | pl mới hiện tại (lô 5/6) | Đề xuất theo UI |
|---|---|---|
| `com.10.isuse`, `com.720.usageyn`, `dlp.400.lblaprvuseyn` | Używany (Y/N) / Zatwierdzanie włączone (Y/N) | `Czy używane` |
| `com.20.fnlmodifier` | Ostatnio modyfikował | `Ostatnio modyfikujący` |
| `com.21.fnlmoddate` | Data ostatniej zmiany | `Data i czas ostatniej modyfikacji` |
| `com.107.createdate` | Data pierwszej zmiany | `Data i czas pierwszej modyfikacji` |
| `com.216.ispost` | Publikacja | `Czy opublikowano` |
| `com.769.popupshow` | Pokaż popup | `Opublikuj jako popup` |
| `com.846.popupPeriod` | Okres powiadomienia popup | `Okres wyświetlania ogłoszenia` |
| `com.847.pinnedToTop` | Przypięte na górze | `Przypięte u góry` |
| `com.848.pinnedPeriod` | Okres przypięcia na górze | `Okres przypięcia u góry` |
| `com.200.viewcount` | Liczba wyświetleń | `Wyświetlenia strony` |
| `com.100.comcdtype` | Typ kodu ogólnego | `Typ kodu` |
| `com.102.comcdid` | ID kodu ogólnego | `ID kodu` |
| `com.101.comcdvalue` | Wartość (nazwa) kodu ogólnego | `Wartość kodu (nazwa)` |
| `com.298.comcodv` | Wartość kodu ogólnego | `Wartość kodu` |
| `com.103.comcddesc` | Opis kodu ogólnego | `Opis kodu` |
| `com.104.uppercomcdtype` | Typ nadrzędnego kodu ogólnego | `Typ kodu nadrzędnego` |
| `com.105.uppercomcd` | Nadrzędny kod ogólny | `Kod nadrzędny` |
| `com.694.multilist` | Wielojęzyczne | `Język` |
| `com.695.mutitype` | Typ wielojęzyczności | `Nazwa języka` |
| `com.153.connectdate` | Data połączenia | `Data i godzina połączenia` |
| `com.850.connectportal` | Portal połączenia | `Portal dostępu` |
| `dlp.186.lblquota` | Żądane zasoby | `Żądany zasób` |
| `com.480.execdate` | Data wykonania | `Data i czas uruchomienia` |
| `dlp.1015.allocated` | Przydzielono {0} ({1}) | `Przydzielone {0} ({1})` |
| `dlp.397.lblaprvtarget` | Obiekt zatwierdzenia | `Element zatwierdzany` |
| `dlp.398.lblaprvtask` | Zadanie zatwierdzenia | `Zadanie` |
| `train.label.status` | Status | `Stan` |
| `dlp.720.lblinfersvcstatus` | Status usługi | `Stan usługi` |
| `mdm.144.schedule` | Harmonogram | `Harmonogram treningu` (chỉ nếu chốt "trening") |
| `dlp.737.lbltrainnm` | Nazwa trenowania | `Nazwa treningu` (chỉ nếu chốt "trening") |

Ngoài ra còn 2 chỗ cần chốt glossary vì UI và lô 5/6 khác nhau: **Training** (`trening` trên UI vs `trenowanie` trong lô 4–6) và **kod ogólny/wspólny** (UI bỏ tính từ). Bro chốt xong tôi sửa đồng loạt trong `batch4/5/6` + file này.

## 5. Review cuối trước khi gửi KH (15/09, 2 vòng độc lập)

**Dữ liệu review**: header Excel = giá trị `pl` cuối cùng sau khi áp toàn bộ lô 5→6→9→7→8→10 (lô sau ghi đè lô trước), ghép với thứ tự cột thật trong code; header UI = grid tiếng Ba Lan thu trên dev.
**Vòng 1** — đối chiếu máy: từng cột Excel ↔ cột UI tương ứng, từ ngữ có giống nhau không.
**Vòng 2** — đọc tay từng chuỗi tiếng Ba Lan: ngữ pháp (biến cách, trật tự), nhất quán thuật ngữ giữa các màn hình, sót tiếng Anh.

### 5.1 Kết quả theo màn hình

| # | Màn hình | Cột Excel (PL cuối, đúng thứ tự) | Vòng 1: khớp UI | Vòng 2: ngữ pháp/nhất quán |
|---|---|---|---|---|
| 1 | Framework | ID frameworka · Nazwa frameworka · Platforma · Typ F/W · Opis frameworka · Czy używane · Ostatnio modyfikujący · Data i czas ostatniej modyfikacji | ✅ (UI gộp ID+tên thành `Framework (F/W)`) | ✅ |
| 2 | Notice | No · Typ usługi · Tytuł · Czy opublikowano · Opublikuj jako popup · Okres wyświetlania ogłoszenia · Przypięte u góry · Okres przypięcia u góry · Data i godzina utworzenia · Autor · Wyświetlenia strony | ✅ | ⚠ `No` (xem R-1) |
| 3 | Common code | Typ kodu · ID kodu · Wartość kodu (nazwa) · Kolejność · Opis kodu · Typ kodu nadrzędnego · Kod nadrzędny · Kod dodatkowy 1…7 · Czy używane · Kod platformy · Pierwszy modyfikujący · Data i czas pierwszej modyfikacji · Ostatnio modyfikujący · Data i czas ostatniej modyfikacji | ✅ | ✅ |
| 4 | Common code multilingual | Typ kodu · Język · Nazwa języka · ID kodu · Wartość kodu · Opis kodu · Kod dodatkowy 1…7 · Czy używane | ✅ | ✅ |
| 5 | Dictionary | Język · Nazwa właściwości · Nazwa etykiety · Pierwszy modyfikujący · Data i czas pierwszej modyfikacji · Ostatnio modyfikujący · Data i czas ostatniej modyfikacji | ✅ | ✅ |
| 6 | Login history | No · Data i godzina połączenia · Typ połączenia · Portal dostępu · IP połączenia · ID · E-mail · Nazwa · Firma · Dział | ✅ | ⚠ `No` (R-1) |
| 7 | Metering on-premise | Firma · KlasterID · Klaster · ID projektu · Nazwa projektu · Kategoria · ID grupy · Nazwa grupy · ID środowiska · Nazwa środowiska · Żądany zasób · CPU · GPU · Mem · UżytkownikID · Użytkownik · Data użycia · Czas użycia · Koszt | ✅ (UI gộp ID+tên) | ⚠ `KlasterID`, `UżytkownikID` dính liền (R-4); `Mem` (R-2) |
| 8 | Metering on-demand | như #7, `TwórcaID · Twórca` thay cho Użytkownik | – (dev không có cluster on-demand) | ⚠ `TwórcaID` (R-4) |
| 9 | Usage – Development | Data i czas uruchomienia · ID klastra · Klaster · Nazwa węzła · Kod projektu · Nazwa projektu · Typ środowiska · ID środowiska · Nazwa środowiska · Właściciel · Zużycie GPU (%) · Przydzielone GPU (EA) · Zużycie CPU (%) · Zużycie CPU (CORE) · Przydzielone CPU (CORE) · Zużycie Memory (%) · Zużycie Memory (GB) · Przydzielone Memory (GB) | ✅ (UI gộp %/EA) | ✅ (`Memory` giữ tiếng Anh giống FE) |
| 10 | Usage – Service | như #9, bỏ Kod/Nazwa projektu, thêm `Pod` | ✅ | ✅ |
| 11 | Usage – Training | như #9, bỏ Kod/Nazwa projektu, thêm `JOB · Harmonogram treningu` | ✅ (UI gộp thành `Informacje o treningu`) | ✅ |
| 12 | Usage theo thời gian (Dev/Service) | ID klastra · Klaster · Nazwa węzła · Kod projektu · Nazwa projektu · Typ środowiska · ID środowiska · Nazwa środowiska · Pod · Właściciel · Przydzielone GPU (EA) · Przydzielone CPU (CORE) · Przydzielone Memory (GB) · Data rozpoczęcia użytkowania · Data zakończenia · Zużycie Zasób (Dzień) · Zużycie Zasób (Godzina) · Zużycie Zasób (Minuta) | ✅ (UI gộp 5 cột cuối thành `Łączny czas użycia`) | ❌ 3 cột cuối sai ngữ pháp (R-3) |
| 12c | Usage theo thời gian (Training) | như #12 + `JOB · Harmonogram treningu` | ✅ | ❌ R-3 |
| 13 | Approval | ID zatwierdzenia · Klaster · Element zatwierdzany · Zadanie · Czy używane · Łączna liczba etapów zatwierdzania · Ostatnio modyfikujący · Data i czas ostatniej modyfikacji | ✅ | ✅ |
| 14 | Running env – Development | ID projektu · Nazwa projektu · ID środowiska deweloperskiego · Nazwa środowiska deweloperskiego · Stan · GPU · CPU · Mem · Właściciel | ✅ | ⚠ `Mem` (R-2); UI `Deweloperski`/`Memory (GB)` là lỗi FE (R-6) |
| 15 | Running env – Train | ID projektu · Nazwa projektu · Harmonogram treningu · Status wykonania harmonogramu · WorkflowID · Nazwa treningu · JobID · Status wykonania · Kolejność wykonania · GPU · CPU · Mem · Właściciel | ⚠ UI `Harmonogram szkolenia` ≠ `treningu` (R-5) | ⚠ `WorkflowID`, `JobID`, `GPU`, `CPU`, `Mem` chuỗi cứng (R-7) |
| 16 | Running env – Service | ID usługi · **ID usługi** · Nazwa usługi · Stan usługi · ID artefaktu · Wersja artefaktu · Nazwa artefaktu · GPU · CPU · Mem · Właściciel | ✅ | ⚠ 2 cột trùng tên `ID usługi` (R-8); chuỗi cứng (R-7) |
| 17 | User template | Email Id · Name · Department · Contact · Permission Level · Position · Language · Country Code · Mfa Y/N · Use Y/N | – | ❌ toàn tiếng Anh, hard-code (R-7) |

### 5.2 Danh sách vấn đề còn lại (R-1 … R-8)

| # | Vấn đề | Ảnh hưởng | Đề xuất | Bên xử lý |
|---|---|---|---|---|
| R-1 | `com.12.num` = `No` (quy tắc `ko` = `en` giữ nguyên) | cột STT ở Notice, Login history | Ngoại lệ: dùng `Nr` (chuẩn bảng tiếng Ba Lan; `No` không có nghĩa "số" trong PL). Nếu đồng ý: bỏ dòng `com.12.num` khỏi lô 10, giữ `Nr` của lô 9 | BE data (bro quyết) |
| R-2 | `dlp.166.lblquotamemory` = `Mem` (`ko` = `en`) | Metering, Running env | Chấp nhận (viết tắt, cùng hàng với `CPU`, `GPU`) | – |
| R-3 | `Zużycie Zasób (Dzień/Godzina/Minuta)` — code ghép `dlp.1015.usage` + `dlp.366` + đơn vị, không biến cách được | Usage theo thời gian (3 cột) | Sửa code: tạo 3 key riêng `…usage.days/hours/minutes` = `Czas użycia (dni)`, `(godziny)`, `(minuty)` | BE code |
| R-4 | `KlasterID`, `UżytkownikID`, `TwórcaID` — code ghép `+ "ID"` không có khoảng trắng | Metering | Sửa code: dùng key `dlp.677.lblclusterid` (`ID klastra`) và thêm key cho user ID; hoặc ghép `" ID"` | BE code |
| R-5 | FE `Harmonogram szkolenia` vs BE `Harmonogram treningu`; toàn hệ thống đang có 3 từ cho Training: FE dropdown `Trening`, FE Train list `szkolenia`, BE lô 4–6 `trenowanie` (~290 chỗ) | Running env – Train + mọi màn có chữ Training | **BA 16/09: giữ `Harmonogram szkolenia`** (FE). Cần BA chốt 1 từ cho "Training" toàn hệ thống: A) `trenowanie` (chuẩn ML, BE giữ nguyên, FE sửa 2 nhãn) · B) `trening` · C) `szkolenie` (nghĩa gốc là đào tạo người). Chốt xong tôi sinh 1 lô thay hàng loạt có biến cách | BA chốt → BE data + FE |
| R-6 | FE `Deweloperski`, `Memory (GB)`, `CPU(core)` | Running env popup | **BA 16/09: giữ nguyên FE** (`Deweloperski` ngắn gọn vì label field đã là "Loại môi trường"; `Memory (GB)`/`CPU(core)` là cụm trung lập ngôn ngữ). BE: giữ `ID/Nazwa środowiska deweloperskiego` trong Excel (đủ chỗ); cân nhắc `DLPNODETP/DEV` (dropdown Category) dùng `Deweloperski` thay `Środowisko deweloperskie` cho đồng bộ FE | Đã chốt (FE giữ) |
| R-7 | Chuỗi cứng trong `@ExcelHeader`: `WorkflowID`, `JobID`, `GPU`, `CPU`, `Mem`; template upload user toàn tiếng Anh | Running env Train/Service, User template | Đưa vào dctnr + dịch (`ID workflow`, `ID Job`, `GPU (EA)`, `CPU (CORE)`, `Pamięć (GB)`; template 10 header) | BE code |
| R-8 | 2 cột cùng nhãn `ID usługi` (`dlp.873.lblinfersvcid` và `dlp.464.lblInferEnvId` đều = 서비스ID trong `ko`/`en`) | Running env – Service | Lỗi nguồn có sẵn ở mọi ngôn ngữ; dev quyết bỏ 1 cột hoặc đổi nhãn `dlp.464` (vd `ID środowiska usługi`) | BE code/data |

Ngoài 8 điểm trên, **toàn bộ header Excel còn lại đã đúng ngữ pháp, nhất quán thuật ngữ và khớp từ ngữ với grid FE** (khác biệt còn lại chỉ là UI gộp nhiều cột Excel thành 1). Điều kiện để KH thấy đúng: chạy lô 5, 6, 10 rồi **Apply** ở màn Dictionary (hoặc restart nếu nhiều pod).
