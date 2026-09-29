# Lô 8 — `tbl_dctnr_mgmt` — theo thuật ngữ BA chốt ở menu (Cluster → Klaster, usage → zużycie)

> **Trạng thái (16/09):** ✅ đã chạy 15/09 18:17 — 7/7 khớp DB (đối chiếu DB 16/09 bằng hash từng dòng).

> BA (15/09): `Cluster => Klaster`, `Rzeczywiste wykorzystanie zasobów => Faktyczne użycie zasobów`. Glossary chốt: **Cluster = klaster**, **usage = zużycie** (cụm `zużycie zasobów` là cách nói tự nhiên nhất cho tài nguyên máy — Google cũng gợi ý; `użycie` của BA đúng ngữ pháp nhưng ít thông dụng). Menu `MN030308` giữ theo BA (`Faktyczne użycie zasobów`). Thay cho `wykorzystanie` ở lô 7.
> Chạy sau lô 7 (ghi đè `dlp.1015.usage`). Các dòng `dlp.676/677` trùng giá trị với lô 5/6, `dlp.678` ghi đè lô 5/6 (`Nazwa klastra` → `Klaster`) — chạy trùng không sao (idempotent). Sau khi chạy bấm **Apply** ở màn Dictionary (reload cache `DapDatabaseMessageSource`; restart chỉ cần khi nhiều pod).

## Bảng đối chiếu

| DCTNR_CODE | Dùng ở | ko | en | pl hiện tại (DB) | **pl cuối** | Lý do |
|---|---|---|---|---|---|---|
| `dlp.1015.usage` | header Excel Resource usage | {0} 사용량 ({1}) | {0} Usage ({1}) | Wykorzystanie {0} ({1}) *(lô 7)* | **Zużycie {0} ({1})** | usage = zużycie |
| `dlp.1015.usageRate` | header Excel Resource usage | {0} 사용률 (%) | {0} Usage Rate (%) | {0} Użycie Rate (%) | **Zużycie {0} (%)** | đồng bộ với `dlp.1015.usage`; đơn vị `(%)` phân biệt với `(CORE)/(GB)` |
| `dlp.676.lblcluster` | header Excel Metering (+ code ghép `ID` → `KlasterID`) | 클러스터 | Cluster | Cluster | **Klaster** | BA: Cluster = Klaster |
| `dlp.677.lblclusterid` | header Excel Resource usage | 클러스터ID | Cluster ID | Cluster ID | **ID klastra** | BA: Cluster = Klaster |
| `dlp.678.lblclusternm` | header Excel Resource usage, Approval | 클러스터명 | Cluster | Cluster | **Klaster** | BA: Cluster = Klaster (theo `en`; `ko` = 클러스터명 = tên cluster, lô 5/6 dịch `Nazwa klastra`) |
| `analysis.metering.delete.period` | mô tả config | 개발환경 리소스 실사용량 집계데이터 삭제 기간(최대 7일) | Development metering usage delete period (max 7 days) | Deweloperskie pomiar użycie usuń period (maks. 7 days) | **Okres usuwania danych faktycznego zużycia zasobów środowiska deweloperskiego (maks. 7 dni)** | faktyczne zużycie zasobów (ghi đè lô 6) |
| `inference.metering.delete.period` | mô tả config | 관리자 대시보드-운영환경 리소스 실사용량 집계데이터 삭제 기간(최대 7일) | admin dashboard inference environment metering usage delete period(max 7days) | administrator dashboard wnioskowanie środowisko pomiar użycie usuń period(maks. 7days) | **Okres usuwania danych faktycznego zużycia zasobów środowiska produkcyjnego w panelu administratora (maks. 7 dni)** | faktyczne zużycie zasobów (ghi đè lô 6) |

Không đổi: `Data użycia`, `Czas użycia` (dùng *użycie* = việc sử dụng, đúng ngữ cảnh); `Cluster Manager` giữ nguyên (tên thành phần).

## Lệnh UPDATE (7 dòng)

```sql
SET NAMES utf8mb4;

# Wykorzystanie {0} ({1}) (lô 7; DB gốc: {0} Użycie ({1})) -> Zużycie {0} ({1})
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zużycie {0} ({1})', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.1015.usage' AND LANG = 'pl';
# {0} Użycie Rate (%) -> Zużycie {0} (%)
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zużycie {0} (%)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.1015.usageRate' AND LANG = 'pl';
# Cluster -> Klaster
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Klaster', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.676.lblcluster' AND LANG = 'pl';
# Cluster ID -> ID klastra
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ID klastra', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.677.lblclusterid' AND LANG = 'pl';
# Cluster -> Klaster
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Klaster', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.678.lblclusternm' AND LANG = 'pl';
# Deweloperskie pomiar użycie usuń period (maks. 7 days) -> Okres usuwania danych faktycznego zużycia zasobów środowiska deweloperskiego (maks. 7 dni)
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Okres usuwania danych faktycznego zużycia zasobów środowiska deweloperskiego (maks. 7 dni)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'analysis.metering.delete.period' AND LANG = 'pl';
# administrator dashboard wnioskowanie środowisko pomiar użycie usuń period(maks. 7days) -> Okres usuwania danych faktycznego zużycia zasobów środowiska produkcyjnego w panelu administratora (maks. 7 dni)
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Okres usuwania danych faktycznego zużycia zasobów środowiska produkcyjnego w panelu administratora (maks. 7 dni)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'inference.metering.delete.period' AND LANG = 'pl';
```
