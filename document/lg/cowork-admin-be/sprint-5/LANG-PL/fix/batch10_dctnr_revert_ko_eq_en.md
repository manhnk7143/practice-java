# Lô 10 — trả về `en` cho các dòng `ko` = `en` (10 dctnr + 8 cmn_code_lang)

> **Trạng thái (16/09):** ✅ đã chạy trên `awx_portal` 16/09 (16 dòng: 8 dctnr + 8 COUNTRY; kiểm DB: dctnr 1555 → 1563, cmn 578 → 586, mẫu đúng) — bấm **Apply** ở màn Dictionary (gộp cho lô 5/6/10).
> **Đã chuyển 2 key header Excel sang lô 11** (16/09): `dlp.166.lblquotamemory`, `com.12.num`.

> Quy tắc: bản gốc `ko` đã là tiếng Anh/mã (`ko` = `en`) → `pl` giữ nguyên = `en`, không dịch. Lô 9 và lô 1 (đã chạy) lỡ dịch 10 dòng này → lô này trả lại. Sau khi chạy bấm **Apply** ở màn Dictionary (reload cache `DapDatabaseMessageSource`; restart chỉ cần khi nhiều pod).

| DCTNR_CODE | pl hiện tại (lô 9) | **pl = en** |
|---|---|---|
| `alert.message.servicegateway.prodready.success` | Model wnioskowania [{0} v{1}] – atftDeployPhase zmieniono na: {2} | **Inference Model [{0} v{1}] atftDeployPhase updated to: {2}** |
| `alert.message.serving.prodready.success` | Model wnioskowania [{0} v{1}] – atftDeployPhase zmieniono na: {2} | **Inference Model [{0} v{1}] atftDeployPhase updated to: {2}** |
| `alert.message.stageserving.prodready.success` | Model wnioskowania [{0} v{1}] – atftDeployPhase zmieniono na: {2} | **Inference Model [{0} v{1}] atftDeployPhase updated to: {2}** |
| `alert.message.testserving.prodready.success` | Model wnioskowania [{0} v{1}] – atftDeployPhase zmieniono na: {2} | **Inference Model [{0} v{1}] atftDeployPhase updated to: {2}** |
| `awx.hub.observability.metering.excel.header.agentId` | ID agenta | **Agent ID** |
| `awx.hub.observability.metering.excel.header.flowId` | ID przepływu | **Flow ID** |
| `configdesc.quartz.job.timeout` | Limit czasu Quartz Job | **Quartz Job timeout** |
| `gentext.aiservice.service.id` | ID agenta | **Agent ID** |

## `tbl_cmn_code_lang` — COUNTRY (lô 1 đã chạy; `ko` là tên tiếng Anh)

| Key | pl hiện tại (lô 1) | **pl = en** |
|---|---|---|
| `COUNTRY/ATA` | Antarktyda | **Antarctica** |
| `COUNTRY/ATF` | Francuskie Terytoria Południowe | **French southern territories** |
| `COUNTRY/BVT` | Wyspa Bouveta | **Bouvet Island** |
| `COUNTRY/CCK` | Wyspy Kokosowe | **Cocos Island** |
| `COUNTRY/HMD` | Wyspy Heard i McDonalda | **Heard Island** |
| `COUNTRY/IOT` | Brytyjskie Terytorium Oceanu Indyjskiego | **British Indian ocean territory** |
| `COUNTRY/MYT` | Majotta | **Mayotte** |
| `COUNTRY/SGS` | Georgia Południowa i Sandwich Południowy | **South georgia island** |

## Lệnh UPDATE (16 dòng)

```sql
SET NAMES utf8mb4;

UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Inference Model [{0} v{1}] atftDeployPhase updated to: {2}', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.servicegateway.prodready.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Inference Model [{0} v{1}] atftDeployPhase updated to: {2}', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.serving.prodready.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Inference Model [{0} v{1}] atftDeployPhase updated to: {2}', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.stageserving.prodready.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Inference Model [{0} v{1}] atftDeployPhase updated to: {2}', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.testserving.prodready.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Agent ID', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.agentId' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Flow ID', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.flowId' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Quartz Job timeout', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'configdesc.quartz.job.timeout' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Agent ID', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'gentext.aiservice.service.id' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Antarctica', CODE_DESC = 'Antarctica', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'ATA' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'French southern territories', CODE_DESC = 'French southern territories', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'ATF' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Bouvet Island', CODE_DESC = 'Bouvet Island', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'BVT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Cocos Island', CODE_DESC = 'Cocos Island', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'CCK' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Heard Island', CODE_DESC = 'Heard Island', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'HMD' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'British Indian ocean territory', CODE_DESC = 'British Indian ocean territory', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'IOT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Mayotte', CODE_DESC = 'Mayotte', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'MYT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'South georgia island', CODE_DESC = 'South georgia island', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'SGS' AND LANG = 'pl';
```
