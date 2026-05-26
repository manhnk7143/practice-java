# Issues: processRequest API tại 100 req/s

> Ngày phát hiện: 2026-05-26  
> File liên quan: `IdempotentImplement.java`

---

## 🔴 Issue 1 — Thread Pool Exhaustion

**Mô tả:**  
`mockHandleBusiness()` gọi `Thread.sleep(5s)` khiến mỗi request chiếm 1 Tomcat thread trong ≥5 giây.

```java
// IdempotentImplement.java - line 63
mockHandleBusiness(); // sleep 5 SECONDS bên trong @Transactional
```

| Thông số | Giá trị mặc định |
|---|---|
| Tomcat max threads | 200 |
| Thời gian giữ thread | ≥ 5s |
| 100 req/s → hết pool sau | **~2 giây** |

**Hậu quả:** Sau 2s, toàn bộ request mới bị reject `503 Service Unavailable`.

**Fix:**
- Đưa `mockHandleBusiness()` ra **ngoài** `@Transactional`
- Hoặc dùng async / virtual threads (Java 21+)

---

## 🔴 Issue 2 — DB Connection Pool Exhaustion

**Mô tả:**  
`mockHandleBusiness()` được gọi **bên trong** `@Transactional` → DB connection bị giữ cả 5 giây.

```java
@Transactional                              // ← mở connection
public String processRequest(...) {
    idempotencyKeyRepository.saveAndFlush(key);  // dùng connection
    
    mockHandleBusiness();                   // ← SLEEP 5s, connection KHÔNG được release!
    
    idempotencyKeyRepository.saveAndFlush(key);
}                                           // ← mới release connection
```

| Thông số | Giá trị mặc định |
|---|---|
| HikariCP max pool size | 10 connections |
| Thời gian giữ connection | ≥ 5s |
| 100 req/s → hết pool sau | **~0.1 giây** |

**Hậu quả:** `HikariPool - Connection is not available, request timed out after 30000ms`

**Fix:**
```java
// Tách transaction ra 3 bước nhỏ, business logic ở giữa KHÔNG có transaction
@Transactional
public IdempotencyKeyEntity insertKey(...) { ... }  // transaction ngắn

public String processRequest(...) {
    insertKey(...);           // transaction #1 — đóng ngay
    mockHandleBusiness();     // business logic — KHÔNG giữ connection
    updateKey(...);           // transaction #2 — đóng ngay
}
```

---

## 🔴 Issue 3 — Hibernate Session Corrupt Sau DataIntegrityViolationException

**Mô tả:**  
Khi `saveAndFlush()` ném `DataIntegrityViolationException`, **Hibernate đánh dấu Session hiện tại là INVALID** (theo JPA spec). Mọi thao tác DB tiếp theo trong cùng transaction đó sẽ fail.

```java
try {
    idempotencyKeyRepository.saveAndFlush(key); // ← throw DataIntegrityViolationException
                                                //   → Hibernate Session = INVALID
} catch (Exception e) {
    if (e instanceof DataIntegrityViolationException) {
        // ⚠️ BUG: Session đã hỏng, query này sẽ throw PersistenceException
        key = idempotencyKeyRepository
                .findByIdAndExpiresAtAfter(UUID.fromString(idempotentKey), Instant.now())
                .orElse(null);
    }
}
```

**Hậu quả:** Logic idempotency fallback (retry khi trùng key) **không bao giờ hoạt động đúng** với concurrent requests — chính là case quan trọng nhất cần handle.

**Fix:**
```java
// Tách lookup ra transaction MỚI hoàn toàn
@Transactional(propagation = Propagation.REQUIRES_NEW)
public Optional<IdempotencyKeyEntity> findKeyInNewTx(UUID id) {
    return idempotencyKeyRepository.findByIdAndExpiresAtAfter(id, Instant.now());
}
```

---

## 🟡 Issue 4 — "Request still processing" không có Retry Mechanism

**Mô tả:**  
Khi request 2 đến và thấy key đang `IN_PROGRESS`, trả về string mà không có cơ chế gì giúp client retry.

```java
if (IdempotencyKeyEntity.IdempotencyStatus.IN_PROGRESS.equals(key.getStatus())) {
    return "Request still processing"; // ← client làm gì tiếp?
}
```

**Hậu quả:** Client không biết:
- Bao lâu thì retry
- Endpoint nào để poll kết quả
- Request gốc đã xong chưa

**Fix:**
```java
// Trả về HTTP 409 Conflict + Retry-After header
return ResponseEntity.status(HttpStatus.CONFLICT)
    .header("Retry-After", "5")
    .body(new IdempotentResponse("IN_PROGRESS", "Request đang được xử lý, thử lại sau 5 giây"));
```

---

## 🟡 Issue 5 — Tất cả Response Đều Trả HTTP 200 OK

**Mô tả:**  
Dù là success, conflict, hay error — tất cả đều trả về `200 OK` với body là String.

```java
return "FAILED";                          // 200 OK — sai!
return "Error: same key but different request hash"; // 200 OK — sai!
return "Request still processing";        // 200 OK — sai!
return "Response success";                // 200 OK — đúng
```

**Fix — mapping HTTP status:**

| Case | HTTP Status |
|---|---|
| Key không tồn tại / expired | `404 Not Found` |
| Request hash khác nhau | `422 Unprocessable Entity` |
| Request đang IN_PROGRESS | `409 Conflict` |
| Thành công | `200 OK` hoặc `201 Created` |
| Lấy cached response | `200 OK` |

---

## 📊 Timeline tại 100 req/s (hiện tại)

```
t = 0.0s  : Bắt đầu nhận 100 req/s
t = 0.1s  : HikariCP pool cạn kiệt (10 connections / 5s per req)
t = 2.0s  : Tomcat thread pool cạn kiệt (200 threads / 5s per req)
t = 2.0s+ : 503 storm + HikariPool timeout exceptions bùng phát
```

---

## ✅ Fix Plan (theo thứ tự ưu tiên)

- [ ] **[P0]** Đưa `mockHandleBusiness()` ra ngoài `@Transactional` scope → fix Issue 1 + 2
- [ ] **[P0]** Dùng `Propagation.REQUIRES_NEW` cho fallback `findKey` → fix Issue 3
- [ ] **[P1]** Trả về `ResponseEntity` với HTTP status đúng → fix Issue 4 + 5
- [ ] **[P2]** Cân nhắc tăng HikariCP pool size và Tomcat threads nếu load thực tế cao
