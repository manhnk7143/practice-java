# Interview Scenarios — Distributed System, Lock, DB (Java Edition)

> **Cách dùng:**
> - Đây là 8 tình huống thực tế (war stories) đã xảy ra ở production của các hệ thống lớn — context: **Java / Spring Boot stack**.
> - Trả lời theo phong cách phỏng vấn senior: **phân tích root cause → đề xuất giải pháp → trade-off**.
> - Viết câu trả lời trực tiếp vào section `### BẠN TRẢ LỜI:` bên dưới mỗi scenario.
> - **KHÔNG mở file `INTERVIEW_SCENARIOS_ANSWERS.md`** cho đến khi làm xong tất cả.
> - Khi xong, bro nói "review giúp t" — t sẽ review từng câu, so với đáp án "senior-level", chỉ ra điểm thiếu và bonus point.

> **Tech context giả định (Java/JVM):**
> - **Framework:** Spring Boot 3.x, Spring Data JPA / JdbcTemplate.
> - **DB:** PostgreSQL hoặc MySQL, connection pool HikariCP.
> - **Cache / Lock:** Redis với Redisson hoặc Lettuce/Jedis.
> - **Message Broker:** Apache Kafka với Spring Kafka, hoặc RabbitMQ với Spring AMQP.
> - **Resilience:** Resilience4j (circuit breaker, retry, bulkhead, rate limiter).
> - **Migration:** Flyway hoặc Liquibase.
> - **Observability:** Micrometer + Prometheus, OpenTelemetry, Spring Cloud Sleuth.

> **Tip phỏng vấn senior:** Interviewer không quan tâm bro biết "tên giải pháp". Họ muốn nghe bro:
> 1. **Hỏi lại** để clarify constraint (SLA, scale, consistency requirement).
> 2. **Suy luận từng bước** từ symptom → root cause.
> 3. **Đưa ra ít nhất 2 giải pháp** và chọn 1, kèm trade-off.
> 4. **Đề cập failure mode** của giải pháp bro chọn.
> 5. **Biết Java-specific gotcha**: JVM GC pause, `@Transactional` proxy pitfall, HikariCP pool sizing, Spring Kafka consumer rebalance.

---

## Scenario 1 — "Khách hàng bị trừ tiền 2 lần"

### Bối cảnh
- Bro là tech lead của Payment Service (Spring Boot) xử lý ~5,000 transactions/giây.
- Flow: Mobile app → API Gateway → Payment Service → Stripe (3rd party gateway) → DB ghi transaction.
- Timeout của Stripe call (RestTemplate): 10 giây. Timeout của mobile → API Gateway: 8 giây.
- Mobile có retry logic: nếu timeout thì auto retry 2 lần.

### Triệu chứng
- Customer support nhận **47 tickets** trong 1 ngày: "Tôi mua 1 đơn nhưng bị trừ 2 lần, có khi 3 lần".
- Log của Payment Service: chỉ thấy 1 record duy nhất cho mỗi order (theo grep `orderId`).
- Log của Stripe dashboard: thấy 2-3 charge records cho cùng 1 order_id.
- DB transaction table: có 2-3 row cho cùng order_id, mỗi row có `stripe_charge_id` khác nhau.

### Câu hỏi
1. **Root cause** chính xác là gì? Vẽ sequence diagram thời gian các call xảy ra.
2. Tại sao log Payment Service chỉ thấy 1 record nhưng DB có 2-3 row? (gợi ý: cách bro grep log có vấn đề)
3. Bro thiết kế **idempotency mechanism** như thế nào để fix triệt để? Cụ thể:
   - Key là gì, lưu ở đâu (DB table? Redis?), TTL bao lâu?
   - Behavior khi gặp duplicate?
   - Java implementation thế nào — interceptor, AOP, hay manual check?
4. Idempotency key nên do **client tạo** hay **server tạo**? Tại sao?
5. Failure mode của giải pháp bro: chuyện gì xảy ra nếu DB ghi idempotency record xong nhưng Stripe call fail (timeout)?
6. **Java-specific:** Nếu bro dùng `@Transactional` wrap idempotency check + Stripe call, có vấn đề gì? Tại sao không nên?

### BẠN TRẢ LỜI:
```
(viết câu trả lời ở đây)
```

---

## Scenario 2 — "Flash sale: bán 100 voucher nhưng phát ra 137 cái"

### Bối cảnh
- Marketing team chạy flash sale: 100 voucher giảm 50% lúc 12:00 trưa.
- Hệ thống dự kiến ~50,000 user click "Lấy voucher" trong 5 giây đầu.
- Stack: Spring Boot + PostgreSQL + Spring Data JPA. Code hiện tại:
```java
@Service
public class VoucherService {

    @Autowired
    private VoucherRepository voucherRepository;

    public ClaimResult claimVoucher(Long userId) {
        long count = voucherRepository.countAll();
        if (count >= 100) {
            throw new SoldOutException();
        }
        VoucherClaimed claimed = new VoucherClaimed(userId);
        voucherRepository.save(claimed);
        return new ClaimResult(true);
    }
}
```

### Triệu chứng
- Sau flash sale, DB có **137 voucher** đã phát.
- Loss: ~$1,850 (mỗi voucher trị giá $50).
- Marketing team furious. CEO hỏi "tại sao".

### Câu hỏi
1. Race condition xảy ra ở dòng nào? Vẽ timeline 2 request chạy parallel trên Tomcat thread pool.
2. Liệt kê **4 cách fix** khác nhau, mỗi cách 1-2 dòng:
   - Pessimistic lock (DB-level — `SELECT ... FOR UPDATE` với JPA `@Lock(LockModeType.PESSIMISTIC_WRITE)`)
   - Optimistic lock (JPA `@Version`)
   - Distributed lock (Redisson `RLock`)
   - Atomic operation (Redis `INCR` qua `RedisTemplate`)
3. Với scale 50k req/5s, cách nào bro chọn? Tại sao? (hint: HikariCP pool size default 10, Tomcat thread pool 200)
4. Nếu dùng Redis `INCR` counter, có vấn đề gì khi Redis crash giữa chừng? Cách handle?
5. Bro design lại API: nếu user click 2 lần (double-click), làm sao đảm bảo họ chỉ được 1 voucher?
6. **Java-specific:** `@Transactional(isolation = SERIALIZABLE)` có giải quyết được không? Trade-off gì?

### BẠN TRẢ LỜI:
```
(viết câu trả lời ở đây)
```

---

## Scenario 3 — "Distributed lock hoạt động sai: 2 worker xử lý cùng 1 file"

### Bối cảnh
- Hệ thống xử lý batch file (Spring Boot worker, deploy 10 instance): mỗi file ~5GB, thời gian process trung bình **4 phút**, max **15 phút**.
- 10 worker instance pull file từ Kafka, dùng Redis distributed lock để đảm bảo 1 file chỉ 1 worker xử lý.
- Code lock dùng Redisson:
```java
@Service
public class FileProcessor {

    @Autowired
    private RedissonClient redisson;

    public void processFile(String fileId) {
        RLock lock = redisson.getLock("lock:file:" + fileId);
        try {
            if (lock.tryLock(0, 300, TimeUnit.SECONDS)) {  // wait=0s, lease=300s
                try {
                    downloadFile(fileId);      // ~30s
                    transformData(fileId);     // ~3-13 phút (variable)
                    uploadResult(fileId);      // ~20s
                } finally {
                    lock.unlock();
                }
            }
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
        }
    }
}
```

### Triệu chứng
- Tuần này có **3 file** bị xử lý duplicate → kết quả corrupt, phải replay.
- GC log của 1 worker instance: có lần **G1 Mixed GC pause 8 giây** trước khi instance crash với OOM.
- Khi worker A bị treo lâu, worker B pickup được file đó. Sau đó worker A "tỉnh dậy" và tiếp tục.

### Câu hỏi
1. Phân tích 2 bug riêng biệt trong code trên (gợi ý: 1 về lease time, 1 về `unlock`).
2. Bug lease time: tại sao 300s (5 phút) không đủ? Tăng lên 30 phút có ổn không? Trade-off?
3. Bug unlock: chuyện gì xảy ra nếu worker A bị GC pause > lease time, worker B lấy lock, rồi worker A tỉnh dậy và gọi `lock.unlock()`? Redisson xử lý case này thế nào?
4. **Redisson Watchdog mechanism**: nếu bro gọi `lock.tryLock()` (không truyền lease time), Redisson tự động làm gì? Có an toàn 100% không?
5. **Fencing token (Martin Kleppmann)** là gì? Tại sao Redisson Watchdog vẫn không đủ an toàn cho money/inventory scenario?
6. Martin Kleppmann critique Redlock — bro có biết bài đó không? Quan điểm bro về việc dùng Redis cho distributed lock trong critical scenario (money, inventory)? Khi nào dùng ZooKeeper/etcd thay thế?
7. **Java/JVM-specific:** GC pause 8 giây là dấu hiệu gì? Bro debug và tune GC ra sao? (gợi ý: G1 vs ZGC, heap size, allocation rate)

### BẠN TRẢ LỜI:
```
(viết câu trả lời ở đây)
```

---

## Scenario 4 — "User update profile xong, F5 thấy data cũ"

### Bối cảnh
- Social app, 50M user. DB: PostgreSQL 1 primary + 3 read replicas.
- Spring Boot service đọc từ replica (dùng `AbstractRoutingDataSource` route theo annotation `@Transactional(readOnly = true)`), write vào primary.
- Replication lag trung bình: 50ms, p99: 800ms, đôi khi lên **3 giây** khi có batch job.

### Triệu chứng
- User report: "Tôi đổi avatar, refresh thấy avatar cũ. 5 giây sau F5 lại mới thấy avatar mới."
- Customer support: "fix đi không user nghĩ app bị bug."
- PM yêu cầu: read-after-write consistency cho mọi user action.

### Câu hỏi
1. Tại sao user thấy data cũ? Giải thích bằng timeline write → read và cơ chế routing của `AbstractRoutingDataSource`.
2. Liệt kê **5 cách fix**, mỗi cách 1-2 dòng:
   - Read your own writes từ primary (force route primary trong N giây)
   - Sticky session
   - Write-through cache (Redis)
   - Causal consistency với version vector
   - Wait-for-replication (semi-sync replication)
3. Mỗi cách trade-off gì? (latency, complexity, availability, JVM memory)
4. Bro chọn cách nào cho app 50M user này? Vì sao? Implement thế nào với Spring (custom annotation, AOP, ThreadLocal)?
5. Nếu PM nói "tôi muốn cả strong consistency cho profile NHƯNG vẫn dùng được replica để giảm tải primary", bro phản hồi sao? (đây là câu bẫy)
6. **Spring-specific:** `@Transactional(readOnly = true)` thực ra làm gì với JPA? Có phải nó route sang replica tự động không?

### BẠN TRẢ LỜI:
```
(viết câu trả lời ở đây)
```

---

## Scenario 5 — "Order tạo thành công nhưng email không gửi, hoặc ngược lại"

### Bối cảnh
- E-commerce. 2 service riêng: `OrderService` (Spring Boot + PostgreSQL), `NotificationService` (consume từ Kafka).
- Flow trong `OrderService`:
```java
@Service
public class OrderService {

    @Autowired private OrderRepository orderRepository;
    @Autowired private KafkaTemplate<String, OrderEvent> kafkaTemplate;

    @Transactional
    public Order createOrder(OrderPayload payload) {
        Order order = orderRepository.save(new Order(payload));
        kafkaTemplate.send("order_created", new OrderEvent(order));
        return order;
    }
}
```

### Triệu chứng
Sau 1 tháng, data analyst phát hiện:
- **0.3% order** có trong DB nhưng **không có event** trên Kafka → user không nhận email confirm.
- **0.05% event** có trên Kafka nhưng **không có order** trong DB → email gửi nhầm cho user về order không tồn tại.

### Câu hỏi
1. Phân tích 2 failure mode dẫn đến 2 hiện tượng trên. Vẽ sequence của failure.
2. Đây là vấn đề kinh điển có tên gì? (gợi ý: 2 chữ)
3. **Spring-specific:** Code trên dùng `@Transactional` và `kafkaTemplate.send()` bên trong. Phân tích chính xác **khi nào** Kafka send xảy ra — trước hay sau commit? Tại sao đây là bug?
4. Tại sao **không thể** giải quyết bằng cách "wrap cả DB insert + Kafka publish vào 1 transaction"? (gợi ý: 2PC/XA, Kafka transactions)
5. **Kafka Transactions** (Spring `KafkaTransactionManager` + `ChainedKafkaTransactionManager`) có giải quyết được không? Hạn chế?
6. Giới thiệu **Outbox Pattern** chi tiết:
   - Schema bảng outbox
   - Code Spring flow trong transaction
   - Component nào đọc outbox và publish lên Kafka? (Spring `@Scheduled` poller vs Debezium CDC)
   - Đảm bảo at-least-once hay exactly-once?
7. Khi consumer `NotificationService` nhận duplicate event (vì at-least-once), làm sao đảm bảo không gửi email 2 lần? Implement với Spring Kafka thế nào?
8. Bonus: `TransactionalEventListener` của Spring có phải là Outbox không? Khi nào dùng được, khi nào không?

### BẠN TRẢ LỜI:
```
(viết câu trả lời ở đây)
```

---

## Scenario 6 — "DB monitor báo deadlock liên tục, transaction phải retry"

### Bối cảnh
- Banking app (Spring Boot). 2 endpoint:
  - `POST /transfer`: A chuyển tiền cho B. Update balance của A → update balance của B.
  - `POST /admin/refund`: refund cho user. Update balance user → update balance admin pool.
- DB: PostgreSQL, default isolation = `READ COMMITTED`.

### Triệu chứng
- Monitoring báo **~50 deadlock/giờ** vào giờ cao điểm.
- App có `@Retryable` (Spring Retry) trên `DeadlockLoserDataAccessException`, nhưng latency p99 tăng từ 200ms lên **2.5 giây**.
- Một số transaction retry 5 lần vẫn fail → user thấy lỗi "Try again".
- HikariCP active connection tăng cao → connection pool gần exhaust.

### Câu hỏi
1. Tại sao deadlock xảy ra? Vẽ scenario cụ thể: transaction T1 chuyển A→B, transaction T2 chuyển B→A, chạy parallel trên 2 Tomcat thread.
2. Tại sao `READ COMMITTED` không giúp tránh deadlock này? (deadlock có liên quan đến isolation level không?)
3. Giải pháp **lock ordering** hoạt động ra sao? Cụ thể code Java/JPA phải làm gì?
4. Nếu `transfer` và `refund` lock theo thứ tự khác nhau, lock ordering có cứu được không?
5. Có scenario nào lock ordering không đủ, phải dùng **`SELECT ... FOR UPDATE NOWAIT`** hoặc **PostgreSQL advisory lock** (`pg_advisory_xact_lock`)?
6. **Spring-specific:** Bro dùng `@Transactional` wrap method `transfer()`. Nhưng có 1 HTTP call ra external (notify partner bank) ở giữa. Điều gì xảy ra với DB connection và HikariCP pool? Cách tránh?
7. Bonus: `@Transactional` của Spring là proxy-based — có pitfall gì khi gọi method `@Transactional` từ method khác trong cùng class?

### BẠN TRẢ LỜI:
```
(viết câu trả lời ở đây)
```

---

## Scenario 7 — "Cache expire lúc traffic peak, DB chết"

### Bối cảnh
- News site (Spring Boot), trang chủ load top-10 article. Cache trong Redis qua `@Cacheable`, TTL 60 giây.
- Traffic bình thường: 5,000 RPS.
- Cache hit ratio: 99.9%.

### Triệu chứng
- 12:00:00 đúng giờ: cache hết hạn.
- 12:00:00 → 12:00:02: **5,000 request cùng lúc** miss cache → cùng query DB.
- HikariCP pool (50 connection) exhausted → DB CPU 100% → service down 4 phút.

### Câu hỏi
1. Hiện tượng này có tên gì? (2 tên phổ biến)
2. Phân biệt với 2 vấn đề tương tự:
   - **Cache penetration** (truy vấn key không tồn tại)
   - **Cache avalanche** (nhiều key expire cùng lúc)
3. Liệt kê **4 giải pháp** chống stampede:
   - Single-flight / request coalescing (Caffeine `LoadingCache` có sẵn)
   - Probabilistic early expiration (XFetch)
   - Stale-while-revalidate
   - Distributed lock khi rebuild (Redisson `RLock`)
4. Phân tích từng cách: complexity, correctness (có thể trả stale data không?), implementation với Spring.
5. **Spring `@Cacheable` mặc định có chống stampede không?** Có flag nào bật được? (gợi ý: `sync = true`)
6. Bro chọn cách nào cho news site? Bonus: làm sao test stampede trước khi đẩy production? (JMeter, Gatling)
7. **Java-specific:** Caffeine cache (L1 in-process) + Redis (L2) — kiến trúc 2-tier, pros/cons?

### BẠN TRẢ LỜI:
```
(viết câu trả lời ở đây)
```

---

## Scenario 8 — "Migrate schema cho table 800M row, không được downtime"

### Bối cảnh
- Table `users` có **800 triệu row**, đang được đọc/ghi liên tục (10k RPS).
- Yêu cầu: thêm column `phone_country_code VARCHAR(5) NOT NULL DEFAULT '+84'`.
- Direct `ALTER TABLE` ước tính lock table **~6 giờ** → không thể downtime (SLA 99.99%).
- Stack: Spring Boot + PostgreSQL + Flyway cho migration.

### Câu hỏi
1. Tại sao `ALTER TABLE ADD COLUMN NOT NULL DEFAULT` trên Postgres lại lock lâu? (gợi ý: phụ thuộc version Postgres)
2. **Flyway pitfall:** nếu bro để Flyway chạy `ALTER TABLE` này lúc app startup, điều gì xảy ra? Tại sao production migration **không bao giờ** chạy qua Flyway auto-migrate?
3. Plan migration **zero-downtime** chi tiết, theo 6 phase:
   - Phase 1: Add column nullable
   - Phase 2: Dual-write (code Spring ghi cả cũ + mới — dùng feature flag)
   - Phase 3: Backfill historical data
   - Phase 4: Validate
   - Phase 5: Switch read path
   - Phase 6: Cleanup (drop old, add NOT NULL constraint)
4. Backfill 800M row: bro chạy 1 query `UPDATE users SET phone_country_code = '+84'`? Tại sao không? Cách chạy đúng (batch job Spring Batch hoặc plain JDBC)?
5. Trong dual-write phase, làm sao đảm bảo code mới deploy chạy cùng code cũ không bị break? (rolling deploy, blue-green)
6. Nếu giữa phase 3 (backfill), bro phát hiện bug và muốn rollback, làm sao?
7. Bonus: tool nào hỗ trợ online schema migration? (pt-online-schema-change, gh-ost, pg_repack...) Khác nhau gì? Flyway vs Liquibase trong context này?

### BẠN TRẢ LỜI:
```
(viết câu trả lời ở đây)
```

---

## Bonus Scenario — "End-to-end: Thiết kế hệ thống đặt vé máy bay (Java microservices)"

### Yêu cầu
Thiết kế hệ thống đặt vé máy bay với các requirement:
- 100M user, 10k booking/giây ở peak.
- Mỗi chuyến bay có giới hạn ghế cố định (không được overbook).
- User chọn ghế → giữ ghế 10 phút để thanh toán → nếu không thanh toán thì release.
- Tích hợp với 5 payment gateway khác nhau (mỗi cái có thể down).
- Sau khi book thành công: gửi email, gửi SMS, update loyalty point.
- Stack: Spring Boot microservices, Kubernetes, PostgreSQL, Redis, Kafka.

### Câu hỏi (chỉ vẽ kiến trúc + chỉ ra 5 điểm quan trọng)
1. Architecture diagram (high-level) — list các microservice, DB, message broker.
2. Cách xử lý **giữ ghế 10 phút** (TTL booking) — dùng gì? (Redis với Redisson? DB row với expires_at?)
3. Cách tránh **overbook** khi nhiều user cùng chọn 1 ghế (Redis SETNX? DB unique constraint? Cả hai?).
4. Cách handle **payment gateway timeout** (idempotency) — Resilience4j circuit breaker, retry, fallback giữa 5 gateway.
5. Cách đảm bảo **email/SMS/loyalty** đều được gửi sau khi book thành công, ngay cả khi 1 service down (Outbox + Debezium + Kafka).

### BẠN TRẢ LỜI:
```
(vẽ kiến trúc bằng ASCII hoặc mô tả + giải thích 5 điểm)
```

---

## Khi xong

1. Lưu file.
2. Nói với t: "review giúp t scenario X" (cụ thể số) hoặc "review tất cả".
3. T sẽ so với đáp án trong [INTERVIEW_SCENARIOS_ANSWERS.md](INTERVIEW_SCENARIOS_ANSWERS.md), chỉ ra:
   - ✅ Điểm đã đúng (senior-level)
   - ⚠️ Điểm còn thiếu / hiểu sai
   - 🎯 Bonus point nếu mention được (interviewer sẽ ấn tượng)
   - 📝 Cách nói lại cho gọn / sharp hơn trong phỏng vấn
