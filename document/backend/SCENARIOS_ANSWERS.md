# Interview Scenarios — Senior-level Answers (Java Edition)

> ⚠️ **STOP**. Đây là đáp án. Chỉ mở khi bro đã trả lời xong [INTERVIEW_SCENARIOS_PRACTICE.md](INTERVIEW_SCENARIOS_PRACTICE.md).
>
> Mỗi scenario có:
> - **Root cause** (cách giải thích sharp nhất)
> - **Solution chính** + 2-3 alternative
> - **Trade-off table**
> - **🎯 Bonus point** — câu nói/khái niệm impress interviewer
> - **☕ Java-specific** — Spring/JVM gotcha mà chỉ Java developer biết
> - **❌ Bẫy/Hiểu sai** — junior thường rơi vào

---

## Scenario 1 — Double Charge

### Root cause (timeline)
```
T+0.0s: Mobile gửi request charge $100
T+0.0s: API Gateway nhận, forward Payment Service
T+0.0s: Payment Service gọi Stripe (RestTemplate timeout 10s)
T+8.0s: API Gateway timeout (8s < Stripe 10s) → trả 504 cho Mobile
T+8.0s: Mobile thấy 504 → auto retry → gửi request 2
T+8.0s: Payment Service (request 2) lại gọi Stripe → charge LẦN 2
T+9.5s: Stripe xử lý xong request 1 → trả success → Payment Service ghi DB
T+11.0s: Stripe xử lý xong request 2 → trả success → Payment Service ghi DB
```

→ **Root cause: timeout không đối xứng giữa các layer**, kết hợp với **mobile retry mù** và **không có idempotency**.

### Tại sao log Payment Service chỉ thấy 1 record?
**Câu hỏi bẫy.** Log Payment Service thấy 2-3 record. Junior thường nói "chỉ 1 record vì mobile retry không gọi tới được" — sai. Đúng là: dev grep log bằng `orderId`, nhưng mỗi retry tạo `requestId` (Spring Sleuth `traceId`) mới nên không liên kết được. → Phải log thêm **correlation_id** từ mobile (idempotency_key) hoặc dùng MDC để propagate.

### Idempotency mechanism (production-grade)

**Schema (Postgres):**
```sql
CREATE TABLE idempotency_keys (
  key VARCHAR(64) PRIMARY KEY,           -- client-generated UUID
  request_hash VARCHAR(64) NOT NULL,     -- SHA-256 của request body
  response_status INT,
  response_body JSONB,
  status VARCHAR(20) NOT NULL,           -- 'IN_PROGRESS' | 'COMPLETED' | 'FAILED'
  created_at TIMESTAMP DEFAULT NOW(),
  expires_at TIMESTAMP NOT NULL          -- TTL 24h
);
CREATE INDEX ON idempotency_keys(expires_at);
```

**Spring implementation (interceptor + service):**
```java
@Service
@RequiredArgsConstructor
public class IdempotencyService {

    private final JdbcTemplate jdbc;

    public Optional<CachedResponse> tryAcquire(String key, String requestHash) {
        // Atomic INSERT ... ON CONFLICT DO NOTHING
        int inserted = jdbc.update("""
            INSERT INTO idempotency_keys (key, request_hash, status, expires_at)
            VALUES (?, ?, 'IN_PROGRESS', NOW() + INTERVAL '24 hours')
            ON CONFLICT (key) DO NOTHING
            """, key, requestHash);

        if (inserted == 1) {
            return Optional.empty();  // bro là người đầu tiên, tiếp tục xử lý
        }

        // Đã tồn tại — return cached response hoặc throw conflict
        IdempotencyRecord existing = jdbc.queryForObject(
            "SELECT * FROM idempotency_keys WHERE key = ?",
            new IdempotencyRowMapper(), key);

        if (!existing.getRequestHash().equals(requestHash)) {
            throw new IdempotencyKeyMisuseException("Key reused with different payload");
        }
        if ("IN_PROGRESS".equals(existing.getStatus())) {
            throw new RequestInProgressException();  // 409
        }
        return Optional.of(new CachedResponse(existing.getResponseStatus(), existing.getResponseBody()));
    }

    public void complete(String key, int status, String body) {
        jdbc.update("UPDATE idempotency_keys SET status='COMPLETED', response_status=?, response_body=?::jsonb WHERE key=?",
            status, body, key);
    }
}
```

Wrapping với AOP interceptor để áp dụng cho mọi `@Idempotent` endpoint là pattern hay.

### Client tạo hay server tạo idempotency key?
**Client tạo** (mobile sinh UUID v4). Lý do:
- Nếu server tạo: client retry không có cách reference key cũ → server không nhận ra retry → vẫn duplicate.
- Stripe, PayPal, Adyen đều bắt client gửi `Idempotency-Key` header.

### Failure mode
**"DB ghi key xong nhưng Stripe call fail" — chuyện gì xảy ra?**
- Status còn `IN_PROGRESS`. Client retry → server trả 409. **Bad UX.**
- **Fix:** Có background job (Spring `@Scheduled`) quét `IN_PROGRESS` quá X phút → check Stripe API status → update lại. Hoặc dùng `expires_at` ngắn cho `IN_PROGRESS` (5 phút), expired thì cho retry.

### ☕ Java/Spring-specific
**Câu hỏi 6 — Tại sao KHÔNG dùng `@Transactional` wrap idempotency check + Stripe call:**
- `@Transactional` mở DB transaction → giữ HikariCP connection.
- Stripe HTTP call mất 5-10s → connection bị giữ 5-10s.
- 100 concurrent request → 100 connection bị giữ → HikariCP pool (default 10) exhaust → toàn bộ service down.
- **Quy tắc vàng:** **không bao giờ làm HTTP call ngoài trong `@Transactional`**.
- **Fix:** Transaction 1 (ngắn) — INSERT idempotency `IN_PROGRESS`. Gọi Stripe ngoài transaction. Transaction 2 (ngắn) — UPDATE result.

### 🎯 Bonus point
- **Forward idempotency_key xuống Stripe**: Stripe có header `Idempotency-Key` → ngay cả nếu Payment Service crash giữa chừng, retry với cùng key sẽ không charge thêm. **Idempotency phải end-to-end**, không chỉ 1 layer.
- **Timeout budget**: outer timeout PHẢI > inner timeout. Mobile 8s nhưng Stripe 10s là design sai — phải Mobile 15s, Gateway 12s, Stripe 10s (descending).
- **Stripe webhook async**: trong production nên gọi async + nhận webhook, không dùng sync request-response cho payment.
- **Spring Retry** với `@Retryable` cần config `recover` method và only retry idempotent operation — naive retry trên non-idempotent = disaster.

### ❌ Junior trap
- Đề xuất "thêm `unique constraint` trên `order_id`" → không hết, vì mỗi charge là 1 transaction khác.
- Đề xuất "tăng timeout mobile lên 30s" → không fix root cause.
- Quên đề cập: payload hash để chống misuse idempotency key.
- Wrap toàn bộ flow trong `@Transactional` (kinh điển junior Java).

---

## Scenario 2 — Flash Sale Race Condition

### Race condition timeline
```
Tomcat thread-1 (Req A): countAll() → 99
Tomcat thread-2 (Req B): countAll() → 99 (đọc cùng lúc)
Tomcat thread-1: count < 100 → save()
Tomcat thread-2: count < 100 → save()
→ DB có 101 row, vượt limit
```
Với 50k req parallel trên Tomcat thread pool (200 thread), gap giữa SELECT và INSERT lớn → **37 dư**.

### 4 cách fix

| Cách | Code Java/Spring | Trade-off |
|---|---|---|
| **Pessimistic lock** | `@Lock(LockModeType.PESSIMISTIC_WRITE) @Query("SELECT v FROM Voucher v")` + transaction | Lock cả bảng → serialize → connection pool drain |
| **Optimistic (JPA `@Version`)** | `@Version Long version;` + retry on `OptimisticLockException` | Không lock nhưng conflict rate cao → retry storm |
| **Distributed lock Redisson** | `RLock lock = redisson.getLock("voucher"); lock.lock();` | Single point Redis quá tải; lock 50k req không khả thi |
| **Atomic counter Redis** | `redisTemplate.opsForValue().increment("voucher:count")` | **Best**: O(1), Redis xử lý 100k/s easy, không cần lock |

### Cho 50k req/5s, chọn cách nào?
**Atomic counter trên Redis.**

```java
@Service
@RequiredArgsConstructor
public class VoucherService {

    private final StringRedisTemplate redis;
    private final KafkaTemplate<String, VoucherClaim> kafka;

    private static final String COUNTER_KEY = "voucher:flash_sale:count";
    private static final long LIMIT = 100;

    public ClaimResult claimVoucher(Long userId) {
        // 1. Dedupe per user (chống double-click)
        Boolean firstClaim = redis.opsForValue()
            .setIfAbsent("voucher:claimed:" + userId, "1", Duration.ofDays(1));
        if (Boolean.FALSE.equals(firstClaim)) {
            return ClaimResult.alreadyClaimed();
        }

        // 2. Atomic increment + check
        Long current = redis.opsForValue().increment(COUNTER_KEY);
        if (current == null || current > LIMIT) {
            redis.opsForValue().decrement(COUNTER_KEY);          // rollback
            redis.delete("voucher:claimed:" + userId);            // release dedupe
            return ClaimResult.soldOut();
        }

        // 3. Persist async to DB
        kafka.send("voucher_claimed", new VoucherClaim(userId, current));
        return ClaimResult.success();
    }
}
```

**Tại sao không lock:** Lock serialize 50k req → 50k × 2ms = 100s. Counter atomic = 50k req parallel.

**Java/HikariCP detail:** Pool default 10 connection. Pessimistic lock 50k req → 50k row lock wait → connection pool exhaust trong vài giây → toàn service freeze. Counter Redis không đụng DB → DB untouched.

### Redis crash giữa chừng?
- Mất voucher counter → có thể phát thêm dư.
- **Fix:**
  - Redis **AOF + fsync everysec** → mất tối đa 1 giây.
  - Pre-populate counter trước flash sale (warm up).
  - Cron job (Spring `@Scheduled`) reconcile: count DB row, so với Redis counter, alert nếu lệch.
  - Critical: dùng **Redis Sentinel/Cluster**, không single instance.

### Chống double-click — code mẫu đã có ở trên (`setIfAbsent`).

### ☕ Java/Spring-specific
**Câu hỏi 6 — `@Transactional(isolation = SERIALIZABLE)`:**
- Trên Postgres, SERIALIZABLE dùng SSI (Serializable Snapshot Isolation) — detect conflict và rollback.
- 50k concurrent: conflict rate ~100% → mọi transaction rollback → `CannotSerializeTransactionException` → Spring Retry → retry storm → DB sập.
- **Không khả thi cho hot path.** Chỉ dùng cho transaction critical low-frequency.

### 🎯 Bonus point
- **"Inventory hold pattern"**: thay vì commit thẳng, hold 30s rồi confirm. Stripe Stocks/Booking.com dùng pattern này.
- **Pre-allocation**: chia 100 voucher thành 10 partition × 10 voucher, mỗi instance Redis 1 partition → scale ngang.
- **Hot key problem**: counter key bị hot → Redis cluster vẫn route về 1 node. Cách: hash-tag để chia shard `{flash_sale:1}`, `{flash_sale:2}`.
- **Đo p99 latency** trước, đừng tin "DB lock cũng được" — phải có data load test (JMeter/Gatling).
- **Resilience4j RateLimiter** ở API gateway: chặn từ đầu trước khi 50k đến service.

### ❌ Junior trap
- "Dùng `SELECT FOR UPDATE`" → đúng correctness nhưng wrong scale.
- "Add unique constraint" → không giải quyết được limit count.
- Quên scenario double-click.
- "Synchronize method" → JVM lock, chỉ work trong 1 instance, multi-instance vẫn race.

---

## Scenario 3 — Distributed Lock Pitfall (Redisson)

### Bug 1: Lease time ngắn hơn process time
Process có thể chạy max 15 phút. `tryLock(0, 300, SECONDS)` → lease 300s = 5 phút.
- Worker A lấy lock, sau 5 phút lease expire (Redis xóa key tự động) → worker B thấy không có lock → lấy lock → cả 2 chạy parallel.

### Bug 2: Worker A "tỉnh dậy" và unlock của worker B
- Worker A bị G1 GC pause 8s (heap fragmentation hoặc allocation rate cao).
- Sau lease, lock thuộc về worker B.
- Worker A tỉnh, vào `finally`, `lock.unlock()` → Redisson **check thread ownership token** (internal). Redisson **không** unlock được vì token không match → no-op.

**Quan trọng:** Redisson đã handle bug 2 sẵn (mỗi `RLock` lưu `UUID + threadId` làm token, Lua script unlock chỉ chạy nếu token match). Nếu bro dùng raw `redis.set/del` thay vì Redisson → mới bị bug 2.

→ Vẫn còn bug 1 (lease expire khi đang process).

### Tăng lease lên 30 phút có ổn không?
**Không.** Trade-off:
- Quá ngắn → expire khi đang process (bug 1).
- Quá dài → khi worker thật sự chết (OOM/kill -9), lock bị giữ 30 phút → file kẹt 30 phút.
- Không có lease "đúng" — đây là **inherent limitation của TTL-based lock**.

### Redisson Watchdog (câu 4)
Nếu gọi `lock.tryLock()` **không truyền lease time** (chỉ `tryLock()` hoặc `tryLock(waitTime, timeUnit)`):
- Redisson tự gán **default lease = 30s**.
- Background watchdog thread renew lease mỗi **10s** (1/3 lease) miễn là JVM còn sống.
- Nếu worker chết → watchdog stop → lease expire sau 30s → worker khác lấy được.

**An toàn 100%?** **Không**:
- Nếu worker bị **STW GC pause > 30s**, watchdog thread cũng pause → lease expire → worker B lấy lock → khi A tỉnh dậy, nó vẫn nghĩ mình giữ lock và tiếp tục write data → **race condition**.
- Redisson check token khi unlock, nhưng KHÔNG check token trước mỗi write (responsibility của application code).

### Fencing token (Martin Kleppmann) — câu 5

**Fix tốt nhất.** Mỗi lần grant lock, generate **monotonically increasing token**:
```
T1: Worker A gets lock, token = 33
T1+8s: A GC pause
T2: Worker B gets lock, token = 34, writes to storage with token=34
T2+1s: A tỉnh dậy, writes to storage with token=33 → STORAGE REJECTS vì 33 < 34
```

**Quan trọng:** storage (DB/S3/etc.) phải support fencing:
- DB: thêm column `lock_token`, mỗi UPDATE `WHERE lock_token < ?`.
- S3: `If-Match: ETag` (conditional write).

**Chỉ dùng lease/heartbeat không an toàn 100%** vì GC pause bất ngờ.

Redisson không cung cấp fencing token native — bro phải implement (sinh từ ZooKeeper sequential znode, hoặc Postgres sequence, hoặc Redis `INCR`).

### Quan điểm về Redlock (câu 6)
Martin Kleppmann ("How to do distributed locking", 2016):
- Redlock **không safe** cho correctness scenario (money, inventory) vì:
  - Clock drift giữa các Redis node có thể vi phạm mutual exclusion.
  - Process pause (GC, IO) → lock expire mà process không biết.
- **An toàn cho efficiency** (giảm duplicate work, không phải correctness).

Antirez (Redis author) phản biện: Redlock OK nếu hệ thống tolerate occasional violation.

**Đối với critical** (money, inventory):
- **ZooKeeper / etcd**: session ephemeral node — khi client chết, session disconnect → znode auto-delete → safer than TTL.
- **DB lock**: `SELECT FOR UPDATE` hoặc Postgres advisory lock.
- **Hoặc chấp nhận redundancy**: thiết kế **idempotent downstream** nên dù 2 worker chạy cùng, kết quả vẫn đúng. Đây là chiến lược ưu tiên ở scale.

### ☕ Java/JVM-specific — câu 7 (GC pause 8s)

**Dấu hiệu:**
- G1 Mixed GC pause 8s = nghiêm trọng. Bình thường p99 GC nên < 200ms.
- 8s + OOM crash → **memory leak** hoặc **allocation rate quá cao**.

**Debug:**
1. **GC log**: bật `-Xlog:gc*:file=gc.log:time,uptime,level,tags`.
2. **Heap dump**: `-XX:+HeapDumpOnOutOfMemoryError` → phân tích bằng MAT/VisualVM → tìm leak.
3. **Tracking allocation**: JFR (Java Flight Recorder), Async-profiler.

**Tune:**
- Tăng heap nếu working set thực sự lớn (`-Xmx`).
- **G1**: tune `-XX:MaxGCPauseMillis=200` (mục tiêu pause time).
- **ZGC** (JDK 17+): pause < 10ms ngay cả với heap 100GB → recommended cho low-latency service.
- **Shenandoah**: tương tự ZGC.
- Giảm allocation: reuse object, dùng object pool cho hot path (cẩn thận với escape analysis).
- Container: set `-XX:MaxRAMPercentage=75` thay vì hardcode Xmx.

**Quan trọng cho lock context:** Nếu service xử lý 5GB file → tăng heap đến mức không trigger Mixed GC. Hoặc switch ZGC. GC pause 8s = root cause của lock pitfall.

### 🎯 Bonus point
- Đề cập **fencing token** = đỉnh cao senior.
- Phân biệt **safety vs liveness**: lease trade-off chính là safety vs liveness.
- "Lock = optimization, không phải correctness primitive" — nên thiết kế **idempotent operation** ở downstream để dù lock fail, kết quả vẫn đúng.
- **ShedLock** (Java library cho `@Scheduled` job) — đơn giản, dùng DB/Redis backend, fit cho cron job đơn giản, KHÔNG fit cho long-running task.
- **ZGC cho low-latency service** — nói được điều này là bonus lớn cho phỏng vấn Java senior.

### ❌ Junior trap
- "Tăng lease là xong" → không fix bug.
- "Redisson đã handle hết" → đúng cho Bug 2, sai cho Bug 1 + GC pause.
- Không phân biệt Redis Sentinel vs Redlock vs ZooKeeper.
- Không biết GC pause có thể vi phạm distributed lock invariant.

---

## Scenario 4 — Read-After-Write Inconsistency

### Tại sao thấy data cũ
```
T+0: Client write avatar → primary (commit ok)
T+5ms: Client F5 → HTTP request có @Transactional(readOnly = true)
       → AbstractRoutingDataSource route đến replica 2
T+5ms: Replica 2 còn lag 200ms → trả avatar cũ
T+200ms: Replication arrives → next F5 thấy mới
```

### 5 cách fix

| Cách | Cơ chế | Trade-off |
|---|---|---|
| **Read from primary** | Sau write, route primary trong N giây | Đơn giản, primary chịu tải nặng nếu nhiều user |
| **Sticky session** | Route user-A luôn đến replica-X | Cần persistent connection; replica X down → re-route |
| **Write-through cache** | Update cache khi write; read từ cache trước | Cache invalidation phức tạp; multi-DC khó |
| **Version vector / causal** | Client lưu version sau write; read kèm version; replica wait đến khi đủ version | Strong consistency, latency cao; cần client cooperate |
| **Semi-sync replication** | Write commit khi ≥ 1 replica đã apply | Latency write cao; replica xa địa lý → write chậm |

### Cách nào cho 50M user?
**Hybrid: "Read your writes" pattern với Spring AOP.**

```java
@Component
@Aspect
public class RouteDataSourceAspect {

    @Around("@annotation(org.springframework.transaction.annotation.Transactional)")
    public Object route(ProceedingJoinPoint pjp) throws Throwable {
        Long userId = SecurityContextHolder.getContext().getAuthentication().getUserId();
        Long lastWriteMs = WriteTracker.getLastWriteTime(userId);  // Redis hoặc cookie
        boolean recentWrite = lastWriteMs != null && (System.currentTimeMillis() - lastWriteMs) < 10_000;

        if (recentWrite) {
            DataSourceContextHolder.set(DataSourceType.PRIMARY);
        }
        try {
            return pjp.proceed();
        } finally {
            DataSourceContextHolder.clear();
        }
    }
}
```

- Sau khi user write, set `lastWriteMs` cho user (Redis với TTL 10s).
- Request đọc trong 10s → force primary; sau 10s → replica.
- Đa số user không write thường xuyên → 99% read vẫn vào replica → primary không bị overload.

### Câu bẫy: "Strong consistency NHƯNG vẫn dùng replica"
**Trả lời thẳng:** Không thể có cả hai cùng lúc. Choices:
- (a) Strong consistency → primary only.
- (b) Replica → accept some staleness.
- (c) Synchronous replication → strong consistency nhưng replica chậm (write latency cao).

Nếu PM ép, đề xuất:
- Đo lại **thực tế user impact**: % user gặp stale, ảnh hưởng business thế nào.
- Có thể chấp nhận stale cho hầu hết field, chỉ "read your write" với field critical (avatar, profile_name).
- CDN cache với invalidation push → user A xem profile mình từ session local.

### ☕ Spring-specific — câu 6

**`@Transactional(readOnly = true)` thực ra làm gì với JPA:**
- Hibernate: set flush mode = `MANUAL` → không flush dirty check → faster.
- Connection: set `connection.setReadOnly(true)` → driver hint (Postgres không enforce, MySQL có thể optimize).
- **KHÔNG tự động route sang replica.** Routing là logic riêng — thường là `AbstractRoutingDataSource` + AOP/annotation custom (như `@ReadOnly` / `@UseReplica`).

Junior tưởng `readOnly = true` magic route → sai.

### 🎯 Bonus point
- **Đề cập consistency model**: strong, eventual, causal, read-your-writes, monotonic reads.
- **PACELC**: cho dù không có partition, vẫn phải trade latency vs consistency.
- **Spanner/CockroachDB**: TrueTime/HLC để có external consistency mà vẫn scale.
- "Đo trước khi fix" — có thể không phải bug, mà p99.9 latency 3s là chấp nhận được nếu chỉ 0.01% user gặp.
- **ProxySQL / HAProxy** ở DB layer làm routing thay vì app — pros: centralize logic. Cons: app không biết context user.

### ❌ Junior trap
- "Xóa replica đi cho gọn" → mất read scale.
- "Tăng replication speed" → không deterministic, vẫn có lag.
- "Cache 5s ở client" → không fix, chỉ delay.
- "`readOnly = true` route sang replica" → sai.

---

## Scenario 5 — Dual Write Problem

### 2 Failure mode

**Failure 1: Order có, event không**

Spring `@Transactional` flow:
```
T+0: Spring proxy mở transaction
T+1: orderRepository.save() → INSERT (chưa commit, trong transaction)
T+2: kafkaTemplate.send() → gửi event NGAY (không chờ commit!)
T+3: Method return → Spring commit transaction → COMMIT OK
```

Vấn đề thực tế xảy ra:
- **Case A**: Kafka send thành công NHƯNG commit fail (DB constraint violation, network blip) → Event đã đi, order không tồn tại.
- **Case B**: Kafka broker down lúc T+2 → `kafkaTemplate.send()` throw exception → `@Transactional` rollback → ngược lại order không có, event cũng không có. Chỗ này OK.
- **Case C (phổ biến nhất)**: `kafkaTemplate.send()` là async (return Future) — không throw tức thì → commit DB OK nhưng Kafka send fail silent → Order trong DB, event mất.

**Failure 2: Event có, order không** = Case A ở trên.

### Tên vấn đề
**Dual write problem** (hay **Distributed write**).

### Spring `@Transactional` + `kafkaTemplate.send()` chi tiết — câu 3

**Khi nào Kafka send xảy ra:** ngay tại dòng code, KHÔNG chờ commit.

Vì sao bug:
- Spring `@Transactional` commit ở cuối method (sau khi method return).
- Kafka send chạy giữa method → đi trước commit.
- Nếu commit fail → Kafka đã có event không hợp lệ.

### Tại sao không "wrap cả 2 vào 1 transaction"?
- DB transaction là local DB.
- Kafka không tham gia 2PC với PostgreSQL.
- 2PC (XA transaction) exists nhưng:
  - Performance kém (sync coordinator).
  - Failure khi coordinator chết → in-doubt transaction.
  - JTA/Atomikos rất phức tạp, ít team hiện đại dùng.

### Kafka Transactions — câu 5

Spring `KafkaTransactionManager` + `ChainedKafkaTransactionManager`:
- Kafka có transaction native (`producer.beginTransaction()`, `producer.commitTransaction()`).
- `ChainedKafkaTransactionManager` chain DB transaction + Kafka transaction.
- **Best-effort 2PC**: commit DB trước, commit Kafka sau (hoặc ngược lại). Nếu cái sau fail → cái trước đã commit không rollback được.
- **Vẫn không phải atomic** — chỉ là "narrow window" thay vì wide.

→ **Outbox pattern vẫn là solution đúng đắn.**

### Outbox Pattern

**Schema:**
```sql
CREATE TABLE outbox (
  id BIGSERIAL PRIMARY KEY,
  aggregate_type VARCHAR(50),  -- 'order'
  aggregate_id VARCHAR(50),    -- order_id
  event_type VARCHAR(50),      -- 'order_created'
  payload JSONB,
  created_at TIMESTAMP DEFAULT NOW(),
  published_at TIMESTAMP NULL  -- NULL = chưa publish
);
CREATE INDEX ON outbox(published_at) WHERE published_at IS NULL;
```

**Code Spring:**
```java
@Service
@RequiredArgsConstructor
public class OrderService {

    private final OrderRepository orderRepository;
    private final OutboxRepository outboxRepository;

    @Transactional
    public Order createOrder(OrderPayload payload) {
        Order order = orderRepository.save(new Order(payload));
        OutboxEntry entry = OutboxEntry.builder()
            .aggregateType("order")
            .aggregateId(order.getId().toString())
            .eventType("order_created")
            .payload(toJson(order))
            .build();
        outboxRepository.save(entry);
        return order;
        // Spring commit cả 2 INSERT trong cùng transaction
    }
}
```

**Relay (2 cách):**

**Cách A: Polling worker** (đơn giản, scale vừa)
```java
@Component
public class OutboxPublisher {

    @Scheduled(fixedDelay = 100)  // mỗi 100ms
    public void publishPending() {
        List<OutboxEntry> pending = outboxRepository.findUnpublished(PageRequest.of(0, 100));
        for (OutboxEntry entry : pending) {
            kafkaTemplate.send(entry.getEventType(), entry.getAggregateId(), entry.getPayload())
                .whenComplete((result, ex) -> {
                    if (ex == null) {
                        outboxRepository.markPublished(entry.getId());
                    }
                });
        }
    }
}
```
**Pitfall:** Multi-instance polling cùng lúc → duplicate. Cần `SELECT ... FOR UPDATE SKIP LOCKED` hoặc ShedLock.

**Cách B: Debezium CDC** (production-grade)
- Debezium đọc Postgres WAL (logical replication) → emit event lên Kafka tự động.
- Không cần code Spring polling.
- Lag thấp hơn (real-time stream).
- Tối ưu cho high-throughput.

**Đảm bảo:** **At-least-once** (event có thể publish 2 lần nếu relay crash sau publish, trước update).

### Consumer dedupe (Spring Kafka) — câu 7

```java
@KafkaListener(topics = "order_created")
@Transactional
public void handleOrderCreated(OrderEvent event) {
    try {
        processedEventRepository.save(new ProcessedEvent(event.getId()));
        // Unique constraint trên event_id → duplicate insert sẽ throw
        sendConfirmationEmail(event);
    } catch (DataIntegrityViolationException e) {
        log.info("Duplicate event {}, skipped", event.getId());
        // ack message, không retry
    }
}
```

Hoặc: dùng external service (SendGrid) có idempotency native (`X-Message-Id`).

### Cách khác Outbox — câu 6 detail

- **Listen/Notify Postgres**: `LISTEN` channel, trigger NOTIFY khi insert order → service listen → publish. Nhược: nếu service down lúc notify → mất event.
- **CDC (Debezium, Maxwell)**: đã giải thích ở trên.
- **Event Sourcing**: thay vì DB row + event, store chỉ event. Event là source of truth.

### ☕ Spring-specific — câu 8

**`@TransactionalEventListener`:**
```java
@TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT)
public void onOrderCreated(OrderCreatedEvent event) {
    kafkaTemplate.send("order_created", event);
}
```

- **Đúng**: chỉ gửi sau khi commit thành công → tránh case A (event có, order không).
- **SAI**: vẫn không phải Outbox. Nếu service crash sau commit, trước khi event listener chạy → event mất.
- **Kết luận:** `@TransactionalEventListener` chỉ là **partial fix**. Outbox vẫn cần thiết cho true at-least-once.

### 🎯 Bonus point
- **"Transactional outbox"** — đúng tên pattern, Chris Richardson (microservices.io).
- **Idempotency consumer = bắt buộc** vì at-least-once.
- **Ordering**: nếu cần in-order, dùng `aggregate_id` làm Kafka partition key.
- **Outbox table grow lớn** → cron job archive event đã publish > 30 ngày.
- **Schema evolution**: payload là JSONB, version field để biết schema event. Hoặc dùng Avro + Schema Registry.
- **Debezium Outbox Event Router** SMT (Single Message Transform) chuyển đổi outbox row thành proper Kafka event với đúng topic/key.

### ❌ Junior trap
- "Try-catch publish, nếu fail thì rollback" → DB đã commit rồi, không rollback được.
- "Dùng XA transaction" → đề cập được là OK, nhưng không khả thi với Kafka.
- "`@TransactionalEventListener` đủ rồi" → wrong, vẫn mất nếu crash giữa chừng.
- Quên consumer dedupe.

---

## Scenario 6 — Deadlock

### Deadlock scenario
```
Tomcat thread-1 (T1, transfer A→B): BEGIN; UPDATE accounts SET balance=balance-100 WHERE id=A;
  → lock row A

Tomcat thread-2 (T2, transfer B→A): BEGIN; UPDATE accounts SET balance=balance-100 WHERE id=B;
  → lock row B

T1: UPDATE ... WHERE id=B → chờ lock B (T2 giữ)
T2: UPDATE ... WHERE id=A → chờ lock A (T1 giữ)
→ DEADLOCK → Postgres detect (cứ 1s scan) → kill 1 transaction → throw DeadlockLoserDataAccessException
```

### Isolation level có liên quan?
**Không** — deadlock xảy ra ở mọi isolation level (kể cả READ COMMITTED). Vì deadlock là về **lock ordering**, không phải về **read visibility**.

Isolation level chỉ giúp tránh **anomaly** (dirty read, phantom read), không tránh deadlock.

### Lock ordering — câu 3
Quy ước: **always lock theo thứ tự tăng dần của account_id** (hoặc lexicographic).

```java
@Service
@RequiredArgsConstructor
public class TransferService {

    private final AccountRepository accountRepository;

    @Transactional
    public void transfer(Long fromId, Long toId, BigDecimal amount) {
        // Sort để đảm bảo cùng thứ tự lock
        Long first = Math.min(fromId, toId);
        Long second = Math.max(fromId, toId);

        // Lock theo thứ tự sorted
        Account firstAcc = accountRepository.findByIdForUpdate(first);
        Account secondAcc = accountRepository.findByIdForUpdate(second);

        // Logic transfer
        Account from = first.equals(fromId) ? firstAcc : secondAcc;
        Account to = first.equals(fromId) ? secondAcc : firstAcc;
        from.debit(amount);
        to.credit(amount);
    }
}

// Repository
public interface AccountRepository extends JpaRepository<Account, Long> {
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("SELECT a FROM Account a WHERE a.id = :id")
    Account findByIdForUpdate(@Param("id") Long id);
}
```

Bây giờ T1 (A→B) và T2 (B→A) đều lock A trước rồi B → không deadlock, chỉ wait.

### Nếu `transfer` và `refund` lock thứ tự khác?
**Vẫn deadlock.** Lock ordering phải **consistent across all code paths**.
- `transfer`: lock account A, account B (sorted by ID)
- `refund`: lock account user, account admin_pool

→ Nếu `refund` lock `admin_pool` trước `user` (vì code logic), mà `transfer` lock `user` trước `admin_pool` (khi admin_pool.id > user.id) → deadlock.

**Fix:** **Global ordering** áp dụng cho mọi code path. Hoặc dùng **single advisory lock** cho "money operation":
```sql
SELECT pg_advisory_xact_lock(hashtext('account:' || ?));
```

### SELECT FOR UPDATE NOWAIT
Dùng khi muốn **fail fast** thay vì wait:
```java
@Query(value = "SELECT * FROM accounts WHERE id = :id FOR UPDATE NOWAIT", nativeQuery = true)
Account findByIdForUpdateNoWait(@Param("id") Long id);
```
App catch `LockTimeoutException` và quyết định retry hoặc abort. Tránh request giữ connection chờ lâu → HikariCP pool drain.

### Advisory lock
```sql
SELECT pg_advisory_xact_lock(hashtext($1));
```
Lock theo key tùy ý (không cần liên quan row). Hữu ích khi:
- Cần serialize logic mà không có row cụ thể.
- Cần lock cross-table (ví dụ lock user_id để mọi operation về user đó tuần tự).

### ☕ Spring-specific

**Câu 6 — HTTP call trong `@Transactional`:**
```java
@Transactional
public void transfer(Long fromId, Long toId, BigDecimal amount) {
    Account from = accountRepository.findByIdForUpdate(fromId);
    notifyPartnerBank(amount);  // HTTP call 2-5s
    from.debit(amount);
}
```

**Điều gì xảy ra:**
- `@Transactional` mở DB transaction → giữ HikariCP connection.
- HTTP call 2-5s → connection bị giữ 2-5s.
- Lock trên row `from` cũng bị giữ 2-5s → mọi transaction khác cần row đó **block**.
- Pool exhaust → mọi request mới timeout → service down.

**Cách tránh:**
- **Không bao giờ làm HTTP call ngoài trong `@Transactional`** — quy tắc vàng.
- Pattern: transaction ngắn → release → HTTP call → transaction ngắn khác.
- Hoặc async: publish event lên outbox → consumer call partner bank ngoài transaction.

**Câu 7 — Self-invocation proxy pitfall:**
```java
@Service
public class OrderService {
    public void createOrder(...) {
        validate();
        this.saveOrder();  // gọi method @Transactional trong cùng class
    }

    @Transactional
    public void saveOrder() { ... }
}
```

**Bug:** `this.saveOrder()` gọi trực tiếp method (không qua Spring proxy) → `@Transactional` KHÔNG kích hoạt. Không có transaction → không rollback, no isolation.

**Fix:**
- Tách `saveOrder()` ra service khác (`OrderPersistenceService`) và inject.
- Hoặc inject `self`: `@Autowired private OrderService self;` rồi gọi `self.saveOrder()`.
- Hoặc dùng `TransactionTemplate` programmatic.
- Hoặc switch sang AspectJ weaving (full AOP, không proxy).

### 🎯 Bonus point
- **"Wait-die" vs "wound-wait"** (Oracle): giải thuật chống deadlock proactive.
- **Deadlock detection** vs **deadlock prevention**: Postgres dùng detection (cứ 1s scan lock graph, nếu cycle → kill 1 transaction).
- **MVCC không tránh deadlock**: nhiều người nghĩ Postgres MVCC = không lock, nhưng `UPDATE` vẫn lấy row lock.
- **`SELECT FOR UPDATE SKIP LOCKED`** (Postgres): pattern cho queue table — Spring có dùng trong outbox polling.
- **Lock-free design**: thay vì lock account row, dùng append-only ledger (event sourcing). Balance = sum of events.
- **Set timeout trên DB session**: `statement_timeout`, `lock_timeout`, `idle_in_transaction_session_timeout` — config trong HikariCP `data-source-properties`.

### ❌ Junior trap
- "Tăng isolation level lên SERIALIZABLE" → không giúp, vẫn deadlock.
- "Dùng `@Retryable` retry là xong" → giảm symptom, không fix root cause.
- "Disable transaction" → mất ACID.
- Self-invocation `this.method()` (proxy pitfall) — kinh điển senior Spring không biết = fail interview.

---

## Scenario 7 — Cache Stampede

### Tên
**Cache stampede** hoặc **thundering herd** (cùng nghĩa trong context cache).

### Phân biệt
| Vấn đề | Định nghĩa | Triệu chứng |
|---|---|---|
| **Stampede** | 1 key hot expire, N request cùng rebuild | 1 DB query nhân lên N lần |
| **Penetration** | Truy vấn key không tồn tại trong cache & DB | Cache miss luôn → DB hit luôn |
| **Avalanche** | Nhiều key expire cùng lúc | DB load spike toàn cục |

Penetration fix: **bloom filter** hoặc **cache empty result** (giá trị `null` với TTL ngắn).
Avalanche fix: **TTL jitter** (TTL ± random).

### 4 giải pháp stampede

| Cách | Cơ chế | Pros/Cons |
|---|---|---|
| **Single-flight** | Process-level: 1 request rebuild, các request khác wait | Caffeine `LoadingCache` có sẵn; multi-instance vẫn stampede |
| **Distributed lock** | Set Redisson `RLock`, chỉ holder rebuild, others wait/stale | Reliable cross-instance; lock overhead, lock failure mode |
| **Probabilistic early expiration (XFetch)** | Random rebuild trước expire dựa trên thời gian rebuild | Smooth, không spike, không cần lock; cần đo `delta` |
| **Stale-while-revalidate** | Trả stale, async rebuild | Latency = 0 cho user; cho phép stale data ngắn |

### Probabilistic early expiration (XFetch) — code Java
```java
public class XFetchCache {
    public <T> T get(String key, Duration ttl, double beta, Supplier<T> loader) {
        CacheEntry<T> entry = cache.get(key);
        long now = System.currentTimeMillis();

        if (entry == null || entry.expiresAt - beta * entry.deltaMs * Math.log(ThreadLocalRandom.current().nextDouble()) <= now) {
            long start = System.currentTimeMillis();
            T value = loader.get();
            long delta = System.currentTimeMillis() - start;
            cache.put(key, new CacheEntry<>(value, now + ttl.toMillis(), delta));
            return value;
        }
        return entry.value;
    }
}
```
→ Khi xa expire: gần như không rebuild. Khi gần expire: 1 request rebuild trước → khi expire thật, đã có giá trị mới.

### ☕ Spring-specific — câu 5

**`@Cacheable` mặc định:**
- Không chống stampede. Mỗi miss đều chạy method.
- **`sync = true`**: bật Spring **synchronized lock** trên key → chỉ 1 thread rebuild, các thread khác wait.

```java
@Cacheable(value = "articles", key = "#id", sync = true)
public Article getArticle(Long id) { ... }
```

- **Pitfall**: `sync = true` chỉ work trong **1 JVM** (synchronized lock JVM-level). Multi-instance vẫn stampede.
- Spring Boot không cung cấp distributed lock cho `@Cacheable` — phải custom (Redisson + AOP).

### Bro chọn?
**Stale-while-revalidate + early expiration (Caffeine + Redis hybrid).**
- News site → stale 1-2s OK.
- User không bao giờ wait → UX tốt.
- Không có lock complexity.

### Test stampede — câu 6
- **Gatling/JMeter**: hit cache hot key với 5000 concurrent thread.
- **Chaos**: force expire key giữa traffic peak (`redis-cli DEL key`) → quan sát DB load.
- Monitor: cache hit rate (Micrometer), DB QPS, p99 latency.

### ☕ Java 2-tier cache (câu 7)

**Caffeine (L1) + Redis (L2):**

```java
@Configuration
public class CacheConfig {
    @Bean
    public Cache<String, Article> l1Cache() {
        return Caffeine.newBuilder()
            .maximumSize(10_000)
            .expireAfterWrite(Duration.ofSeconds(10))
            .recordStats()
            .build();
    }
}

public Article get(Long id) {
    return l1Cache.get(String.valueOf(id), k ->
        redisTemplate.opsForValue().get("article:" + k)  // L2
            != null ? deserialize() : loadFromDB(id)
    );
}
```

**Pros:**
- L1 sub-microsecond latency (in-process).
- Giảm tải Redis (chỉ những key L1 evict mới hit Redis).
- 1 service instance crash → mất L1 nhưng L2 còn.

**Cons:**
- Invalidation phức tạp: update DB → invalidate Redis → invalidate L1 trên **mọi instance** (pub/sub Redis channel).
- L1 staleness ngắn (10s TTL) là acceptable, nhưng cho strict consistency thì khó.
- Memory pressure trên JVM heap (L1).

### 🎯 Bonus point
- **TTL jitter** chống avalanche: `ttl = base + random(0, jitter)`.
- **Negative caching** chống penetration.
- **Bloom filter** trước cache: lọc key chắc chắn không tồn tại.
- **Read-through vs write-through vs cache-aside**: kiến thức nền.
- **Multi-tier cache**: L1 Caffeine + L2 Redis + L3 DB.
- **Refresh-ahead** (Ehcache, Caffeine): auto refresh khi gần expire — built-in early expiration.

### ❌ Junior trap
- "Tăng TTL lên 1 giờ" → chỉ delay vấn đề.
- "Pre-warm cache trước khi expire" → đúng hướng nhưng phải có thuật toán (early expiration), không phải cron.
- Nhầm penetration và stampede.
- Không biết `@Cacheable(sync=true)` chỉ work trong 1 JVM.

---

## Scenario 8 — Zero-Downtime Schema Migration

### Tại sao ALTER lock lâu?
**Postgres < 11**: `ADD COLUMN NOT NULL DEFAULT 'X'` → rewrite toàn bộ table (mỗi row phải có value mới).
**Postgres ≥ 11**: tối ưu nếu default là **constant** (không rewrite, metadata only). Nhưng **NOT NULL** vẫn cần validate (full table scan), hoặc dùng `NOT VALID` rồi `VALIDATE CONSTRAINT` later.

→ Trên 800M row + production, **không bao giờ tin tưởng** "Postgres tự tối ưu" → luôn split migration.

### ☕ Flyway pitfall — câu 2

Nếu để Flyway chạy `ALTER TABLE` này lúc app startup:
- **Spring Boot startup block** chờ Flyway migration xong → 6 giờ.
- App không up được → health check fail → Kubernetes kill pod.
- Rolling deploy: pod mới chờ migration, pod cũ vẫn serve nhưng schema chưa match nếu code mới đọc column mới.
- Multi-instance startup: race condition (Flyway có lock table nhưng vẫn block toàn bộ deploy).

**Quy tắc production:**
- Flyway/Liquibase chạy **out-of-band** (CI/CD step riêng) trước khi deploy code.
- Migration script phải **idempotent** và **resumable**.
- Disable `spring.flyway.enabled` ở runtime — chỉ chạy manual qua tool.

### Plan 6 phase

**Phase 1: Add column nullable** (Flyway migration `V001__add_phone_country_code_nullable.sql`)
```sql
ALTER TABLE users ADD COLUMN phone_country_code VARCHAR(5);
```
→ Nhanh (metadata only).

**Phase 2: Deploy code dual-write** (với feature flag)
```java
@Service
public class UserService {
    @Value("${feature.dual-write-phone-country:false}")
    private boolean dualWriteEnabled;

    public User createUser(UserPayload payload) {
        User user = new User(payload);
        if (dualWriteEnabled) {
            user.setPhoneCountryCode(extractCountry(payload.getPhone()));
        }
        return userRepository.save(user);
    }
}
```
- Code mới ghi cả old (nếu có) + new column.
- Code cũ (chưa deploy) chỉ ghi old column.
- Deploy với feature flag để rollback nhanh.

**Phase 3: Backfill historical data**
- Chia 800M row thành batch 10k row mỗi batch.
- Dùng **Spring Batch** hoặc **plain JDBC** (KHÔNG dùng JPA — quá chậm, ORM overhead lớn).

```java
@Component
public class PhoneCountryBackfill {

    private final JdbcTemplate jdbc;
    private static final int BATCH_SIZE = 10_000;

    public void run() {
        long lastId = 0;
        long maxId = jdbc.queryForObject("SELECT MAX(id) FROM users", Long.class);

        while (lastId <= maxId) {
            int affected = jdbc.update("""
                UPDATE users SET phone_country_code = '+84'
                WHERE id > ? AND id <= ? AND phone_country_code IS NULL
                """, lastId, lastId + BATCH_SIZE);

            log.info("Backfilled batch ending at id={}, affected={}", lastId + BATCH_SIZE, affected);
            lastId += BATCH_SIZE;

            try { Thread.sleep(100); } catch (InterruptedException e) { Thread.currentThread().interrupt(); break; }
        }
    }
}
```

- Checkpoint progress (lưu `last_id` xuống DB) để có thể resume.
- Throttle bằng `Thread.sleep` để không spike DB load.

**Phase 4: Validate**
- `SELECT COUNT(*) FROM users WHERE phone_country_code IS NULL` → phải = 0.
- Cross-check: monitoring đảm bảo code mới ghi đúng (Micrometer counter).

**Phase 5: Switch read path**
- Code đọc từ column mới (vẫn fallback nếu null).
- Deploy, monitor errors.

**Phase 6: Cleanup**
```sql
-- Postgres ≥ 12: dùng CHECK NOT VALID rồi VALIDATE để tránh full lock
ALTER TABLE users ADD CONSTRAINT phone_country_code_not_null CHECK (phone_country_code IS NOT NULL) NOT VALID;
ALTER TABLE users VALIDATE CONSTRAINT phone_country_code_not_null;
-- Sau khi validate ok:
ALTER TABLE users ALTER COLUMN phone_country_code SET NOT NULL;
ALTER TABLE users DROP CONSTRAINT phone_country_code_not_null;
```
- Remove dual-write code, remove feature flag.
- Drop old column nếu có (sau period giữ để rollback).

### Tại sao không chạy `UPDATE ... SET` 1 phát?
- Lock toàn bộ table.
- Bloat WAL (mỗi row update tạo dead tuple).
- Replication lag (replica replay).
- Nếu fail giữa chừng → rollback toàn bộ, mất giờ.
- HikariCP pool exhaust (1 connection giữ transaction 6 giờ).

### Dual-write rolling deploy
- Code cũ insert: column mới = NULL → OK (vì nullable).
- Code mới insert: ghi cả 2 → OK.
- Code mới đọc: nếu null → fallback default → OK.
- Feature flag để switch nhanh nếu phát hiện bug.

### Rollback giữa phase 3?
- Code dual-write chưa switch read → column mới chưa critical.
- Stop backfill worker (set flag trong DB).
- Có thể `DROP COLUMN` (an toàn vì code cũ không đụng).
- Hoặc revert deploy về code không dual-write.

### Tools — câu 7

| Tool | DB | Cơ chế |
|---|---|---|
| **pt-online-schema-change** (Percona) | MySQL | Create new table, copy data via triggers, swap |
| **gh-ost** (GitHub) | MySQL | Đọc binlog thay vì trigger → ít impact production |
| **pg_repack** | PostgreSQL | Repack table không lock |
| **pg_squeeze** | PostgreSQL | Tương tự pg_repack |
| **Flyway** | Generic | Migration framework — bro tự viết safe SQL, không tự "online" |
| **Liquibase** | Generic | Tương tự Flyway, hỗ trợ rollback DSL tốt hơn |

**Flyway vs Liquibase trong context này:**
- Cả 2 đều **không tự online** — chỉ tracking script execution.
- Flyway: SQL native, đơn giản, ít magic. Liquibase: XML/YAML DSL, có khái niệm "rollback" script.
- Cho zero-downtime: cả 2 đều OK miễn là bro split migration thành nhiều file nhỏ (V001, V002...).

### 🎯 Bonus point
- **"Expand-and-contract" pattern** (Martin Fowler) — phase 1-3 = expand, phase 5-6 = contract.
- **Blue-green deployment** code để safe rollback.
- **Shadow read** trong phase 4: chạy cả 2 path, so sánh kết quả, alert nếu lệch.
- **Migration phải reversible** — luôn có rollback script kèm.
- **VACUUM ANALYZE** sau backfill lớn (Postgres không tự reclaim space ngay).
- **Online DDL** trong Postgres: `CREATE INDEX CONCURRENTLY`, `ADD CONSTRAINT NOT VALID` + `VALIDATE`.
- **Spring Batch** với chunk-oriented processing cho backfill — built-in retry, checkpoint, skip.

### ❌ Junior trap
- "Chạy ALTER 1 phát lúc 3 giờ sáng" → SLA 99.99% không cho phép.
- "Để Flyway tự chạy lúc startup" → block app startup, kinh điển bug production.
- "Dùng pg_dump rồi restore" → mất giờ, không hợp lý.
- "Backfill bằng JPA `findAll() → forEach → save`" → ORM overhead → 10x chậm hơn JDBC.
- Quên backfill là bottleneck lớn nhất.
- Quên monitor replication lag.

---

## Bonus Scenario — Hệ thống đặt vé máy bay (Java microservices)

### Architecture (high-level)

```
                  ┌──────────────┐
                  │   CDN/Edge   │
                  └──────┬───────┘
                         │
                  ┌──────▼───────┐
                  │ Spring Cloud │  (rate limit, auth, OIDC)
                  │   Gateway    │
                  └──────┬───────┘
        ┌────────────────┼────────────────┐
        ▼                ▼                ▼
  ┌─────────┐     ┌─────────────┐   ┌──────────┐
  │ Search  │     │  Booking    │   │ Payment  │
  │ Service │     │  Service    │   │ Service  │
  │ (Spring)│     │  (Spring)   │   │ (Spring) │
  └────┬────┘     └──┬────┬─────┘   └────┬─────┘
       │             │    │              │
       ▼             │    ▼              ▼
  ┌─────────┐        │ ┌──────┐    ┌──────────────┐
  │ ES/Solr │        │ │Redis │    │5 PG adapters │
  │(flights)│        │ │+Redis│    │ Resilience4j │
  └─────────┘        │ │ -son │    │ circuit break│
                     │ └──────┘    └──────┬───────┘
                     ▼                     │
              ┌──────────────┐             │
              │  PostgreSQL  │◀────────────┘
              │  (bookings)  │
              └──────┬───────┘
                     │ Debezium CDC (WAL)
                     ▼
              ┌──────────────┐
              │ Apache Kafka │
              └──┬────┬───┬──┘
                 ▼    ▼   ▼
         ┌──────────┐ ┌─────────┐ ┌─────────────┐
         │  Email   │ │   SMS   │ │  Loyalty    │
         │ Service  │ │ Service │ │   Service   │
         │ (Spring) │ │ (Spring)│ │  (Spring)   │
         └──────────┘ └─────────┘ └─────────────┘
```

### 5 điểm quan trọng

**1. Giữ ghế 10 phút (hold)**
- Khi user chọn ghế: dùng Redisson Lua script atomic:
```java
String key = "seat:" + flightId + ":" + seatId;
Boolean held = redisson.getBucket(key)
    .trySet(userId, 10, TimeUnit.MINUTES);  // SETNX + EX
if (!held) throw new SeatAlreadyHeldException();
```
- `trySet` = SETNX: chỉ set nếu chưa ai giữ.
- TTL 10 phút: tự release sau 10 phút.
- Nếu user thanh toán xong: convert hold thành booking trong DB (transaction).
- **Bonus**: dùng Redis Lua script cho atomic check-and-set + log audit.

**2. Tránh overbook**
- Hold-then-confirm: hold trong Redis (atomic SETNX) đảm bảo 1 ghế 1 hold.
- Khi confirm booking trong DB: `INSERT INTO bookings (flight_id, seat_id) VALUES (...)` với **unique constraint** `(flight_id, seat_id)`.
- Double safety: hold (fast path) + DB unique (correctness path).
- Reconciliation job (Spring `@Scheduled`): định kỳ check Redis vs DB, alert mismatch.

**3. Payment gateway timeout (idempotency)**
- Client gửi `idempotency_key` (UUID) khi initiate payment.
- Payment service forward key xuống gateway (Stripe có `Idempotency-Key` header).
- Lưu state vào `payment_attempts` table với key làm primary key.
- Retry: cùng key → gateway trả result cũ (không charge thêm).
- 5 gateway: abstract `PaymentAdapter` interface, mỗi adapter handle idempotency theo cách của gateway đó (Strategy pattern).

**4. Multi-gateway failover (Resilience4j)**
```java
@Service
public class PaymentRouter {

    @CircuitBreaker(name = "stripe", fallbackMethod = "fallbackToPayPal")
    @Retry(name = "stripe")
    @TimeLimiter(name = "stripe")
    public CompletionStage<PaymentResult> chargeStripe(PaymentRequest req) {
        return stripeAdapter.charge(req);
    }

    public CompletionStage<PaymentResult> fallbackToPayPal(PaymentRequest req, Throwable t) {
        // CHỈ fallback nếu attempt = FAILED, KHÔNG fallback nếu TIMEOUT (có thể đã charge)
        if (t instanceof TimeoutException) {
            return reconcileLater(req);  // mark unknown, async check Stripe status
        }
        return paypalAdapter.charge(req);
    }
}
```
- **Quan trọng:** nếu gateway A timeout → KHÔNG auto retry sang gateway B với cùng card → tránh double charge. Mark attempt = `unknown`, async reconcile sau (Spring `@Scheduled` poll gateway A status).
- Smart routing: ưu tiên gateway có success rate cao nhất gần đây (Micrometer metric).

**5. Email/SMS/Loyalty sau booking (Outbox + Debezium)**
- **Outbox pattern**: `bookings` insert + `outbox` insert trong cùng `@Transactional`.
- Debezium CDC đẩy từ outbox lên Kafka.
- 3 consumer độc lập (Spring Kafka `@KafkaListener`): Email service, SMS service, Loyalty service.
- Mỗi consumer **idempotent** (dedupe theo event_id qua `processed_events` table).
- Nếu Loyalty service down 1 giờ → message vẫn ở Kafka → khi up, consume tiếp (Kafka consumer group offset).
- Email/SMS: dùng provider có idempotency (SendGrid `X-Message-Id`).

### 🎯 Bonus point
- **Seat hold pattern** = inventory hold = ticket reservation = cùng 1 thứ.
- **CQRS**: read flights search từ Elasticsearch (denormalized), write vào PostgreSQL.
- **Multi-region**: bookings shard theo flight_id; payment region-local.
- **Capacity planning**: 10k booking/s → cần X RPS/instance → Y instance (Kubernetes HPA dựa trên CPU + custom metric).
- **Disaster recovery**: backup PG hourly, Kafka retention 7 ngày để replay.
- **Observability**: trace cả booking flow từ search → payment → confirm (OpenTelemetry + Jaeger).
- **Spring Cloud Stream** abstraction over Kafka/RabbitMQ (nếu cần đổi broker sau).
- **Saga pattern** với choreography (event-driven) cho booking flow nhiều bước.

---

## Tóm tắt — Cheat sheet cho phỏng vấn Java Senior

| Vấn đề | Solution chính | Keyword impress |
|---|---|---|
| Double charge | Idempotency key (client gen) + forward to gateway + KHÔNG HTTP trong `@Transactional` | "End-to-end idempotency", "timeout budget" |
| Race count | Redis atomic counter + dedupe per user | "Hot key sharding", "inventory hold pattern" |
| Lock pitfall | Redisson Watchdog + fencing token | "Fencing token", "safety vs liveness", "ZGC for low-latency" |
| Read-after-write | Read-your-writes + AOP route + ThreadLocal | "Causal consistency", "PACELC", "`@Transactional(readOnly)` không auto-route" |
| Dual write | Outbox + Debezium CDC + consumer dedupe | "Transactional outbox", "`@TransactionalEventListener` là partial fix" |
| Deadlock | Lock ordering + advisory lock + statement_timeout | "Wait-die / wound-wait", "Spring proxy self-invocation pitfall" |
| Cache stampede | XFetch + Caffeine L1 + Redis L2 | "TTL jitter", "`@Cacheable(sync=true)` chỉ work 1 JVM" |
| Schema migration | Expand-and-contract 6 phase + Spring Batch backfill + Flyway out-of-band | "Expand-and-contract", "Flyway KHÔNG chạy lúc startup", "NOT VALID + VALIDATE" |

> **Mantra senior Java:** "Mọi vấn đề distributed system đều quy về 3 cái: **idempotency, ordering, consistency**. Mọi giải pháp đều có **trade-off**. Câu trả lời 'depends on' là OK nếu bro nói được **depends on cái gì**."
>
> **Java-specific mantra:** "HikariCP pool size, JVM GC pause, Spring `@Transactional` proxy boundary — 3 thứ phải biết để debug production issue."
