# MySQL InnoDB Deadlock — Gap Lock & Insert Intention Lock

## 1. Các loại lock liên quan

### Row Lock (Khóa hàng)
Lock đặt trực tiếp lên **một row đã tồn tại** trong index.

- `SELECT ... FOR UPDATE` → **X lock** (exclusive) — không ai đọc/ghi được
- `SELECT ... FOR SHARE` → **S lock** (shared) — nhiều người đọc được, không ai ghi được

### Gap Lock (Khóa khoảng trống)
Lock đặt lên **khoảng trống giữa các index record**, không phải trên row thực tế.

Ví dụ: nếu bảng có `id = 10` và `id = 20`, gap lock có thể khóa khoảng `(10, 20)` — tức là không ai được INSERT một row có `id = 15` vào khoảng đó.

**Mục đích:** Ngăn **phantom read** — đảm bảo trong cùng một transaction, hai lần `SELECT` trả về cùng kết quả (không có row mới nào xuất hiện ở giữa).

> Khi `SELECT ... FOR UPDATE` trên một row **không tồn tại**, InnoDB không có row nào để đặt row lock,
> nên thay vào đó nó đặt **gap lock** trên khoảng index chứa giá trị đó.

**Đặc điểm quan trọng:**
- Gap lock **tương thích với gap lock khác** — nhiều transaction có thể cùng giữ gap lock trên cùng một khoảng.
- Gap lock **KHÔNG tương thích với insert intention lock**.

### Insert Intention Lock (Khóa ý định chèn)
Lock đặt trước khi thực sự INSERT một row vào bảng. Đây là tín hiệu báo cho InnoDB biết: *"transaction này sắp INSERT vào vị trí cụ thể trong khoảng trống này."*

**Đặc điểm quan trọng:**
- Insert intention lock **tương thích với insert intention lock khác** — nhiều transaction có thể INSERT vào cùng khoảng miễn là không cùng một `id`.
- Insert intention lock **KHÔNG tương thích với gap lock** — nếu có transaction nào đang giữ gap lock trên khoảng đó, INSERT phải chờ.

---

## 2. Bảng tương thích lock

| Bên đang giữ ↓ \ Bên xin ↗ | Gap Lock | Insert Intention Lock |
|---|:---:|:---:|
| **Gap Lock** | ✅ OK | ❌ BLOCK |
| **Insert Intention Lock** | ❌ BLOCK | ✅ OK |

> Đây là quy tắc bất đối xứng dẫn đến deadlock.

---

## 3. Ảnh hưởng đến quy trình INSERT

Mỗi khi INSERT một row, InnoDB thực hiện theo thứ tự:

```
1. Kiểm tra duplicate key trên index
2. Xin INSERT INTENTION LOCK trên khoảng gap chứa giá trị sắp insert
   → Nếu có GAP LOCK tồn tại trên khoảng đó → PHẢI CHỜ
3. Đặt X LOCK lên row mới
4. Ghi dữ liệu vào page
```

Nếu bước 2 bị block bởi gap lock của transaction khác → transaction hiện tại phải chờ → mở ra khả năng deadlock nếu 2 bên cùng chờ nhau.

---

## 4. Case thực tế: Idempotent API bị deadlock

### Setup

```java
// Repository
@Lock(LockModeType.PESSIMISTIC_WRITE) // = SELECT ... FOR UPDATE
Optional<IdempotencyKeyEntity> findByIdAndExpiresAtAfter(UUID id, Instant now);

// Service
@Transactional
public String processRequest(String idempotentKey, ...) {
    var key = idempotencyKeyRepository.findByIdAndExpiresAtAfter(UUID.fromString(idempotentKey), Instant.now());

    if (key == null) {
        key = IdempotencyKeyEntity.insertNewKey(idempotentKey, requestHash);
    }
    // ...
    mockHandleBusiness();           // sleep 5 giây, transaction vẫn đang mở
    idempotencyKeyRepository.save(key); // INSERT xảy ra ở đây
}
```

### Kịch bản deadlock (2 request cùng lúc, cùng idempotentKey, row chưa tồn tại)

```
Timeline →→→→→→→→→→→→→→→→→→→→→→→→→→→→→→→→→→→→→→→→→

T1: SELECT...FOR UPDATE WHERE id=UUID
    → row không tồn tại
    → InnoDB cấp GAP LOCK cho T1 trên khoảng chứa UUID
                            |
T2: SELECT...FOR UPDATE WHERE id=UUID
    → row không tồn tại
    → InnoDB cấp GAP LOCK cho T2 (gap lock tương thích → cả 2 cùng giữ được ✅)
                            |
         [cả 2 đang chạy mockHandleBusiness() — transaction vẫn mở, gap lock vẫn giữ]
                            |
T1: INSERT row UUID...
    → xin INSERT INTENTION LOCK
    → T2 đang giữ GAP LOCK trên khoảng này → ❌ BLOCK → T1 PHẢI CHỜ T2
                            |
T2: INSERT row UUID...
    → xin INSERT INTENTION LOCK
    → T1 đang giữ GAP LOCK trên khoảng này → ❌ BLOCK → T2 PHẢI CHỜ T1
                            |
         T1 chờ T2 | T2 chờ T1
              💀 DEADLOCK
```

### Vì sao gap lock lại tồn tại trong suốt quá trình đó?

Gap lock được giữ **cho đến khi transaction kết thúc** (commit hoặc rollback). Vì `mockHandleBusiness()` sleep 5 giây trong khi transaction vẫn mở, cả 2 transaction cùng giữ gap lock trong 5 giây đó — đủ thời gian để cả 2 đều đến bước INSERT và tạo ra deadlock.

---

## 5. Fix

Thay vì **SELECT → INSERT** (2 bước, có gap lock), dùng **INSERT trước → xử lý duplicate** (atomic, không có gap lock):

```java
@Transactional
public String processRequest(String idempotentKey, ...) {
    IdempotencyKeyEntity key;
    try {
        // Thử INSERT luôn — nếu thành công, transaction này là người đầu tiên
        key = IdempotencyKeyEntity.insertNewKey(idempotentKey, requestHash);
        idempotencyKeyRepository.saveAndFlush(key); // flush ngay để bắt duplicate key sớm
    } catch (DataIntegrityViolationException e) {
        // Row đã tồn tại → SELECT (lúc này row đã có → đặt ROW LOCK, không phải GAP LOCK)
        key = idempotencyKeyRepository.findByIdAndExpiresAtAfter(
            UUID.fromString(idempotentKey), Instant.now()
        ).orElse(null);
    }
    // ... xử lý tiếp theo
}
```

**Tại sao fix này hoạt động?**

Khi `findByIdAndExpiresAtAfter` được gọi sau khi bắt `DataIntegrityViolationException`, row **đã tồn tại** trong DB. `SELECT ... FOR UPDATE` trên row đã tồn tại đặt **ROW LOCK** thay vì gap lock. ROW LOCK có tính loại trừ — chỉ một transaction giữ được tại một thời điểm → không thể xảy ra circular wait → không deadlock.

---

## 6. Tóm tắt

| | Gap Lock | Insert Intention Lock | Row Lock |
|---|---|---|---|
| **Khi nào xuất hiện** | `SELECT FOR UPDATE` trên row không tồn tại | Ngay trước khi INSERT | `SELECT FOR UPDATE` trên row đã tồn tại |
| **Tương thích với nhau** | ✅ Có | ✅ Có | ❌ Không |
| **Gây deadlock** | ✅ Có thể (block insert intention) | Không trực tiếp | Không (chỉ chờ, không circular) |
| **Giải phóng khi nào** | Khi transaction kết thúc | Khi INSERT hoàn tất | Khi transaction kết thúc |
