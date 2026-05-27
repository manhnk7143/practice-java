# Interview Scenarios — Message Broker — Senior-level Answers

> ⚠️ **STOP**. Chỉ mở khi đã làm xong [INTERVIEW_SCENARIOS_MESSAGE_BROKER.md](INTERVIEW_SCENARIOS_MESSAGE_BROKER.md).
>
> Mỗi scenario có: Root cause + Solutions + Trade-off + 🎯 Bonus + ☕ Java/Spring-specific + ❌ Junior trap.

---

## Scenario 1 — Consumer Lag Spike

### 5+ Root cause khả thi

| Layer | Root cause | Triệu chứng phân biệt |
|---|---|---|
| **Producer** | Producer rate tăng đột biến | producer metric `record_send_rate` tăng |
| **Producer** | Producer batch lớn hơn (do tuning) | size tăng nhưng count bình thường |
| **Broker** | Broker disk/network bottleneck | broker `request-latency` tăng |
| **Broker** | Under-replicated partitions → broker degraded | UnderReplicatedPartitions > 0 |
| **Consumer** | Downstream chậm (DB query, HTTP call) | consumer `process-latency` tăng, CPU thấp |
| **Consumer** | GC pause kéo dài | GC log spike |
| **Consumer** | Hot partition | 1 partition lag, others = 0 |
| **Consumer** | Thread/connection pool exhaust | thread blocked, HikariCP active = max |
| **Consumer** | Rebalance storm | rebalance log liên tục |
| **Network** | Inter-AZ latency, packet drops | TCP retransmits tăng |

### Tại sao CPU 15% mà lag tăng?

**Câu trả lời sharp:** Consumer **bị block I/O**, không phải CPU-bound.

- Thread đang chờ DB query, HTTP call, lock, network — không tiêu CPU.
- 15% CPU = thread đang `WAITING/BLOCKED` state, không phải `RUNNABLE`.
- Bằng chứng: thread dump (`/actuator/threaddump`) sẽ thấy nhiều thread `WAITING on socket read` hoặc `BLOCKED on monitor`.

→ Suy ra **root cause là downstream**, không phải Kafka client hay JVM.

### Diagnose plan

```bash
# 1. Check lag chính xác
kafka-consumer-groups.sh --bootstrap-server <broker> \
  --describe --group payment-processor

# 2. Check JMX metric consumer
# kafka.consumer:type=consumer-fetch-manager-metrics,client-id=*
# - records-lag-max
# - fetch-rate
# - bytes-consumed-rate

# 3. Check Spring Boot actuator
curl /actuator/metrics/kafka.consumer.records.lag
curl /actuator/threaddump | jq '.threads[] | select(.threadState == "BLOCKED")'

# 4. Profile bằng async-profiler hoặc JFR
java -jar async-profiler.jar -d 60 -f profile.html <pid>
```

### Phân biệt 3 case

| Case | Dấu hiệu | Hành động |
|---|---|---|
| **Slow processing** | All partition lag tăng đều, downstream metric latency tăng | Optimize downstream (DB index, cache, async) |
| **Hot partition** | 1 partition lag, others = 0 | Composite key, separate topic (xem Scenario 5) |
| **Consumer blocking** | Thread dump nhiều BLOCKED, pool exhaust | Tăng pool, fix lock, fix N+1 |

### Firefighting (ngắn hạn, không deploy code)

1. **Scale consumer instance**: thêm pod Kubernetes — Spring Kafka tự rebalance partition. Lưu ý: chỉ work nếu **partition count > current consumer count**.
2. **Pause non-critical processing** — disable analytic/non-essential downstream call qua feature flag.
3. **Skip / dead-letter old message** — tạm thời commit offset bỏ qua message cũ (chỉ làm nếu acceptable mất data).

### Dài hạn

1. **Tăng partition count** topic (`kafka-topics.sh --alter --partitions N`) — chú ý: tăng được nhưng không giảm được; và message hiện tại đã hash theo partition cũ → có thể break ordering.
2. **Async processing**: consumer chỉ ack vào DB write queue, downstream consume riêng.
3. **Batch downstream**: thay vì gọi DB từng record, batch 100 records 1 query.

### Concurrency setting

**Quy tắc:** `concurrency ≤ partition count` (nếu lớn hơn, các consumer thừa sẽ idle).

```java
@KafkaListener(topics = "payment_events", concurrency = "10")
public void consume(ConsumerRecord<String, PaymentEvent> record) { ... }
```

Với 50 partition + 6 instance → tổng `concurrency × instances` ≤ 50. Có thể set concurrency=5/instance × 6 = 30, hoặc 8/instance × 6 = 48.

### ☕ Java/Spring-specific — 3 setting

| Setting | Ý nghĩa | Tune cho throughput |
|---|---|---|
| **`concurrency`** | Số thread consumer trong 1 instance | = partition count / instance count |
| **`max.poll.records`** | Số record/lần `poll()` | Tăng → ít round-trip, nhưng nguy cơ exceed `max.poll.interval` |
| **`fetch.max.bytes`** | Max bytes broker trả 1 fetch | Tăng → network efficient, RAM consume tăng |
| **`fetch.min.bytes`** | Wait đến khi đủ bytes mới trả | Tăng → batch tốt hơn, latency tăng |

**Trade-off nhớ:** Tăng `max.poll.records` từ 500 → 5000 → throughput tốt, NHƯNG nếu process slow → exceed `max.poll.interval.ms` → rebalance → ngược lại tệ. Phải tăng cả 2 cùng nhau.

### 🎯 Bonus point
- **End-to-end latency = producer latency + broker storage + consumer fetch + processing**. Mỗi phần đo riêng — đừng đổ lỗi cho 1 layer khi chưa break down.
- **Burrow / kafka-lag-exporter** — tool dedicated cho lag monitoring.
- **Consumer lag exponential** (lag^t) = consumer chậm hơn producer, lag tăng vô hạn → cần scale out.
- **Consumer lag linear** = consumer = producer rate, lag = constant; vẫn ok nhưng không catch up.

### ❌ Junior trap
- "Lag cao thì tăng partition" — không sai nhưng không phải step 1; phải biết root cause trước.
- "Restart consumer là hết" — chỉ delay vấn đề.
- "CPU thấp = consumer khỏe" — sai; thread có thể đang BLOCKED I/O.

---

## Scenario 2 — Rebalance Storm

### 3 Timeout

| Setting | Ý nghĩa | Default | Trigger rebalance |
|---|---|---|---|
| **`session.timeout.ms`** | Coordinator đợi heartbeat trước khi coi consumer dead | 45s (≥ Kafka 3.0), 10s cũ | Nếu broker không nhận heartbeat sau X ms |
| **`heartbeat.interval.ms`** | Tần suất consumer gửi heartbeat | 3s | (không trigger, chỉ là rate) |
| **`max.poll.interval.ms`** | Max khoảng thời gian giữa 2 `poll()` calls | 5 phút | Nếu consumer không gọi `poll()` lại trong X ms |

**Quy tắc:** `heartbeat.interval ≤ session.timeout / 3`. `session.timeout` < `max.poll.interval`.

### Root cause "mỗi 30s rebalance"

**Suy luận:** `max.poll.interval.ms = 30000`. Mỗi 30s rebalance → consumer process 1 batch lâu hơn 30s → bị kick.

Math: `max.poll.records=500`, process 100ms/message → 50s/batch > 30s → kick → rebalance → consume lại từ last commit → 50s/batch → kick lần nữa → **storm**.

### Heartbeat thread tách riêng (Kafka client ≥ 0.10.1)

- **Heartbeat** chạy ở **background thread** (`HeartbeatThread`).
- **Poll loop** chạy ở thread chính.
- Tách vì: trước 0.10.1, heartbeat chạy trong `poll()` → nếu processing dài → heartbeat miss → kick. Tách ra để **session timeout** tách biệt với processing time.
- `max.poll.interval.ms` được thêm vào để vẫn detect "stuck processing" mà không cần heartbeat.

### Code consumer có thể chạy bao lâu giữa 2 `poll()` calls?

Phải < `max.poll.interval.ms` = 30s. Với 500 records × 100ms = 50s → over. Phải:
- Giảm `max.poll.records` xuống 100 → 10s OK.
- Hoặc tăng `max.poll.interval.ms` lên 120s.

### 3 cách fix với trade-off

| Cách | Trade-off |
|---|---|
| **Giảm `max.poll.records`** (500 → 100) | Throughput thấp hơn (overhead poll nhiều hơn), latency catch up chậm |
| **Tăng `max.poll.interval.ms`** (30s → 5 phút) | Detect stuck consumer chậm — nếu consumer hang thật → 5 phút mới rebalance |
| **Async processing** (poll → submit ExecutorService → ack riêng) | Phá vỡ ordering, phức tạp; phải handle commit thủ công |

**Senior choice:** Combo (a) + (b) + monitoring chặt chẽ. Async chỉ khi cần extreme throughput.

### Cooperative rebalancing (KIP-429)

**Eager rebalancing** (default cũ — `RangeAssignor`/`RoundRobinAssignor`):
- "Stop the world" — mọi consumer drop partition → coordinator reassign → consumer pick up lại.
- Downtime = duration của rebalance (5-10s).
- Tất cả 10 instance đều bị ảnh hưởng dù chỉ 1 instance fail.

**Cooperative rebalancing** (`CooperativeStickyAssignor`):
- Incremental: chỉ partition cần move mới drop, các partition khác tiếp tục consume.
- Downtime gần như = 0 cho partition không bị ảnh hưởng.
- Hỗ trợ từ Kafka 2.4+.

**Config Spring Kafka:**
```yaml
spring.kafka.consumer.properties:
  partition.assignment.strategy: org.apache.kafka.clients.consumer.CooperativeStickyAssignor
```

**Migration**: cần rolling deploy có chiến lược (2 stage: support both → switch only cooperative).

### GC pause và rebalance

**Worker STW 15s:**
- Heartbeat thread cũng pause → coordinator không nhận heartbeat.
- Nếu `session.timeout=10s` → coordinator coi consumer dead → kick → rebalance.
- Khi consumer "tỉnh dậy" → discover bị kick → rejoin → rebalance lại.

**Fix:**
- Tune GC (ZGC cho low pause).
- Tăng `session.timeout` để chịu GC pause (compromise: detect crashed consumer chậm hơn).

### Duplicate khi rebalance

**Cơ chế:**
- Consumer A đang process message offset 100-150 (chưa commit).
- A bị kick → rebalance → consumer B nhận partition đó.
- B đọc từ last committed offset (giả sử 100) → process lại 100-150.
- Duplicate.

**Mitigation:**
- Idempotent consumer (xem Scenario 4).
- Commit thường xuyên hơn (mỗi N records).
- Dùng EOS (xem Scenario 3).

### Production config recommendation

```yaml
spring.kafka.consumer:
  enable-auto-commit: false
  properties:
    session.timeout.ms: 45000           # 45s (default Kafka 3+)
    heartbeat.interval.ms: 10000        # 10s (1/4-1/3 session)
    max.poll.interval.ms: 300000        # 5 phút
    max.poll.records: 100               # smaller batch
    partition.assignment.strategy: org.apache.kafka.clients.consumer.CooperativeStickyAssignor
```

### 🎯 Bonus point
- **Static membership** (KIP-345): set `group.instance.id` → consumer rejoin sau restart không trigger rebalance (nếu trong `session.timeout`). Cực hữu ích cho Kubernetes rolling deploy.
- **Quantum benchmark**: rebalance time tỷ lệ với số partition × số consumer; cooperative gần như flat.
- **Spring Kafka `ContainerStoppingErrorHandler`**: stop container nếu uncaught exception, prevent infinite retry loop.

### ❌ Junior trap
- "Set session timeout = max.poll.interval cho gọn" — sai, ý nghĩa khác nhau.
- Không phân biệt được heartbeat miss vs poll miss → debug sai.
- "Tăng tất cả timeout lên rất cao" — detect crash consumer chậm, downtime tăng.

---

## Scenario 3 — Message Loss

### Các điểm có thể mất message

```
Producer App → [1] Producer buffer → [2] Network → Broker Leader →
[3] Replication → [4] Disk fsync → [5] Network → Consumer Fetch →
[6] Consumer App → [7] Commit Offset
```

1. **App crash trước khi gọi `send()`** — message chưa được publish.
2. **Buffer in-memory mất** khi app crash trước khi flush.
3. **`acks=0/1`** + broker leader crash trước khi replicate → mất.
4. **Disk fsync** — broker chưa ghi disk thực sự thì crash.
5. **Network drop** giữa fetch.
6. **Consumer crash** trước khi process xong.
7. **Auto-commit** commit trước khi process xong → consumer crash → message coi như processed.

### Producer-side

**`acks`:**
- `acks=0`: producer không chờ broker ack — fire-and-forget, mất nhiều.
- `acks=1`: chờ leader ghi xong — leader crash sau ack, trước replicate → mất.
- `acks=all` (= `acks=-1`): chờ tất cả ISR ghi xong — an toàn nhất.

**`retries`:**
- `retries=0` → có lỗi transient (network blip) → mất luôn.
- `retries=Integer.MAX_VALUE` + `delivery.timeout.ms` (default 2 phút) → retry đến khi timeout.

**`max.in.flight.requests.per.connection`:**
- Default = 5. Nếu retry → có thể out-of-order (xem Scenario 4).
- Nếu `enable.idempotence=true` → vẫn order vì có sequence number.

**`kafkaTemplate.send()` fire-and-forget:**
```java
// SAI - ignore future
kafkaTemplate.send(topic, key, value);

// ĐÚNG - check kết quả
kafkaTemplate.send(topic, key, value)
    .whenComplete((result, ex) -> {
        if (ex != null) {
            log.error("Send failed", ex);
            // emit to outbox / retry queue
        }
    });

// Hoặc sync chờ result (NOT for high throughput)
SendResult<String, Event> result = kafkaTemplate.send(...).get(5, SECONDS);
```

**`enable.idempotence=true`:**
- Producer gán mỗi message 1 sequence number (per partition).
- Broker dedupe — nếu duplicate sequence → skip.
- Đảm bảo: exactly-once **per producer session** + no duplicate from retry + ordering với `max.in.flight=5`.

### Broker-side

**`min.insync.replicas`:**
- `min.insync.replicas=1`: chỉ cần leader ghi → leader crash → mất.
- `min.insync.replicas=2` (with RF=3): chỉ commit khi ≥ 2 replica ghi → leader crash, follower lên leader có data → không mất.
- **Trade-off:** nếu 2/3 replica down → write fail.

**Senior config:** RF=3 + `min.insync.replicas=2` (chịu được 1 broker down).

**Unclean leader election:**
- `unclean.leader.election.enable=true`: cho phép out-of-sync replica lên leader → có thể **mất data** (replica đó chưa có latest).
- `unclean.leader.election.enable=false` (default 0.11+): không cho — đảm bảo no data loss nhưng có thể **unavailable** nếu tất cả ISR down.
- **Trade-off availability vs consistency** — fintech chọn consistency.

### Consumer-side

**`enable.auto.commit=true`:**
- Background thread auto commit mỗi 5s (`auto.commit.interval.ms`).
- Nếu consumer crash sau commit, trước process xong → offset đã commit → message coi như processed → mất.
- **Always disable trong fintech.**

**At-least-once đúng cách:**
```java
@KafkaListener(topics = "transfers")
public void consume(ConsumerRecord<String, TransferEvent> record, Acknowledgment ack) {
    try {
        process(record.value());  // xử lý xong
        ack.acknowledge();         // mới commit offset
    } catch (Exception e) {
        log.error("Process failed, not acking", e);
        // không ack → message sẽ re-deliver
    }
}

// Container config
@Bean
public ConcurrentKafkaListenerContainerFactory<String, Event> factory() {
    var factory = new ConcurrentKafkaListenerContainerFactory<String, Event>();
    factory.getContainerProperties().setAckMode(AckMode.MANUAL_IMMEDIATE);
    return factory;
}
```

### Production config "no message loss"

**Producer:**
```yaml
spring.kafka.producer:
  acks: all
  retries: 2147483647                  # Integer.MAX_VALUE
  properties:
    enable.idempotence: true            # auto sets acks=all, max.in.flight=5, retries
    max.in.flight.requests.per.connection: 5
    delivery.timeout.ms: 120000         # 2 phút
    request.timeout.ms: 30000
    linger.ms: 5                        # batch nhẹ
```

**Broker (topic-level):**
```bash
kafka-topics.sh --create --topic transfers \
  --replication-factor 3 \
  --config min.insync.replicas=2 \
  --config unclean.leader.election.enable=false
```

**Consumer:**
```yaml
spring.kafka.consumer:
  enable-auto-commit: false
  isolation-level: read_committed       # cho EOS producer
```

### Exactly-Once Semantics (EOS)

**Kafka transactions:**
- Producer `transactional.id` → broker biết producer là ai qua sessions.
- `beginTransaction()` → `send(...)` → `commitTransaction()` (hoặc `abortTransaction()`).
- Atomic: hoặc cả batch đi, hoặc cả batch không đi.
- Consumer set `isolation.level=read_committed` → chỉ thấy committed message, skip aborted.

**Spring KafkaTransactionManager:**
```java
@Configuration
public class KafkaConfig {
    @Bean
    public ProducerFactory<String, Event> producerFactory() {
        Map<String, Object> props = new HashMap<>();
        props.put(ProducerConfig.TRANSACTIONAL_ID_CONFIG, "tx-" + UUID.randomUUID());
        return new DefaultKafkaProducerFactory<>(props);
    }

    @Bean
    public KafkaTransactionManager<String, Event> ktm(ProducerFactory<String, Event> pf) {
        return new KafkaTransactionManager<>(pf);
    }
}

@Service
public class TransferService {
    @Transactional("ktm")
    public void process(...) {
        kafkaTemplate.send(...);   // atomic với commit
    }
}
```

**Khi nào dùng EOS?**
- Stream processing (read → transform → write) — Kafka Streams native support.
- Cần atomic publish nhiều topic.

**Cost:**
- Latency cao hơn (~50-100% overhead).
- Throughput giảm (~30-50%).
- Complexity setup.

### EOS Kafka vs Outbox pattern

| Tiêu chí | Kafka EOS | Outbox |
|---|---|---|
| **Atomicity** | Producer/consumer Kafka atomic | DB + outbox atomic |
| **Cross DB-broker** | KHÔNG (chỉ Kafka-to-Kafka) | CÓ (DB → Kafka via Debezium) |
| **Complexity** | Medium | Medium |
| **Latency overhead** | 50-100% | Low (depends on relay) |
| **Best for** | Stream processing | Microservice DB+event |

**Fintech khuyến nghị Outbox** vì:
- Audit log có sẵn trong DB.
- Không phụ thuộc Kafka EOS (Kafka có thể fail, DB là source of truth).
- Compatibility broker (đổi sang RabbitMQ/Pulsar dễ hơn).

### Trade-off độ tin cậy

Rough numbers (production benchmark):

| Config | Throughput | p99 latency |
|---|---|---|
| `acks=1`, no idempotence | 100% baseline | 10ms |
| `acks=all`, no idempotence | 80% | 20ms |
| `acks=all`, idempotent | 70% | 25ms |
| `acks=all`, transactional | 40-50% | 50-100ms |

### 🎯 Bonus point
- **`delivery.timeout.ms`** ≥ `request.timeout.ms` + `linger.ms` × retry — phải tính đúng.
- **Idempotent producer** không cost gì đáng kể — luôn enable trong production.
- **`transactional.id`** phải **stable** giữa restart (gán theo instance ID) — không phải random UUID mỗi lần.
- **Consumer group + producer transactional**: nếu consumer là transactional producer (read → process → write), dùng `sendOffsetsToTransaction()` để atomic commit offset + write.

### ❌ Junior trap
- "Tăng retries lên Integer.MAX_VALUE là OK" — không, phải set `delivery.timeout.ms` bound, không retry vô tận.
- "EOS = không bao giờ duplicate" — không, EOS chỉ within Kafka topic; downstream side effect (email, charge card) vẫn có thể duplicate nếu không idempotent.
- "Auto-commit OK vì tự handle" — sai, mất message kinh điển.

---

## Scenario 4 — Out-of-Order

### Vì sao out-of-order

Kafka đảm bảo order **trong cùng partition** **GIỮA broker và consumer**. Nhưng giữa **producer và broker** có thể out-of-order nếu:
- `max.in.flight.requests.per.connection > 1` + `retries > 0` + có failure.

### Timeline cụ thể

```
T+0ms:  Producer send msg_A (in-flight #1)
T+1ms:  Producer send msg_B (in-flight #2)
T+2ms:  Producer send msg_C (in-flight #3)
T+10ms: Broker receive A → OK, write offset 100
T+11ms: Network blip → msg_B drops
T+12ms: Broker receive C → OK, write offset 101
T+30ms: Producer retry msg_B → broker write offset 102
→ Order trong partition: A (100), C (101), B (102)
→ Consumer đọc thứ tự: A, C, B
```

→ Cuối cùng user name = `B` (sai, đáng lẽ `C`).

### 3 cách fix

| Cách | Trade-off |
|---|---|
| **`max.in.flight=1`** | Đơn giản, đúng order; throughput giảm 50-70% |
| **`enable.idempotence=true`** | Order + dedup; throughput giảm ~5-10%; max.in.flight tự set 5 |
| **Idempotent consumer** (version check) | Phá vỡ giả định producer-side order; consumer phức tạp; throughput cao |

### Cơ chế idempotent producer

- Producer được gán **PID (Producer ID)** khi connect broker.
- Mỗi message có **sequence number** monotonically increasing per partition.
- Broker tracking `(PID, partition) → highest sequence`.
- Nếu nhận message có sequence ≤ tracked → duplicate, skip.
- Nếu nhận sequence với gap (e.g., tracked=5, nhận 8) → out-of-order → reject, force producer retry từ 6.

→ **Đảm bảo cả no-duplicate VÀ no-out-of-order với max.in.flight=5.**

### Default khi `enable.idempotence=true`

- `acks` → `all` (bắt buộc)
- `retries` → `Integer.MAX_VALUE`
- `max.in.flight.requests.per.connection` → ≤ 5

### Consumer-side ordering pitfall

```java
// ❌ SAI - phá vỡ order
@KafkaListener(topics = "user_updates")
public void consume(ConsumerRecord<String, UserUpdate> record) {
    executorService.submit(() -> updateProfile(record.value()));
    // thread pool có thể chạy lệch thứ tự
}
```

**Đúng:**
```java
// ✅ ĐÚNG - process tuần tự per partition
@KafkaListener(topics = "user_updates", concurrency = "10")
public void consume(ConsumerRecord<String, UserUpdate> record) {
    updateProfile(record.value());  // sync trong partition thread
}

// Hoặc nếu cần parallel — phải shard theo key
@KafkaListener(...)
public void consume(ConsumerRecord<String, UserUpdate> record) {
    int shard = Math.abs(record.key().hashCode()) % SHARD_COUNT;
    perShardExecutor[shard].submit(() -> updateProfile(record.value()));
    // Cùng key → cùng shard → cùng thread → đúng order
}
```

### Idempotent consumer (version check)

```java
public class UserProfile {
    private Long version;       // event time hoặc monotonic counter
    private String name;
}

@KafkaListener(topics = "user_updates")
@Transactional
public void consume(UserUpdate event) {
    UserProfile current = repo.findById(event.getUserId()).orElseThrow();
    if (current.getVersion() >= event.getVersion()) {
        log.info("Older version, skipping");
        return;
    }
    current.setName(event.getName());
    current.setVersion(event.getVersion());
    repo.save(current);
}
```

Schema event cần field `version` hoặc `event_time`.

### Out-of-order trong fintech

**Case study:** Transfer events:
- `transfer_A_to_B_$100` (event 1)
- `transfer_B_to_C_$50` (event 2, depends on event 1)

Nếu consume event 2 trước event 1 → balance B chưa có $100 → reject transfer to C → user complaint hoặc balance corruption.

**Defense in depth:**
1. Producer-side: idempotent producer.
2. Partition key: tất cả event liên quan đến user X → cùng partition (key = user_id).
3. Consumer-side: idempotent (version check) + transactional update.
4. Reconciliation job hàng ngày so DB và event log → alert mismatch.

### 🎯 Bonus point
- **Event sourcing** giải triệt để out-of-order: source of truth là sequence của events, không phải snapshot. Replay từ đầu nếu cần.
- **Vector clock / Lamport timestamp** cho ordering trên distributed system (advanced).
- **Kafka Streams** dùng "event-time" semantics + windowing để handle late events.

### ❌ Junior trap
- "Kafka đảm bảo order absolute" — sai, chỉ per-partition + with right config.
- "Set concurrency=1 cho an toàn" — không scale.
- Quên consider consumer-side parallel processing phá order.

---

## Scenario 5 — Hot Partition

### Vì sao Kafka không tự rebalance

Kafka assign **partition** cho consumer, không phải **message**. Partition assignment cố định theo strategy (`Range`, `RoundRobin`, `Sticky`). Kafka không biết "partition này hot" — không có cơ chế migrate message giữa partition.

### Consumer thừa idle

- Quy tắc: **1 partition chỉ assign cho 1 consumer trong cùng group** (1 partition không thể chia cho 2 consumer cùng group).
- 100 partition + 200 consumer → 100 consumer idle.
- Đây là design choice để giữ ordering per partition.

### 4 Solutions

**1. Composite key (`user_id + random_suffix`)**

```java
// Producer
String partitionKey = userId + ":" + ThreadLocalRandom.current().nextInt(10);
producer.send(new ProducerRecord<>("user_events", partitionKey, event));
```

- 1 user spread ra 10 partition → tải đều.
- **Phá vỡ ordering per user** (nếu cần ordering, ko làm được).
- Trade-off: nếu downstream cần order, phải gom lại (Kafka Streams windowing).

**2. Separate topic cho hot user**

```
Topic `user_events_normal` — phần lớn user
Topic `user_events_hot` — hot user, partition count cao, consumer group riêng
```

- Producer-side route theo whitelist.
- Có ordering per user.
- Operational complexity: maintain 2 topic, 2 consumer group.

**3. Increase partition count?**

- Tăng partition count: `kafka-topics.sh --alter --partitions 1000`.
- **THƯỜNG KHÔNG GIÚP** vì:
  - Hash function: cùng `user_id` → cùng partition modulo. Tăng partition count = cùng user vẫn về cùng partition (sau khi modulo) hoặc lệch partition khác **nhưng vẫn 1 partition**.
  - 1 user = 1 partition là property cố hữu.
- Chỉ giúp nếu hot key là **nhiều keys khác nhau** chứ không phải 1 key duy nhất.

**4. Virtual partition / worker pool trong consumer**

```java
@KafkaListener(topics = "user_events", concurrency = "10")
public void consume(ConsumerRecord<String, Event> record) {
    // Mỗi partition assign 1 worker pool 50 thread
    Event event = record.value();
    perPartitionPool.submit(() -> process(event));
    // ⚠️ Phá order
}
```

- Tăng throughput cho hot partition (50x).
- **Phá order** — phải có idempotent consumer.

### Composite key + batch flush

```java
// Buffer trong consumer
Map<String, List<Event>> buffer = new ConcurrentHashMap<>();

@KafkaListener(topics = "user_events", concurrency = "10")
public void consume(ConsumerRecord<String, Event> record) {
    String userId = extractUserId(record.value());
    buffer.computeIfAbsent(userId, k -> new ArrayList<>()).add(record.value());
}

@Scheduled(fixedDelay = 5000)
public void flush() {
    // Mỗi 5s: gom event theo userId, sort theo event_time, apply tuần tự
    buffer.forEach((userId, events) -> {
        events.sort(comparing(Event::getEventTime));
        events.forEach(this::process);
    });
    buffer.clear();
}
```

- Composite key giải hot partition.
- 5s batch + sort → giữ eventually consistent order.
- Trade-off: 5s latency (acceptable cho analytic, không OK cho transactional).

### Chấp nhận hot partition?

- Khi **ordering critical** + **volume tuyệt đối thấp** (1 partition hot 100 msg/s ≪ broker capacity).
- Ví dụ: audit log của 1 admin user — order quan trọng, volume thấp.
- Đừng over-engineer.

### Detect hot partition

- JMX: `kafka.cluster:type=Partition,name=Size,topic=*,partition=*` — size per partition.
- `kafka.log:type=LogSize,topic=*,partition=*`.
- Consumer lag per partition (Burrow).
- Custom: log message rate per key (sampling).

### ☕ Spring Kafka concurrency + hot partition

Với `concurrency=10`, 100 partition → mỗi consumer thread phụ trách 10 partition (round-robin).
- Nếu partition 23 hot, thread đó vẫn xử lý 10 partition (23, 33, 43...) tuần tự.
- Partition 33, 43... bị stuck chờ partition 23 process xong.

**Fix:**
- Tăng `concurrency` lên 100 (= partition count) — mỗi thread 1 partition.
- Hoặc tăng instance count.
- Hoặc dùng async processing trong consumer (phá order).

### Pareto design

Biết trước "20% user → 80% traffic":
- **Tier-based topic**: `user_events_tier1` (hot), `user_events_tier2` (warm), `user_events_tier3` (cold).
- Producer-side classify user → route topic phù hợp.
- Mỗi tier topic có partition count + consumer count + retention riêng.
- Operational: thêm tier mới dễ.

### 🎯 Bonus point
- **Sticky Partitioner** (Kafka 2.4+, default từ 3.3): producer "stick" partition để batch tốt hơn — có thể làm hot partition tệ hơn nếu key null. Với key != null thì hash như cũ.
- **Kafka Streams `Repartition` topic**: re-key data để balance.
- **Custom Partitioner**: implement `org.apache.kafka.clients.producer.Partitioner` để route động (ví dụ check key trong whitelist hot user).

### ❌ Junior trap
- "Tăng partition là xong" — KHÔNG cho single-key hot.
- "Random key cho mọi message" — phá order toàn bộ.
- Không monitor per-partition lag → không biết hot partition tồn tại.

---

## Scenario 6 — DLQ Explosion

### 3 Vấn đề kinh điển

| Vấn đề | Mô tả |
|---|---|
| **Blocking retry** | Retry on same topic → message phía sau bị block 1s+5s+10s = 16s mới có thể process |
| **Retry amplification** | 1 msg gốc + 3 retry = 4 lần process; bug = N msg * 4 = scaled fail |
| **Poison pill** | Bug deterministic → mọi message fail → DLQ explosion |

### Non-blocking retry topic (Spring Kafka)

```
orders (main) ──fail──> orders-retry-1s ──fail──> orders-retry-5s
                                                       │
                                                       fail
                                                       ▼
                                                  orders-retry-10s ──fail──> orders-dlq
```

Mỗi retry topic là 1 topic riêng với consumer độc lập, không block main topic.

**Spring Kafka `@RetryableTopic`:**
```java
@RetryableTopic(
    attempts = "4",
    backoff = @Backoff(delay = 1000, multiplier = 5),
    dltStrategy = DltStrategy.FAIL_ON_ERROR,
    exclude = {ValidationException.class, SchemaException.class}
)
@KafkaListener(topics = "orders")
public void process(Order order) {
    // ...
}

@DltHandler
public void handleDlt(Order failed) {
    // log, alert, save for manual replay
}
```

### Retry vs DLQ ngay

| Loại error | Action | Lý do |
|---|---|---|
| **Transient** (network blip, DB timeout, 503 từ HTTP) | Retry | Có thể self-heal |
| **Deterministic** (validation fail, schema mismatch, NPE, 400/422) | DLQ ngay | Retry vô ích, chỉ tốn resource |
| **Auth/Permission** (401, 403) | DLQ + alert | Config issue, cần engineer |

### Classifier code

```java
public class OrderRetryClassifier {
    public static boolean shouldRetry(Throwable ex) {
        return ex instanceof TransientException
            || ex instanceof TimeoutException
            || ex instanceof DataAccessResourceFailureException;
    }
}

// Spring Kafka
@Bean
public DefaultErrorHandler errorHandler() {
    DefaultErrorHandler handler = new DefaultErrorHandler(
        new DeadLetterPublishingRecoverer(kafkaTemplate),
        new ExponentialBackOffWithMaxRetries(3)
    );
    handler.addNotRetryableExceptions(
        ValidationException.class,
        AvroTypeException.class,
        NullPointerException.class  // bug
    );
    return handler;
}
```

### Reprocess DLQ

**Cách 1: Copy DLQ → original topic**
```bash
kafka-console-consumer.sh --topic orders_dlq --from-beginning --max-messages 10000 |
kafka-console-producer.sh --topic orders
# Hoặc dùng kafkacat / MirrorMaker
```
- Đơn giản.
- Phá order (DLQ là order khi fail, không phải order gốc).
- Có thể duplicate nếu reprocess không idempotent.

**Cách 2: Dedicated DLQ consumer**
```java
@KafkaListener(topics = "orders_dlq", autoStartup = "false")
public void replay(Order failed) {
    process(failed);  // retry with fixed code
}
```
- Start/stop bằng `KafkaListenerEndpointRegistry.getListenerContainer("dlq").start()`.
- Chỉ chạy khi cần.

**Trade-off:**
- Cả 2 cách: ordering không guaranteed.
- Idempotent consumer là **bắt buộc** cho replay.

### Alerting DLQ

- ❌ **Sai**: alert khi tổng count DLQ > 1000 — sẽ alert hoài.
- ✅ **Đúng**: alert khi **rate** DLQ > N msg/s (sudden spike). Hoặc alert nếu DLQ rate > X% main topic rate.
- Prometheus query: `rate(kafka_consumer_records_lag_max{topic="orders_dlq"}[5m]) > 100`.

### RabbitMQ DLX

```yaml
spring.rabbitmq.listener.simple:
  acknowledge-mode: manual
```

```java
@Bean
public Queue ordersQueue() {
    return QueueBuilder.durable("orders")
        .withArgument("x-dead-letter-exchange", "orders.dlx")
        .withArgument("x-dead-letter-routing-key", "orders.failed")
        .build();
}

@Bean
public Queue ordersDlq() {
    return new Queue("orders.dlq");
}

@Bean
public Exchange dlxExchange() {
    return new DirectExchange("orders.dlx");
}

@Bean
public Binding dlxBinding(Queue ordersDlq, Exchange dlxExchange) {
    return BindingBuilder.bind(ordersDlq).to(dlxExchange).with("orders.failed").noargs();
}
```

**Kafka vs RabbitMQ DLQ:**
| Khía cạnh | Kafka | RabbitMQ |
|---|---|---|
| **Mechanism** | Separate topic, producer publish | DLX exchange tự động khi reject/nack/TTL |
| **Trigger** | App code publish | Auto khi message rejected with `requeue=false`, hoặc TTL expire |
| **Ordering** | Per partition | Không guarantee |
| **Replay** | Manual (consume DLQ) | Manual (consume DLQ) |

### 🎯 Bonus point
- **Retry với jitter** (random component) → tránh retry thundering herd.
- **Circuit breaker** trước retry — nếu downstream xuống, không spam retry.
- **Idempotent processing** giúp safe reprocess DLQ.
- **DLQ schema** nên giàu hơn original — include `failure_reason`, `attempt_count`, `last_exception_stack`.

### ❌ Junior trap
- "Retry vô tận" cho mọi error.
- "Move thẳng DLQ cho mọi failure" — mất resilience cho transient error.
- Không có alerting → DLQ swell mà không ai biết.

---

## Scenario 7 — RabbitMQ Queue Depth Explosion

### Vì sao queue tăng linearly

Producer rate > consumer rate. Khoảng chênh = backlog grow rate.
- 3 producer × X msg/s vs 5 consumer × Y msg/s × prefetch.
- Prefetch=1 + RTT 10ms → max throughput = 100 msg/s/consumer × 5 = 500 msg/s.
- Producer 5000 msg/s → backlog +4500/s × 30 phút = ~8M (gần khớp 1M observed nếu producer rate thấp hơn).

### Prefetch = 1 throughput thấp

Mỗi message:
- Consumer ack → broker mới gửi message tiếp.
- 1 RTT/message → max throughput = 1/RTT.
- RTT 5ms → 200 msg/s/consumer.

**Tăng:** prefetch=100 → consumer prefetch 100 message cùng lúc → throughput tăng 100x.

### Prefetch trade-off

| Prefetch | Throughput | Load balance | Memory |
|---|---|---|---|
| **1** | Thấp | Perfect (round-robin từng msg) | Low |
| **10-50** | Medium-high | Tốt | Medium |
| **100-500** | High | OK | Medium-high |
| **>1000** | Marginal gain | **Tệ** — 1 consumer hog hết, others idle | High |

**Rule of thumb:** `prefetch = (target_throughput × avg_processing_time) / consumer_count`.

Ví dụ: 10k msg/s, 100ms/msg, 10 consumer → prefetch ≈ (10000 × 0.1) / 10 = 100/consumer.

### Memory alarm + flow control

**Memory alarm:**
- Trigger khi `vm_memory_high_watermark` exceed (default 40% RAM).
- **Tất cả publisher bị block** (`channel.basicPublish` block).
- Connection bị throttle/pause cho đến khi memory giảm.

**Disk alarm:**
- `disk_free_limit` (default 50MB).
- Tương tự block publisher.

**Difference:**
- Memory alarm = quá nhiều message in-memory không persist.
- Disk alarm = ổ cứng đầy (cả persistent message lẫn log).

### Lazy queue

- Message lưu thẳng xuống disk, không giữ RAM.
- Slower (disk I/O cho mỗi message) nhưng không bao giờ trigger memory alarm.
- Khi nào dùng: queue có thể accumulate (replay queue, batch processing).
- Khi nào KHÔNG: low-latency requirement (real-time).

```java
@Bean
public Queue lazyQueue() {
    return QueueBuilder.durable("orders")
        .withArgument("x-queue-mode", "lazy")
        .build();
}
```

### Queue types

| Type | Mechanism | Trade-off |
|---|---|---|
| **Classic queue** | Single master, không HA | Default cũ, không dùng production |
| **Mirror queue** (HA) | Master + N mirror, sync replication | **Deprecated 3.8+** — performance kém, split brain risk |
| **Quorum queue** | Raft consensus, 3+ node | **Recommended** for HA: strong consistency, automatic leader election |
| **Stream** | Append-only log, persistent, multi-consumer | "Kafka-like": replay, fan-out; không có queue semantic (ack/reject) |

**Mirror queue deprecated vì:**
- Sync replication blocks publisher.
- Split brain: 2 master sau network partition → data divergence.
- Raft (quorum queue) giải các vấn đề này.

### Publisher confirms + returns

```java
@Configuration
public class RabbitConfig {
    @Bean
    public RabbitTemplate rabbitTemplate(ConnectionFactory cf) {
        RabbitTemplate template = new RabbitTemplate(cf);
        template.setMandatory(true);
        template.setConfirmCallback((correlationData, ack, cause) -> {
            if (!ack) {
                log.error("Publish failed: {}", cause);
                // emit to outbox / retry
            }
        });
        template.setReturnsCallback(returned -> {
            log.error("Message returned: no route. {}", returned);
        });
        return template;
    }
}

@Bean
public CachingConnectionFactory connectionFactory() {
    CachingConnectionFactory cf = new CachingConnectionFactory();
    cf.setPublisherConfirmType(ConfirmType.CORRELATED);
    cf.setPublisherReturns(true);
    return cf;
}
```

- **Confirm**: broker ack đã receive message.
- **Return**: broker không route được (no queue match) → callback trả về.

### Solution end-to-end

**Ngắn hạn (firefighting):**
1. Tăng `concurrency` và `max-concurrency`.
2. Tăng prefetch.
3. Scale consumer (K8s HPA dựa trên queue depth metric).
4. Backpressure ở API gateway: reject với 429 nếu queue depth > threshold.

**Dài hạn:**
- Switch sang **quorum queue** cho HA.
- Switch sang **stream queue** nếu use case là fan-out (multiple consumer cùng đọc).
- Đánh giá lại có nên dùng **Kafka** thay RabbitMQ:
  - Flash sale 1M+ message/giờ → Kafka tốt hơn.
  - Cần replay → Kafka có retention, RabbitMQ không.
  - Cần routing pattern flexible → giữ RabbitMQ.

### Kafka vs RabbitMQ tóm tắt

| Tiêu chí | Kafka | RabbitMQ |
|---|---|---|
| **Throughput** | Triệu msg/s | 10k-50k msg/s |
| **Latency** | 5-50ms | 1-10ms (lower) |
| **Routing** | Partition by key | Exchange + binding (powerful) |
| **Retention** | Days-weeks (configurable) | Until ack (transient) |
| **Replay** | Có (rewind offset) | Không (acked = gone) |
| **Ordering** | Per partition | Per queue (FIFO) |
| **Use case** | Stream, event sourcing, log | Task queue, RPC, complex routing |

### 🎯 Bonus point
- **Consistent hashing exchange plugin** cho RabbitMQ để partition-like behavior.
- **Single Active Consumer** (SAC) feature — chỉ 1 consumer active, others standby → strict ordering.
- **Backpressure protocol AMQP 1.0** vs **0.9.1** — credit-based flow control.
- **Stream queue super-stream**: nhiều stream như Kafka partition.

### ❌ Junior trap
- "Tăng broker memory là fix" — chỉ delay, không fix root cause.
- "Prefetch = 1 là an toàn nhất" — đúng cho ordering, sai cho throughput.
- Không enable publisher confirm → mất message khi broker crash.

---

## Scenario 8 — Decision: Kafka vs RabbitMQ vs SQS vs Pulsar

### Bảng so sánh 6 broker

| Tiêu chí | Kafka | RabbitMQ | AWS SQS | Pulsar | NATS JetStream | Redis Streams |
|---|---|---|---|---|---|---|
| **Throughput** | 1M+ msg/s/broker | 50k msg/s | 3000/s std, 300/s FIFO | 1M+ msg/s | 10M+ msg/s | 100k+ ops/s |
| **Latency** | 5-50ms | 1-10ms | 10-100ms | 5-30ms | < 1ms | < 1ms |
| **Ordering** | Per partition | Per queue (FIFO) | None (std), FIFO available | Per partition | Per subject | Per stream |
| **Retention** | Configurable (days-∞) | Until ack | 14 days max | Configurable | Configurable | Memory-bound |
| **Routing** | Partition key (limited) | Exchange + binding (rich) | None | Topic hierarchy | Subject hierarchy (rich) | Stream key |
| **Multi-tenancy** | Manual (ACL) | Vhost | AWS account | Native (namespace) | Account | Limited |
| **Managed option** | MSK, Confluent | CloudAMQP, Amazon MQ | Native AWS | StreamNative | Synadia | ElastiCache |
| **Self-host cost** | High (ZooKeeper/KRaft, broker, ops) | Medium | N/A (managed only) | High (BookKeeper + ZooKeeper) | Low | Low (if Redis exists) |
| **Ecosystem** | Massive (Streams, Connect, ksqlDB) | Mature, Spring AMQP | AWS only | Growing | Lightweight | Limited |
| **Replay** | Yes (offset rewind) | No | Limited | Yes | Yes | Yes (XREAD ID) |

### Notification use case decision

**Requirement recap:**
- 1M push/day = ~12 msg/s avg, peak 1000/s burst.
- At-least-once.
- Retention 7 ngày.
- Routing flexible (5 team, theo location/language).
- Audit log.

**Đề xuất: AWS SQS hoặc RabbitMQ.**

**Lý do KHÔNG chọn Kafka:**
1. Volume thấp (12 msg/s avg) — Kafka over-engineered.
2. Kafka cluster operational overhead (ZK/KRaft + 3+ broker) — không xứng cho < 100 msg/s.
3. Routing rule không native Kafka.

**Lý do chọn SQS:**
- Managed → không phải maintain.
- Cost-effective cho volume thấp (~$0.40/1M request).
- DLQ native.
- IAM/ACL native.
- Retention max 14 ngày → đủ.

**Lý do chọn RabbitMQ nếu cần more flexibility:**
- Exchange + binding cho routing (topic exchange match wildcard).
- Plugin ecosystem.
- Self-host nếu đã có team Ops.

**Implementation:**
```
Marketing service → SQS topic_news → Consumer service → Push gateway
                  → SQS topic_deals → ...
```

### Anti-pattern "Kafka first"

**Phản biện:**
- "Kafka first" thường do team đã quen Kafka, không phải Kafka tốt nhất.
- Hỏi: "Volume thực tế? Retention cần bao lâu? Routing complex không? Team có Kafka ops experience không?"
- Cost: Kafka cluster 3 broker (m5.xlarge) ≈ $500/tháng + ops time. SQS 1M msg = $0.40.
- Khi nào Kafka **thực sự** tốt: > 10k msg/s sustained, cần replay, stream processing, event sourcing.

### Routing trong Kafka

Kafka không có exchange/binding. Phải:
- 1 topic per route → topic explosion (5 team × N route = 100+ topic).
- Hoặc 1 topic + consumer filter → waste bandwidth (mọi consumer đọc mọi message).
- Hoặc Kafka Streams branching → operational overhead.

→ **Kafka KHÔNG fit cho routing-heavy use case.**

### Retention

| Broker | Default | Max |
|---|---|---|
| Kafka | 7 ngày | Vô hạn (disk-bound) |
| RabbitMQ | Until ack | N/A (per-message TTL có thể set) |
| SQS | 4 ngày | 14 ngày |
| Pulsar | Until acked + tiered storage | Vô hạn (S3 offload) |

### Multi-tenant

- **Pulsar**: namespace native, isolated quota.
- **Kafka**: ACL + topic naming convention (`team1.orders.created`), không có hard isolation.
- **RabbitMQ**: vhost — isolated.
- **SQS**: per AWS account/IAM role.

### Cost analysis

**1M msg/day setup cost:**

| Option | Monthly |
|---|---|
| **SQS** | $0.40 × 30 = $12 |
| **RabbitMQ self-host** (1 t3.medium) | $30 + $100 ops time |
| **Kafka cluster** (3 m5.large) | $500 + $1000 ops time |
| **Amazon MQ (RabbitMQ managed)** | $90 |

**Kết luận:** SQS rẻ hơn Kafka 40x cho use case này.

### Khi nào reconsider

- Volume tăng 100x → 1B msg/day → cân nhắc Kafka.
- Cần stream processing (real-time aggregation, joins).
- Cần multi-DC active-active.
- Cần long retention + replay.
- Cần CDC từ DB → đã pick Debezium + Kafka thì leverage luôn.

### 🎯 Bonus point
- **"Choose broker per use case, not company-wide"** — 1 team có thể dùng Kafka cho event log, RabbitMQ cho task queue, SQS cho notification.
- **NATS JetStream** rất tốt cho microservices request/reply pattern, low-latency.
- **Pulsar** unique selling: tiered storage (hot data trong BookKeeper, cold data trong S3) → infinite retention cost-effective.
- **Redis Streams** OK nếu đã có Redis, scale nhỏ.

### ❌ Junior trap
- "Kafka tốt nhất luôn dùng Kafka" — over-engineering.
- "SQS chỉ 3000/s là không scale" — đủ cho 99% use case.
- Không tính cost ops time, chỉ tính infra cost.

---

## Bonus Scenario — Schema Evolution

### 4 Compatibility mode

| Mode | Định nghĩa | Khi nào |
|---|---|---|
| **BACKWARD** | Consumer mới (schema mới) có thể đọc data cũ (schema cũ) | Default Confluent SR — deploy consumer trước |
| **FORWARD** | Consumer cũ có thể đọc data mới | Deploy producer trước, consumer chậm hơn |
| **FULL** | Cả BACKWARD + FORWARD | Strict, deploy order không quan trọng |
| **NONE** | Không check | Không khuyến nghị |

Variations: `*_TRANSITIVE` check toàn bộ history schema thay vì chỉ schema trước.

**Default Confluent Schema Registry: `BACKWARD`.**

### Required field break gì?

Schema v2 thêm `discount_code` required (không default):
- **BACKWARD broken**: consumer v2 đọc data v1 → không có field → fail (vì required).
- **FORWARD OK**: consumer v1 đọc data v2 → bỏ qua field thừa (Avro flexible).

→ Schema Registry với BACKWARD mode sẽ **reject** schema v2 lúc register. Engineer đã bypass check → mới deploy được.

### Quy tắc vàng

1. **Field mới luôn có default** (hoặc `["null", "string"]` union + default null).
2. **Không bao giờ rename field** — chỉ deprecate (add note in doc) và add field mới.
3. **Không bao giờ change type** — string → int không safe; phải add field mới và migrate.
4. **Enum thêm value** phải có default cho old consumer.
5. **Required field cũ không bao giờ remove** — only nullify (allow null).

### Deploy order

| Mode | Deploy order |
|---|---|
| **BACKWARD** | **Consumer trước**, producer sau. Consumer mới hiểu cả v1 + v2 → safe khi producer chưa deploy. |
| **FORWARD** | **Producer trước**, consumer sau. Old consumer hiểu data mới (bỏ qua field thừa). |
| **FULL** | Bất kỳ order — vì cả 2 chiều đều work. |
| **NONE** | Không recommend — dễ shot foot. |

### Rollback strategies

| Cách | Pros | Cons |
|---|---|---|
| **Rollback producer** | Đơn giản, không cần code thay đổi | Mất data đã produce v2 (consumer crash khi đọc); cần purge topic |
| **Hot-fix consumer** | Forward fix | Tốn thời gian (build + deploy 3 service) |
| **Stream processor convert v2→v1** | Buffer | Operational overhead, latency |

**Senior choice:** Rollback producer ngay (limit damage), parallel fix consumer, redeploy producer.

### Avro vs Protobuf vs JSON Schema

| Format | Pros | Cons | Khi nào |
|---|---|---|---|
| **Avro** | Schema embedded option, evolution rules clear, Confluent SR support tốt | Java-centric, multi-lang OK nhưng tooling thiếu | Kafka ecosystem |
| **Protobuf** | Fast (smallest size), strict typing, multi-language excellent | Schema evolution rules ít flexible, no field rename | gRPC + Kafka, polyglot |
| **JSON Schema** | Human-readable, easy debug | Large payload, slow parse | Public API, low-traffic |

### Schema Registry workflow

```
Producer App ──register schema──> Schema Registry
   │
   └─ send msg ──> Kafka topic (schema_id + payload)
                            │
                            ▼
                     Consumer ──fetch schema by id──> Schema Registry
                            ↓
                       deserialize
```

Mỗi message Kafka prefix với 5 bytes: magic byte (0) + schema ID (4 bytes int).

### Spring Kafka Avro config

```yaml
spring.kafka:
  producer:
    key-serializer: org.apache.kafka.common.serialization.StringSerializer
    value-serializer: io.confluent.kafka.serializers.KafkaAvroSerializer
    properties:
      schema.registry.url: http://schema-registry:8081
      auto.register.schemas: false       # production: false, dùng CI register
  consumer:
    key-deserializer: org.apache.kafka.common.serialization.StringDeserializer
    value-deserializer: io.confluent.kafka.serializers.KafkaAvroDeserializer
    properties:
      schema.registry.url: http://schema-registry:8081
      specific.avro.reader: true          # dùng generated class, không GenericRecord
```

### ☕ specific.avro.reader

- `specific.avro.reader=true`: deserialize vào generated class (`OrderCreatedV1.class`).
  - **Type-safe** trong code.
  - **Deploy risk**: nếu code chưa update generated class, app crash.
- `specific.avro.reader=false`: deserialize vào `GenericRecord`.
  - Flexible, không cần regenerate class.
  - Less type-safe.

**Senior choice:** `false` cho deploy flexibility, `true` cho strong typing trong stable service.

### 🎯 Bonus point
- **Schema Registry FULL_TRANSITIVE** mode → check compatibility cả history (an toàn nhất, deploy strict).
- **CI gate**: Schema check **trong CI** (block PR nếu schema không compatible).
- **Contract testing** với Pact / Spring Cloud Contract — test schema compatibility cross-service trước deploy.
- **Schema versioning best practice**: version trong topic name (`orders.v1`, `orders.v2`) cho major breaking change.
- **Migration period**: dual-publish v1 + v2 trong N tuần, monitor v1 consumer drop xuống 0, mới drop v1.

### ❌ Junior trap
- "Thêm required field cho gọn" — break compatibility.
- "Rename field cho rõ nghĩa" — break consumer.
- Không có Schema Registry, dùng JSON tự do → schema drift, debug hell.
- Deploy producer trước consumer với BACKWARD mode → consumer crash.

---

## Tóm tắt — Cheat sheet Message Broker cho phỏng vấn

| Vấn đề | Solution chính | Keyword impress |
|---|---|---|
| Consumer lag spike | Diagnose downstream + scale consumer + async | "End-to-end latency breakdown", "Little's Law" |
| Rebalance storm | Tune `max.poll.records` + cooperative rebalancing + static membership | "KIP-429 cooperative", "static membership KIP-345" |
| Message loss | `acks=all` + `min.insync=2` + idempotent producer + manual commit | "Exactly-Once Semantics", "delivery.timeout.ms" |
| Out-of-order | `enable.idempotence=true` + sort by version consumer | "Producer sequence number + broker dedup" |
| Hot partition | Composite key + separate topic + virtual partition | "Pareto design", "Sticky partitioner" |
| DLQ explosion | Non-blocking retry topic + error classifier + alerting on rate | "Retry topic pattern", "transient vs deterministic" |
| RabbitMQ queue depth | Tune prefetch + quorum queue + publisher confirm + scale consumer | "Quorum queue Raft", "lazy queue", "credit-based flow control" |
| Broker selection | Match volume + retention + routing → SQS/RabbitMQ/Kafka/Pulsar | "Choose broker per use case", "tiered storage" |
| Schema evolution | Always default field + BACKWARD compat + CI gate | "Schema Registry FULL_TRANSITIVE", "contract testing" |

> **Mantra senior message broker:**
> 1. **Delivery guarantee** (at-most/at-least/exactly-once) — clarify từ đầu.
> 2. **Ordering** scope (global / per-key / per-partition).
> 3. **Failure mode** mỗi layer (producer / broker / consumer / network).
> 4. **Idempotent consumer** cứu được mọi vấn đề duplicate.
> 5. **Schema evolution** là kẻ giết người thầm lặng — chuẩn bị từ đầu.
