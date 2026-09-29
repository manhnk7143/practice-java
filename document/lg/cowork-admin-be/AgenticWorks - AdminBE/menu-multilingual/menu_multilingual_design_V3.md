# Design Document — Menu Multilingual Management

| | |
|---|---|
| **Tài liệu** | Thiết kế xử lý Menu đa ngôn ngữ |
| **Phiên bản** | V3 |
| **Ngày** | 2026-07-11 |
| **Trạng thái** | Draft — chờ khách hàng review |

> V3 thay đổi hướng tiếp cận so với V2: **không dùng ngôn ngữ mặc định hệ thống**. Nguồn đọc/ghi chính cho hiển thị menu là `tbl_v3_menu_mgmt_lang`, đồng bộ dữ liệu theo từng bước (trước tiên là `ko`).

---

## 1. Mục tiêu (Objective)

**Màn hình Quản lý Menu phải hiển thị `MENU_NM` theo đúng ngôn ngữ mà user đang set trong System Setting.**

- Khi user xem danh sách menu → tên menu hiển thị theo ngôn ngữ của user.
- Khi user muốn **sửa** tên menu → cập nhật vào `tbl_v3_menu_mgmt_lang` theo `(MENU_ID, LANG)` của ngôn ngữ đang set.

> Các nội dung còn lại trong tài liệu (đồng bộ `ko`, cơ chế đọc, create flow…) là **các bước/giải pháp kỹ thuật để đạt được mục tiêu trên**, đồng thời khắc phục tình trạng hiển thị lẫn ngôn ngữ và màn Multilingual trống dữ liệu.

---

## 2. Phạm vi (Scope)

| Trong phạm vi | Ngoài phạm vi |
|---------------|---------------|
| Đồng bộ dữ liệu menu sang `tbl_v3_menu_mgmt_lang` cho mọi ngôn ngữ | Thay đổi cơ chế phân quyền menu |
| Điều chỉnh cơ chế đọc menu (`getMenuList`) | Thay đổi UI tổng thể ngoài phần multilingual |
| Điều chỉnh flow tạo/sửa menu | Chức năng import/export menu |
| Hàm migration đồng bộ ngôn ngữ | Thay đổi cấu trúc bảng (chỉ clone data, không đổi cột) |

---

## 3. Hiện trạng & Vấn đề (Current State & Problem)

### 3.1. Mô hình dữ liệu hiện tại

| Bảng | Vai trò |
|------|---------|
| `tbl_v3_menu_mgmt` | Lưu text **mặc định** của menu theo `MENU_ID`. Thực chất text đang là **tiếng Hàn**, nhưng không gắn nhãn ngôn ngữ. |
| `tbl_v3_menu_mgmt_lang` | Lưu bản dịch theo `(MENU_ID, LANG)`. |

Cơ chế đọc hiện tại: đọc theo `LANG` của user; nếu thiếu bản dịch thì **fallback** về `tbl_v3_menu_mgmt` (tiếng Hàn).

### 3.2. Vấn đề

1. **Hiển thị lẫn ngôn ngữ:** menu thiếu bản dịch bị fallback về tiếng Hàn → màn hình lẫn ngôn ngữ.
2. **Màn Multilingual trống:** không có bản ghi `(MENU_ID, LANG)` → màn hình trống, không phản ánh ngôn ngữ user đang cài.
3. **Nguyên nhân gốc:** dữ liệu ngôn ngữ **không đầy đủ** — không phải menu nào cũng có bản dịch cho mọi ngôn ngữ hệ thống hỗ trợ.

---

## 4. Giải pháp thiết kế (Proposed Design)

### 4.1. Nguyên tắc thiết kế

1. **Không có ngôn ngữ mặc định hệ thống.** Việc hiển thị hoàn toàn phụ thuộc ngôn ngữ user cài đặt.
2. **Chuẩn hoá `ko` vào bảng ngôn ngữ.** Text mặc định trong `tbl_v3_menu_mgmt` thực chất là tiếng Hàn, nên bước đồng bộ chỉ clone vào `tbl_v3_menu_mgmt_lang` với `LANG='ko'`. Các ngôn ngữ khác **không bị ảnh hưởng** và sẽ được bổ sung sau.
3. **Không đổi cấu trúc bảng.** `tbl_v3_menu_mgmt` giữ nguyên toàn bộ cột; việc đồng bộ chỉ là **clone dữ liệu** sang `tbl_v3_menu_mgmt_lang`.
4. **Hướng tới full coverage dần dần.** Mục tiêu cuối là mọi menu có đủ tất cả ngôn ngữ hỗ trợ, nhưng thực hiện theo từng bước: trước tiên đảm bảo `ko`, các ngôn ngữ còn thiếu bổ sung sau (thủ công hoặc migration bổ sung).

### 4.2. Thay đổi mô hình dữ liệu

- **Không thêm/bớt cột** ở cả hai bảng.
- `tbl_v3_menu_mgmt` tiếp tục lưu text mặc định (tiếng Hàn) như hiện tại — đóng vai trò **nguồn để clone** khi một ngôn ngữ chưa có bản dịch.
- `tbl_v3_menu_mgmt_lang` trở thành **nguồn đọc chính** cho hiển thị menu.

### 4.3. Migration — chuẩn hoá `ko` (Data Sync)

Vì text mặc định trong `tbl_v3_menu_mgmt` thực chất là **tiếng Hàn**, bước migration chỉ đảm bảo mọi menu có bản ghi `LANG='ko'` trong `tbl_v3_menu_mgmt_lang`. **Không đụng tới các ngôn ngữ khác.**

```
Với mỗi menu M trong tbl_v3_menu_mgmt:
   Nếu KHÔNG tồn tại (M.MENU_ID, 'ko') trong tbl_v3_menu_mgmt_lang:
      INSERT tbl_v3_menu_mgmt_lang (
         MENU_ID   = M.MENU_ID,
         LANG      = 'ko',
         MENU_NM   = M.MENU_NM,     -- clone text mặc định (Hàn)
         MENU_DESC = M.MENU_DESC,
         USE_FLAG  = M.USE_FLAG,
         ...
      )
```

SQL tham khảo:
```sql
INSERT INTO tbl_v3_menu_mgmt_lang
    (MENU_ID, LANG, MENU_NM, MENU_DESC, USE_FLAG,
     FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME)
SELECT m.MENU_ID, 'ko', m.MENU_NM, m.MENU_DESC, m.USE_FLAG,
       'SYSTEM', NOW(3), 'SYSTEM', NOW(3)
FROM tbl_v3_menu_mgmt m
WHERE NOT EXISTS (
    SELECT 1 FROM tbl_v3_menu_mgmt_lang t
    WHERE t.MENU_ID = m.MENU_ID AND t.LANG = 'ko'
);
```

> Kết quả: sau bước này mọi menu đều có bản ghi `ko`. Các ngôn ngữ khác (nếu còn thiếu) **sẽ được bổ sung sau** — thủ công qua màn Multilingual, hoặc chạy migration bổ sung riêng cho từng ngôn ngữ khi cần.

### 4.4. Cơ chế đọc menu (Read flow)

```
Đầu vào: userLang (LANG trong system setting của user)

Với mỗi MENU_ID:
   1. Đọc bản ghi (MENU_ID, userLang) từ tbl_v3_menu_mgmt_lang.
      - Có   → dùng bản dịch.
      - Không → fallback tbl_v3_menu_mgmt (áp dụng cho ngôn ngữ chưa bổ sung xong).

Ràng buộc: nếu tbl_v3_menu_mgmt.USE_FLAG = 'N' → menu bị ẩn (kể cả bản dịch).
```

> Sau migration `ko`, ngôn ngữ `ko` luôn có dữ liệu. Với các ngôn ngữ khác **chưa được bổ sung**, vẫn cần **giữ fallback** về `tbl_v3_menu_mgmt` như hiện tại cho tới khi ngôn ngữ đó được điền đầy đủ. Khi một ngôn ngữ đã bổ sung xong toàn bộ menu, nó cũng đạt trạng thái không cần fallback.

### 4.5. Cơ chế tạo menu (Create flow)

Để duy trì tính đầy đủ về sau, khi tạo menu mới hệ thống cũng phải sinh đủ bản ghi cho mọi ngôn ngữ:

```
Màn hình tạo menu:
   - Nhập text mặc định (MENU_NM) theo ngôn ngữ user đang cài + các thuộc tính menu.
   - (Tuỳ chọn) Nhập bản dịch cho các ngôn ngữ khác.

Ghi DB:
   1. INSERT tbl_v3_menu_mgmt (giữ nguyên như hiện tại).
   2. Với mỗi ngôn ngữ L trong danh sách hỗ trợ:
         - Nếu user có nhập bản dịch cho L → dùng giá trị user nhập.
         - Nếu không → clone text mặc định.
         INSERT tbl_v3_menu_mgmt_lang (MENU_ID, LANG = L, MENU_NM, ...).
```

> Nhờ đó menu mới **luôn có đủ mọi ngôn ngữ** ngay từ khi tạo, không cần chạy lại migration.

### 4.6. Hành vi màn hình Multilingual

- Hiển thị đầy đủ tất cả ngôn ngữ hệ thống hỗ trợ.
- Mọi ngôn ngữ đều có dữ liệu (sau migration) → **không còn màn hình trống**.
- User chỉnh sửa bản dịch cho từng ngôn ngữ theo nhu cầu.

---

## 5. Khi hệ thống thêm ngôn ngữ mới

Khi bổ sung một ngôn ngữ mới vào danh sách hỗ trợ, cần **chạy lại hàm migration** (mục 4.3) để backfill ngôn ngữ mới cho toàn bộ menu hiện có → duy trì full coverage.

---

## 6. Ảnh hưởng (Impact)

| Thành phần | Ảnh hưởng |
|------------|-----------|
| Database | Không đổi cấu trúc; chỉ thêm dữ liệu (clone) vào `tbl_v3_menu_mgmt_lang` |
| Backend | Viết hàm migration; điều chỉnh create/update menu để sinh đủ ngôn ngữ; có thể đơn giản hoá logic đọc |
| Frontend | Màn Multilingual hiển thị đủ ngôn ngữ; (không bắt buộc thay đổi lớn) |

---

## 7. Trade-off cần lưu ý

| Ưu điểm | Nhược điểm |
|---------|-----------|
| Đảm bảo consistency tuyệt đối — không trống, không lẫn ngôn ngữ. | Ngôn ngữ chưa dịch thủ công sẽ mang text placeholder (tiếng Hàn clone) → về hình thức "có dữ liệu" nhưng nội dung chưa đúng ngôn ngữ. |
| Không đổi cấu trúc DB, rủi ro thấp. | Tăng số lượng bản ghi trong `tbl_v3_menu_mgmt_lang` (số menu × số ngôn ngữ). |
| Logic đọc đơn giản, không cần xử lý fallback phức tạp. | Phải chạy lại migration mỗi khi thêm ngôn ngữ mới. |

---

## 8. Vấn đề cần khách hàng xác nhận (Open Questions)

1. Xác nhận **consistency = mọi menu có đủ tất cả ngôn ngữ hệ thống hỗ trợ**?
2. Chấp thuận việc **clone text tiếng Hàn làm placeholder** cho các ngôn ngữ chưa dịch? (hay muốn để trống/ghi nhãn "chưa dịch" thay vì clone?)
3. Tên bảng cấu hình danh sách ngôn ngữ hỗ trợ là gì? (dùng trong hàm migration)
4. Khi tạo menu mới, muốn **bắt buộc** user nhập đủ mọi ngôn ngữ, hay cho phép clone tự động phần còn thiếu?
5. Khi thêm ngôn ngữ mới, quy trình chạy lại migration do dev thực hiện thủ công hay cần cơ chế tự động?

---

## 9. Phụ lục — Cấu trúc bảng liên quan (không thay đổi)

**`tbl_v3_menu_mgmt`**: `MENU_ID` (PK), `MENU_NM`, `MENU_DESC`, `MENU_LEVEL`, `MENU_ORDER`, `USE_FLAG`, … (giữ nguyên)

**`tbl_v3_menu_mgmt_lang`**: `MENU_ID` + `LANG` (PK), `MENU_NM`, `MENU_DESC`, `USE_FLAG`, … (giữ nguyên)
