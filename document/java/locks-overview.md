# Các loại Lock phổ biến trong hệ thống

## 1. **Mutex Lock (Mutual Exclusion Lock)**
- **Đặc điểm**: Chỉ 1 thread được giữ lock tại một thời điểm. Thread khác phải **chờ** (blocking).
- **Use cases**:
  - Bảo vệ shared resource (file, DB connection, biến global)
  - Critical section trong multi-thread
  - Ví dụ: ghi log vào file từ nhiều thread

### 🔴 Scenario: Ghi log đồng thời từ nhiều thread
**Vấn đề**: 100 thread cùng ghi vào 1 file log → nội dung bị xen kẽ, corrupted.

**Phương án giải quyết**:
```java
public class FileLogger {
    private final Object mutex = new Object();
    private final FileWriter writer;

    public void log(String message) {
        synchronized (mutex) {  // chỉ 1 thread ghi tại 1 thời điểm
            writer.write(message + "\n");
            writer.flush();
        }
    }
}
// ✅ Kết quả: log không bị xen kẽ, thứ tự đảm bảo
```
**Lưu ý**: Nếu throughput quan trọng hơn, cân nhắc dùng queue + single writer thread.

---

## 2. **ReentrantLock (Java)**
- **Đặc điểm**: Giống Mutex nhưng **cùng một thread có thể lock nhiều lần** mà không bị deadlock. Phải unlock đúng số lần đã lock.
- **Use cases**:
  - Recursive function cần lock
  - Cần `tryLock()` (non-blocking attempt), `lockInterruptibly()`
  - Cần fairness policy (thread chờ lâu nhất được ưu tiên)
  - Ví dụ: recursive tree traversal với lock

### 🔴 Scenario: Đặt phòng khách sạn - tránh double booking
**Vấn đề**: 2 user cùng đặt phòng cuối cùng → cả 2 đều nhận được xác nhận, overbooking.

**Phương án giải quyết**:
```java
public class RoomBookingService {
    private final ReentrantLock lock = new ReentrantLock(true); // fair

    public BookingResult bookRoom(int roomId, User user) {
        // tryLock với timeout - không block mãi mãi
        if (!lock.tryLock(3, TimeUnit.SECONDS)) {
            return BookingResult.TIMEOUT; // trả về lỗi thay vì chờ vô hạn
        }
        try {
            Room room = roomRepo.findById(roomId);
            if (!room.isAvailable()) {
                return BookingResult.ALREADY_BOOKED;
            }
            room.setBookedBy(user);
            roomRepo.save(room);
            return BookingResult.SUCCESS;
        } finally {
            lock.unlock(); // LUÔN unlock trong finally
        }
    }
}
// ✅ Chỉ 1 user đặt thành công, user kia nhận ALREADY_BOOKED
// ✅ fairness=true: user chờ lâu hơn được ưu tiên
```

```java
ReentrantLock lock = new ReentrantLock(true); // fair mode

lock.lock();
try {
    // critical section
} finally {
    lock.unlock();
}

// tryLock - không block
if (lock.tryLock(500, TimeUnit.MILLISECONDS)) {
    try {
        // do work
    } finally {
        lock.unlock();
    }
}
```

---

## 3. **ReadWrite Lock (ReentrantReadWriteLock)**
- **Đặc điểm**: **Nhiều reader** cùng lúc, nhưng **chỉ 1 writer** và writer phải chờ tất cả reader xong.
- **Use cases**:
  - Cache (read nhiều, write ít)
  - Config object được đọc thường xuyên
  - In-memory data store
  - Ví dụ: `HashMap` cache dùng ReadWriteLock thay vì `ConcurrentHashMap`

### 🔴 Scenario: In-memory config cache bị update định kỳ
**Vấn đề**: App đọc config 10.000 lần/s, nhưng admin cập nhật config mỗi 5 phút. Dùng `synchronized` → bottleneck vì mỗi read đều block nhau.

**Phương án giải quyết**:
```java
public class ConfigCache {
    private final ReentrantReadWriteLock rwLock = new ReentrantReadWriteLock();
    private Map<String, String> config = new HashMap<>();

    // Hàng ngàn thread đọc đồng thời - KHÔNG block nhau
    public String get(String key) {
        rwLock.readLock().lock();
        try {
            return config.get(key);
        } finally {
            rwLock.readLock().unlock();
        }
    }

    // Chỉ 1 thread write, block tất cả reader
    public void reload(Map<String, String> newConfig) {
        rwLock.writeLock().lock();
        try {
            this.config = new HashMap<>(newConfig);
        } finally {
            rwLock.writeLock().unlock();
        }
    }
}
// ✅ 10.000 read/s không block nhau
// ✅ Khi reload: tất cả reader chờ write xong rồi tiếp tục
// ⚠️ Nếu có quá nhiều reader liên tục → writer bị starvation → dùng StampedLock
```

```java
ReentrantReadWriteLock rwLock = new ReentrantReadWriteLock();
ReadWriteLock.ReadLock  readLock  = rwLock.readLock();
ReadWriteLock.WriteLock writeLock = rwLock.writeLock();

// Read
readLock.lock();
try { /* read data */ } finally { readLock.unlock(); }

// Write
writeLock.lock();
try { /* write data */ } finally { writeLock.unlock(); }
```

---

## 4. **Spinlock**
- **Đặc điểm**: Thread **không sleep** khi chờ, mà **busy-wait** (vòng lặp liên tục kiểm tra). Tốn CPU nhưng latency thấp.
- **Use cases**:
  - Lock time rất ngắn (microseconds)
  - Kernel/OS code, driver
  - Real-time system, game engine
  - ⚠️ **Không phù hợp** khi lock time dài

### 🔴 Scenario: Game engine cần cập nhật vị trí nhân vật ở 60fps
**Vấn đề**: Game loop chạy mỗi 16ms, cần update shared state cực nhanh. Thread context-switch của OS tốn ~1-10ms → dùng Mutex là quá chậm.

**Phương án giải quyết**:
```java
public class PlayerPosition {
    private final AtomicBoolean spinLock = new AtomicBoolean(false);
    private float x, y;

    public void update(float newX, float newY) {
        // Spin tối đa vài microsecond vì critical section rất ngắn
        while (!spinLock.compareAndSet(false, true)) {
            Thread.onSpinWait(); // hint CPU giảm power consumption
        }
        try {
            x = newX;
            y = newY;
        } finally {
            spinLock.set(false);
        }
    }
}
// ✅ Zero context-switch overhead
// ⚠️ CHỈ dùng khi critical section < vài microseconds
// ⚠️ Nếu lock time > 1ms → lãng phí CPU, dùng ReentrantLock thay thế
```

```java
// Simulate spinlock với AtomicBoolean
AtomicBoolean spinLock = new AtomicBoolean(false);

// Acquire
while (!spinLock.compareAndSet(false, true)) {
    // busy-wait
}
try {
    // critical section
} finally {
    spinLock.set(false); // Release
}
```

---

## 5. **Semaphore**
- **Đặc điểm**: Cho phép **N thread** truy cập đồng thời (counter-based). `Semaphore(1)` tương đương Mutex.
- **Use cases**:
  - Rate limiting (chỉ 10 request xử lý cùng lúc)
  - Connection pool (giới hạn số DB connection)
  - Producer-Consumer pattern

### 🔴 Scenario: Gọi third-party API bị giới hạn 5 concurrent request
**Vấn đề**: Service gọi payment gateway chỉ cho phép 5 request đồng thời. Nếu gửi 100 request cùng lúc → bị rate-limit, trả về lỗi 429.

**Phương án giải quyết**:
```java
public class PaymentGatewayClient {
    // Chỉ cho phép 5 thread gọi API đồng thời
    private final Semaphore semaphore = new Semaphore(5);

    public PaymentResponse charge(PaymentRequest request) throws InterruptedException {
        // Nếu đã có 5 thread đang chạy → thread này chờ
        semaphore.acquire();
        try {
            return httpClient.post("/charge", request);
        } finally {
            semaphore.release(); // LUÔN release dù thành công hay lỗi
        }
    }

    // Variant với timeout - không chờ quá lâu
    public PaymentResponse chargeWithTimeout(PaymentRequest request) {
        if (!semaphore.tryAcquire(2, TimeUnit.SECONDS)) {
            throw new ServiceUnavailableException("Too many concurrent requests");
        }
        try {
            return httpClient.post("/charge", request);
        } finally {
            semaphore.release();
        }
    }
}
// ✅ Max 5 concurrent calls đến gateway
// ✅ Thread thứ 6 sẽ chờ đến khi có slot trống
```

```java
Semaphore semaphore = new Semaphore(10); // max 10 concurrent threads

semaphore.acquire();
try {
    // do work
} finally {
    semaphore.release();
}
```

---

## 6. **Optimistic Lock**
- **Đặc điểm**: **Không lock thật sự**, dùng version/timestamp để detect conflict khi write. Nếu conflict → retry.
- **Use cases**:
  - Database (JPA `@Version`)
  - Hệ thống read-heavy, conflict ít
  - Distributed system (CAS - Compare And Swap)
  - Ví dụ: update tài khoản ngân hàng với version column

### 🔴 Scenario: Nhiều user cùng update profile của họ
**Vấn đề**: User mở 2 tab cùng lúc, sửa profile ở cả 2 tab rồi save. Tab thứ 2 save sau → ghi đè mất thay đổi của tab 1 (Lost Update problem).

**Phương án giải quyết**:
```java
@Entity
public class UserProfile {
    @Id private Long id;
    private String name;
    private String bio;

    @Version  // JPA tự động quản lý, tăng mỗi lần update
    private Long version;
}

@Service
public class ProfileService {

    @Retryable(value = OptimisticLockException.class, maxAttempts = 3)
    @Transactional
    public void updateProfile(Long userId, ProfileDto dto) {
        UserProfile profile = profileRepo.findById(userId).orElseThrow();
        profile.setName(dto.getName());
        profile.setBio(dto.getBio());
        // SQL: UPDATE user_profile SET name=?, bio=?, version=2
        //       WHERE id=? AND version=1  <-- nếu version không khớp → throw exception
        profileRepo.save(profile);
    }
    // OptimisticLockException → @Retryable tự retry
}
// ✅ Tab 1 save version 1→2 thành công
// ✅ Tab 2 cố save version 1→2 nhưng DB đã ở version 2 → fail → retry với data mới
// ✅ Không cần lock DB → performance cao khi conflict ít
```

```java
@Entity
public class Account {
    @Id
    private Long id;

    private BigDecimal balance;

    @Version  // Optimistic lock - tự động kiểm tra version khi UPDATE
    private Long version;
}

// Nếu 2 transaction cùng update -> OptimisticLockException được throw
// SQL generated: UPDATE account SET balance=?, version=2 WHERE id=? AND version=1
```

---

## 7. **Pessimistic Lock**
- **Đặc điểm**: **Lock ngay khi đọc**, không cho thread/transaction khác đọc/ghi cho đến khi xong.
- **Use cases**:
  - High-conflict scenario
  - Tài chính: trừ tiền, đặt vé (không chấp nhận conflict)
  - SQL: `SELECT ... FOR UPDATE`

### 🔴 Scenario: Flash sale - 1000 user cùng mua 1 item còn lại
**Vấn đề**: Trong flash sale, 1000 request đồng thời kiểm tra `stock > 0` → cả 1000 đều thấy còn hàng → oversell.

**Phương án giải quyết**:
```java
@Service
public class FlashSaleService {

    @Transactional
    public OrderResult purchase(Long productId, Long userId) {
        // SELECT * FROM product WHERE id=? FOR UPDATE
        // → Row bị lock, transaction khác phải CHỜ
        Product product = productRepo.findByIdWithLock(productId);

        if (product.getStock() <= 0) {
            return OrderResult.OUT_OF_STOCK;
        }

        product.setStock(product.getStock() - 1);
        productRepo.save(product);
        orderRepo.save(new Order(userId, productId));

        return OrderResult.SUCCESS;
        // Transaction commit → row lock được release
    }
}

// Repository
public interface ProductRepo extends JpaRepository<Product, Long> {
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("SELECT p FROM Product p WHERE p.id = :id")
    Product findByIdWithLock(@Param("id") Long id);
}
// ✅ Đảm bảo chỉ đúng 1 transaction giảm stock tại 1 thời điểm
// ✅ Không bao giờ bị oversell
// ⚠️ Throughput thấp hơn Optimistic Lock - chấp nhận được cho flash sale
// ⚠️ Cẩn thận deadlock nếu lock nhiều row → luôn lock theo thứ tự nhất định
```

```java
// JPA Pessimistic Lock
@Lock(LockModeType.PESSIMISTIC_WRITE)
@Query("SELECT a FROM Account a WHERE a.id = :id")
Account findByIdForUpdate(@Param("id") Long id);

// SQL generated: SELECT * FROM account WHERE id = ? FOR UPDATE
```

---

## 8. **Distributed Lock**
- **Đặc điểm**: Lock **across multiple nodes/services**. Dùng Redis, Zookeeper, etcd làm coordinator.
- **Use cases**:
  - Microservices: chỉ 1 instance xử lý 1 job tại 1 thời điểm
  - Cron job chạy trên nhiều pod (tránh chạy 2 lần)
  - Inventory management trong e-commerce

### 🔴 Scenario: Scheduled job chạy trên 3 pod Kubernetes
**Vấn đề**: Service có 3 replicas, cron job "gửi email daily report" lúc 8h sáng → cả 3 pod cùng chạy → user nhận 3 email.

**Phương án giải quyết**:
```java
@Service
public class DailyReportJob {
    private final RedissonClient redisson;

    @Scheduled(cron = "0 0 8 * * *")
    public void sendDailyReport() {
        String lockKey = "job:daily-report:" + LocalDate.now();
        RLock lock = redisson.getLock(lockKey);

        // tryLock: không chờ nếu lock đã bị pod khác giữ
        // auto-expire sau 5 phút phòng trường hợp pod crash
        boolean acquired = lock.tryLock(0, 5, TimeUnit.MINUTES);
        if (!acquired) {
            log.info("Job đang chạy ở pod khác, bỏ qua");
            return;
        }
        try {
            log.info("Bắt đầu gửi daily report...");
            reportService.generateAndSend();
        } finally {
            if (lock.isHeldByCurrentThread()) {
                lock.unlock();
            }
        }
    }
}
// ✅ Chỉ đúng 1 pod trong cluster chạy job
// ✅ Nếu pod crash: lock tự expire sau 5 phút, pod khác có thể chạy lại
// ✅ Idempotent key theo ngày: mỗi ngày chỉ chạy 1 lần
```

**Redlock Algorithm** (khi cần reliability cao hơn):
```
Lock trên majority (N/2 + 1) Redis nodes độc lập
→ Chịu được 1 Redis node down mà vẫn hoạt động đúng
```

```java
// Redisson - Redis Distributed Lock
RedissonClient redisson = Redisson.create();
RLock lock = redisson.getLock("order:lock:123");

lock.lock(10, TimeUnit.SECONDS); // auto-expire sau 10s
try {
    // process order
} finally {
    lock.unlock();
}

// Redis raw command (SET NX EX)
// SET lock:key unique_value NX EX 10
```

---

## 9. **StampedLock (Java 8+)**
- **Đặc điểm**: Cải tiến ReadWriteLock, hỗ trợ **optimistic read** (không cần lock thật, validate sau). Hiệu năng cao hơn ReentrantReadWriteLock.
- **Use cases**:
  - High-throughput read scenario
  - Khi ReadWriteLock bị writer starvation

### 🔴 Scenario: Stock price feed - đọc liên tục, update thỉnh thoảng
**Vấn đề**: Trading app đọc giá cổ phiếu hàng triệu lần/s, update giá vài giây/lần. ReadWriteLock tốt nhưng vẫn có overhead khi acquire readLock. Cần throughput tối đa.

**Phương án giải quyết**:
```java
public class StockPrice {
    private final StampedLock sl = new StampedLock();
    private double price;
    private long timestamp;

    // Optimistic read: KHÔNG acquire lock, chỉ validate sau
    public double getPrice() {
        long stamp = sl.tryOptimisticRead(); // lấy "snapshot" stamp
        double currentPrice = this.price;
        long currentTs = this.timestamp;

        if (!sl.validate(stamp)) {
            // Có write xảy ra trong lúc đọc → fallback sang read lock thật
            stamp = sl.readLock();
            try {
                currentPrice = this.price;
                currentTs = this.timestamp;
            } finally {
                sl.unlockRead(stamp);
            }
        }
        return currentPrice;
    }

    // Write lock khi update giá
    public void updatePrice(double newPrice) {
        long stamp = sl.writeLock();
        try {
            this.price = newPrice;
            this.timestamp = System.currentTimeMillis();
        } finally {
            sl.unlockWrite(stamp);
        }
    }
}
// ✅ 99% trường hợp: optimistic read không cần acquire lock → cực nhanh
// ✅ 1% có conflict: tự động fallback sang read lock
// ⚠️ StampedLock KHÔNG re-entrant → không gọi lồng nhau
// ⚠️ Không hỗ trợ Condition (wait/notify)
```

```java
StampedLock sl = new StampedLock();

// Optimistic read (không block writer)
long stamp = sl.tryOptimisticRead();
double x = this.x, y = this.y;
if (!sl.validate(stamp)) {
    // có write xảy ra -> fallback sang read lock thật
    stamp = sl.readLock();
    try {
        x = this.x; y = this.y;
    } finally {
        sl.unlockRead(stamp);
    }
}

// Write lock
long writeStamp = sl.writeLock();
try {
    this.x = newX;
} finally {
    sl.unlockWrite(writeStamp);
}
```

---

## 10. **Monitor Lock (`synchronized` - Java)**
- **Đặc điểm**: Built-in Java lock, mỗi object có 1 monitor. Đơn giản nhưng không flexible bằng ReentrantLock.
- **Use cases**:
  - Simple thread synchronization
  - `wait()`/`notify()` pattern
  - Producer-Consumer

### 🔴 Scenario: Producer-Consumer - xử lý upload ảnh bất đồng bộ
**Vấn đề**: User upload ảnh → producer đẩy vào queue → consumer thread xử lý resize. Cần đồng bộ giữa producer và consumer mà không cần thư viện ngoài.

**Phương án giải quyết**:
```java
public class ImageProcessingQueue {
    private final Queue<ImageTask> queue = new LinkedList<>();
    private final int MAX_SIZE = 100;

    // Producer: API thread gọi khi user upload
    public synchronized void enqueue(ImageTask task) throws InterruptedException {
        while (queue.size() >= MAX_SIZE) {
            wait(); // queue đầy → chờ consumer xử lý bớt
        }
        queue.offer(task);
        notifyAll(); // báo consumer có task mới
    }

    // Consumer: background thread xử lý resize
    public synchronized ImageTask dequeue() throws InterruptedException {
        while (queue.isEmpty()) {
            wait(); // queue trống → chờ producer thêm task
        }
        ImageTask task = queue.poll();
        notifyAll(); // báo producer có slot trống
        return task;
    }
}
// ✅ Producer tự động chờ khi queue đầy
// ✅ Consumer tự động chờ khi queue trống
// ✅ Không cần thư viện ngoài, code đơn giản
// 💡 Production: dùng BlockingQueue (ArrayBlockingQueue) thay thế
```

```java
// synchronized method
public synchronized void increment() {
    count++;
}

// synchronized block
synchronized (this) {
    count++;
}

// wait/notify
synchronized (queue) {
    while (queue.isEmpty()) {
        queue.wait();       // release lock và chờ
    }
    queue.notify();         // đánh thức thread đang chờ
}
```

---

## So sánh tổng quan

| Lock | Blocking | Distributed | Re-entrant | Use khi |
|------|----------|-------------|------------|---------|
| Mutex / `synchronized` | Yes | No | No (Java: Yes) | Simple exclusive access |
| ReentrantLock | Yes | No | ✅ Yes | Cần tryLock, fairness, recursive |
| ReadWriteLock | Partial | No | ✅ Yes | Read-heavy workload |
| StampedLock | Partial | No | No | High-throughput read |
| Semaphore | Yes | No | N/A | Rate limit, connection pool |
| Spinlock | Busy-wait | No | No | Very short lock time (kernel) |
| Optimistic Lock | No | ✅ Yes | N/A | Low conflict, DB update |
| Pessimistic Lock | Yes | ✅ Yes | N/A | High conflict, finance |
| Distributed Lock | Yes | ✅ Yes | N/A | Multi-instance / microservices |

---

## Khi nào chọn loại lock nào?

```
Cần lock trong 1 JVM?
├── Read nhiều, write ít?        → ReadWriteLock / StampedLock
├── Cần tryLock / fairness?      → ReentrantLock
├── Cần limit N concurrent?      → Semaphore
└── Đơn giản nhất?               → synchronized

Cần lock qua nhiều service/pod?
├── Redis available?             → Redisson RLock
└── Zookeeper available?         → Curator InterProcessMutex

Cần lock ở DB level?
├── Conflict thấp?               → Optimistic Lock (@Version)
└── Conflict cao / tài chính?    → Pessimistic Lock (SELECT FOR UPDATE)
```
