# EntityManager – Tóm tắt toàn diện

---

## 1. Kiến trúc tổng quan

```
EntityManagerFactory (EMF)
│  - Tạo 1 lần khi app start
│  - Thread-safe, rất nặng (parse mapping, setup connection pool)
│
└──► EntityManager (EM)
         │  - Tạo mỗi request/transaction
         │  - Không thread-safe
         │
         └──► Persistence Context (L1 Cache)
                  │  - HashMap trong memory của app
                  │  - Sống và chết cùng EM
                  └── identity map: { (Class + ID) → Entity }
```

---

## 2. Giải thích các keyword quan trọng

### Persistence Context là gì?

Persistence Context là một **HashMap nằm trong memory của JVM**, được tạo ra và quản lý bởi EntityManager. Nó **không phải DB**, không phải Redis — nó chỉ là vùng nhớ tạm trong app.

```
JVM Memory
┌────────────────────────────────────────────┐
│  EntityManager                             │
│  └── Persistence Context                   │
│      └── HashMap {                         │
│            (User, "id-1") → UserEntity,    │  ← đây là cache L1
│            (Order, "id-5") → OrderEntity   │
│          }                                 │
└────────────────────────────────────────────┘
         │ JDBC / SQL (khi flush)
         ▼
┌────────────────────────────────────────────┐
│  Database                                  │
└────────────────────────────────────────────┘
```

Vai trò của Persistence Context:
- **Identity map**: cùng ID → cùng object reference, không query DB 2 lần
- **Dirty checking**: track mọi thay đổi của entity để tự sinh UPDATE
- **Unit of Work**: gom tất cả thay đổi, flush 1 lần duy nhất khi commit

---

### Entity State là gì?

Entity State = **trạng thái của một object entity** tại một thời điểm, xác định EM có đang "biết đến" và "quản lý" nó hay không.

| State | Ý nghĩa | EM có track không? | Có trong DB không? |
|---|---|---|---|
| **TRANSIENT** | Object mới tạo, chưa liên quan gì đến EM | ❌ | ❌ |
| **MANAGED** | Đang nằm trong Persistence Context | ✅ | Có thể có hoặc chưa |
| **DETACHED** | Từng MANAGED nhưng bị tách ra | ❌ | ✅ |
| **REMOVED** | Bị đánh dấu xóa, chờ DELETE | ✅ (đặc biệt) | Sẽ bị xóa khi flush |

```java
User user = new User("manh");     // TRANSIENT  – EM không biết gì
em.persist(user);                  // MANAGED    – EM đang track
em.detach(user);                   // DETACHED   – EM không track nữa
em.merge(user);                    // MANAGED    – EM track lại
em.remove(user);                   // REMOVED    – đánh dấu DELETE
// sau flush/commit → row bị xóa khỏi DB
```

---

### Managed Entity là gì?

Managed Entity = entity đang ở state **MANAGED**, tức là đang nằm trong Persistence Context.

Khi entity là MANAGED:
- Mọi thay đổi field **tự động được detect** → sinh SQL UPDATE khi flush
- Không cần gọi `save()` hay `update()` tường minh

```java
@Transactional
public void example() {
    User user = em.find(User.class, "id-1");
    // user đang là MANAGED

    user.setName("new name");
    // Hibernate ghi nhớ thay đổi này vào snapshot

    // hết method → flush → Hibernate tự sinh:
    // UPDATE user SET name = 'new name' WHERE id = 'id-1'
    // KHÔNG cần gọi em.save(user) hay gì thêm
}
```

---

### Tại sao em.close() khiến entity → DETACHED?

Khi `em.close()` được gọi:

```
em.close()
    │
    ▼
Persistence Context bị destroy
    │
    ▼
HashMap bị xóa → EM không còn track entity nào nữa
    │
    ▼
Tất cả entity từng là MANAGED → chuyển sang DETACHED
(object vẫn còn trong memory JVM, nhưng EM không quản lý nữa)
```

Hệ quả:
```java
User user = em.find(User.class, "id-1"); // MANAGED
em.close();                               // Persistence Context destroy

user.setName("new name"); // DETACHED – thay đổi này KHÔNG được track
                          // KHÔNG có UPDATE nào được sinh ra
```

> Entity DETACHED vẫn là Java object bình thường trong memory,
> chỉ là EM không quan tâm đến nó nữa thôi.

---

### MANAGED và DETACHED trong persist() và merge()

**`persist()` – dành cho TRANSIENT entity**

```
TRANSIENT entity (ID = null)
    │
    │  em.persist(entity)
    ▼
entity → MANAGED
EM bắt đầu track entity này
Khi flush → INSERT vào DB
```

```java
User user = new User();      // TRANSIENT
user.setName("manh");
em.persist(user);            // → MANAGED, EM track từ đây
// user bây giờ là MANAGED, mọi thay đổi sẽ được sync xuống DB
```

**`merge()` – dành cho DETACHED entity**

```
DETACHED entity (có ID, từng tồn tại trong DB)
    │
    │  em.merge(detachedEntity)
    ▼
Hibernate tìm trong Persistence Context theo ID
    ├── có rồi → copy state từ detached vào managed entity đó
    └── chưa có → SELECT DB → copy state vào

    ▼
Trả về MANAGED entity (copy mới)
detachedEntity vẫn là DETACHED ← không thay đổi state
```

```java
// Ví dụ thực tế: nhận entity từ REST request
User detachedUser = new User();
detachedUser.setId("existing-id");  // có ID → Spring Data coi là DETACHED
detachedUser.setName("updated");

User managedUser = em.merge(detachedUser);
// detachedUser → vẫn DETACHED ❌
// managedUser  → MANAGED ✅, thay đổi được track

managedUser.setName("change again"); // ✅ được track
detachedUser.setName("no effect");   // ❌ không có tác dụng
```

---

## 3. Hai cách sử dụng EM

### Java SE – Manual
```java
EntityManagerFactory emf = Persistence.createEntityManagerFactory("my-pu");
EntityManager em = emf.createEntityManager();

em.getTransaction().begin();
em.persist(entity);
em.getTransaction().commit();

em.close();
emf.close(); // gọi khi shutdown app
```

### Spring – Container-managed (recommended)
```java
@PersistenceContext
private EntityManager em; // proxy, không phải EM thật

@Transactional // Spring tự begin/commit/close
public void save(Entity e) {
    em.persist(e);
}
```

> ⚠️ Dùng `@PersistenceContext` thì **không được** gọi `getTransaction().begin/commit/close` → throw `IllegalStateException`

---

## 3. Vòng đời Entity

```
TRANSIENT
(chưa liên quan gì đến EM, chưa có ID hoặc chưa persist)
    │
    │  em.persist()
    ▼
MANAGED
(trong Persistence Context, được track dirty checking)
    │                        │
    │  flush() / commit()    │  em.detach() / em.close()
    ▼                        ▼
SQL chạy xuống DB        DETACHED
                         (không còn được track)
    │                        │
    │  em.remove()           │  em.merge()
    ▼                        ▼
REMOVED                  MANAGED lại
(đánh dấu DELETE)
```

---

## 4. Các mốc quan trọng

| Mốc | Điều xảy ra |
|---|---|
| EM được tạo | Persistence Context rỗng, chưa có DB connection |
| `begin()` / `@Transactional` | DB connection được acquire |
| `persist()` | Entity vào Persistence Context, snapshot được lưu. **Chưa có SQL** |
| `merge()` | Copy state vào managed entity. Có thể trigger SELECT trước |
| `find()` | Check L1 cache trước, miss thì SELECT DB |
| `flush()` | SQL được gửi xuống DB, **chưa commit**, vẫn rollback được |
| `commit()` | DB ghi WAL, release lock, data visible với transaction khác |
| `rollback()` | Mọi thay đổi bị hủy, entity state trong memory không đáng tin |
| `detach()` | Tách 1 entity khỏi Persistence Context |
| `clear()` | Tách toàn bộ entity, Persistence Context rỗng |
| `refresh()` | Bỏ qua cache, load lại state từ DB vào entity |
| `close()` | Persistence Context destroy, toàn bộ entity → DETACHED |

---

## 5. flush() vs commit()

| | `flush()` | `commit()` |
|---|---|---|
| Làm gì | Gửi SQL xuống DB | Xác nhận transaction |
| Data visible transaction khác | ❌ chưa | ✅ rồi |
| Có thể rollback sau đó | ✅ vẫn được | ❌ không |
| Lock được release | ❌ chưa | ✅ rồi |

> `flush()` = **gửi SQL**  
> `commit()` = **xác nhận, không thể quay đầu**

### FlushMode
| Mode | Khi nào flush |
|---|---|
| `AUTO` (default) | Trước `commit()` và trước JPQL query cùng transaction |
| `COMMIT` | Chỉ khi `commit()` |
| `MANUAL` | Bro tự gọi `flush()` tường minh |

---

## 6. persist() vs merge()

| | `persist()` | `merge()` |
|---|---|---|
| Entity state đầu vào | TRANSIENT (ID null) | DETACHED (đã có ID) |
| Return value | `void` | trả về **managed copy** mới |
| SQL thực hiện | INSERT | SELECT + UPDATE (hoặc INSERT nếu chưa có) |
| Entity truyền vào sau khi gọi | MANAGED | **vẫn DETACHED** |

```java
// ⚠️ Bẫy hay gặp với merge()
User detached = ...;
User managed = em.merge(detached);

detached.setName("abc"); // ❌ không có tác dụng, detached không được track
managed.setName("abc");  // ✅ managed mới được track
```

---

## 7. Persistence Context – L1 Cache

```
Persistence Context
┌──────────────────────────────────────────┐
│  identity map (HashMap trong JVM memory) │
│  ┌──────────────┬──────────────────────┐ │
│  │  Class + ID  │  Entity (MANAGED)    │ │
│  ├──────────────┼──────────────────────┤ │
│  │  User+"id-1" │  UserEntity@1a2b     │ │
│  │  User+"id-2" │  UserEntity@3c4d     │ │
│  └──────────────┴──────────────────────┘ │
│                                          │
│  dirty checking snapshot                 │
│  (so sánh state hiện tại vs ban đầu)     │
└──────────────────────────────────────────┘
```

- Cùng ID → `find()` 2 lần chỉ query DB **1 lần**
- Tự động detect thay đổi field → sinh UPDATE khi flush (**không cần gọi save()**)
- Hết transaction → cache **biến mất hoàn toàn**

### So sánh L1 vs L2 Cache

| | Persistence Context (L1) | Redis / Cache L2 |
|---|---|---|
| Nằm ở đâu | Memory trong app, trong 1 EM | External, share được |
| Scope | 1 transaction | Nhiều request, nhiều instance |
| Tự động clear | Sau transaction | TTL hoặc manual evict |
| Mục đích chính | Dirty checking + identity map | Giảm tải DB |

---

## 8. JpaRepository.save() hoạt động thế nào

```java
// Spring Data SimpleJpaRepository bên dưới
public <S extends T> S save(S entity) {
    if (entityInformation.isNew(entity)) {
        em.persist(entity);  // ID null → INSERT
    } else {
        em.merge(entity);    // ID có giá trị → UPDATE
    }
}
```

| Method | Flush ngay | Dùng khi |
|---|---|---|
| `save()` | ❌ defer đến commit | Thông thường |
| `saveAndFlush()` | ✅ ngay lập tức | Cần catch exception duplicate ngay |

### Muốn luôn INSERT và throw khi duplicate key

```java
// Cách 1 – dùng em.persist() trực tiếp
@Transactional
public void insert(Entity entity) {
    try {
        entityManager.persist(entity);
        entityManager.flush(); // force INSERT ngay
    } catch (PersistenceException e) {
        throw new DuplicateRequestException("Duplicate key");
    }
}

// Cách 2 – implement Persistable để override isNew()
@Entity
public class MyEntity implements Persistable<String> {
    @Id
    private String id;

    @Transient
    private boolean isNew = true; // luôn force persist()

    @Override
    public boolean isNew() { return isNew; }
}
```

---

## 9. Thứ tự SQL khi flush

Hibernate không flush theo thứ tự bro gọi mà theo thứ tự cố định:

```
1. INSERT  (persist)
2. UPDATE  (dirty checking)
3. DELETE  (remove)
```

> ⚠️ Có thể gây bug nếu bro expect DELETE trước rồi INSERT cùng unique key

---

## 10. Một số lưu ý quan trọng

**Rollback không reset entity trong memory:**
```java
@Transactional
public void example() {
    User user = em.find(User.class, "id-1");
    user.setName("new name"); // thay đổi trong memory
    throw new RuntimeException(); // rollback
    // DB giữ nguyên "old name"
    // NHƯNG object user vẫn là "new name" trong memory ← nguy hiểm
}
```

**Dirty checking – không cần gọi save():**
```java
@Transactional
public void update() {
    User user = em.find(User.class, "id-1"); // snapshot lưu lại
    user.setName("new name"); // thay đổi state
    // flush() → Hibernate tự so sánh snapshot → sinh UPDATE tự động
}
```

**L1 Cache – cùng ID cùng object reference:**
```java
User u1 = em.find(User.class, "id-1"); // SELECT DB
User u2 = em.find(User.class, "id-1"); // lấy từ cache
u1 == u2; // true
```