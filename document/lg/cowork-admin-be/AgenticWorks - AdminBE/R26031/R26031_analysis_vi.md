## 1. Overview

### 1.1. Applicable Versions
TBD

### 1.2. Summary
`mail.authentication.password` trong System Config trước đây lưu và hiển thị dạng plain text. Thay đổi này mã hóa AES256 khi lưu, giải mã khi đọc, để DB không bao giờ giữ password ở dạng đọc được. (Đã implement ở commit `SVBPP049-2607`.)

## 2. Requirements

- Mã hóa `mail.authentication.password` bằng `AES256Util` trước khi lưu (System Config `update`).
- Giải mã khi trả về màn hình (System Config `list`). Nếu giá trị lưu không phải ciphertext hợp lệ (data cũ còn plaintext) → fallback hiển thị nguyên giá trị, không báo lỗi.
- Giải mã luôn trong bean `MailConfigurator` của admin-be, để không bị vỡ nếu sau này bật SMTP auth.
- `INPUT_TYPE = password` và việc dùng password đã giải mã để auth SMTP thật do Portal team xử lý, ngoài phạm vi admin-be.
- Không có migration job chủ động — data cũ (plaintext) vẫn chạy được nhờ cơ chế fallback ở trên, sẽ tự động thành ciphertext khi Admin lưu lại lần sau.

## 3. Mechanism Analysis

### 3.1. DB Impact

#### 3.1.1. DDL (optional)
Không có. Dùng lại cột `CONFIG_VALUE` hiện có (`tbl_configuration_mgmt`).

#### 3.1.2. Init Data (optional)
Không có. Data cũ xử lý qua cơ chế fallback khi decrypt, không qua migration script.

### 3.2. API Impact
- `POST /v1/api/system/configuration/update` — mã hóa `mail.authentication.password` trước khi lưu. Không đổi field.
- `POST /v1/api/system/configuration/list` — giải mã `mail.authentication.password` trước khi trả về. Không đổi field.
- `POST /v1/api/system/configuration/get-value`, `POST /v1/api/system/configuration/map` — chưa đụng tới; hiện sẽ trả ciphertext cho key này (xem Open Questions).

### 3.3. UI Impact (optional)
Mặc định mask, hiện giá trị qua icon con mắt (giống pattern "Client Secret" ở External API Key).

## 4. Architecture Decision
- Dùng lại `AES256Util` + `link.login.secretkey` có sẵn — không thêm crypto/config key mới.
- Chỉ áp dụng cho đúng key này, tại `SystemConfigurationServiceImpl` (+ `MailConfigurator`), không áp dụng cho mọi config kiểu `password`.
- Không lưu fallback plaintext — DB từ giờ chỉ giữ ciphertext.

## 5. Restrictions
- Secret key phải giống nhau ở mọi nơi encrypt/decrypt giá trị này (admin-be, portal-backend).
- Decrypt phải chịu được input không phải ciphertext (data cũ) mà không làm fail request.

## 6. Further Considerations
- Portal-backend đã có sẵn fix giải mã tương ứng trong `MailConfigurator.java` (commit `7491d8d1`), dùng chung `link.login.secretkey` và cùng pattern fallback — xác nhận cách làm này tương thích giữa 2 repo.
- API `get-value` / `map` vẫn đang lộ giá trị thô (ciphertext) cho key này — điểm còn tồn, chưa fix.

## 7. References
- Requirement: https://wire.lgcns.com/confluence/spaces/BDP/pages/1571109017/R26031_%EC%8B%9C%EC%8A%A4%ED%85%9CConfig+-+mail.authentication.password+%EC%95%94%EB%B3%B5%ED%98%B8%ED%99%94+%EC%B2%98%EB%A6%AC
- Commit tham chiếu Portal-backend (decrypt + INPUT_TYPE): https://gitlab.dap.lgcns.com/agenticworks/portal/portal-backend/-/commit/7491d8d1f500745d2f3d9a773575c3e3b63cbb7e
- Commit implement admin-be: `017438a7`, `SVBPP049-2607`

## 8. Other
Không có.

---

## Open Questions

| # | Question | Raised By | Status |
|---|---|---|---|
| 1 | `get-value` / `map` có cần giải mã `mail.authentication.password` không, hay loại trừ hẳn key này? | Dev | Open |
| 2 | Thứ tự deploy với query update INPUT_TYPE bên portal-backend — có rủi ro khoảng thời gian nào cần confirm? | Dev | Open |
