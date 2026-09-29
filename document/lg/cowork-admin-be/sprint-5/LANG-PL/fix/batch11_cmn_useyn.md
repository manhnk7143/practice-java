# Lô 11 — hotfix gộp dần (`tbl_cmn_code_lang` + `tbl_dctnr_mgmt`) — theo BA chốt 16/09

> **Trạng thái (16/09):** ✅ đã chạy 16/09 11:50 (59 dòng) + Apply · ✅ dòng bôi vàng `mdm.144.schedule` → `Harmonogram treningu` **đã chạy lại 16/09 12:29** — 59/59 khớp DB (đối chiếu DB 16/09 bằng hash từng dòng). Xong toàn bộ.

> Lô này dùng để gộp dần các fix nhỏ BA chốt, chạy riêng không cần chờ lô 4/5/6. **16/09 – Use Y/N** (BA chốt): `USEYN/Y` → `Używane`, `USEYN/ZZ` → `Czy używane`, `APRVUSEYN/Y`, `PJTDPLYSTTS/USE` → `Używane`; `USEYN/N` = `Nieużywane` đã đúng từ lô 2. `N` đã đúng từ lô 2; lô này sửa `Y` và các code cùng nghĩa (tách từ lô 4). `Użycie` là danh từ ("việc sử dụng"), trạng thái Y/N cần `Używane`/`Nieużywane`, khớp FE (`Czy używane`).

| Key | pl hiện tại | **pl mới** |
|---|---|---|
| `USEYN/Y` | Użycie | **Używane** |
| `USEYN/ZZ` | Użycie status | **Czy używane** |
| `APRVUSEYN/Y` | Użycie (desc: Used) | **Używane** |
| `PJTDPLYSTTS/USE` | Użycie | **Używane** |



## 16/09 – Training = `Trenowanie` (BA chốt) — `tbl_dctnr_mgmt` (2 dòng, sửa lại lô 7)

> FE sửa dropdown Env Type `Trening` → `Trenowanie`, cột `Informacje o treningu` → `Informacje o trenowaniu`; FE giữ `Harmonogram szkolenia` (BA confirm). BE: lô 4–6 đã dùng `trenowanie` (dạng tính từ `dane treningowe`, `zbiór treningowy` là collocation chuẩn, giữ), chỉ 2 header Excel ở lô 7 (đã chạy) cần sửa lại. Sau khi chạy bấm **Apply** ở màn Dictionary.

| Key | pl hiện tại (lô 7) | **pl mới** | Ghi chú |
|---|---|---|---|
| <mark>`mdm.144.schedule`</mark> | <mark>Harmonogram treningu</mark> | <mark>**Harmonogram treningu**</mark> | <mark>16/09 10:08 BA đổi FE thành `Harmonogram treningu` → Excel theo FE (lô 11 lúc 11:50 đã chạy `szkolenia`, đã chạy lại 12:29 ✅)</mark> |
| `dlp.737.lbltrainnm` | Nazwa treningu | **Nazwa trenowania** | glossary Trenowanie |


## 16/09 – Header Excel còn lại (tách từ lô 5/6/10 để chạy riêng) — `tbl_dctnr_mgmt` (50 dòng)

> Gom toàn bộ key header của 11 API download chưa được sửa (đang nằm ở lô 5/6/10) để chạy 1 lần cho xong header Excel. Các key này đã gỡ khỏi lô 5/6/10. `com.12.num` giữ `Nr` (bro chốt 16/09) → bỏ khỏi lô 10. Sau khi chạy bấm **Apply** ở màn Dictionary.

| Key | en | pl hiện tại (DB) | **pl mới** |
|---|---|---|---|
| `anl.387.runOrder` | Order of execution | Order of wykonanie | **Kolejność wykonania** |
| `awx.admin.fwtype` | F/W Type | F/W Typ | **Typ F/W** |
| `com.152.connecttype` | Connection Type | Połączenie Typ | **Typ połączenia** |
| `com.154.connectip` | Connection IP | Połączenie IP | **IP połączenia** |
| `com.199.registerdate` | Creation Date Time | Creation Data Czas | **Data i godzina utworzenia** |
| `com.204.servse` | Service Type | Usługa Typ | **Typ usługi** |
| `com.351.labeln` | Lable Name | Lable Nazwa | **Nazwa etykiety** |
| `com.385.addc` | Additional Code 1 | Additional Kod 1 | **Kod dodatkowy 1** |
| `com.386.addco` | Additional Code 2 | Additional Kod 2 | **Kod dodatkowy 2** |
| `com.469.startuse` | Start Date Of Use | Start Data Of Użycie | **Data rozpoczęcia użytkowania** |
| `com.581.enddate` | End Date | End Data | **Data zakończenia** |
| `com.595.lastmoddate` | Last Modified Date Time | Last Modified Data Czas | **Data i godzina ostatniej zmiany** |
| `com.663.propn` | Property Name | Property Nazwa | **Nazwa właściwości** |
| `com.772.addcodethree` | Additional Code 3 | Additional Kod 3 | **Kod dodatkowy 3** |
| `com.773.addcodefour` | Additional Code 4 | Additional Kod 4 | **Kod dodatkowy 4** |
| `com.774.addcodefive` | Additional Code 5 | Additional Kod 5 | **Kod dodatkowy 5** |
| `com.775.addcodesix` | Additional Code 6 | Additional Kod 6 | **Kod dodatkowy 6** |
| `com.776.addcodeseven` | Additional Code 7 | Additional Kod 7 | **Kod dodatkowy 7** |
| `com.849.platformCode` | Platform Code | Platform Kod | **Kod platformy** |
| `dlp.1017.envType` | Env Type | Środowisko Typ | **Typ środowiska** |
| `dlp.126.lblanlyenvcreateid` | Development Creation ID | Deweloperskie Creation ID | **ID środowiska deweloperskiego** |
| `dlp.127.lblanlyenvcreatenm` | Development Name | Deweloperskie Nazwa | **Nazwa środowiska deweloperskiego** |
| `dlp.166.lblquotamemory` | Mem | Pamięć | **Mem** |
| `dlp.20.anlyenvdesc` | Description of the framework | Opis of the framework | **Opis frameworka** |
| `dlp.22.anlyenvimgid` | F/W Image ID | F/W Obraz ID | **ID obrazu F/W** |
| `dlp.358.lblresgrpid` | Group Id | Grupa Id | **ID grupy** |
| `dlp.359.lblresgrpnm` | Group Nm | Grupa Nm | **Nazwa grupy** |
| `dlp.378.lblusagedate` | Usage Date | Użycie Data | **Data użycia** |
| `dlp.389.lblresenvid` | Env Id | Środowisko Id | **ID środowiska** |
| `dlp.390.lblresenvnm` | Env Nm | Środowisko Nm | **Nazwa środowiska** |
| `dlp.394.lblaprvid` | Approval ID | Zatwierdzenie ID | **ID zatwierdzenia** |
| `dlp.4.lblprojectcd` | Project Code | Projekt Kod | **Kod projektu** |
| `dlp.413.lblAprvMaxPhase` | Total Approval Phase | Razem Zatwierdzenie Phase | **Łączna liczba etapów zatwierdzania** |
| `dlp.440.lblInferModelId` | Artifact ID | Artefakt ID | **ID artefaktu** |
| `dlp.464.lblInferEnvId` | Service ID | Usługa ID | **ID usługi** |
| `dlp.467.lblInferModelNm` | Artifact Name | Artefakt Nazwa | **Nazwa artefaktu** |
| `dlp.468.lblInferModelVer` | Artifact Version | Artefakt Wersja | **Wersja artefaktu** |
| `dlp.497.lblInferEnvNm` | Service Name | Usługa Nazwa | **Nazwa usługi** |
| `dlp.5.lblprojectnm` | Project Name | Projekt Nazwa | **Nazwa projektu** |
| `dlp.527.lblInferEnvImgId` | F/W Image | F/W Obraz | **Obraz F/W** |
| `dlp.689.lblnodenm` | Node Name | Węzeł Nazwa | **Nazwa węzła** |
| `dlp.71.lblprojectid` | Project ID | Projekt ID | **ID projektu** |
| `dlp.873.lblinfersvcid` | Service ID | Usługa ID | **ID usługi** |
| `dlp.project.projectstatus` | Project Status | Projekt Status | **Status projektu** |
| `gen.label.projectDesc` | Project Desc | Projekt Desc | **Opis projektu** |
| `gen.label.projectId` | Project ID | Projekt ID | **ID projektu** |
| `gen.label.projectNm` | Project Name | Projekt Nazwa | **Nazwa projektu** |
| `mdm.229.dplRegDate` | Creation Date | Creation Data | **Data utworzenia** |
| `mdm.252.scheduleExeStts` | Schedule execution status | Harmonogram wykonanie status | **Status wykonania harmonogramu** |
| `spm.41.useTime` | Use time | Użycie czas | **Czas użycia** |

## 16/09 – Message lỗi chung (yêu cầu dev Bảo, màn cluster/auth-manager/register) — `tbl_dctnr_mgmt` (3 dòng, tách từ batch5)

| Key | en | pl hiện tại | **pl mới** |
|---|---|---|---|
| `msg.589.erroccu` | An error has occurred. | An błąd has occurred. | **Wystąpił błąd.** |
| `msg.635.conadmin` | An error has occurred. Please contact the administrator. | An błąd has occurred. Skontaktuj się z administratorem. | **Wystąpił błąd. Skontaktuj się z administratorem.** |
| `msg.959.errocc` | An error has occurred. | An błąd has occurred. | **Wystąpił błąd.** |

## Lệnh UPDATE gộp (59 dòng: 4 cmn_code_lang + 55 dctnr)

```sql
SET NAMES utf8mb4;

UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Używane', CODE_DESC = 'Używane', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'USEYN' AND CODE_ID = 'Y' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Czy używane', CODE_DESC = 'Czy używane', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'USEYN' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Używane', CODE_DESC = 'Używane', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'APRVUSEYN' AND CODE_ID = 'Y' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Używane', CODE_DESC = 'Używane', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PJTDPLYSTTS' AND CODE_ID = 'USE' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Harmonogram treningu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'mdm.144.schedule' AND LANG = 'pl';  -- >>> đã chạy lại 16/09 12:29 (đổi theo FE 16/09 10:08) ✅
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.737.lbltrainnm' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Kolejność wykonania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'anl.387.runOrder' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Typ F/W', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.admin.fwtype' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Typ połączenia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.152.connecttype' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'IP połączenia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.154.connectip' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Data i godzina utworzenia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.199.registerdate' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Typ usługi', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.204.servse' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa etykiety', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.351.labeln' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Kod dodatkowy 1', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.385.addc' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Kod dodatkowy 2', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.386.addco' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Data rozpoczęcia użytkowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.469.startuse' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Data zakończenia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.581.enddate' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Data i godzina ostatniej zmiany', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.595.lastmoddate' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa właściwości', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.663.propn' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Kod dodatkowy 3', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.772.addcodethree' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Kod dodatkowy 4', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.773.addcodefour' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Kod dodatkowy 5', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.774.addcodefive' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Kod dodatkowy 6', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.775.addcodesix' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Kod dodatkowy 7', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.776.addcodeseven' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Kod platformy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.849.platformCode' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Typ środowiska', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.1017.envType' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ID środowiska deweloperskiego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.126.lblanlyenvcreateid' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa środowiska deweloperskiego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.127.lblanlyenvcreatenm' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Mem', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.166.lblquotamemory' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Opis frameworka', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.20.anlyenvdesc' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ID obrazu F/W', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.22.anlyenvimgid' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ID grupy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.358.lblresgrpid' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa grupy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.359.lblresgrpnm' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Data użycia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.378.lblusagedate' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ID środowiska', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.389.lblresenvid' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa środowiska', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.390.lblresenvnm' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ID zatwierdzenia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.394.lblaprvid' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Kod projektu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.4.lblprojectcd' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Łączna liczba etapów zatwierdzania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.413.lblAprvMaxPhase' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ID artefaktu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.440.lblInferModelId' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ID usługi', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.464.lblInferEnvId' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa artefaktu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.467.lblInferModelNm' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wersja artefaktu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.468.lblInferModelVer' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa usługi', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.497.lblInferEnvNm' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa projektu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.5.lblprojectnm' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Obraz F/W', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.527.lblInferEnvImgId' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa węzła', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.689.lblnodenm' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ID projektu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.71.lblprojectid' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ID usługi', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.873.lblinfersvcid' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Status projektu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.project.projectstatus' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Opis projektu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'gen.label.projectDesc' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ID projektu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'gen.label.projectId' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa projektu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'gen.label.projectNm' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Data utworzenia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'mdm.229.dplRegDate' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Status wykonania harmonogramu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'mdm.252.scheduleExeStts' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Czas użycia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'spm.41.useTime' AND LANG = 'pl';

UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'msg.589.erroccu' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd. Skontaktuj się z administratorem.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'msg.635.conadmin' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'msg.959.errocc' AND LANG = 'pl';
```
