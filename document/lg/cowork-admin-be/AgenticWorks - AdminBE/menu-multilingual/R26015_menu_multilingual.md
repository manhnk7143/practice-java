# AWF-AN-06 — R26015 Menu · Menu Multilingual

## Overview

R26015 hỗ trợ đa ngôn ngữ cho menu hệ thống, giải quyết **2 vấn đề**:

1. Chưa có logic insert mã ngôn ngữ theo quốc gia triển khai.
2. Cột **Name** ở danh sách menu chưa hiển thị theo ngôn ngữ user set trong System Setting (đang lấy mặc định từ `tbl_v3_menu_mgmt`).

---

## Problem 1 — Insert mã ngôn ngữ theo quốc gia

**Vấn đề:** chưa có cơ chế khởi tạo ngôn ngữ theo quốc gia → dữ liệu menu chưa chuẩn hóa theo ngôn ngữ bản địa.

**Giải pháp:**

1. `tbl_v3_menu_mgmt_lang` là **bảng master**; số bản ghi giữa các ngôn ngữ phải khớp.
2. Insert `tbl_configuration_mgmt`: `CONFIG_KEY = 'deploy.code.lang'`, `CONFIG_VALUE = 'ko'` (mã ngôn ngữ KH yêu cầu).
3. Sau init 2 bảng, update ngược **chỉ cột `MENU_NM`** trong `tbl_v3_menu_mgmt` theo `CONFIG_VALUE`.
4. Xóa bản ghi `tbl_v3_menu_mgmt_lang` khớp `CONFIG_VALUE` để tránh trùng.

> **Kết quả:** ngôn ngữ bản địa ở `tbl_v3_menu_mgmt`, ngôn ngữ khác ở `tbl_v3_menu_mgmt_lang`, không trùng lặp.

---

## Problem 2 — Hiển thị Name theo ngôn ngữ System Setting

**Giải pháp:**

- **List** (`/v1/api/menu/list`): join `tbl_v3_menu_mgmt_lang` lấy **1** `MENU_NM` theo ngôn ngữ user set. Không có → fallback `tbl_v3_menu_mgmt`.
  > VD: user set `'en'` → lấy `MENU_NM` `'en'`; thiếu thì lấy từ `tbl_v3_menu_mgmt`.
- **Detail:** hiển thị theo từng ngôn ngữ (Language, Value, Description, Use Y/N) — không phụ thuộc ngôn ngữ hệ thống.
- **Update:** khớp System language → `tbl_v3_menu_mgmt`; ngôn ngữ khác → `tbl_v3_menu_mgmt_lang`; nếu tồn tại ở cả hai → update **cả hai**.

> **Kết quả:** user search `menuNm` theo ngôn ngữ đã set, và xem đủ danh sách ngôn ngữ ở màn detail.
