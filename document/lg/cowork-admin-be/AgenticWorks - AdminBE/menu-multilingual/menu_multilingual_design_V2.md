# Design Document — Menu Multilingual Management

| | |
|---|---|
| **Tài liệu** | Thiết kế xử lý Menu đa ngôn ngữ |
| **Phiên bản** | V2 |
| **Ngày** | 2026-07-11 |
| **Trạng thái** | Draft — chờ khách hàng review |

---

## 1. Mục tiêu (Objective)

Đảm bảo dữ liệu menu hiển thị **nhất quán theo ngôn ngữ** mà người dùng cài đặt trong System Setting, khắc phục tình trạng:
- Màn hình hiển thị lẫn lộn nhiều ngôn ngữ.
- Màn hình Multilingual trống dữ liệu, gây khó hiểu cho người dùng.

---

## 2. Phạm vi (Scope)

| Trong phạm vi | Ngoài phạm vi |
|---------------|---------------|
| Cơ chế đọc/ghi menu đa ngôn ngữ | Thay đổi cơ chế phân quyền menu |
| Thay đổi cấu trúc bảng `tbl_v3_menu_mgmt` | Thay đổi UI tổng thể ngoài phần multilingual |
| Điều chỉnh API `getMenuList` và API tạo/sửa menu | Chức năng import/export menu |
| Migration dữ liệu menu hiện có | |

---

## 3. Hiện trạng & Vấn đề (Current State & Problem)

### 3.1. Mô hình dữ liệu hiện tại

| Bảng | Vai trò |
|------|---------|
| `tbl_v3_menu_mgmt` | Lưu text **mặc định** của menu theo `MENU_ID`. Không gắn thông tin ngôn ngữ. |
| `tbl_v3_menu_mgmt_lang` | Lưu bản dịch theo `(MENU_ID, LANG)`. |

Cơ chế đọc: đọc theo `LANG` của user; nếu không có bản dịch thì **fallback** về `tbl_v3_menu_mgmt`.

### 3.2. Vấn đề

1. **Hiển thị lẫn ngôn ngữ:** Menu thiếu bản dịch `LANG` bị fallback về text mặc định (tiếng Hàn), gây lẫn ngôn ngữ trên màn hình.
2. **Màn Multilingual trống:** Không có bản ghi `(MENU_ID, LANG)` → màn hình trống, không phản ánh ngôn ngữ user đang cài.
3. **Nguyên nhân gốc:** Text mặc định trong `tbl_v3_menu_mgmt` **không có danh tính ngôn ngữ** → hệ thống không biết nó thuộc ngôn ngữ nào, không thể xử lý nhất quán.

---

## 4. Giải pháp thiết kế (Proposed Design)

### 4.1. Nguyên tắc thiết kế

1. **Gán danh tính ngôn ngữ cho text mặc định:** mỗi menu ghi nhận ngôn ngữ gốc của text mặc định (`DEFAULT_LANG`).
2. **Minh bạch nguồn dữ liệu:** API luôn cho biết text trả về là bản dịch đúng ngôn ngữ hay đang fallback, và fallback đó thuộc ngôn ngữ nào.
3. **Giữ trải nghiệm nhập liệu nhẹ nhàng:** không bắt buộc nhập đủ mọi ngôn ngữ; cho phép bổ sung ngôn ngữ theo nhu cầu.

### 4.2. Thay đổi mô hình dữ liệu

**Bảng `tbl_v3_menu_mgmt` — bổ sung cột:**

| Cột | Kiểu | Mô tả |
|-----|------|-------|
| `DEFAULT_LANG` | `varchar(64)` | Ngôn ngữ của text mặc định (ví dụ `ko`, `en`). Bắt buộc khi tạo menu. |

> `tbl_v3_menu_mgmt_lang` **giữ nguyên** cấu trúc.

### 4.3. Cơ chế đọc menu (Read flow)

```
Đầu vào: userLang (LANG trong system setting của user)

Với mỗi MENU_ID:
  1. Tìm bản ghi (MENU_ID, userLang) trong tbl_v3_menu_mgmt_lang
     └─ Có   → dùng MENU_NM của bản dịch
              actualLang   = userLang
              isTranslated = true
     └─ Không → fallback tbl_v3_menu_mgmt
              text         = MENU_NM (default)
              actualLang   = DEFAULT_LANG
              isTranslated = false

Ràng buộc: nếu tbl_v3_menu_mgmt.USE_FLAG = 'N' → menu bị ẩn (kể cả bản dịch).
```

### 4.4. Cơ chế tạo menu (Create flow)

```
Màn hình tạo menu:
  - Nhập text mặc định (MENU_NM) + các thuộc tính menu.
  - DEFAULT_LANG = ngôn ngữ user đang cài đặt.
  - Radio "Multilingual" (Y/N):
      • N → chỉ lưu tbl_v3_menu_mgmt.
      • Y → hiện input cho các ngôn ngữ khác (loại trừ DEFAULT_LANG);
            lưu tbl_v3_menu_mgmt + các bản ghi tbl_v3_menu_mgmt_lang tương ứng.

Ghi DB:
  1. INSERT tbl_v3_menu_mgmt (kèm DEFAULT_LANG).
  2. Với mỗi ngôn ngữ user nhập:
        INSERT tbl_v3_menu_mgmt_lang (MENU_ID, LANG, MENU_NM, ...).
```

### 4.5. Thiết kế API

**API `getMenuList` — bổ sung field trong response từng menu:**

| Field | Kiểu | Mô tả |
|-------|------|-------|
| `menuName` | string | Text hiển thị (đã áp dụng logic đọc mục 4.3). |
| `actualLang` | string | Ngôn ngữ thực tế của text trả về. |
| `isTranslated` | boolean | `true` = đúng ngôn ngữ user; `false` = đang fallback về default. |

Ví dụ response:
```json
{
  "menuId": "M0001",
  "menuName": "메뉴관리",
  "actualLang": "ko",
  "isTranslated": false
}
```

FE dựa vào `isTranslated = false` để hiển thị badge cảnh báo, ví dụ: *"Chưa dịch (đang hiển thị ngôn ngữ mặc định: ko)"*.

### 4.6. Hành vi màn hình Multilingual

- Hiển thị danh sách toàn bộ ngôn ngữ hệ thống hỗ trợ (lấy từ bảng cấu hình ngôn ngữ).
- Với mỗi ngôn ngữ:
  - Có bản dịch → hiển thị nội dung, trạng thái **Đã dịch**.
  - Chưa có bản dịch → ô nhập trống, trạng thái **Chưa dịch**, cho phép người dùng bổ sung.
- Nhờ đó màn hình **không còn trống khó hiểu**; user thấy rõ ngôn ngữ nào đã/chưa có dữ liệu.

---

## 5. Migration dữ liệu hiện có

1. Thêm cột `DEFAULT_LANG` vào `tbl_v3_menu_mgmt`.
2. Cập nhật giá trị `DEFAULT_LANG` cho các bản ghi hiện có theo ngôn ngữ gốc thực tế (dự kiến `ko`).
   ```sql
   ALTER TABLE tbl_v3_menu_mgmt ADD COLUMN DEFAULT_LANG varchar(64) NULL COMMENT '기본 텍스트 언어';
   UPDATE tbl_v3_menu_mgmt SET DEFAULT_LANG = 'ko' WHERE DEFAULT_LANG IS NULL;
   ```
   > Giá trị `ko` cần khách xác nhận đúng với dữ liệu hiện tại.

---

## 6. Ảnh hưởng (Impact)

| Thành phần | Ảnh hưởng |
|------------|-----------|
| Database | Thêm 1 cột + script migration |
| Backend | Điều chỉnh logic đọc + response API `getMenuList`, API tạo/sửa menu |
| Frontend | Hiển thị badge trạng thái dịch; điều chỉnh màn hình tạo menu (radio Multilingual) và màn Multilingual |

---

## 7. Vấn đề cần khách hàng xác nhận (Open Questions)

1. Ngôn ngữ gốc thực tế của dữ liệu menu hiện có là `ko`? (dùng cho migration)
2. Chấp thuận bổ sung cột `DEFAULT_LANG` vào `tbl_v3_menu_mgmt`?
3. Chấp thuận hiển thị badge **"Chưa dịch / ngôn ngữ mặc định"** trên UI khi dữ liệu fallback?
4. Khi hệ thống thêm ngôn ngữ mới về sau, kỳ vọng menu cũ được xử lý thế nào (để fallback, hay backfill)?
5. Có yêu cầu **bắt buộc** dịch đủ tất cả ngôn ngữ khi tạo menu không? (nếu có, sẽ bổ sung ràng buộc validate)

---

## 8. Phụ lục — Cấu trúc bảng liên quan

**`tbl_v3_menu_mgmt`** (đã bổ sung `DEFAULT_LANG`): `MENU_ID` (PK), `MENU_NM`, `MENU_DESC`, `MENU_LEVEL`, `MENU_ORDER`, `USE_FLAG`, **`DEFAULT_LANG` (mới)**, …

**`tbl_v3_menu_mgmt_lang`**: `MENU_ID` + `LANG` (PK), `MENU_NM`, `MENU_DESC`, `USE_FLAG`, …
