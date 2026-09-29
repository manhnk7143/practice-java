# Thiết kế xử lý Menu đa ngôn ngữ (Menu Multilingual)

> Tài liệu này mô tả vấn đề hiện tại, các phương án giải quyết và trade-off của từng phương án để khách hàng tham khảo và ra quyết định.

---

## 1. Bối cảnh (Context)

Màn hình **quản lý Menu đa ngôn ngữ** hoạt động dựa trên 2 bảng:

| Bảng | Vai trò |
|------|---------|
| `tbl_v3_menu_mgmt` | Lưu **text mặc định** của menu (không gắn danh tính ngôn ngữ, thực tế đang là tiếng Hàn). Đây là bản ghi "gốc" theo `MENU_ID`. |
| `tbl_v3_menu_mgmt_lang` | Lưu **bản dịch** của menu theo từng ngôn ngữ. Khóa chính `(MENU_ID, LANG)`. |

**Cơ chế hiển thị hiện tại:**

1. Sau khi đăng nhập, FE gọi API `getMenuList` với ngôn ngữ user đã cài trong System Setting (`tbl_user_mgmt.LANG`).
2. Nếu tồn tại bản ghi `(MENU_ID, LANG)` trong `tbl_v3_menu_mgmt_lang` → lấy dữ liệu từ bảng này.
3. Nếu **không** tồn tại → **fallback** lấy dữ liệu từ `tbl_v3_menu_mgmt` theo `MENU_ID`.

Nói cách khác: dữ liệu ở `tbl_v3_menu_mgmt_lang` sẽ **ghi đè** lên dữ liệu ở `tbl_v3_menu_mgmt` nếu tồn tại ngôn ngữ user chọn.

Ràng buộc bổ sung:
- Nếu `USE_FLAG = 'N'` ở bản ghi trong `tbl_v3_menu_mgmt` thì các bản ghi cùng `MENU_ID` trong `tbl_v3_menu_mgmt_lang` cũng bị ẩn.
- Danh sách ngôn ngữ hệ thống hỗ trợ được lấy từ một bảng cấu hình khác trong DB.

---

## 2. Vấn đề (Problem)

### 2.1. Hiển thị lẫn ngôn ngữ trên màn hình Home
Khi user chọn ngôn ngữ `en`, nhưng một menu bất kỳ **không có** bản ghi `(MENU_ID, 'en')` trong `tbl_v3_menu_mgmt_lang`, hệ thống fallback về `tbl_v3_menu_mgmt` (đang là tiếng Hàn).
→ Kết quả: màn hình hiển thị **đa số tiếng Anh nhưng lẫn 1 vài chỗ tiếng Hàn** → không nhất quán.

### 2.2. Màn hình Multilingual trống dữ liệu
User cài ngôn ngữ hiển thị là `ko`, nhưng `tbl_v3_menu_mgmt_lang` **không có** bản ghi `(MENU_ID, 'ko')`.
→ Màn hình Multilingual **trống**, khách thắc mắc "tại sao không có dữ liệu theo ngôn ngữ tôi đã cài đặt?".

### 2.3. Nguyên nhân gốc (Root cause)
Text mặc định trong `tbl_v3_menu_mgmt` **không có "danh tính ngôn ngữ"** (language identity).
Về nội dung nó là tiếng Hàn, nhưng hệ thống **không biết** điều đó, nên:
- Không so khớp được với `LANG` mà user chọn.
- Không phân biệt được text đang hiển thị thuộc ngôn ngữ nào → không thể đảm bảo tính nhất quán (consistency).

---

## 3. Yêu cầu của khách hàng

> "Dữ liệu menu phải **consistency**."

⚠️ **Cần làm rõ định nghĩa "consistency"** — hiện có 2 cách hiểu, dẫn đến 2 hướng giải pháp khác nhau:

- **(A) Không bao giờ hiển thị trống / không lẫn ngôn ngữ** — chấp nhận fallback, nhưng phải cho biết rõ text đang là ngôn ngữ gì.
- **(B) Bắt buộc phải có bản dịch đầy đủ cho mọi ngôn ngữ hệ thống hỗ trợ** — không cho phép thiếu.

> **Đề nghị khách xác nhận muốn (A) hay (B) trước khi chốt phương án triển khai.**

---

## 4. Các phương án giải quyết

### Phương án 1 — Bắt buộc nhập đủ tất cả ngôn ngữ

**DB level:** Khi tạo Menu mới, bắt buộc insert bản ghi vào `tbl_v3_menu_mgmt_lang` cho **tất cả** ngôn ngữ hệ thống hỗ trợ.

**Application level:** Màn hình tạo menu ép user nhập đủ mọi ngôn ngữ; thiếu bất kỳ ngôn ngữ nào → báo lỗi, không cho tạo.

| Ưu điểm | Nhược điểm |
|---------|-----------|
| Đảm bảo consistency tuyệt đối theo nghĩa (B). | UX kém: user chỉ dùng 1 ngôn ngữ vẫn bị ép nhập tất cả. |
| Không bao giờ xảy ra fallback lẫn ngôn ngữ. | Tăng công sức nhập liệu, dễ nhập bừa cho đủ. |
| Logic đọc đơn giản (luôn có đủ dữ liệu). | Khi thêm ngôn ngữ mới vào hệ thống → phải backfill toàn bộ menu cũ. |

---

### Phương án 2 — Chỉ nhập ngôn ngữ user quan tâm (radio Multilingual Y/N)

**DB level:** Chỉ insert vào `tbl_v3_menu_mgmt_lang` cho những ngôn ngữ user quan tâm.

**Application level:** Màn hình tạo menu:
- Cho nhập **text default** (lưu vào `tbl_v3_menu_mgmt` và `tbl_v3_menu_mgmt_lang`).
- Có radio **Multilingual (Yes/No)**:
  - **Yes** → hiện thêm input cho các ngôn ngữ khác (trừ ngôn ngữ hiện tại của user vì đã tạo).
  - **No** → chỉ lưu text default.

| Ưu điểm | Nhược điểm |
|---------|-----------|
| UX nhẹ nhàng, linh hoạt. | **Không** đảm bảo consistency: ngôn ngữ chưa nhập vẫn bị trống / fallback lẫn ngôn ngữ. |
| Không ép nhập ngôn ngữ không cần thiết. | Vẫn tồn tại vấn đề 2.1 và 2.2. |

---

### Phương án 3 (Đề xuất) — Phương án 2 + "Default Language" + cờ trạng thái dịch

Đây là bản nâng cấp của Phương án 2, giải quyết trực tiếp **root cause (mục 2.3)**.

**Ý tưởng cốt lõi:** gán **danh tính ngôn ngữ** cho text default.

**DB level:**
- Thêm cột `DEFAULT_LANG` (hoặc `BASE_LANG`) vào `tbl_v3_menu_mgmt` để đánh dấu text default thực sự thuộc ngôn ngữ nào.
- Giữ nguyên cơ chế: chỉ insert `tbl_v3_menu_mgmt_lang` cho ngôn ngữ user quan tâm (như Phương án 2).

**Application level:**
- Màn hình tạo menu như Phương án 2 (radio Multilingual Y/N), nhưng lưu kèm `DEFAULT_LANG` = ngôn ngữ user đang set khi tạo.
- Tầng service khi query biết rõ record đến từ bảng nào → trả về API thêm 1 field:
  - `source: 'LANG' | 'DEFAULT'`, hoặc `isTranslated: true/false`.
- FE dựa vào flag này để:
  - Hiển thị **badge "Chưa dịch" / "Default (ko)"** khi record đang fallback.
  - Nhờ có `DEFAULT_LANG`, badge cho biết chính xác text đang là ngôn ngữ gì → không còn tình trạng "lẫn ngôn ngữ mà không biết".

**Cơ chế đọc mới:**
```
1. Query tbl_v3_menu_mgmt_lang theo (MENU_ID, user LANG).
2. Có → source = 'LANG', isTranslated = true.
3. Không có → fallback tbl_v3_menu_mgmt:
   - text = MENU_NM (default)
   - actualLang = DEFAULT_LANG
   - source = 'DEFAULT', isTranslated = false.
```

| Ưu điểm | Nhược điểm |
|---------|-----------|
| Giữ UX nhẹ của Phương án 2. | Cần thêm cột DB (`DEFAULT_LANG`) và điều chỉnh API. |
| Giải quyết được vấn đề "lẫn ngôn ngữ mà không biết" (2.1). | Không ép đủ 100% ngôn ngữ (nếu khách muốn nghĩa (B) thì phải kết hợp Phương án 1). |
| Màn Multilingual không còn "trống khó hiểu" — có badge giải thích. | |
| Không cần lưu thêm gì để phân biệt nguồn dữ liệu — app tự kiểm soát qua flag. | |

---

## 5. Bảng so sánh nhanh

| Tiêu chí | PA1 (Ép đủ) | PA2 (Radio Y/N) | PA3 (Đề xuất) |
|----------|:-----------:|:---------------:|:-------------:|
| UX khi tạo menu | Nặng | Nhẹ | Nhẹ |
| Không trống dữ liệu | ✅ | ❌ | ✅ (có badge) |
| Không lẫn ngôn ngữ | ✅ | ❌ | ✅ (biết rõ lang) |
| Consistency nghĩa (A) | ✅ | ❌ | ✅ |
| Consistency nghĩa (B) | ✅ | ❌ | ⚠️ cần kết hợp PA1 |
| Thay đổi DB | Không | Không | Thêm 1 cột |
| Chi phí triển khai | Trung bình | Thấp | Trung bình |

---

## 6. Khuyến nghị

- Nếu khách hiểu **consistency = (A)** "không trống / không lẫn ngôn ngữ mập mờ" → **chọn Phương án 3**. Cân bằng tốt giữa UX và tính nhất quán.
- Nếu khách hiểu **consistency = (B)** "bắt buộc dịch đủ mọi ngôn ngữ" → **Phương án 1**, hoặc **Phương án 3 + ràng buộc bắt buộc của Phương án 1**.

---

## 7. Câu hỏi cần khách xác nhận

1. Định nghĩa "consistency" khách mong muốn là **(A)** hay **(B)** ở mục 3?
2. Có chấp nhận thêm cột `DEFAULT_LANG` vào `tbl_v3_menu_mgmt` không?
3. Có chấp nhận hiển thị **badge "chưa dịch / ngôn ngữ mặc định"** trên UI khi dữ liệu đang fallback không?
4. Khi hệ thống thêm ngôn ngữ mới về sau, khách kỳ vọng menu cũ xử lý thế nào (backfill / để fallback)?
