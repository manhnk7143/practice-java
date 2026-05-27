# Backend Mastery Roadmap — Zero to Hero
> Góc nhìn từ 15+ năm thực chiến xây dựng hệ thống phức tạp

---

## Triết lý học

Đừng học theo danh sách công nghệ. Học theo **vấn đề → giải pháp → đánh đổi**. Mỗi công nghệ sinh ra để giải quyết một vấn đề cụ thể. Khi bạn hiểu vấn đề, công nghệ chỉ là tool.

---

## Phase 0 — Nền tảng bắt buộc (0–3 tháng)

### 0.1 Linux / Ubuntu thực chiến

```
Mục tiêu: Sống được trên terminal, không cần GUI
```

- **File system**: hiểu `/proc`, `/sys`, `/dev`, inode, hard link vs soft link
- **Process model**: fork/exec, signal (SIGTERM vs SIGKILL), zombie process, orphan process
- **File descriptor**: stdin/stdout/stderr, `lsof`, `ulimit -n` (tại sao server hết file descriptor)
- **Networking tools**: `ss`, `netstat`, `tcpdump`, `curl -v`, `strace`, `ltrace`
- **Performance tools**: `top`, `htop`, `vmstat`, `iostat`, `sar`, `perf`
- **Scripting**: bash script đủ dùng, không cần master
- **systemd**: viết service file, `journalctl`, target/dependency

**Bài tập**: Cài Ubuntu server, deploy một web app thủ công (không dùng Docker), cấu hình systemd service, log rotation, monitor process.

**Sai lầm hay gặp**: Chỉ dùng Ubuntu như Windows. Không hiểu process model dẫn đến không debug được deadlock, memory leak trong production.

---

### 0.2 Networking từ gốc

- **TCP/IP stack**: 3-way handshake, TIME_WAIT (tại sao server báo "address already in use"), FIN_WAIT
- **HTTP/1.1 vs HTTP/2 vs HTTP/3**: head-of-line blocking, multiplexing, QUIC
- **DNS**: A record, CNAME, TTL, DNS caching, negative caching
- **TLS/SSL**: handshake, certificate chain, SNI
- **Load balancer**: L4 (TCP) vs L7 (HTTP), sticky session, health check
- **NAT, firewall**: `iptables`, security group, port forwarding
- **Socket programming**: blocking vs non-blocking socket, `select`/`epoll`/`io_uring`

**Bài tập**: Dùng `tcpdump` bắt TCP handshake. Viết TCP server đơn giản bằng raw socket. Giải thích tại sao connection pool cần warm-up.

**Thực chiến**: TIME_WAIT accumulation giết chết server — hiểu `net.ipv4.tcp_tw_reuse`, `SO_REUSEADDR`. Tôi từng có production incident vì hết port ephemeral (65535 connections).

---

### 0.3 Data Structures & Algorithms cho Systems

Không cần LeetCode hard. Cần hiểu:

- **B-Tree / B+Tree**: tại sao database dùng B+Tree không dùng Red-Black Tree (disk I/O)
- **LSM Tree**: LevelDB, RocksDB, Cassandra — write-optimized
- **Skip List**: Redis sorted set, MemTable trong Cassandra
- **Bloom Filter**: check key existence without false negatives (Cassandra, BigTable)
- **Consistent Hashing**: tại sao distributed cache cần (thêm node không rehash toàn bộ)
- **Ring Buffer / Circular Buffer**: Disruptor pattern, Kafka internals
- **Merkle Tree**: Git, blockchain, data integrity check

---

## Phase 1 — Database Mastery (3–6 tháng)

### 1.1 PostgreSQL/MySQL từ gốc

**Storage engine**:
```
Row → Page (8KB) → Extent → Tablespace → File
```

- **MVCC** (Multi-Version Concurrency Control): tại sao SELECT không block UPDATE trong Postgres
- **WAL** (Write-Ahead Log): crash recovery, replication, point-in-time recovery
- **VACUUM** trong Postgres: dead tuple, bloat, autovacuum tuning
- **Buffer pool**: InnoDB buffer pool size (thường set 70-80% RAM), dirty page, checkpoint

**Index thực chiến**:
```sql
-- Hiểu execution plan
EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON) SELECT ...

-- Index types
B-Tree index      -- equality, range, ORDER BY
Hash index        -- chỉ equality (Postgres)
GIN index         -- full-text search, JSONB, array
GiST index        -- geographic, range types
Partial index     -- WHERE clause trong index definition
Covering index    -- INCLUDE columns (Postgres 11+)
```

**Isolation levels** (hiểu sâu, đây là nguồn bug phức tạp nhất):

| Level | Dirty Read | Non-repeatable Read | Phantom Read |
|-------|-----------|---------------------|--------------|
| Read Uncommitted | ✓ | ✓ | ✓ |
| Read Committed | ✗ | ✓ | ✓ |
| Repeatable Read | ✗ | ✗ | ✓ (InnoDB fix) |
| Serializable | ✗ | ✗ | ✗ |

**Thực chiến isolation bug**:
```
Scenario: Hai user cùng book vé máy bay cuối cùng
- READ COMMITTED: cả hai thấy còn 1 vé → double booking
- Giải pháp: SELECT ... FOR UPDATE (pessimistic lock)
           hoặc optimistic lock với version column
```

**Locking deep dive**:
- Row lock vs Page lock vs Table lock
- Gap lock (InnoDB): ngăn phantom read, nhưng gây deadlock
- Deadlock detection: `SHOW ENGINE INNODB STATUS`, `pg_locks`
- Lock timeout vs deadlock timeout
- **Advisory lock** (Postgres): `pg_try_advisory_lock()` — distributed lock đơn giản

**Query optimization thực chiến**:
```sql
-- N+1 problem
-- Bad:
for user in users:
    orders = SELECT * FROM orders WHERE user_id = user.id

-- Good:
SELECT u.*, o.* FROM users u
LEFT JOIN orders o ON o.user_id = u.id
WHERE u.id IN (...)

-- Pagination tốt hơn OFFSET
-- Bad: OFFSET 100000 LIMIT 10  (scan 100010 rows)
-- Good: WHERE id > last_seen_id LIMIT 10 (keyset pagination)
```

**Replication**:
- Master-Slave (Primary-Replica): async replication lag, read-your-writes problem
- Semi-sync replication: ít nhất 1 replica xác nhận trước khi commit
- Logical vs Physical replication
- **Replication lag monitoring**: `pg_stat_replication`, `Seconds_Behind_Master`

**Partitioning**:
- Range partitioning (by date — phổ biến nhất)
- Hash partitioning (distribute load)
- List partitioning
- Partition pruning — optimizer phải biết dùng

**Bài tập thực chiến**:
1. Tạo bảng 100M rows, so sánh query có/không có index
2. Tạo deadlock cố ý, đọc explain plan
3. Setup master-replica, test replication lag
4. Implement optimistic locking với version column

---

### 1.2 NoSQL — chọn đúng tool

**Redis**:
```
Không phải "database nhanh hơn MySQL"
Redis = in-memory data structure store

Use cases:
- Cache (TTL, LRU eviction)
- Session store
- Rate limiting (INCR + EXPIRE)
- Distributed lock (SET NX PX — Redlock)
- Leaderboard (Sorted Set)
- Pub/Sub (không đáng tin cậy, dùng Kafka thay)
- Job queue (Redis Streams, hay hơn List)
```

**Redis Cluster vs Sentinel**:
- Sentinel: HA cho single master (failover tự động)
- Cluster: sharding + HA (16384 hash slots)
- Vấn đề: multi-key operation không hoạt động across slots

**Distributed lock với Redis**:
```
SET lock_key unique_value NX PX 30000

Vấn đề với single Redis:
- Node die → lock mất → hai process cùng vào critical section
- Clock drift

Redlock (Redisson): acquire lock trên N/2+1 nodes
- Vẫn có controversy (Martin Kleppmann vs Antirez debate)
- Thực tế: đủ dùng cho business lock, không đủ cho safety-critical
```

**MongoDB**: Document store, flexible schema, không phải "MySQL without schema"
- Tránh dùng khi cần ACID transaction phức tạp (dù MongoDB 4.x có multi-doc transaction)
- Tốt cho: catalog, content, semi-structured data

**Cassandra**: Write-optimized, wide column, eventual consistency
- CAP: AP system (Available + Partition Tolerant)
- Consistency level: ONE, QUORUM, ALL
- Data modeling: denormalize, design by query pattern
- Tốt cho: time-series, IoT, write-heavy workload

**ClickHouse / columnar DB**:
- Analytics, OLAP
- Không dùng cho transactional workload

---

## Phase 2 — Concurrency & Async (4–7 tháng, song song với Phase 1)

### 2.1 Concurrency fundamentals

**Thread model**:
```
OS Thread (1:1 model) — Java, Go goroutine (M:N)
Green Thread / Coroutine — Python asyncio, Node.js event loop

Context switch cost:
- OS thread: ~1-10 microseconds (kernel involvement)
- Go goroutine: ~100 nanoseconds (user-space scheduler)
- Coroutine: ~nanoseconds
```

**Race condition — phân loại**:
```
1. Data race: hai thread đọc/ghi cùng memory không có sync
2. Logic race: thứ tự thực thi ảnh hưởng kết quả
   Ví dụ: check-then-act (if balance > 0: deduct)
```

**Synchronization primitives**:
- **Mutex**: mutual exclusion, chỉ 1 thread vào critical section
- **RWMutex**: multiple readers OR one writer
- **Semaphore**: N concurrent access (connection pool)
- **Condition Variable**: wait for condition (producer-consumer)
- **Atomic operation**: CAS (Compare-And-Swap) — lock-free programming

**Memory model & visibility**:
```java
// Java Memory Model
volatile keyword  // visibility guarantee
synchronized      // visibility + atomicity
happens-before relationship

// Sai lầm kinh điển:
boolean running = true;  // không volatile
// Thread 1: running = false
// Thread 2: while(running) {}  // có thể không dừng do CPU cache
```

**Deadlock conditions (Coffman)**:
1. Mutual exclusion
2. Hold and wait
3. No preemption
4. Circular wait

**Giải pháp deadlock**:
- Lock ordering (luôn acquire theo thứ tự A → B, không bao giờ B → A)
- Try-lock with timeout
- Lock-free data structures
- Immutable data + functional approach

### 2.2 Async I/O thực chiến

**Event loop model (Node.js)**:
```
Single thread + I/O multiplexing (epoll/kqueue)

Event Loop:
1. timers (setTimeout, setInterval)
2. I/O callbacks
3. idle, prepare
4. poll (chờ I/O events)
5. check (setImmediate)
6. close callbacks

Blocking event loop = toàn bộ server chết
Giải pháp: CPU-intensive work → Worker Threads / child_process
```

**Async/Await pitfalls**:
```javascript
// Sequential (không tốt nếu độc lập)
const a = await fetchA();
const b = await fetchB();

// Parallel (tốt hơn)
const [a, b] = await Promise.all([fetchA(), fetchB()]);

// Error handling
// Unhandled promise rejection → process crash trong Node.js
// Luôn try/catch hoặc .catch()

// Thundering herd khi cache miss
// Nhiều request cùng miss cache → cùng hit database
// Giải pháp: request coalescing / single-flight pattern
```

**Go concurrency (model đáng học nhất)**:
```go
// CSP: Communicating Sequential Processes
// Don't communicate by sharing memory;
// share memory by communicating.

// Goroutine leak (phổ biến nhất):
go func() {
    // goroutine này blocked forever nếu channel không ai đọc
    ch <- result
}()

// Context cancellation
ctx, cancel := context.WithTimeout(ctx, 5*time.Second)
defer cancel()

// Worker pool pattern
sem := make(chan struct{}, maxWorkers)
for _, item := range items {
    sem <- struct{}{}
    go func(item Item) {
        defer func() { <-sem }()
        process(item)
    }(item)
}
```

**Thread pool sizing**:
```
CPU-bound: N threads = N CPU cores
I/O-bound: N threads = N CPU cores * (1 + wait_time/compute_time)

Thực tế: đo, benchmark, điều chỉnh
Little's Law: L = λW (throughput = arrival_rate * latency)
```

---

## Phase 3 — Distributed Systems (6–12 tháng)

### 3.1 Nền tảng lý thuyết

**CAP Theorem**:
```
Consistency + Availability + Partition Tolerance
Chỉ chọn được 2 trong 3 khi có network partition

- CA: không thực tế (network luôn có lỗi)
- CP: Zookeeper, HBase, etcd (bank transactions)
- AP: Cassandra, DynamoDB, CouchDB (shopping cart)

PACELC (mở rộng CAP): khi không có partition, trade-off giữa Latency và Consistency
```

**Consistency models** (từ strong đến weak):
1. **Linearizability** (strongest): operation như single machine
2. **Sequential consistency**: all processes see same order
3. **Causal consistency**: causally related ops in order
4. **Eventual consistency**: eventually converge (weakest)

**Consensus algorithms**:
- **Paxos**: khó implement, nhưng cần hiểu lý thuyết
- **Raft**: dễ hiểu hơn, dùng trong etcd, CockroachDB, TiDB
  - Leader election
  - Log replication
  - Safety: committed entries không bao giờ mất

**Vector Clocks & Lamport Timestamps**:
```
Lamport clock: xác định happened-before
Vector clock: detect concurrent events
CRDT (Conflict-free Replicated Data Types): merge tự động không conflict
```

### 3.2 Distributed Locking

**Tại sao cần distributed lock**:
```
Scenario: Cron job chạy trên 3 server instances
→ Tất cả cùng chạy job = duplicate, data corruption

Solutions:
1. Database advisory lock (đơn giản nhất)
2. Redis SETNX (đủ cho most cases)
3. ZooKeeper/etcd ephemeral node (mạnh nhất)
4. Redlock (Redis multi-node)
```

**Sai lầm với distributed lock**:
```
Clock skew: lock expire ở node A, node B acquire,
nhưng node A vẫn nghĩ mình có lock (GC pause, long I/O)

Giải pháp: Fencing token
- Mỗi lần acquire lock, nhận monotonic token
- Pass token vào storage operation
- Storage reject token nhỏ hơn seen token
```

### 3.3 Distributed Transactions

**2PC (Two-Phase Commit)**:
```
Phase 1 (Prepare): Coordinator hỏi tất cả participants "OK?"
Phase 2 (Commit): Nếu tất cả OK → Commit, có 1 NO → Abort

Vấn đề:
- Blocking: nếu coordinator die sau phase 1, participants block mãi
- Performance: synchronous, latency cao
```

**Saga Pattern** (phổ biến hơn trong microservices):
```
Choreography-based Saga:
Service A → (event) → Service B → (event) → Service C

Orchestration-based Saga:
Orchestrator → Service A → Orchestrator → Service B → ...

Compensating transactions thay vì rollback:
- Book flight → Book hotel → Charge card
- Nếu charge fail → Cancel hotel → Cancel flight
```

**Outbox Pattern** (giải quyết dual-write problem):
```
Vấn đề: UPDATE database AND publish event
→ Database success, Kafka fail → inconsistency

Giải pháp Outbox:
1. BEGIN TRANSACTION
2. UPDATE orders SET status = 'CONFIRMED'
3. INSERT INTO outbox (event_type, payload, created_at)
4. COMMIT

Separate process đọc outbox → publish to Kafka → delete from outbox
Đảm bảo at-least-once delivery
```

### 3.4 Service Discovery & Load Balancing

```
Client-side discovery: client query service registry (Eureka)
Server-side discovery: load balancer query registry (AWS ALB + ECS)

Health check: TCP, HTTP, gRPC
Circuit Breaker: Hystrix, Resilience4j
  - CLOSED → OPEN (khi error rate vượt threshold)
  - OPEN → HALF-OPEN (sau timeout)
  - HALF-OPEN → CLOSED/OPEN (dựa trên test requests)
```

---

## Phase 4 — Message Queue (8–12 tháng)

### 4.1 RabbitMQ

**Khái niệm cốt lõi**:
```
Producer → Exchange → Queue → Consumer

Exchange types:
- Direct: routing_key exact match
- Topic: routing_key pattern (*.error, logs.#)
- Fanout: broadcast to all queues
- Headers: route by message headers
```

**Reliability patterns**:
```
Publisher confirms: broker confirm message received
Consumer acks: manual ack sau khi process xong
  - basic_ack: success
  - basic_nack + requeue: retry
  - basic_reject + dead_letter: DLQ

Dead Letter Queue (DLQ):
- Message expire (TTL)
- Queue full
- nack với requeue=false
```

**Thực chiến RabbitMQ**:
```
Prefetch count (QoS): số message consumer nhận trước khi ack
- Nhỏ quá: consumer idle, không tận dụng throughput
- Lớn quá: consumer die → nhiều message requeue, uneven distribution

Persistent message: durable queue + persistent delivery mode
→ Survive broker restart

Lazy queue: store to disk sớm hơn (tiết kiệm RAM, cho backlog lớn)
```

**Khi nào dùng RabbitMQ**:
- Task queue (worker pattern)
- RPC over messaging
- Complex routing logic
- Need message TTL, priority queue
- Smaller scale, need message acknowledgment per-message

### 4.2 Kafka

**Kafka khác RabbitMQ về bản chất**:
```
RabbitMQ: message broker (message xóa sau khi consumed)
Kafka: distributed commit log (message giữ lại theo retention policy)

Kafka model:
- Topic: có N partitions
- Partition: ordered, immutable log
- Offset: position trong partition
- Consumer Group: N consumers, mỗi consumer nhận subset of partitions
```

**Kafka internals quan trọng**:
```
Partition assignment:
- 1 partition → 1 consumer trong 1 group
- Tăng consumer vượt số partition = consumer idle
- Tăng partition = tăng throughput, nhưng mất ordering guarantee

Leader election:
- Mỗi partition có 1 leader, N-1 followers (ISR - In-Sync Replicas)
- Chỉ leader handle read/write
- Follower lag → không trong ISR → không eligible leader

Producer:
- acks=0: fire and forget (có thể mất data)
- acks=1: leader ack (mất data nếu leader die trước replicate)
- acks=all: tất cả ISR ack (mạnh nhất, latency cao hơn)

Consumer:
- At-most-once: commit trước process (có thể miss)
- At-least-once: commit sau process (có thể duplicate) ← phổ biến nhất
- Exactly-once: Kafka transactions + idempotent producer
```

**Kafka ordering**:
```
Ordering chỉ đảm bảo trong 1 partition
→ Cùng user_id → cùng partition key → cùng partition → ordered

Nếu cần global ordering → 1 partition → throughput giới hạn
```

**Consumer lag monitoring**:
```bash
kafka-consumer-groups.sh --bootstrap-server kafka:9092 \
  --group my-group --describe

# LAG = LOG-END-OFFSET - CURRENT-OFFSET
# Lag tăng liên tục = consumer không kịp producer
```

**Kafka Connect & Streams**:
```
Kafka Connect: ingest/egress data (MySQL → Kafka → Elasticsearch)
Kafka Streams: stream processing trong JVM
Flink/Spark Streaming: complex stream processing
```

**Khi nào dùng Kafka**:
- Event sourcing
- Audit log
- Multiple consumers đọc cùng event
- Large throughput (millions/sec)
- Replay events (retention)
- Microservices event-driven architecture

---

## Phase 5 — Architecture Patterns (10–15 tháng)

### 5.1 Monolith → Microservices journey

**Đừng bắt đầu bằng microservices**:
```
Monolith first → identify bounded contexts → extract service

Strangler Fig Pattern:
1. Đặt proxy/facade trước monolith
2. Dần dần route traffic sang new service
3. Feature flag để rollback
4. Xóa code trong monolith khi service ổn định
```

**Microservices pitfalls**:
```
Distributed monolith: tách service nhưng vẫn tight coupling
→ Service A call Service B call Service C = distributed monolith

Network is not reliable:
- Latency spikes
- Partial failure
- Need retry, timeout, circuit breaker everywhere

Data consistency:
- Cross-service transaction = saga pattern
- Eventual consistency everywhere

Testing:
- Contract testing (Pact)
- Service mesh (Istio) cho observability
```

### 5.2 Event-Driven Architecture

**Event types**:
```
Event notification: "Something happened" (nhỏ, không có payload)
Event-carried state transfer: "Something happened" + full state
Event sourcing: event log là source of truth

Domain event vs Integration event:
- Domain event: within bounded context
- Integration event: cross service boundary
```

**CQRS (Command Query Responsibility Segregation)**:
```
Write model (Command): optimize for writes, normalized
Read model (Query): optimize for reads, denormalized, multiple projections

Eventual consistency giữa write và read model
Read model rebuild từ event log (replay)
```

**Event Sourcing thực chiến**:
```
Pros:
- Audit log miễn phí
- Temporal query (state ở bất kỳ thời điểm)
- Event replay, rebuild projections

Cons:
- Phức tạp hơn CRUD nhiều
- Schema evolution khó (event phải backward compatible)
- Eventual consistency khó debug
- Snapshots cần thiết cho aggregate với nhiều events

Chỉ dùng khi thực sự cần audit trail hoặc temporal queries
```

### 5.3 API Design

**REST best practices**:
```
Idempotency:
- GET, PUT, DELETE: idempotent
- POST: không idempotent
- Idempotency-Key header cho POST (Stripe pattern)

Versioning: /api/v1/users hoặc Accept: application/vnd.api.v1+json

Pagination: cursor-based cho large datasets
Rate limiting: per user, per IP, sliding window
```

**GraphQL vs REST vs gRPC**:
```
REST: simple, widely understood, HTTP caching
GraphQL: flexible queries, avoid over/under-fetching, BFF pattern
gRPC: service-to-service, binary protocol, streaming, strict contract

gRPC thực chiến:
- Proto file là contract (versioning khó hơn REST)
- Streaming: unary, server/client/bidirectional streaming
- Load balancing: L7 aware (không dùng được với L4 LB trực tiếp)
```

### 5.4 Scalability Patterns

**Horizontal vs Vertical scaling**:
```
Vertical: nhanh, có ceiling, single point of failure
Horizontal: phức tạp hơn (state management), virtually unlimited
```

**Database scaling**:
```
Read replicas → Sharding → NewSQL (CockroachDB, TiDB, Vitess)

Sharding strategies:
- Range sharding: hot spot problem
- Hash sharding: no range query
- Directory sharding: flexible, single point of failure

Connection pooling: PgBouncer (PostgreSQL), ProxySQL (MySQL)
```

**Caching strategies**:
```
Cache-aside (Lazy loading):
  App check cache → miss → load DB → populate cache

Write-through: write to cache AND DB synchronously
Write-behind (Write-back): write to cache, async flush to DB

Cache stampede / Thundering herd:
- Lock/mutex để chỉ 1 request rebuild cache
- Probabilistic early expiry
- Background refresh

Cache invalidation (hardest problem in CS):
- TTL based (simple, stale data)
- Event-based invalidation (complex, consistent)
- Versioned keys (cache busting)
```

**Rate limiting algorithms**:
```
Fixed window: simple, burst at boundary
Sliding window log: accurate, high memory
Sliding window counter: approximation, memory efficient
Token bucket: allow burst, refill at rate → most common
Leaky bucket: smooth output rate
```

---

## Phase 6 — Observability & Reliability (12–18 tháng)

### 6.1 The Three Pillars

**Logging**:
```
Structured logging: JSON format, không free-text
Correlation ID: trace request across services
Log levels: ERROR (alert), WARN (investigate), INFO (business events), DEBUG (dev only)

ELK Stack: Elasticsearch + Logstash + Kibana
Loki + Grafana: Prometheus-like cho logs

Sai lầm: log quá nhiều ở production → I/O bottleneck → performance issue
```

**Metrics**:
```
Counter: chỉ tăng (requests_total)
Gauge: tăng/giảm (active_connections, memory_usage)
Histogram: distribution (request_duration_seconds)
Summary: quantiles (p50, p95, p99)

USE method: Utilization, Saturation, Errors
RED method: Rate, Errors, Duration

Prometheus + Grafana: industry standard
```

**Tracing**:
```
Distributed tracing: theo dõi request qua nhiều services
Trace = tree of Spans
Span = unit of work (DB query, HTTP call)

OpenTelemetry: standard instrumentation
Jaeger / Zipkin: tracing backend

Sampling: không trace 100% (performance), 1-10% + error sampling
```

### 6.2 SLA, SLO, SLI

```
SLI (Service Level Indicator): metric đo lường
  - Request success rate
  - P99 latency
  - Availability

SLO (Service Level Objective): target
  - 99.9% requests succeed (3 nines = 8.7 hours downtime/year)
  - P99 latency < 200ms

SLA (Service Level Agreement): contract với user/customer

Error budget: 100% - SLO
  - 99.9% SLO = 0.1% error budget = 8.7 hours/year
  - Dùng hết error budget → freeze deployments
```

### 6.3 Incident Management

```
On-call rotation, runbook
Blameless post-mortem: tìm root cause, không blame người

5 Whys technique:
Why? → Why? → Why? → Why? → Why? → Root cause

Timeline reconstruction từ logs/metrics/traces
```

---

## Phase 7 — Advanced Topics (18–24 tháng)

### 7.1 Performance Engineering

```
Profiling: CPU profile, heap profile, goroutine dump
Flame graph: visualize CPU time
Benchmarking: microbenchmark vs macrobenchmark

Common bottlenecks:
1. N+1 queries
2. Missing index
3. Serialization overhead (JSON vs Protobuf)
4. Connection pool exhaustion
5. GC pressure
6. Lock contention
7. Context switching overhead

Amdahl's Law: speedup giới hạn bởi sequential portion
```

### 7.2 Security trong distributed systems

```
AuthN vs AuthZ:
- JWT: stateless, cannot revoke easily
- Session token: stateful, revocable
- OAuth2 / OIDC: delegation

Service-to-service auth:
- mTLS: mutual TLS (service mesh)
- JWT với service identity
- API key (simpler, rotation issue)

Secrets management:
- HashiCorp Vault
- AWS Secrets Manager
- Không hardcode, không commit to git

Input validation tại service boundary:
- Validate tất cả external input
- Trust internal services (với caveat)
```

### 7.3 Multi-region & Disaster Recovery

```
RTO (Recovery Time Objective): bao lâu để recover
RPO (Recovery Point Objective): chấp nhận mất bao nhiêu data

Active-Passive: failover (RTO cao hơn)
Active-Active: real traffic cả hai region (phức tạp hơn)

Data sovereignty: GDPR, data residency requirements

Chaos Engineering: inject failure ở production
- Netflix Chaos Monkey
- Kill random instances, network partition, disk full
```

---

## Learning Resources theo Phase

### Books (đọc theo thứ tự)
1. **"The Linux Command Line"** — William Shotts (Phase 0)
2. **"Computer Networking: A Top-Down Approach"** — Kurose (Phase 0)
3. **"Database Internals"** — Alex Petrov (Phase 1)
4. **"Designing Data-Intensive Applications"** — Martin Kleppmann (Phase 1-3) ← **MUST READ**
5. **"The Art of Multiprocessor Programming"** — Herlihy (Phase 2)
6. **"Building Microservices"** — Sam Newman (Phase 5)
7. **"Site Reliability Engineering"** — Google (Phase 6)
8. **"Clean Architecture"** — Robert Martin (Phase 5)

### Papers (đọc khi đến phase tương ứng)
- **"Dynamo: Amazon's Highly Available Key-value Store"**
- **"Spanner: Google's Globally Distributed Database"**
- **"Kafka: A Distributed Messaging System for Log Processing"**
- **"Raft: In Search of an Understandable Consensus Algorithm"**
- **"MapReduce: Simplified Data Processing on Large Clusters"**

### Practice
- **"Designing Data-Intensive Applications" exercises**
- Build a distributed key-value store từ scratch
- Implement Raft consensus
- Contribute to open source (Kafka, Postgres, Redis)

---

## Checklist tự đánh giá

### Junior (0-2 năm)
- [ ] Viết được CRUD API với proper error handling
- [ ] Hiểu HTTP, biết debug network issue với curl/tcpdump
- [ ] Dùng được SQL, viết index cho query đơn giản
- [ ] Deploy được lên Linux server, viết systemd service
- [ ] Biết dùng Redis cho caching

### Mid-level (2-5 năm)
- [ ] Thiết kế database schema cho complex domain
- [ ] Hiểu và debug concurrency issues
- [ ] Implement producer/consumer với Kafka/RabbitMQ
- [ ] Biết khi nào dùng NoSQL vs SQL
- [ ] Setup monitoring/alerting, viết runbook
- [ ] Debug production incident từ logs/metrics

### Senior (5-10 năm)
- [ ] Thiết kế hệ thống scale đến 100M users
- [ ] Hiểu trade-off của mọi architectural decision
- [ ] Lead incident response, viết post-mortem
- [ ] Mentor junior/mid developers
- [ ] Contribute to architectural decisions, ADRs
- [ ] Biết distributed transaction patterns

### Staff/Principal (10+ năm)
- [ ] Define engineering standards cho tổ chức
- [ ] Cross-team technical strategy
- [ ] Evaluate new technologies, build POC
- [ ] Build organizational knowledge (docs, talks, internal training)

---

## Lời khuyên từ thực chiến

> **"Premature optimization is the root of all evil" — Knuth**
> Nhưng không hiểu performance characteristics thì không biết khi nào cần optimize

> **"Any fool can write code that a computer can understand. Good programmers write code that humans can understand." — Fowler**

> **Không có silver bullet**: Kafka không giải quyết được mọi vấn đề. Microservices không phải lúc nào cũng tốt hơn monolith. NoSQL không thay thế được SQL.

> **Học từ production**: Paper/book cho foundation, production incident cho wisdom. Mỗi incident là một bài học $10,000.

> **Build mental models, không phải checklists**: Hiểu tại sao, không chỉ làm như thế nào. Khi gặp vấn đề mới, mental model giúp bạn reason through.

---

*Cập nhật lần cuối: 2026-04-20*
*Tổng thời gian ước tính: 18-24 tháng học nghiêm túc (3-4 giờ/ngày)*