# Interview Scenarios — Message Broker (Kafka, RabbitMQ, ...)

> **Cách dùng:**
> - 8 tình huống thực tế (war stories) + 1 bonus về message broker — context **Java / Spring Boot**.
> - Trả lời theo phong cách senior: **phân tích root cause → đề xuất giải pháp → trade-off → failure mode**.
> - Viết câu trả lời trực tiếp vào section `### BẠN TRẢ LỜI:` dưới mỗi scenario.
> - **KHÔNG mở file `INTERVIEW_SCENARIOS_MESSAGE_BROKER_ANSWERS.md`** cho đến khi làm xong.
> - Khi xong, nói "review giúp t" — t sẽ so với đáp án, chỉ ra điểm thiếu + bonus point.

> **Tech context giả định:**
> - **Kafka client**: Spring Kafka (`KafkaTemplate`, `@KafkaListener`).
> - **RabbitMQ client**: Spring AMQP (`RabbitTemplate`, `@RabbitListener`).
> - **Schema**: Avro + Confluent Schema Registry (hoặc Protobuf).
> - **Observability**: Micrometer + Prometheus (xem [BACKEND_METRICS_CHEATSHEET.md](BACKEND_METRICS_CHEATSHEET.md) section 8).

> **Tip phỏng vấn senior cho broker:**
> 1. Luôn hỏi **delivery guarantee** required (at-most/at-least/exactly-once).
> 2. **Ordering** có cần không? Trong scope nào (global, per-key, per-partition)?
> 3. **Retention** bao lâu? Replay được không?
> 4. **Throughput vs latency** trade-off.
> 5. Phải biết **failure mode**: producer crash, broker crash, consumer crash, network partition.

---

## Scenario 1 — "Consumer lag tăng vọt 50k → 5M trong 30 phút"

### Bối cảnh
- Service `payment-processor` (Spring Boot, 6 instance) consume topic `payment_events` (50 partition, replication factor 3).
- Bình thường: lag ~500 message, processing 5,000 msg/s.
- 14:32 hôm nay: alert "Consumer lag > 100k" → 14:45 lag đã **5 triệu**.
- Producer rate vẫn bình thường (~5,000 msg/s).
- **Consumer instance CPU chỉ 15%, memory bình thường, không có crash log.**

### Câu hỏi
1. Liệt kê **ít nhất 5 root cause khả thi** cho consumer lag tăng (cả producer side, broker side, consumer side, network).
2. Tại sao CPU consumer chỉ 15% mà lag vẫn tăng — điều này nói lên điều gì?
3. Diagnose plan: bro chạy command nào, check metric nào trước? (gợi ý: `kafka-consumer-groups.sh`, JMX metric, Spring Kafka log).
4. Phân biệt 3 case:
   - **Slow processing** (consumer chậm do downstream — DB query slow, HTTP call slow)
   - **Hot partition** (1 partition bị skew nhiều message)
   - **Consumer-side blocking** (pool exhaust, lock contention)
5. Giả sử root cause là **downstream DB chậm**: bro fix thế nào trong **2 phương án ngắn hạn** (firefighting, không deploy code) và **2 phương án dài hạn**?
6. Nếu muốn **tăng parallelism** xử lý: `concurrency` trong `@KafkaListener` set bằng bao nhiêu? Quy tắc nào?
7. **Java-specific:** Spring Kafka `ConcurrentMessageListenerContainer.concurrency` vs `max.poll.records` vs `fetch.max.bytes` — 3 cái này tune thế nào cho throughput?

### BẠN TRẢ LỜI:
```
(viết câu trả lời ở đây)
```

---

## Scenario 2 — "Consumer rebalance liên tục, mỗi 30 giây 1 lần"

### Bối cảnh
- Service `order-events-consumer` deploy 10 instance, group `order-group`, topic 20 partition.
- Log đầy `[Consumer clientId=consumer-1] Group order-group is rebalancing` mỗi 30s.
- Mỗi rebalance kéo dài **5-8 giây** → tổng downtime ~15-20% time → message lag tăng dần.
- Một số message bị **process 2-3 lần** (duplicate).
- Config hiện tại:
```yaml
spring.kafka.consumer:
  group-id: order-group
  enable-auto-commit: false
  properties:
    session.timeout.ms: 10000           # 10s
    heartbeat.interval.ms: 3000         # 3s
    max.poll.interval.ms: 30000         # 30s
    max.poll.records: 500
```

### Câu hỏi
1. Phân biệt 3 timeout: `session.timeout.ms`, `heartbeat.interval.ms`, `max.poll.interval.ms` — cái nào trigger rebalance khi exceed?
2. Vì sao **mỗi 30s rebalance** — root cause khả thi nhất là gì?
3. Heartbeat chạy ở thread nào (đối với Kafka client mới ≥ 0.10.1)? Tại sao thiết kế tách thread heartbeat?
4. Mỗi consumer phải gọi `poll()` lại trước khi `max.poll.interval.ms` hết, nếu không → bị "kicked out". Code consumer hiện tại có thể chạy bao lâu giữa 2 `poll()` calls? Nếu mỗi message process 100ms × 500 records = 50s → bug.
5. Đề xuất **3 cách fix** cụ thể (tune config + code change):
   - Giảm `max.poll.records`
   - Tăng `max.poll.interval.ms`
   - Chuyển sang async processing
   Mỗi cách trade-off gì?
6. **Cooperative rebalancing** (KIP-429, Kafka 2.4+) khác **eager rebalancing** thế nào? Khi nào nên switch? Spring Kafka config thế nào?
7. **GC pause** liên quan thế nào đến rebalance? Một worker bị STW 15 giây → chuyện gì xảy ra?
8. Khi rebalance xảy ra, message đang process dở (chưa commit) bị xử lý thế nào? Tại sao có duplicate?

### BẠN TRẢ LỜI:
```
(viết câu trả lời ở đây)
```

---

## Scenario 3 — "Message loss giữa producer và consumer: 0.01% transfer event mất"

### Bối cảnh
- Banking service emit event `transfer_completed` lên Kafka topic `transfers` mỗi khi user transfer.
- Audit job hàng ngày so DB và Kafka: phát hiện **~0.01% transfer trong DB nhưng không có event Kafka**.
- Code producer:
```java
@Service
@RequiredArgsConstructor
public class TransferEventPublisher {
    private final KafkaTemplate<String, TransferEvent> kafkaTemplate;

    public void publish(TransferEvent event) {
        kafkaTemplate.send("transfers", event.getUserId(), event);
        // fire-and-forget, không check kết quả
    }
}
```
- Producer config (default):
```yaml
spring.kafka.producer:
  acks: 1
  retries: 0
```
- Topic config: replication factor 3, **`min.insync.replicas: 1`**.

### Câu hỏi
1. Liệt kê **mọi điểm có thể mất message** trong toàn flow producer → broker → consumer (ít nhất 5 điểm).
2. Producer-side phân tích:
   - `acks=0` vs `acks=1` vs `acks=all` — mất message ở đâu?
   - `retries=0` có vấn đề gì?
   - `max.in.flight.requests.per.connection` cao có liên quan đến message loss / out-of-order không?
   - `kafkaTemplate.send()` return `CompletableFuture<SendResult>` — code đang ignore. Fix?
   - **`enable.idempotence=true`** giải quyết vấn đề gì?
3. Broker-side phân tích:
   - `replication.factor=3` nhưng `min.insync.replicas=1` — có an toàn không? Tại sao senior khuyến nghị `min.insync.replicas=2`?
   - **Unclean leader election** là gì? Khi nào enable/disable?
4. Consumer-side phân tích:
   - `enable.auto.commit=true` có thể gây mất message thế nào? (gợi ý: commit trước khi process xong)
   - "At-least-once" implementation đúng cách trong Spring Kafka.
5. Đề xuất **config production-grade** cho producer + broker + consumer để **không mất message** (idempotent producer setup). Viết YAML config cụ thể.
6. **Exactly-Once Semantics (EOS)** của Kafka — `transactional.id`, `read_committed` isolation level, Spring `KafkaTransactionManager`. Khi nào nên dùng? Cost là gì?
7. So sánh **EOS Kafka** vs **Outbox pattern** (đã làm ở scenario distributed system) — cái nào ưu tiên trong bank/fintech?
8. **Trade-off:** Tăng độ tin cậy (`acks=all`, `min.insync=2`, idempotent, transactional) → latency tăng bao nhiêu (rough estimate)? Throughput giảm bao nhiêu?

### BẠN TRẢ LỜI:
```
(viết câu trả lời ở đây)
```

---

## Scenario 4 — "User update profile 3 lần liên tiếp, kết quả cuối cùng SAI"

### Bối cảnh
- Service consume topic `user_profile_updated` để đồng bộ search index (Elasticsearch).
- Topic 10 partition, key = `user_id`.
- User U123 update name liên tiếp trong 1 giây: name=`A` → name=`B` → name=`C`.
- Sau khi consume, Elasticsearch hiển thị name = `B` (không phải `C`).
- Lúc đó network có blip ngắn giữa producer ↔ broker.
- Producer config:
```yaml
spring.kafka.producer:
  acks: all
  retries: 3
  enable-idempotence: false
  properties:
    max.in.flight.requests.per.connection: 5
```

### Câu hỏi
1. Kafka đảm bảo **ordering trong cùng partition**. Vì 3 message cùng `user_id` → cùng partition. Vậy tại sao vẫn out-of-order?
2. Giải thích chi tiết: `max.in.flight.requests.per.connection=5` + `retries=3` + network blip → out-of-order. Vẽ timeline.
3. 3 cách fix, mỗi cách trade-off gì:
   - `max.in.flight.requests.per.connection=1` (đơn giản)
   - `enable.idempotence=true` (cho phép in-flight=5 mà vẫn order)
   - Idempotent consumer (tự handle out-of-order với version)
4. Tại sao `enable.idempotence=true` giải quyết được? Cơ chế producer sequence number + broker dedup hoạt động thế nào?
5. Khi `enable.idempotence=true`, Kafka tự set giá trị nào cho `acks`, `retries`, `max.in.flight`? (default values)
6. **Consumer-side ordering pitfall**: nếu consumer code spawn `ExecutorService` cho mỗi message để parallel processing → out-of-order ngay cả khi broker order đúng. Java/Spring code chống lại thế nào?
7. **Idempotent consumer pattern**: lưu `last_processed_version` per user_id, reject event có version cũ hơn. Implement Java thế nào? Schema event cần field gì?
8. Trong fintech, "out-of-order processing" có thể gây thiệt hại $$ — case study transfer A→B trước B→C nhưng consume ngược: hậu quả? Cách defense in depth?

### BẠN TRẢ LỜI:
```
(viết câu trả lời ở đây)
```

---

## Scenario 5 — "Hot partition: 1 partition lag 10M, các partition khác lag 0"

### Bối cảnh
- Service consume topic `user_events`, key = `user_id`, 100 partition.
- Topic chứa event của 1M user. Hot user: CEO của 1 customer enterprise (key = `user_id=ceo_acme_corp`) generate **40% traffic** (báo cáo realtime, dashboard).
- Partition 23 (hash của `ceo_acme_corp` mod 100) lag **10M message**.
- 99 partition khác lag = 0.
- Consumer group có 50 instance → 50 instance đang idle, 1 instance đè partition 23.

### Câu hỏi
1. Tại sao Kafka **không tự rebalance traffic** giữa các partition khi 1 partition hot?
2. Quy luật: số consumer trong group ≤ số partition. Tại sao consumer thừa lại idle?
3. Liệt kê **4 solution** giải hot partition, mỗi cái trade-off rõ ràng:
   - **Composite key** (`user_id + random_suffix`) — đánh đổi ordering.
   - **Separate topic** cho hot user (dedicated topic).
   - **Increase partition count** — có giúp không? Tại sao thường KHÔNG?
   - **Virtual partition / worker pool trong consumer** — break ordering nhưng giữ partition count.
4. Composite key thế nào để giữ **eventually consistent ordering** trong batch (ví dụ flush mỗi 5s gom lại)?
5. Khi nào **chấp nhận hot partition** thay vì fix? (gợi ý: ordering critical, low volume in absolute terms)
6. **Detect hot partition** thế nào trong production? (metric, JMX, tool)
7. **Java-specific:** Spring Kafka concurrency = 10, 100 partition → mỗi consumer thread phụ trách 10 partition. Nếu partition 23 hot, thread đó stuck → các partition khác cùng thread cũng stuck. Cách fix?
8. **Bonus design question:** Nếu bro biết trước "20% user generate 80% traffic" (Pareto), bro design topic & partition strategy ngay từ đầu thế nào?

### BẠN TRẢ LỜI:
```
(viết câu trả lời ở đây)
```

---

## Scenario 6 — "Dead Letter Queue explosion: deploy bug → 10M message vào DLQ trong 1 giờ"

### Bối cảnh
- Service `order-validator` consume topic `orders`, validate, gửi sang topic `orders_validated`.
- Retry pattern: nếu validate fail → retry 3 lần (backoff 1s/5s/10s) → cuối cùng move sang topic `orders_dlq`.
- Engineer deploy bug 14:00: validator throw `NullPointerException` cho **mọi** message do field mới chưa được Avro schema register đúng.
- 14:00 → 15:00: tất cả message từ `orders` (rate 3,000 msg/s) → retry 3 lần → vào DLQ.
- DLQ swell **~10 triệu message**. Disk Kafka tăng nhanh.
- Engineer rollback code 15:10 — message mới OK. Nhưng DLQ còn 10M.

### Câu hỏi
1. Retry pattern hiện tại (3 retry on main topic) có **3 vấn đề** kinh điển — kể tên:
   - "Blocking retry" — message phía sau bị chờ.
   - "Retry amplification" — 1 message gốc → N message log.
   - "Poison pill" — bug → DLQ explosion.
2. Spring Kafka `DefaultErrorHandler` và `RetryTopicConfiguration` — pattern **non-blocking retry topic** hoạt động thế nào? Vẽ sơ đồ:
   ```
   orders → orders_retry_1s → orders_retry_5s → orders_retry_10s → orders_dlq
   ```
3. Khi nào nên **retry ngay**, khi nào **move thẳng DLQ**? (gợi ý: transient vs permanent error — `RetryableException` vs `NotRetryableException`)
4. **Phân loại error**:
   - Transient (network blip, DB timeout) → retry.
   - Deterministic (schema mismatch, validation fail) → DLQ ngay (đừng phí retry).
   - Bro implement classifier trong Spring Kafka thế nào?
5. **Reprocess DLQ** sau khi fix bug:
   - Cách 1: copy DLQ → original topic (tool: kafkacat, MirrorMaker).
   - Cách 2: dedicated DLQ consumer với retry logic.
   - Trade-off ordering, duplicate?
6. **Alerting rule** cho DLQ: alert khi nào? (gợi ý: rate, không phải tổng count)
7. **RabbitMQ DLX** (Dead Letter Exchange) khác Kafka DLQ thế nào về cơ chế? Cấu hình `x-dead-letter-exchange` trong Spring AMQP.
8. **Java-specific:** `@RetryableTopic` annotation của Spring Kafka — config example.

### BẠN TRẢ LỜI:
```
(viết câu trả lời ở đây)
```

---

## Scenario 7 — "RabbitMQ queue depth tăng từ 1k → 1M, publisher bị block"

### Bối cảnh
- E-commerce checkout dùng RabbitMQ. Queue `orders` được publish bởi 3 service, consume bởi 5 worker instance.
- 11:00: queue depth bình thường ~1,000.
- 12:00 (flash sale start): queue depth tăng linearly → 1,000,000 trong 30 phút.
- 12:30: RabbitMQ trigger **memory alarm** → flow control kích hoạt → **publisher bị block**.
- Checkout API timeout → 503 → user mất checkout.
- Config:
```yaml
spring.rabbitmq:
  listener:
    simple:
      prefetch: 1
      concurrency: 1
      max-concurrency: 5
```

### Câu hỏi
1. Vì sao queue tăng linearly — phân tích producer rate vs consumer rate.
2. **Prefetch = 1** ảnh hưởng throughput thế nào? Round-trip ack mỗi message → consumer chỉ pull 1 ở 1 thời điểm. Tăng lên thế nào?
3. Trade-off của prefetch:
   - Quá thấp (1): throughput thấp, network overhead.
   - Quá cao (1000): 1 consumer hog hết queue → các consumer khác idle, load không balance.
   - Quy tắc rule of thumb tính prefetch?
4. **Memory alarm và flow control** của RabbitMQ:
   - Khi nào trigger? (default `vm_memory_high_watermark = 0.4` → 40% RAM)
   - Publisher behavior khi flow control kích hoạt?
   - Difference giữa **memory alarm** và **disk alarm**?
5. **Lazy queue** là gì? Khi nào dùng? Trade-off?
6. **Quorum queue** vs **Mirror queue** (classic HA) vs **Stream**:
   - Mirror queue deprecated từ RabbitMQ 3.8+ — tại sao?
   - Quorum queue base on Raft consensus — khi nào dùng?
   - Stream — RabbitMQ "Kafka-like" — khi nào dùng?
7. **Spring AMQP publisher confirms + returns**: nếu broker down giữa publish, làm sao biết message đến nơi? Code Java?
8. Solution end-to-end cho flash sale:
   - Tăng consumer concurrency
   - Tăng prefetch
   - Auto-scale worker (Kubernetes HPA dựa trên queue depth)
   - Backpressure ở producer (reject sớm)
   - Khi nào nên switch sang Kafka cho use case này?

### BẠN TRẢ LỜI:
```
(viết câu trả lời ở đây)
```

---

## Scenario 8 — "Decision: Build notification system gửi 1M push/day — dùng Kafka, RabbitMQ, SQS, hay Pulsar?"

### Yêu cầu
PM brief:
- 1M push notification/day, peak ~100/giây, burst 1000/giây khi marketing campaign.
- Mỗi user subscribe nhiều topic (sports, news, deals...).
- Cần **at-least-once delivery** (chấp nhận duplicate, không chấp nhận miss).
- Retention 7 ngày (nếu user offline thì push khi online lại — within 7 ngày).
- 5 team khác nhau: marketing, news, deals... đều push.
- Có cả routing rule (push tới user theo location, language).
- Cần audit log.

### Câu hỏi
1. So sánh **6 broker** theo 6 tiêu chí (vẽ bảng):
   - **Kafka** — log-based, partition, high throughput
   - **RabbitMQ** — queue-based, routing flexible
   - **AWS SQS** — managed, standard vs FIFO
   - **Apache Pulsar** — log + queue hybrid, multi-tenancy
   - **NATS / JetStream** — lightweight, low latency
   - **Redis Streams** — embedded if đã có Redis

   Tiêu chí: throughput, latency, ordering, retention, routing, managed/self-hosted, cost, ecosystem.

2. Cho **notification use case cụ thể** này, bro chọn cái nào? Tại sao?
3. **Anti-pattern**: Bro biết team Senior khác đang thuyết phục dùng Kafka cho mọi use case ("Kafka first" mindset). Phản biện sao?
4. **Routing rule** (push theo location/language) — Kafka có support native không? Phải implement trong consumer?
5. **Retention 7 ngày**: Kafka mặc định bao lâu? RabbitMQ có retention không?
6. **Multi-tenant** (5 team): Pulsar có namespace native — Kafka làm sao tách isolation?
7. **Cost analysis**: 1M msg/day = ~12 msg/s avg. Liệu có cần Kafka cluster với 3 broker, ZooKeeper/KRaft hay chỉ cần SQS đơn giản?
8. **Khi nào bro reconsider** trong tương lai? (volume tăng 100x, cần stream processing, multi-DC...)

### BẠN TRẢ LỜI:
```
(viết câu trả lời ở đây — bảng so sánh + đề xuất + lý do)
```

---

## Bonus Scenario — "Schema evolution: thêm field required → consumer crash hàng loạt"

### Bối cảnh
- Service A produce event `OrderCreated` (Avro schema v1) lên topic `orders`.
- Service B, C, D consume topic này.
- Sprint mới: PM yêu cầu thêm `discount_code` (string, **required**) vào event.
- Engineer update Avro schema v2 (thêm `discount_code` không có default).
- **Deploy strategy:** deploy Service A (producer) trước → Service A bắt đầu emit event v2.
- Sau 5 phút: Service B, C, D báo lỗi `AvroTypeException: Required field 'discount_code' not set` → crash → consumer lag spike.

### Câu hỏi
1. Phân biệt **4 compatibility mode** của Schema Registry:
   - BACKWARD (consumer mới đọc được data cũ)
   - FORWARD (consumer cũ đọc được data mới)
   - FULL (cả 2)
   - NONE
   Mặc định Confluent Schema Registry là gì?
2. Schema v2 thêm `discount_code` **required** → break compatibility nào? Tại sao Schema Registry thường reject lúc register?
3. **Quy tắc vàng schema evolution**:
   - Field mới phải có **default value** (hoặc nullable).
   - Không bao giờ rename field — chỉ deprecate + add new.
   - Không bao giờ change type.
   - Bonus: enum thêm value mới phải có default.
4. **Deploy order** đúng cho mỗi compatibility mode:
   - BACKWARD: deploy consumer trước hay producer trước?
   - FORWARD: ngược lại?
5. **Rollback strategy** khi đã deploy producer v2 và consumer crash:
   - Cách 1: rollback producer
   - Cách 2: hot-fix consumer
   - Cách 3: stream processor convert v2 → v1
   Trade-off?
6. Avro vs Protobuf vs JSON Schema — khi nào dùng cái nào?
7. **Confluent Schema Registry workflow** với Spring Kafka — code example.
8. **Java-specific:** `KafkaAvroDeserializer` config (`specific.avro.reader=true` vs `false`) → ảnh hưởng deploy thế nào?

### BẠN TRẢ LỜI:
```
(viết câu trả lời ở đây)
```

---

## Khi xong

1. Lưu file.
2. Nói "review giúp t scenario X" hoặc "review tất cả".
3. T sẽ so với [INTERVIEW_SCENARIOS_MESSAGE_BROKER_ANSWERS.md](INTERVIEW_SCENARIOS_MESSAGE_BROKER_ANSWERS.md):
   - ✅ Đúng senior-level
   - ⚠️ Thiếu / sai
   - 🎯 Bonus point
   - ☕ Spring/Java-specific gotcha
   - 📝 Cách nói gọn hơn
