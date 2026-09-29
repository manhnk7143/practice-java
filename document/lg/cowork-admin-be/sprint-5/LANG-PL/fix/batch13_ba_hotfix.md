# Lô 13 — Hotfix gộp dần theo BA (sau khi 12 lô đã chạy xong 16/09)

> **Trạng thái (17/09):** ✅ mục 1–3 đã chạy 16/09 · ✅ mục 4 đã chạy 17/09 12:36 (kiểm DB khớp). Lô này tiếp tục gộp thêm yêu cầu BA mới. Chạy trên **`awx_portal`**.

## 1. 16/09 – Notification → Ogłoszenie — `tbl_cmn_code_lang` (2 dòng) — ✅ đã chạy 16/09

> BA chốt: khớp menu Notice = `Ogłoszenie` (đã đổi ở lô 8). `ko` = 알림, `en` = Notification; `CODE_DESC` cũng đang là `Powiadomienie` → sửa cùng.

| Key | ko | en | pl hiện tại | **pl mới** |
|---|---|---|---|---|
| `EVENT_SOURCE/NOTIFICATION` | 알림 | Notification | Powiadomienie | **Ogłoszenie** |
| `QRTZJOPGRP/NOTIFICATION` | 알림 | Notification | Powiadomienie | **Ogłoszenie** |

```sql
SET NAMES utf8mb4;

UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ogłoszenie', CODE_DESC = 'Ogłoszenie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_SOURCE' AND CODE_ID = 'NOTIFICATION' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ogłoszenie', CODE_DESC = 'Ogłoszenie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'QRTZJOPGRP' AND CODE_ID = 'NOTIFICATION' AND LANG = 'pl';
```

## 2. 16/09 – Menu System › Historia / Użytkownik › Ustawienie — `tbl_v3_menu_mgmt_lang` (5 dòng) — ✅ đã chạy 16/09

> BA chốt 3 dòng (MN030903/06/07) + đồng ý đề xuất cho MN030902/MN030904. Dùng dạng có `Historia …` để **nhất quán với 3 dòng BA đã chốt** (đều bắt đầu bằng `Historia`); bản ngắn không có `Historia` (`Dostęp do danych osobowych`, `Batch użytkowników`) chỉ nên dùng nếu BA bỏ `Historia` đồng loạt cả nhóm. `MENU_DESC` `pl` đang là `Tłumaczenie` (rác của tool) → set = tên menu, giống `de`.

| MENU_ID | ko | en | pl hiện tại | **pl mới** |
|---|---|---|---|---|
| `MN030902` | 개인정보접근이력 | Personal Information Access History | Dane osobowe Dostęp Historia | **Historia dostępu do danych osobowych** → mục 3 đổi thành `Dostęp do danych osobowych` |
| `MN030903` | 로그인접속이력 | Login Access History | Login Dostęp Historia | **Historia logowań** |
| `MN030904` | 사용자배치이력 | User Batch History | Użytkownik Partia Historia | **Historia batchy użytkowników** → mục 3 đổi thành `Batch użytkowników` |
| `MN030906` | 승인업무변경이력 | Approval Change History | Zatwierdzenie Zmiana Historia | **Historia zmian zatwierdzeń** |
| `MN030907` | 승인자변경이력 | Approver Change History | Approver Zmiana Historia | **Historia zmian zatwierdzających** |

```sql
SET NAMES utf8mb4;

# Dane osobowe Dostęp Historia -> Historia dostępu do danych osobowych
UPDATE tbl_v3_menu_mgmt_lang SET MENU_NM = 'Historia dostępu do danych osobowych', MENU_DESC = 'Historia dostępu do danych osobowych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE MENU_ID = 'MN030902' AND LANG = 'pl';
# Login Dostęp Historia -> Historia logowań
UPDATE tbl_v3_menu_mgmt_lang SET MENU_NM = 'Historia logowań', MENU_DESC = 'Historia logowań', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE MENU_ID = 'MN030903' AND LANG = 'pl';
# Użytkownik Partia Historia -> Historia batchy użytkowników
UPDATE tbl_v3_menu_mgmt_lang SET MENU_NM = 'Historia batchy użytkowników', MENU_DESC = 'Historia batchy użytkowników', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE MENU_ID = 'MN030904' AND LANG = 'pl';
# Zatwierdzenie Zmiana Historia -> Historia zmian zatwierdzeń
UPDATE tbl_v3_menu_mgmt_lang SET MENU_NM = 'Historia zmian zatwierdzeń', MENU_DESC = 'Historia zmian zatwierdzeń', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE MENU_ID = 'MN030906' AND LANG = 'pl';
# Approver Zmiana Historia -> Historia zmian zatwierdzających
UPDATE tbl_v3_menu_mgmt_lang SET MENU_NM = 'Historia zmian zatwierdzających', MENU_DESC = 'Historia zmian zatwierdzających', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE MENU_ID = 'MN030907' AND LANG = 'pl';
```

## 3. 16/09 – Menu: Partia → Batch + sửa lại 2 menu mục 2 theo bản ngắn — `tbl_v3_menu_mgmt_lang` (3 dòng) — ✅ đã chạy 16/09 18:49

> BA chốt: `Partia` (= đảng phái/lô hàng, tool dịch sai) → giữ nguyên `Batch` như `en`/`de`. `MENU_DESC` set cùng. Cùng lỗi còn `KL000030` = `Pipeline Partia Lista` (en `Pipeline Batch List`) → đề xuất `Lista batchy pipeline`, chờ BA chốt rồi bổ sung.

| MENU_ID | ko | en | pl hiện tại | **pl mới** |
|---|---|---|---|---|
| `MN030603` | 배치 | Batch | Partia | **Batch** |
| `MN030902` | 개인정보접근이력 | Personal Information Access History | Historia dostępu do danych osobowych (mục 2) | **Dostęp do danych osobowych** (BA chọn bản ngắn) |
| `MN030904` | 사용자배치이력 | User Batch History | Historia batchy użytkowników (mục 2) | **Batch użytkowników** (BA chọn bản ngắn) |

```sql
SET NAMES utf8mb4;

# Partia -> Batch
UPDATE tbl_v3_menu_mgmt_lang SET MENU_NM = 'Batch', MENU_DESC = 'Batch', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE MENU_ID = 'MN030603' AND LANG = 'pl';
# Historia dostępu do danych osobowych -> Dostęp do danych osobowych
UPDATE tbl_v3_menu_mgmt_lang SET MENU_NM = 'Dostęp do danych osobowych', MENU_DESC = 'Dostęp do danych osobowych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE MENU_ID = 'MN030902' AND LANG = 'pl';
# Historia batchy użytkowników -> Batch użytkowników
UPDATE tbl_v3_menu_mgmt_lang SET MENU_NM = 'Batch użytkowników', MENU_DESC = 'Batch użytkowników', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE MENU_ID = 'MN030904' AND LANG = 'pl';
```

## 4. 17/09 – Menu MN030904 trả lại `Historia batchy użytkowników` — `tbl_v3_menu_mgmt_lang` (1 dòng) — ✅ đã chạy 17/09

> BA (chị Thảo, 16/09 17:03) muốn giữ bản đầy đủ, không dùng bản ngắn `Batch użytkowników` đã chạy ở mục 3. `MN030902` giữ `Dostęp do danych osobowych` (không đổi).

| MENU_ID | pl hiện tại (mục 3) | **pl mới** |
|---|---|---|
| `MN030904` | Batch użytkowników | **Historia batchy użytkowników** |

```sql
SET NAMES utf8mb4;

# Batch użytkowników -> Historia batchy użytkowników
UPDATE tbl_v3_menu_mgmt_lang SET MENU_NM = 'Historia batchy użytkowników', MENU_DESC = 'Historia batchy użytkowników', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE MENU_ID = 'MN030904' AND LANG = 'pl';
```
