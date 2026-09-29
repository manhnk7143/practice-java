# Lô 7 — `tbl_dctnr_mgmt` — header Excel: khớp từ ngữ FE + thuật ngữ BA (33 UPDATE)

> **Trạng thái (16/09):** ✅ đã chạy 15/09 17:28 — 31/33 khớp DB; 2 key còn lại đã bị lô sau ghi đè đúng chủ ý: `dlp.1015.usage` (lô 8 → `Zużycie {0} ({1})`), `dlp.737.lbltrainnm` (lô 11 → `Nazwa trenowania`) (đối chiếu DB 16/09 bằng hash từng dòng).

> Nguồn: mục 4 của `excel_headers_pl.md` (các dòng **Sửa BE**) + thuật ngữ BA chốt ở menu (powiadomienie→ogłoszenie, usage→wykorzystanie). Các key này đều là header cột trong file Excel tải về (11 API download).
> Chạy **sau** lô 5/6 (hoặc chạy độc lập cũng được — lệnh ghi đè giá trị cuối cùng theo `DCTNR_CODE + LANG='pl'`). Sau khi chạy bấm **Apply** ở màn Dictionary (reload cache `DapDatabaseMessageSource`; restart chỉ cần khi nhiều pod).
> Placeholder `{0}`/`{1}` giữ nguyên như `en`; không dùng dấu `'` đơn.

## Bảng đối chiếu

| DCTNR_CODE | ko | en | pl hiện tại (DB) | pl lô 5/6 | **pl cuối** | Lý do |
|---|---|---|---|---|---|---|
| `com.10.isuse` | 사용여부 | Use YN | Użycie YN | Używany (Y/N) | **Czy używane** | FE grid |
| `com.720.usageyn` | 사용여부 | Use YN | Użycie YN | Używany (Y/N) | **Czy używane** | FE grid |
| `dlp.400.lblaprvuseyn` | 승인사용여부 | Approval Use YN | Zatwierdzenie Użycie YN | Zatwierdzanie włączone (Y/N) | **Czy używane** | FE grid |
| `com.20.fnlmodifier` | 최종변경자 | Last Modifier | Last Modifier | Ostatnio modyfikował | **Ostatnio modyfikujący** | FE grid |
| `com.21.fnlmoddate` | 최종변경일시 | Last Modified Date | Last Modified Data | Data ostatniej zmiany | **Data i czas ostatniej modyfikacji** | FE grid |
| `com.107.createdate` | 최초변경일시 | First Modify Date | First Modify Data | Data pierwszej zmiany | **Data i czas pierwszej modyfikacji** | đồng bộ với com.21 |
| `com.216.ispost` | 게시여부 | Post YN | Post YN | Publikacja | **Czy opublikowano** | FE grid |
| `com.769.popupshow` | 팝업공개 | Popup Show | Popup Show | Pokaż popup | **Opublikuj jako popup** | FE grid |
| `com.846.popupPeriod` | 팝업공지기간 | Popup notice period | Popup powiadomienie period | Okres powiadomienia popup | **Okres wyświetlania ogłoszenia** | BA: powiadomienie→ogłoszenie; FE filter |
| `com.847.pinnedToTop` | 상단고정 | Pinned to top | Pinned to top | Przypięte na górze | **Przypięte u góry** | FE grid |
| `com.848.pinnedPeriod` | 상단고정기간 | Pinned to top period | Pinned to top period | Okres przypięcia na górze | **Okres przypięcia u góry** | FE filter |
| `com.200.viewcount` | 조회수 | View Count | View Liczba | Liczba wyświetleń | **Wyświetlenia strony** | FE grid |
| `com.100.comcdtype` | 공통코드유형 | Common Code Type | Wspólne Kod Typ | Typ kodu ogólnego | **Typ kodu** | FE grid |
| `com.102.comcdid` | 공통코드ID | Common Code Id | Wspólne Kod Id | ID kodu ogólnego | **ID kodu** | FE grid |
| `com.101.comcdvalue` | 공통코드값(명) | Common Code Value(Name) | Wspólne Kod Wartość(Nazwa) | Wartość (nazwa) kodu ogólnego | **Wartość kodu (nazwa)** | FE grid |
| `com.298.comcodv` | 공통코드값 | Common Code Value | Wspólne Kod Wartość | Wartość kodu ogólnego | **Wartość kodu** | FE grid |
| `com.103.comcddesc` | 공통코드설명 | Common Code Description | Wspólne Kod Opis | Opis kodu ogólnego | **Opis kodu** | FE detail |
| `com.104.uppercomcdtype` | 상위공통코드유형 | Parent Common Code Type | Parent Wspólne Kod Typ | Typ nadrzędnego kodu ogólnego | **Typ kodu nadrzędnego** | đồng bộ "Typ kodu" |
| `com.105.uppercomcd` | 상위공통코드 | Parent Common Code | Parent Wspólne Kod | Nadrzędny kod ogólny | **Kod nadrzędny** | đồng bộ "Typ kodu" |
| `com.694.multilist` | 다국어 | Multilingual | Multilingual | Wielojęzyczne | **Język** | FE grid (cột mã ngôn ngữ) |
| `com.695.mutitype` | 다국어구분 | Multilingual Type | Multilingual Typ | Typ wielojęzyczności | **Nazwa języka** | cột tên ngôn ngữ cạnh cột mã |
| `com.153.connectdate` | 접속일시 | Connection Date | Połączenie Data | Data połączenia | **Data i godzina połączenia** | FE grid |
| `com.850.connectportal` | 접속포탈 | Connection Portal | Połączenie Portal | Portal połączenia | **Portal dostępu** | FE grid |
| `dlp.186.lblquota` | 요청자원 | Request Resource | Żądanie Zasób | Żądane zasoby | **Żądany zasób** | FE grid |
| `com.480.execdate` | 실행일시 | Execution Date | Wykonanie Data | Data wykonania | **Data i czas uruchomienia** | FE grid |
| `dlp.1015.allocated` | {0} 할당량 ({1}) | Allocated {0} ({1}) | Allocated {0} ({1}) | Przydzielono {0} ({1}) | **Przydzielone {0} ({1})** | FE grid |
| `dlp.1015.usage` | {0} 사용량 ({1}) | {0} Usage ({1}) | {0} Użycie ({1}) | Zużycie {0} ({1}) | **Wykorzystanie {0} ({1})** | BA: usage→wykorzystanie |
| `dlp.397.lblaprvtarget` | 승인업무대상 | Approval Target | Zatwierdzenie Target | Obiekt zatwierdzenia | **Element zatwierdzany** | FE grid |
| `dlp.398.lblaprvtask` | 승인상세업무 | Approval Task | Zatwierdzenie Task | Zadanie zatwierdzenia | **Zadanie** | FE grid |
| `train.label.status` | 상태 | Status | Status | (giữ) | **Stan** | FE grid |
| `dlp.720.lblinfersvcstatus` | 서비스 상태 | Service Status | Usługa Status | Status usługi | **Stan usługi** | FE grid |
| `mdm.144.schedule` | 스케줄 | Schedule | Harmonogram | (giữ) | **Harmonogram treningu** | FE grid; Training = trening |
| `dlp.737.lbltrainnm` | 학습명 | Training Name | Trenowanie Nazwa | Nazwa trenowania | **Nazwa treningu** | Training = trening |

## Lệnh UPDATE (33 dòng)

```sql
SET NAMES utf8mb4;

UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Czy używane', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.10.isuse' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Czy używane', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.720.usageyn' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Czy używane', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.400.lblaprvuseyn' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Ostatnio modyfikujący', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.20.fnlmodifier' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Data i czas ostatniej modyfikacji', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.21.fnlmoddate' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Data i czas pierwszej modyfikacji', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.107.createdate' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Czy opublikowano', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.216.ispost' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Opublikuj jako popup', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.769.popupshow' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Okres wyświetlania ogłoszenia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.846.popupPeriod' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Przypięte u góry', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.847.pinnedToTop' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Okres przypięcia u góry', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.848.pinnedPeriod' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wyświetlenia strony', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.200.viewcount' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Typ kodu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.100.comcdtype' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ID kodu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.102.comcdid' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wartość kodu (nazwa)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.101.comcdvalue' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wartość kodu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.298.comcodv' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Opis kodu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.103.comcddesc' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Typ kodu nadrzędnego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.104.uppercomcdtype' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Kod nadrzędny', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.105.uppercomcd' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Język', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.694.multilist' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa języka', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.695.mutitype' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Data i godzina połączenia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.153.connectdate' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Portal dostępu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.850.connectportal' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Żądany zasób', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.186.lblquota' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Data i czas uruchomienia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.480.execdate' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Przydzielone {0} ({1})', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.1015.allocated' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wykorzystanie {0} ({1})', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.1015.usage' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Element zatwierdzany', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.397.lblaprvtarget' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zadanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.398.lblaprvtask' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Stan', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'train.label.status' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Stan usługi', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.720.lblinfersvcstatus' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Harmonogram treningu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'mdm.144.schedule' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa treningu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.737.lbltrainnm' AND LANG = 'pl';
```
