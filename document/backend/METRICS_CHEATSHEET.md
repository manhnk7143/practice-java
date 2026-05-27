# Backend Metrics & Observability Cheatsheet

> Tài liệu tra cứu các nhóm chỉ số quan trọng để theo dõi **hiệu năng, độ ổn định, tài nguyên** của hệ thống backend. Cover keyword phổ biến trong phỏng vấn Senior Backend (Java/Spring stack).
>
> **Cách dùng nhanh:**
> - Đọc bảng → nhớ acronym + đơn vị + ngưỡng healthy.
> - Section cuối có "Interview trap" — keyword nâng cao để impress.

---

## Mục lục
1. [Performance — Throughput & Latency](#1-performance--throughput--latency)
2. [Concurrency & Load](#2-concurrency--load)
3. [Reliability — SLA/SLO/SLI](#3-reliability--slasloslis)
4. [System Resource — CPU, Memory, Disk, Network](#4-system-resource--cpu-memory-disk-network)
5. [JVM-specific Metrics](#5-jvm-specific-metrics)
6. [Database Metrics](#6-database-metrics)
7. [Cache Metrics (Redis)](#7-cache-metrics-redis)
8. [Message Broker Metrics (Kafka/RabbitMQ)](#8-message-broker-metrics-kafkarabbitmq)
9. [Business Metrics (Fintech context)](#9-business-metrics-fintech-context)
10. [Observability 3 Pillars + Methodologies](#10-observability-3-pillars--methodologies)
11. [Tooling Stack (Java/Spring)](#11-tooling-stack-javaspring)
12. [Interview Trap — Keyword nâng cao](#12-interview-trap--keyword-nâng-cao)

---

## 1. Performance — Throughput & Latency

### 1.1 Throughput (lượng request xử lý)

| Acronym | Tên đầy đủ | Đơn vị | Ý nghĩa | Ngưỡng tham khảo |
|---|---|---|---|---|
| **RPS** | Requests Per Second | req/s | HTTP/API requests xử lý mỗi giây | API service tốt: 1k-10k RPS/instance |
| **QPS** | Queries Per Second | query/s | DB queries mỗi giây (read + write) | PostgreSQL 1 node: ~5k-20k QPS |
| **TPS** | Transactions Per Second | tx/s | DB transactions (1 tx = nhiều query) | OLTP banking: ~500-5k TPS |
| **Throughput** | (generic) | ops/s, MB/s | Tốc độ xử lý đơn vị công việc | tùy hệ thống |
| **IOPS** | Input/Output Ops/sec | ops/s | Disk I/O operations | SSD: 10k-100k IOPS, NVMe: 500k+ |

**Quan trọng:**
- **RPS ≠ QPS ≠ TPS.** 1 RPS có thể trigger 5-10 QPS (N+1 query problem).
- Throughput đo **steady-state**, không phải peak burst.

### 1.2 Latency (thời gian phản hồi)

| Term | Ý nghĩa | Khi nào dùng |
|---|---|---|
| **avg / mean** | Trung bình | KHÔNG dùng — bị skew bởi outlier |
| **p50 (median)** | 50% request nhanh hơn giá trị này | Baseline UX |
| **p95** | 95% nhanh hơn | Common SLO target |
| **p99** | 99% nhanh hơn | Senior-level SLO |
| **p99.9** | "Three nines" | High-traffic service, tail latency |
| **p99.99** | "Four nines" | Critical fintech, < 0.01% slow |
| **Max** | Worst case | Debug spike |
| **TTFB** | Time To First Byte | Đo latency network + server start |
| **RTT** | Round Trip Time | Latency network 2 chiều |
| **Tail latency** | p99+ latency | "Long tail" problem — 1 slow request có thể block cả chain |

**Quy tắc vàng:** Luôn dùng **percentile**, không bao giờ dùng average. p99 latency 1 service = 2s nghĩa là cứ 100 user thì 1 user wait 2s.

**Apdex Score (Application Performance Index):**
- Công thức: `(satisfied + tolerating/2) / total`
- Satisfied: response < T (target threshold)
- Tolerating: response < 4T
- Frustrated: > 4T
- Range 0-1. > 0.94 = excellent.

### 1.3 Java/Spring context

- **Spring Boot Actuator** expose `http.server.requests` với histogram → tự tính p50/p95/p99 qua Micrometer.
- **Tomcat metrics**: `tomcat.threads.busy`, `tomcat.threads.current`.

---

## 2. Concurrency & Load

| Chỉ số | Ý nghĩa | Healthy/Warning |
|---|---|---|
| **Concurrent users** | Số user active cùng lúc | Capacity planning |
| **Concurrent connections** | TCP/HTTP connection đang mở | Limit: ~1000-10k/instance |
| **Active sessions** | Session đang authenticate | Track stickiness |
| **Request queue depth** | Số request đang chờ thread | > 0 = bị bottleneck thread pool |
| **Thread pool utilization** | % thread đang busy | < 70% healthy, > 90% saturation |
| **Connection pool utilization** | % connection DB đang dùng (HikariCP) | < 80% healthy; > 90% = scale up pool hoặc fix slow query |
| **Backpressure** | Cơ chế chống overload (reject/throttle khi quá tải) | Concept, không phải số |
| **Saturation** | Mức độ "đầy" của resource (% capacity dùng) | Golden signal |

**Java/Spring:**
- HikariCP metrics: `hikaricp.connections.active`, `hikaricp.connections.pending`, `hikaricp.connections.timeout`.
- Tomcat: `tomcat.threads.busy / tomcat.threads.config.max`.
- Spring Kafka consumer: `kafka.consumer.records.lag`, `kafka.consumer.fetch.manager.fetch.latency`.

**Concurrency law (Little's Law):**
```
Concurrent requests = Throughput × Average latency
```
Ví dụ: 1000 RPS × 100ms latency = 100 concurrent requests → cần pool size > 100.

---

## 3. Reliability — SLA/SLO/SLI

### 3.1 The trinity

| Term | Định nghĩa | Ai quan tâm |
|---|---|---|
| **SLI** (Service Level Indicator) | **Đo** thực tế (availability, latency, error rate) | Engineer |
| **SLO** (Service Level Objective) | **Mục tiêu** nội bộ (target SLI) | Engineering team |
| **SLA** (Service Level Agreement) | **Cam kết** với customer (kèm penalty nếu vi phạm) | Business, legal |

**Hierarchy:** SLO **chặt hơn** SLA (buffer). Ví dụ SLA 99.9% → SLO 99.95% (margin 0.05%).

### 3.2 Availability — "Nines"

| Availability | Downtime/năm | Downtime/tháng | Downtime/tuần |
|---|---|---|---|
| 99% (2 nines) | 3.65 ngày | 7.2 giờ | 1.68 giờ |
| 99.9% (3 nines) | 8.76 giờ | 43.8 phút | 10.1 phút |
| 99.95% | 4.38 giờ | 21.9 phút | 5 phút |
| 99.99% (4 nines) | 52.6 phút | 4.4 phút | 1 phút |
| 99.999% (5 nines) | 5.26 phút | 26.3 giây | 6 giây |

**Banking/Fintech thường:** 99.99% (4 nines) hoặc cao hơn cho core transaction. Tier khác (UI, analytic) thấp hơn được.

### 3.3 Error & Failure metrics

| Metric | Ý nghĩa |
|---|---|
| **Error rate** | Số request fail / tổng request (%) |
| **Success rate** | 1 - error rate |
| **5xx rate** | Server errors / total |
| **4xx rate** | Client errors / total (track separately) |
| **Timeout rate** | Request bị timeout / total |
| **Circuit breaker trip rate** | Tần suất CB chuyển sang OPEN |
| **Retry rate** | Số request bị retry |

### 3.4 Incident response metrics

| Acronym | Tên đầy đủ | Ý nghĩa |
|---|---|---|
| **MTBF** | Mean Time Between Failures | Khoảng cách trung bình giữa các incident |
| **MTTD** | Mean Time To Detect | Từ khi failure xảy ra → team biết |
| **MTTA** | Mean Time To Acknowledge | Từ alert → engineer ack |
| **MTTR** | Mean Time To Recover/Repair | Từ failure → khôi phục |
| **MTTF** | Mean Time To Failure | (cho hardware) tuổi thọ trung bình đến fail |

**Mantra SRE:** MTTR quan trọng hơn MTBF. Hệ thống tốt = phục hồi nhanh, không phải không bao giờ fail.

### 3.5 Error Budget

- **Error Budget** = `100% - SLO`
- SLO 99.9% → budget 0.1% = 43.8 phút/tháng.
- Khi tiêu hết budget: freeze feature mới, focus reliability.
- **Burn rate**: tốc độ tiêu budget. Burn rate 10x → tiêu hết budget tháng trong vài giờ → page on-call.

---

## 4. System Resource — CPU, Memory, Disk, Network

### 4.1 CPU

| Metric | Ý nghĩa | Ngưỡng |
|---|---|---|
| **CPU utilization %** | % thời gian CPU bận | < 70% healthy, > 85% warning |
| **CPU user** | Thời gian chạy user code | Phần lớn nên ở đây |
| **CPU system (kernel)** | Thời gian syscall, kernel work | < 30% |
| **CPU iowait** | CPU chờ disk I/O | > 10% = disk bottleneck |
| **CPU steal** | CPU "bị mượn" bởi hypervisor (cloud VM) | > 10% = noisy neighbor |
| **Load average** | Số process runnable + uninterruptible trong 1/5/15 phút | > số core = quá tải |
| **Context switches/s** | Số lần switch giữa thread | > 100k/s warning |
| **Run queue length** | Số process chờ CPU | > 0 thường xuyên = saturation |

**Load average vs CPU%:**
- CPU% = instant.
- Load avg = trend over time. 4-core machine, load = 4.0 → CPU full nhưng không quá tải. Load = 8.0 → quá tải 2x.

### 4.2 Memory

| Metric | Ý nghĩa |
|---|---|
| **RSS** (Resident Set Size) | Memory thực sự đang dùng trong RAM |
| **Virtual memory** | Total memory được allocate (gồm swap, mmap) |
| **Cached** | OS page cache (file đã read, cache để re-use) |
| **Buffers** | I/O buffer (tạm cho block device) |
| **Free** | RAM trống thật sự |
| **Available** | RAM có thể dùng ngay (= free + cached evictable) |
| **Swap used** | Memory bị swap ra disk → chậm 1000x |
| **OOM kill** | Out-Of-Memory killer kill process |

**Linux mantra:** "Free memory is wasted memory" — OS dùng RAM trống làm cache, đó là tốt.

### 4.3 Disk

| Metric | Đơn vị | Ý nghĩa |
|---|---|---|
| **IOPS** | ops/s | I/O operations per second |
| **Throughput** | MB/s | Bytes per second |
| **Latency** | ms | Thời gian 1 I/O |
| **Queue depth** | (count) | I/O đang chờ |
| **Utilization** | % | % time disk bận |
| **Read/Write ratio** | (%) | Cân bằng workload |

**SSD vs HDD vs NVMe:**
- HDD: 100-200 IOPS, latency 5-10ms.
- SSD SATA: 10k-100k IOPS, < 1ms.
- NVMe: 500k+ IOPS, < 100μs.

### 4.4 Network

| Metric | Ý nghĩa |
|---|---|
| **Bytes in/out per second** | Bandwidth usage |
| **Packets per second** | Packet rate |
| **TCP connections (established/time_wait/close_wait)** | Track connection state |
| **Retransmits** | Packet retransmission rate (> 1% = network issue) |
| **Drops** | Packet bị drop (queue full) |
| **Errors** | CRC errors, frame errors |
| **File descriptors** | Open FD (mỗi connection 1 FD) |

**TIME_WAIT problem:** TCP connection sau close giữ TIME_WAIT 2 × MSL (~60s). High traffic → port exhaustion. Fix: `tcp_tw_reuse`, keep-alive, connection pooling.

---

## 5. JVM-specific Metrics

### 5.1 Heap & Memory

| Metric | Ý nghĩa | Java flag liên quan |
|---|---|---|
| **Heap used** | Memory heap đang dùng | `-Xmx`, `-Xms` |
| **Heap committed** | Heap đã allocate từ OS | |
| **Heap max** | Giới hạn tối đa | `-Xmx` |
| **Eden space** | Young gen nhỏ nhất, new object sinh ra ở đây | |
| **Survivor (S0/S1)** | Object sống qua young GC ở đây | |
| **Old gen (Tenured)** | Object sống lâu | |
| **Metaspace** | Class metadata (Java 8+, thay PermGen) | `-XX:MaxMetaspaceSize` |
| **Direct memory** | Off-heap (Netty, NIO buffer) | `-XX:MaxDirectMemorySize` |
| **Code cache** | JIT-compiled code | `-XX:ReservedCodeCacheSize` |

### 5.2 Garbage Collection

| Metric | Ý nghĩa | Healthy |
|---|---|---|
| **GC pause time** | Thời gian STW (Stop The World) | p99 < 200ms (G1), < 10ms (ZGC) |
| **GC frequency** | Lần GC/phút | Young GC: 1-10/min; Full GC: < 1/h |
| **GC throughput** | % time app chạy / total time | > 95% |
| **Young GC** | Clear Eden + Survivor | Fast (ms) |
| **Mixed GC** (G1) | Young + 1 phần Old | Hundreds of ms |
| **Full GC** | Toàn bộ heap | Bad — seconds |
| **Allocation rate** | MB/s object được tạo | High rate → GC pressure |
| **Promotion rate** | MB/s object lên Old gen | High = potential leak hoặc tune |

**GC algorithm comparison:**

| GC | Pause | Throughput | Heap size | Java version |
|---|---|---|---|---|
| **Serial** | High | Low | < 100MB | Single-thread, embedded |
| **Parallel** | Medium-High | **Best** throughput | < 4GB | Batch job (no SLA) |
| **CMS** | Low | Medium | 4-32GB | Deprecated từ Java 9 |
| **G1** | Medium (< 200ms) | High | 4-64GB | Default Java 9+ |
| **ZGC** | **< 10ms** | Medium | 8GB-16TB | JDK 11+, production-ready 15+ |
| **Shenandoah** | < 10ms | Medium | similar ZGC | OpenJDK |

**Senior tip:** Cho low-latency service → **ZGC**. Cho throughput job (batch) → **Parallel**. Default Spring Boot → G1.

### 5.3 Thread

| Metric | Ý nghĩa |
|---|---|
| **Live threads** | Thread đang chạy |
| **Daemon threads** | Background thread |
| **Peak threads** | Max kể từ JVM start |
| **Blocked threads** | Đang chờ lock |
| **Waiting threads** | Đang `wait()`, `park()` |
| **Deadlocked threads** | Detected deadlock (qua `ThreadMXBean.findDeadlockedThreads()`) |

### 5.4 JIT & Class loading

| Metric | Ý nghĩa |
|---|---|
| **Classes loaded** | Số class đã load |
| **Classes unloaded** | Số class đã unload |
| **JIT compilation time** | Thời gian compile bytecode → native |

---

## 6. Database Metrics

### 6.1 Throughput

| Metric | Ý nghĩa |
|---|---|
| **QPS read / write** | Query rate split theo loại |
| **TPS** | Transactions/s |
| **Active connections** | Connection đang busy (server-side) |
| **Idle connections** | Connection idle trong pool |
| **Slow query rate** | Query > N ms / total |

### 6.2 Replication

| Metric | Ý nghĩa |
|---|---|
| **Replication lag** (seconds/bytes) | Replica chậm bao nhiêu so với primary |
| **Replication slot lag** (Postgres) | WAL chưa replicate |
| **Lag in seconds behind master** (MySQL) | `SHOW SLAVE STATUS` |

**Healthy:** lag < 1s. Warning: > 5s. Critical: > 30s (read-after-write break).

### 6.3 Lock & Contention

| Metric | Ý nghĩa |
|---|---|
| **Lock wait time** | Thời gian transaction chờ lock |
| **Deadlock count** | Số deadlock detected |
| **Long-running transaction** | Transaction > N giây (1 phút = warning) |
| **Idle in transaction** (Postgres) | Connection holding tx mà không làm gì → leak |

### 6.4 Storage & Cache

| Metric | Ý nghĩa |
|---|---|
| **Buffer cache hit ratio** | (1 - disk_reads / total_reads) × 100% — healthy > 99% |
| **Index hit ratio** | Tương tự nhưng cho index |
| **Table size, row count** | Track growth |
| **Bloat ratio** (Postgres) | Dead tuple / live tuple |
| **WAL size** (Postgres) | Write-Ahead Log size — track checkpoint |
| **Binlog size** (MySQL) | Tương tự |
| **Vacuum stats** (Postgres) | Last vacuum, vacuum lag |

### 6.5 Postgres-specific

- `pg_stat_activity` — list active query/connection.
- `pg_stat_database` — DB-level stats.
- `pg_stat_user_tables` — per-table stats (sequential scan rate, vacuum count).
- `pg_stat_replication` — replication lag.
- `pg_stat_statements` extension — top slow query.

### 6.6 MySQL-specific

- `SHOW ENGINE INNODB STATUS` — lock, deadlock detail.
- `performance_schema` — query stats.
- `SHOW PROCESSLIST` — active query.

---

## 7. Cache Metrics (Redis)

| Metric | Ý nghĩa | Healthy |
|---|---|---|
| **Hit rate** | hits / (hits + misses) | > 95% |
| **Miss rate** | misses / total | < 5% |
| **Eviction rate** | Keys bị evict / s (memory full → LRU/LFU drop) | 0 nếu sized đúng |
| **Memory usage** | `used_memory` vs `maxmemory` | < 80% |
| **Latency p99** | Redis command latency | < 1ms (cùng DC) |
| **Connection count** | Client connected | track pool size |
| **Ops/sec** | Commands/s | Redis 1 node: 100k+ ops/s |
| **Slow log count** | Command > threshold (default 10ms) | 0 |
| **Key count** | `dbsize` | track growth |
| **Expired keys/s** | Active expiration | normal |
| **Replication lag** | Master → replica delay | < 100ms |
| **Keyspace hit/miss** | `INFO stats` |  |

**Eviction policy:** `noeviction` (default, reject write khi full), `allkeys-lru`, `allkeys-lfu`, `volatile-lru` (chỉ key có TTL).

---

## 8. Message Broker Metrics (Kafka / RabbitMQ / SQS / Pulsar)

> Cross-reference: scenarios về broker xem [INTERVIEW_SCENARIOS_MESSAGE_BROKER.md](INTERVIEW_SCENARIOS_MESSAGE_BROKER.md).

### 8.1 Kafka — Producer

| Metric (JMX MBean) | Ý nghĩa | Đơn vị | Healthy |
|---|---|---|---|
| **record-send-rate** | Messages publish per second | msg/s | Track baseline |
| **record-send-total** | Tổng messages đã publish | count | Cumulative |
| **request-latency-avg / max / p99** | Time producer → broker ack | ms | < 50ms (intra-DC) |
| **batch-size-avg** | Bytes per batch | bytes | Tăng → throughput ↑ |
| **batch-size-max** | Max bytes 1 batch | bytes | ≤ `batch.size` config |
| **records-per-request-avg** | Records per produce request | count | Higher = more efficient |
| **compression-rate-avg** | Compressed / uncompressed | ratio | < 1.0 (lower = better compression) |
| **buffer-available-bytes** | Buffer còn trống | bytes | > 10% buffer total |
| **buffer-exhausted-rate** | Rate buffer full → block | events/s | 0 — nếu > 0, producer blocked |
| **record-error-rate** | Failed send rate | events/s | 0 healthy |
| **record-retry-rate** | Retry rate | events/s | Spike → broker issue |
| **request-rate** | Produce request/s | req/s | Track |
| **outgoing-byte-rate** | Bytes out producer | bytes/s | Network capacity |
| **record-queue-time-avg** | Time message wait in accumulator | ms | < `linger.ms` |

**Spring Boot Actuator metrics:**
- `kafka.producer.record.send.total`
- `kafka.producer.record.send.rate`
- `kafka.producer.io.wait.time.ns.avg`

### 8.2 Kafka — Consumer

| Metric | Ý nghĩa | Đơn vị | Healthy |
|---|---|---|---|
| **records-lag** | Per-partition lag | messages | < 1000 hoặc < 1s catchup |
| **records-lag-max** | Max lag across all partition | messages | Critical metric — alert |
| **records-lag-avg** | Avg lag | messages | Track trend |
| **records-consumed-rate** | Messages consumed/s | msg/s | ≥ producer rate |
| **bytes-consumed-rate** | Bytes/s | bytes/s | Network capacity |
| **fetch-rate** | Fetch requests/s | req/s | Track |
| **fetch-latency-avg / max** | Latency mỗi fetch | ms | < 100ms |
| **fetch-size-avg** | Bytes per fetch | bytes | Tune `fetch.min.bytes` |
| **records-per-request-avg** | Records mỗi fetch | count | Tăng → ít round-trip |
| **commit-rate** | Offset commits/s | commits/s | Track |
| **commit-latency-avg** | Latency commit | ms | < 50ms |
| **rebalance-rate-per-hour** | Rebalance/h | events/h | **< 1/h**; spike = unstable |
| **rebalance-latency-avg / max** | Time mỗi rebalance | ms | < 5s (eager), < 1s (cooperative) |
| **failed-rebalance-rate** | Failed rebalance | events/s | 0 |
| **heartbeat-rate** | Heartbeat to coordinator | events/s | ≈ `1 / heartbeat.interval.ms` |
| **last-heartbeat-seconds-ago** | Time since last heartbeat | s | < `session.timeout / 2` |
| **assigned-partitions** | Partition đang assign | count | > 0 healthy (0 = bị kick) |
| **poll-idle-ratio-avg** | % time consumer idle wait poll | ratio 0-1 | < 0.5 (nếu 0.9 → consumer not utilizing) |

**End-to-end latency (custom):**
- Tự inject `producer_timestamp` vào message header.
- Consumer measure `processing_time - producer_timestamp` → end-to-end latency.

### 8.3 Kafka — Broker

| Metric | Ý nghĩa | Critical Threshold |
|---|---|---|
| **UnderReplicatedPartitions** | Partition có ISR < replication factor | **> 0 = warning, > 5 = critical** |
| **OfflinePartitionsCount** | Partition không có leader | **> 0 = critical (unavailable)** |
| **UnderMinIsrPartitionCount** | Partition có ISR < `min.insync.replicas` | **> 0 = writes blocked với `acks=all`** |
| **ActiveControllerCount** | Controller broker count | **luôn = 1** (= 0 hoặc > 1 = critical) |
| **IsrShrinksPerSec** | Rate replica fall out of ISR | Spike = broker overload |
| **IsrExpandsPerSec** | Rate replica rejoin ISR | Should match shrinks |
| **LeaderElectionRateAndTimeMs** | Leader election events | High rate = unstable |
| **UncleanLeaderElectionsPerSec** | Election với out-of-sync replica | **0** (data loss risk) |
| **NetworkProcessorAvgIdlePercent** | Network thread idle | > 30% healthy, < 30% = overload |
| **RequestHandlerAvgIdlePercent** | Request handler thread idle | > 30% |
| **BytesInPerSec** / **BytesOutPerSec** | Throughput | Capacity planning |
| **MessagesInPerSec** | Messages/s broker receive | Track |
| **TotalProduceRequestsPerSec** | Produce req/s | Track |
| **TotalFetchRequestsPerSec** | Fetch req/s | Track |
| **RequestQueueSize** | Pending request in queue | Spike = broker overload |
| **LogFlushRateAndTimeMs** | Disk flush rate | Disk I/O health |
| **LogEndOffset / LogStartOffset** | Per partition offset bounds | Track retention |
| **LogSize** | Bytes per partition | Disk usage |
| **NumDelayedOperations** | Delayed produce/fetch ops | Spike = slow client |

**KRaft mode (Kafka 3.3+, no ZooKeeper):**
- **MetadataLogOffset** — controller metadata log
- **MetadataApplyErrorCount** — metadata apply errors

### 8.4 Kafka — Connection & Network

| Metric | Ý nghĩa |
|---|---|
| **connection-count** | Active TCP connection |
| **connection-creation-rate** | New connection/s |
| **connection-close-rate** | Closed connection/s |
| **network-io-rate** | I/O ops/s |
| **incoming-byte-rate / outgoing-byte-rate** | Bytes in/out |
| **response-rate** | Responses/s |
| **request-rate** | Requests/s |
| **io-wait-ratio** | % time io wait | < 0.3 healthy |

### 8.5 Kafka — Transaction (EOS)

| Metric | Ý nghĩa |
|---|---|
| **transaction-commit-rate** | Tx commit/s |
| **transaction-abort-rate** | Tx abort/s |
| **transaction-init-rate** | `initTransactions()` rate |
| **transaction-send-records-rate** | Records trong tx |
| **transactional-id-expired-rate** | Tx ID expire (idle timeout) |

### 8.6 Spring Kafka — Container

| Spring metric | Ý nghĩa |
|---|---|
| `spring.kafka.listener.active` | Active listener container |
| `spring.kafka.listener.idle` | Idle time |
| `spring.kafka.listener.runtime` | Listener runtime |
| Custom Micrometer `Timer` on `@KafkaListener` method | Processing latency per message |

### 8.7 RabbitMQ — Queue

| Metric | Ý nghĩa | Healthy |
|---|---|---|
| **queue depth (`messages`)** | Total messages (ready + unacked) | < 1000 (use case dependent) |
| **messages_ready** | Message chưa deliver | < 100 (real-time use) |
| **messages_unacknowledged** | Đã deliver chưa ack | < prefetch × consumer_count |
| **messages_persistent** | Persistent messages count | Track |
| **publish_rate** | msg/s in | Track |
| **deliver_rate** | msg/s out (deliver) | ≥ publish rate |
| **ack_rate** | Messages acked/s | ≈ deliver rate |
| **redeliver_rate** | Re-delivered (after nack/reject) | Spike = consumer bug |
| **consumer_utilization** | % time consumer busy | > 0.8 healthy |
| **consumers** | Active consumer count | > 0 |
| **message_bytes** | Total bytes in queue | < `vm_memory_high_watermark` |
| **message_bytes_persistent** | Persistent bytes | Disk usage |
| **head_message_timestamp** | Age of oldest message in queue | Track lag |

### 8.8 RabbitMQ — Node / Cluster

| Metric | Ý nghĩa | Healthy |
|---|---|---|
| **memory.used / memory.total** | Memory usage | < 40% (high watermark default) |
| **disk_free** | Free disk | > `disk_free_limit` (default 50MB) |
| **fd_used / fd_total** | File descriptors | < 80% |
| **socket_used / socket_total** | Socket count | < 80% |
| **proc_used / proc_total** | Erlang process count | < 80% |
| **mem_alarm** | Memory alarm triggered | **false** (true = publishers blocked) |
| **disk_alarm** | Disk alarm | **false** |
| **uptime** | Node uptime (sec) | Track restarts |
| **gc_num** | Erlang GC count | Track |
| **gc_bytes_reclaimed** | Bytes reclaimed by GC | Track |
| **partitions** | Network partitions detected | **empty** (split brain) |

### 8.9 RabbitMQ — Connection / Channel

| Metric | Ý nghĩa | Healthy |
|---|---|---|
| **connections** | TCP connections | Track |
| **channels** | AMQP channels | < 1000/connection |
| **channels_per_connection_avg** | Avg channel/conn | < 10 (channel leak nếu cao) |
| **publisher_confirms_rate** | Publisher confirm/s | Match publish rate |
| **return_unroutable_rate** | Unroutable returned | 0 (config issue nếu > 0) |

### 8.10 AWS SQS

| Metric (CloudWatch) | Ý nghĩa |
|---|---|
| **ApproximateNumberOfMessagesVisible** | Messages có thể consume | Queue depth |
| **ApproximateNumberOfMessagesNotVisible** | In-flight (đã receive chưa delete) | Should be ~ consumer × batch |
| **ApproximateNumberOfMessagesDelayed** | Messages delayed | Track |
| **NumberOfMessagesSent** | Sent/period | Throughput |
| **NumberOfMessagesReceived** | Received/period | Throughput |
| **NumberOfMessagesDeleted** | Deleted/period | Processed |
| **NumberOfEmptyReceives** | Empty long-poll responses | High = waste |
| **ApproximateAgeOfOldestMessage** | Age of oldest msg (sec) | Lag indicator |
| **SentMessageSize** | Bytes per message | Track |

### 8.11 Apache Pulsar

| Metric | Ý nghĩa |
|---|---|
| **pulsar_topics_count** | Total topics |
| **pulsar_subscriptions_count** | Total subscriptions |
| **pulsar_producers_count** | Active producers |
| **pulsar_consumers_count** | Active consumers |
| **pulsar_msg_backlog** | Subscription backlog | Like Kafka lag |
| **pulsar_in_rate / pulsar_out_rate** | Throughput | msg/s |
| **pulsar_storage_size** | BookKeeper storage |
| **pulsar_storage_write_latency_le_*** | Write latency histogram |
| **pulsar_ml_cache_hits_rate** | Managed ledger cache hit | > 90% |

### 8.12 Critical Alerts Recipe

| Alert | Condition | Severity |
|---|---|---|
| Kafka consumer lag tăng đột biến | `records_lag_max > 100000 AND increase > 50%/5min` | P1 |
| Kafka under-replicated partitions | `UnderReplicatedPartitions > 0 for 5min` | P1 |
| Kafka offline partitions | `OfflinePartitionsCount > 0` | P0 |
| Kafka rebalance storm | `rebalance_rate > 5/h` | P2 |
| Kafka DLQ spike | `rate(dlq_messages[5m]) > rate(main_topic[5m]) * 0.05` | P2 |
| RabbitMQ memory alarm | `mem_alarm == true` | P0 |
| RabbitMQ queue depth | `messages > X AND growing > 1min` | P1 |
| RabbitMQ unacked grow | `messages_unacknowledged > prefetch * consumers * 2` | P2 |
| SQS oldest message age | `ApproximateAgeOfOldestMessage > 300s` | P1 |
| Producer error spike | `record_error_rate > 0.01` | P2 |

### 8.13 Tools

| Tool | Vai trò |
|---|---|
| **Burrow** (LinkedIn) | Kafka consumer lag monitor (multi-cluster) |
| **kafka-lag-exporter** | Prometheus exporter for Kafka lag |
| **Cruise Control** | Kafka auto rebalance & broker management |
| **Conduktor / Kafdrop / AKHQ** | Kafka UI |
| **RabbitMQ Management Plugin** | Built-in UI + Prometheus exporter |
| **CloudWatch** | AWS SQS native |
| **Confluent Control Center** | Commercial Kafka monitoring |

---

## 9. Business Metrics (Fintech context)

| Metric | Ý nghĩa |
|---|---|
| **DAU/MAU** | Daily/Monthly Active Users |
| **Conversion rate** | % user complete flow (e.g., checkout) |
| **Transaction success rate** | Charged successfully / attempted |
| **Average Transaction Value (ATV)** | Doanh thu / số transaction |
| **Revenue per transaction** | Doanh thu/tx |
| **Chargeback rate** | Refund/dispute rate |
| **Fraud rate** | Fraud detected/total |
| **Churn rate** | User rời đi |
| **NPS** | Net Promoter Score |

**Senior tip:** Khi phỏng vấn fintech, luôn liên kết technical metric với business metric. Ví dụ: "Tăng cache hit rate từ 95% → 99% → giảm DB load 80% → tăng checkout success rate 0.5% → +$X/month revenue".

---

## 10. Observability 3 Pillars + Methodologies

### 10.1 Three Pillars of Observability

| Pillar | Mô tả | Ví dụ |
|---|---|---|
| **Metrics** | Số liệu over time, aggregated | RPS, CPU%, p99 latency |
| **Logs** | Discrete events, text/JSON | Stack trace, audit log |
| **Traces** | Path của 1 request qua nhiều service | Distributed trace span |

**Trade-off:**
- **Cardinality**: Metrics rẻ nhưng giới hạn label (user_id label → blow up). Logs/traces đắt nhưng dimension không giới hạn.
- **Sampling**: Traces thường sample (1-10%) vì quá nhiều data.

### 10.2 Golden Signals (Google SRE)

**LTES — Latency, Traffic, Errors, Saturation** (4 chỉ số phải monitor cho mọi service):

| Signal | Ý nghĩa | Ví dụ |
|---|---|---|
| **Latency** | Thời gian xử lý | p99 < 200ms |
| **Traffic** | Lượng demand | RPS, QPS |
| **Errors** | Tỉ lệ fail | 5xx rate < 0.1% |
| **Saturation** | Mức độ "đầy" | CPU < 70%, thread pool < 80% |

### 10.3 USE Method (Brendan Gregg) — cho resource

**USE — Utilization, Saturation, Errors** (cho mọi resource: CPU, memory, disk, network):
- **Utilization**: % time resource bận.
- **Saturation**: bao nhiêu work đang đợi.
- **Errors**: error count.

### 10.4 RED Method — cho service/request

**RED — Rate, Errors, Duration** (cho mỗi service):
- **Rate**: requests/s.
- **Errors**: failed requests.
- **Duration**: latency distribution.

**Khi nào dùng cái nào?**
- USE: debug resource bottleneck (CPU spike, disk full).
- RED: monitor service health, alerting.
- LTES: hybrid — cả service và resource.

### 10.5 Other concepts

- **Cardinality**: số unique combination của label/dimension. High cardinality (user_id, request_id) → expensive cho metrics.
- **Sampling rate**: % traces được lưu (1%, 10%).
- **Aggregation**: rate, sum, avg, percentile — pre-compute cho query nhanh.
- **Retention**: thời gian giữ data (metrics 30-90 ngày, logs 7-30 ngày, traces 7 ngày).
- **Cardinality explosion**: high-cardinality label làm metrics storage scale tuyến tính → cost spike.

---

## 11. Tooling Stack (Java/Spring)

### 11.1 Metrics

| Tool | Vai trò |
|---|---|
| **Micrometer** | Metrics facade trong Java/Spring (như SLF4J cho metrics) |
| **Prometheus** | Pull-based metrics DB + alerting |
| **Grafana** | Dashboard, visualize |
| **Datadog / New Relic / Dynatrace** | Commercial APM all-in-one |
| **VictoriaMetrics** | Prometheus-compatible, scalable |
| **InfluxDB** | Time-series DB |

**Spring Boot Actuator** expose metrics qua `/actuator/prometheus` mặc định khi có Micrometer Prometheus.

### 11.2 Logs

| Tool | Vai trò |
|---|---|
| **Logback / Log4j2** | Logging framework Java |
| **ELK stack** | Elasticsearch + Logstash + Kibana |
| **Loki** | Grafana's log aggregation |
| **Splunk** | Commercial |
| **Fluentd / Fluent Bit** | Log shipper |
| **MDC** (Mapped Diagnostic Context) | Thread-local context (trace_id, user_id) |

### 11.3 Tracing

| Tool | Vai trò |
|---|---|
| **OpenTelemetry** | Vendor-neutral instrumentation standard (thay Jaeger client, Zipkin client) |
| **Jaeger** | Distributed tracing backend |
| **Zipkin** | Tương tự Jaeger |
| **Spring Cloud Sleuth** | Spring integration cho tracing (giờ Micrometer Tracing) |
| **Tempo** | Grafana's tracing backend |

### 11.4 APM (all-in-one)

- **Datadog APM**, **New Relic**, **Dynatrace**, **AppDynamics**, **Elastic APM**.
- Auto-instrument Java agent.

### 11.5 Profiling

- **JFR** (Java Flight Recorder) — built-in JDK 11+.
- **Async-profiler** — sampling profiler.
- **YourKit / JProfiler** — commercial.
- **VisualVM / JConsole** — built-in.

---

## 12. Interview Trap — Keyword nâng cao

### 12.1 Câu nói impress interviewer

> "Tôi monitor service bằng **Golden Signals (LTES)**, dùng **RED method** cho HTTP layer và **USE method** cho infrastructure. Metric chính là **p99 latency**, **error rate**, **saturation** (HikariCP utilization, thread pool busy ratio). Alert dựa trên **burn rate** của error budget — chứ không dựa trên threshold tĩnh."

### 12.2 Trade-off thường được hỏi

| Câu hỏi | Trade-off trả lời |
|---|---|
| "Đo latency thì dùng avg hay p99?" | **p99**. Avg bị skew bởi outlier — nếu 99 user 100ms + 1 user 10s thì avg ~200ms, không phản ánh trải nghiệm thực. |
| "Track user_id trong metrics tốt không?" | **Không** — high cardinality, blow up storage. Track trong **logs/traces**, không phải metrics. |
| "Bao lâu giữ logs/metrics/traces?" | Metrics 30-90 ngày (downsampling), logs 7-30 ngày, traces 1-7 ngày (do volume lớn + sample). |
| "Alert khi nào page on-call?" | Khi **vi phạm SLO** hoặc **burn rate cao** — không phải mỗi spike. Tránh alert fatigue. |
| "Tại sao chỉ alert symptom không alert cause?" | Alert symptom (user-impact) thì on-call biết user đang đau. Alert cause (CPU spike) → noise nếu không impact user. SRE practice. |

### 12.3 Anti-pattern thường gặp (đừng nói trong phỏng vấn)

- ❌ "Alert khi CPU > 80%" → spike OK nếu user không impact.
- ❌ "Average response time < 200ms" → dùng p99.
- ❌ "Log mọi thứ" → log volume khổng lồ, $$$.
- ❌ "Sample 100% traces" → cost cực cao, dùng head-based hoặc tail-based sampling.
- ❌ "Dashboard 50 metric" → không ai nhìn được; tập trung Golden Signals.

### 12.4 Senior-level concept ít người biết

- **Tail at scale (Jeff Dean)**: latency tail càng tệ khi fanout càng nhiều. 1 service p99 = 1s, fanout 100 service → p63 user request gặp slow → latency 99 percentile thực tế ~ 99%.
- **Hedged request**: gửi duplicate request đến 2 replica, lấy response nào về trước → giảm tail latency.
- **Adaptive sampling**: sample nhiều khi error, ít khi normal.
- **eBPF**: kernel-level tracing không cần modify app (Pixie, Cilium Hubble).
- **Continuous profiling**: profile production 24/7 với overhead < 1% (Pyroscope, Parca).
- **Exemplar**: link 1 metric data point → 1 trace cụ thể (Prometheus + Tempo).
- **OpenTelemetry là standard, không phải tool** — replace vendor-specific SDK.

### 12.5 Spring/Java-specific keyword

- **Micrometer Timer vs Counter vs Gauge vs DistributionSummary**: 4 metric type cơ bản.
- **`@Timed`, `@Counted`** annotation của Micrometer.
- **`MeterRegistry`** — central registry.
- **HikariCP MBean** expose JMX metric.
- **JFR Continuous Recording** trên production.
- **Spring Boot Actuator endpoints**: `/health`, `/metrics`, `/prometheus`, `/threaddump`, `/heapdump`, `/loggers`.

---

## Cheat sheet 1-page (tóm tắt nhanh)

```
PERFORMANCE:     RPS, QPS, TPS, IOPS, p50/p95/p99 latency, TTFB
CONCURRENCY:     concurrent users, thread pool, connection pool, queue depth, saturation
RELIABILITY:     SLI/SLO/SLA, 99.99% (4 nines), MTBF/MTTR/MTTD, error budget, burn rate
RESOURCE CPU:    util%, load avg, iowait, steal, context switches
RESOURCE MEM:    RSS, virtual, cached, swap, OOM
RESOURCE DISK:   IOPS, throughput, latency, queue depth
RESOURCE NET:    bandwidth, retransmits, drops, TIME_WAIT
JVM:             heap (Eden/Survivor/Old), GC pause, GC throughput, allocation rate, threads
                 GC algos: Serial / Parallel / G1 (default) / ZGC (low-latency) / Shenandoah
DB:              QPS, TPS, replication lag, lock wait, deadlock, buffer hit ratio, slow query
CACHE (Redis):   hit rate, eviction, memory, latency, ops/sec
KAFKA:           consumer lag, ISR, under-replicated partitions, rebalance
GOLDEN SIGNALS:  Latency / Traffic / Errors / Saturation (LTES) — Google SRE
USE:             Utilization / Saturation / Errors (Brendan Gregg) — for resources
RED:             Rate / Errors / Duration — for services
3 PILLARS:       Metrics + Logs + Traces (OpenTelemetry standard)
```

> **Mantra cuối:** "Không đo được thì không cải thiện được. Đo sai metric thì còn tệ hơn không đo."
