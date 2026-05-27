# Interview Prep — Senior Backend (Bank/Fintech)

> Tổng hợp kiến thức cốt lõi cho phỏng vấn Senior Backend tại các công ty Bank/Fintech.
> Focus: Distributed Systems, High Concurrency, Distributed Lock, Message Broker (Kafka/RabbitMQ), và các pattern fintech-specific.

---

## Mục lục
1. [Distributed Systems Fundamentals](#1-distributed-systems-fundamentals)
2. [High Concurrency](#2-high-concurrency)
3. [Distributed Lock](#3-distributed-lock)
4. [Message Broker: Kafka vs RabbitMQ](#4-message-broker-kafka-vs-rabbitmq)
5. [Database & Storage at Scale](#5-database--storage-at-scale)
6. [Caching Strategies](#6-caching-strategies)
7. [Distributed Transactions & Saga](#7-distributed-transactions--saga)
8. [Resilience Patterns](#8-resilience-patterns)
9. [Fintech-Specific Patterns](#9-fintech-specific-patterns)
10. [System Design — Bài tập điển hình](#10-system-design--bài-tập-điển-hình)
10A. [Observability — Logs, Metrics, Tracing](#10a-observability--logs-metrics-tracing)
10B. [API Design — REST, gRPC, GraphQL](#10b-api-design--rest-grpc-graphql)
10C. [Event Sourcing & CQRS](#10c-event-sourcing--cqrs)
10D. [Microservice Patterns & Disaster Recovery](#10d-microservice-patterns--disaster-recovery)
11. [Behavioral / Senior-level questions](#11-behavioral--senior-level-questions)
12. [Cheat sheet — Phải nhớ](#12-cheat-sheet--phải-nhớ)
13. [Đề xuất luyện tập](#13-đề-xuất-luyện-tập)

---

## 1. Distributed Systems Fundamentals

### 1.1 CAP Theorem — Hiểu sâu

#### Định nghĩa chính xác
Eric Brewer (2000), Gilbert & Lynch chứng minh formal (2002):

> Một hệ distributed **KHÔNG THỂ** đồng thời đảm bảo cả 3 thuộc tính **KHI có network partition**:
> - **C**onsistency (Linearizability — strong consistency)
> - **A**vailability (mọi request tới node sống đều có response không phải lỗi)
> - **P**artition tolerance (vẫn hoạt động khi network partition)

#### Hiểu sai phổ biến: "Chọn 2/3" → SAI
- **P là BẮT BUỘC** trong mọi hệ distributed thực tế — network sẽ fail (switch chết, GC pause, cable đứt) — đây là quy luật, không phải lựa chọn.
- Bạn chỉ thực sự chọn giữa **C hoặc A khi P xảy ra**.
- "MySQL là CA system" là phát biểu SAI — single-node không phải distributed; replicated MySQL là CP hoặc AP tùy config.

#### C trong CAP ≠ C trong ACID
- **C trong CAP** = **Linearizability**: mọi client đọc thấy data mới nhất như thể chỉ có 1 node duy nhất.
- **C trong ACID** = constraint integrity (foreign key, unique, check) — không liên quan.

#### A trong CAP là "100% available" (định nghĩa cứng)
- Chỉ 1 request bị reject cũng coi là không có A.
- Khác với SLA 99.99% trong thực tế — đó là availability "thực dụng".
- Response KHÔNG yêu cầu đúng/mới nhất — chỉ yêu cầu **có response**.

#### Scenario cụ thể — 2 node N1, N2 bị partition

```
Client_X ──→ [N1]   ╳   [N2] ←── Client_Y
              |    đứt    |
```

Client_X write `balance = 100` vào N1. Client_Y query balance từ N2.

**CP system** (chọn C):
- N2 không biết giá trị mới → **từ chối trả lời** (error/timeout).
- ✅ Consistent. ❌ Mất availability.
- Examples: HBase, MongoDB default, etcd, ZooKeeper, Spanner.

**AP system** (chọn A):
- N2 trả về data cũ (giá trị trước partition).
- ✅ Available. ❌ Stale data → cần reconcile sau partition.
- Examples: Cassandra, DynamoDB, CouchDB, Riak.

#### Ví dụ Banking
Balance = $100, partition giữa 2 DC:
- **CP**: ATM ở minority side **từ chối rút** ("System unavailable") — user bực nhưng KHÔNG có overdraft.
- **AP**: Cả 2 ATM cho rút → DC1 rút $80, DC2 rút $90 → tổng $170 > $100 → overdraft khi reconcile.

➡️ **Core ledger PHẢI CP**. Read model (history, balance hiển thị) có thể AP.

#### Tunable Consistency (Cassandra-style)
- Cassandra không cố định là AP — dùng quorum: `R + W > N` để strong consistency.
- N=3, W=2, R=2 → 2+2 > 3 → guarantee overlap → linearizable.
- Đánh đổi: latency cao + cần đủ quorum (mất 2/3 node thì write fail).

### 1.2 PACELC — Mở rộng CAP cho ĐẦY ĐỦ

CAP chỉ nói về **khi có partition**. Nhưng partition hiếm — phần lớn thời gian network bình thường. **Lúc bình thường thì sao?**

Daniel Abadi (2010):

> **If P**artition → chọn **A** hoặc **C**.
> **Else** (bình thường) → chọn **L**atency hoặc **C**onsistency.

Tức là ngay cả lúc bình thường, để có strong consistency phải **chờ sync** giữa các replica → tăng latency.

| System | Khi P | Lúc bình thường | Code |
|---|---|---|---|
| Cassandra | A | L | **PA/EL** |
| DynamoDB | A | L | **PA/EL** |
| MongoDB (default) | C | C | **PC/EC** |
| HBase | C | C | **PC/EC** |
| Spanner | C | C | **PC/EC** (TrueTime giảm cost) |
| MySQL async repl | A | L | **PA/EL** |
| MySQL sync repl | C | C | **PC/EC** |

### 1.3 Câu hỏi interview hay gặp về CAP
1. **"Chuyển tiền chọn CP hay AP?"**
   - "CP cho ledger, AP cho read model" — CQRS pattern. Core ledger Postgres sync replication / Spanner; read model có thể eventual consistency.
2. **"Cassandra có thể strong consistency không?"**
   - Có, tunable: R+W>N. Nhưng latency cao và mất availability khi thiếu quorum.
3. **"Có thể có cả CAP không?"**
   - Không trong cùng boundary. Chia scope: CP cho critical, AP cho non-critical. Spanner dùng TrueTime để **giảm cost** chứ không phải bypass.

### 1.4 Bẫy phỏng vấn cần tránh
- ❌ "MySQL là CA" — sai.
- ❌ "Chọn 2/3" — technically sai; đúng là "P bắt buộc, chọn C hoặc A khi P".
- ❌ Confuse C trong CAP với C trong ACID.
- ❌ "Cassandra không có consistency" — sai, có tunable consistency.
- ❌ Không nhắc PACELC khi interviewer đào sâu.

### 1.5 Consistency Models (từ mạnh → yếu)

**Analogy**: Tưởng tượng có nhiều tủ ATM cùng hiển thị số dư của bạn.
- **Linearizability**: Mọi ATM hiển thị giống nhau **ngay lập tức** sau khi bạn rút tiền.
- **Sequential**: Mọi ATM thấy các giao dịch theo **cùng 1 thứ tự**, nhưng có thể chậm 1-2s.
- **Causal**: Nếu A "gửi tiền" trước rồi B "rút tiền", mọi nơi đều thấy thứ tự đó. Nhưng giao dịch không liên quan thì không cần.
- **Read-your-writes**: Bạn rút $100, app của BẠN luôn thấy số mới. Bạn của bạn có thể vẫn thấy số cũ.
- **Eventual**: Sớm muộn cũng đồng nhất, nhưng "sớm muộn" có thể vài giây đến vài phút.

| Model | Mô tả | Use case | Cost |
|---|---|---|---|
| **Linearizability** (Strong) | Atomic, theo real-time order | Ledger, balance, lock | Cao nhất |
| **Sequential** | Cùng thứ tự nhưng có thể không khớp real-time | Distributed log | Cao |
| **Causal** | Quan hệ nhân-quả bảo toàn | Comment, chat | Trung bình |
| **Read-your-writes** | User thấy chính mình | Profile edit, draft | Thấp |
| **Monotonic Reads** | Không bao giờ đọc thấy data "cũ hơn" lần trước | Feed scroll | Thấp |
| **Eventual** | Converge cuối cùng | DNS, social feed counter | Thấp nhất |

**Câu hỏi thường gặp**: "Trong app banking, mỗi feature dùng consistency model nào?"
- **Balance display sau khi chuyển tiền**: Read-your-writes (user phải thấy số mới của chính mình).
- **Statement (lịch sử giao dịch)**: Causal (giao dịch trước phải hiển thị trước trong thứ tự nhân quả).
- **Ledger debit/credit**: Linearizability (KHÔNG được sai).
- **Notification "đã nhận tiền"**: Eventual (delay 1-2s OK).
- **Hot deal banner**: Eventual.

### 1.6 Consensus Algorithms

**Analogy non-tech**: Tưởng tượng 5 người bạn cần quyết định đi ăn ở đâu. **Quá bán** (≥3 người) đồng ý thì quyết định "chính thức". Nếu mất liên lạc với 2 người, 3 người còn lại vẫn quyết định được. Nhưng nếu chỉ còn 2 người liên lạc được, họ KHÔNG được quyết định (vì có thể 3 người kia đã quyết khác).

#### Raft — chi tiết
**3 vai trò**: Follower, Candidate, Leader.

**Leader Election**:
1. Bình thường: Leader gửi heartbeat đến follower định kỳ.
2. Follower không nhận được heartbeat trong `election timeout` (vd 150-300ms, random) → chuyển sang Candidate.
3. Candidate tăng `term` (số nguyên), vote cho chính mình, gửi RequestVote tới các node khác.
4. Node nhận được vote → trả về vote nếu chưa vote trong term này (mỗi node 1 vote/term).
5. Candidate nhận được **majority vote** → trở thành Leader, gửi heartbeat.
6. Nếu 2 candidate cùng start → split vote → timeout lại → retry với random delay.

**Log Replication**:
1. Client gửi command tới Leader.
2. Leader append vào log local, gửi `AppendEntries` tới followers.
3. Khi **majority** followers ACK → Leader commit, apply vào state machine, response client.
4. Leader gửi commit index trong heartbeat tiếp theo → followers cũng commit.

**Safety properties**:
- Election Safety: tối đa 1 leader/term.
- Leader Append-Only: leader không bao giờ overwrite log entry.
- Log Matching: nếu 2 log có entry cùng index + term → giống hệt nhau ở phía trước.
- Leader Completeness: nếu entry committed ở term X → leader của term > X cũng có entry đó.

#### Quorum math (CỰC KỲ QUAN TRỌNG)
- Cluster N node → quorum = ⌊N/2⌋ + 1.
- N=3 → quorum=2 → chịu được 1 node fail.
- N=5 → quorum=3 → chịu được 2 node fail.
- N=7 → quorum=4 → chịu được 3 node fail.
- **Why odd numbers**: N=4 quorum=3, chịu fail 1 — không tốt hơn N=3 mà tốn thêm tài nguyên. Luôn dùng N lẻ.

#### Split-brain & Fencing
**Scenario**: Cluster 5 node, partition 3|2. Phe 3 có quorum → bầu leader mới. Phe 2 (chứa leader cũ) không có quorum → không thể commit.
- **Vấn đề**: Leader cũ chưa biết mình mất quorum (heartbeat timeout chưa đủ).
- **Giải pháp**: Fencing token / lease — mọi write phải kèm term number; storage layer reject term cũ.

### 1.7 Replication — Chi tiết

#### Replication Lag — Vấn đề thực tế
**Scenario**: User chuyển tiền (write vào primary), sau đó refresh page (read từ replica) → vẫn thấy số dư cũ!

**Giải pháp**:
1. **Read-after-write từ primary**: 5s sau write, mọi read từ user đó đi primary. Sau đó đi replica.
2. **Session timestamp**: Client lưu `last_write_lsn`, mỗi read kèm LSN này. Replica nào có LSN ≥ thì serve, còn không thì wait hoặc redirect primary.
3. **Sticky session**: Hash user_id → 1 replica cố định. Đơn giản nhưng load không đều.
4. **Synchronous replication** cho critical data.

#### Failover thực tế khi Primary chết
**Quy trình tiêu chuẩn**:
1. Detect primary down (heartbeat fail).
2. Bầu chọn replica có log gần nhất làm primary mới.
3. Cập nhật routing (DNS, proxy như HAProxy/ProxySQL).
4. Replica cũ (khi sống lại) phải reconnect như follower, có thể cần resync.

**Pitfalls**:
- **Split-brain**: 2 primary cùng nhận write → phải dùng fencing.
- **Data loss**: async replication → giao dịch chưa replicate bị mất.
- **Promotion delay**: failover 30-60s là bình thường → user thấy lỗi.

### 1.8 Sharding / Partitioning — Vấn đề thực tế

**Analogy**: Thư viện có 10 triệu cuốn sách. Không thể để 1 chỗ — phải chia ra nhiều phòng (shard). Cách chia quyết định việc tìm và sắp xếp.

#### Hot Shard problem
**Scenario**: Shard theo `country_code`. 80% user ở VN → 1 shard quá tải.
**Giải pháp**:
1. **Composite key**: `country + user_id` → trong VN vẫn phân tán.
2. **Re-shard hot key**: tách VN thành nhiều sub-shard.
3. **Salt key**: thêm random suffix (`vn_001`, `vn_002`) — application phải scatter-gather khi đọc.

#### Re-sharding (zero-downtime)
**Quy trình chuẩn**:
1. **Setup new shard topology** (nhiều shard hơn, mapping mới).
2. **Dual-write**: app write cả old + new shard.
3. **Backfill**: copy data cũ sang shard mới (background job).
4. **Verify**: so sánh count, checksum.
5. **Switch read**: app đọc từ shard mới.
6. **Stop dual-write**: dừng write vào old shard.
7. **Cleanup**: drop old shard.

**Khi nào không cần re-shard**:
- Consistent hashing với virtual nodes — thêm node chỉ rebalance 1/N data.

### 1.9 Idempotency — Pattern chi tiết

**Analogy**: Bạn ấn nút "Gửi tiền" nhưng wifi chập chờn → không biết server đã nhận chưa → ấn lại. Server CẦN biết 2 lần ấn này là cùng 1 request, không phải 2 giao dịch.

#### Schema

```sql
CREATE TABLE idempotency_keys (
  key VARCHAR(64) PRIMARY KEY,
  request_hash VARCHAR(64) NOT NULL,
  status VARCHAR(20) NOT NULL,         -- 'IN_PROGRESS' | 'COMPLETED'
  response_status INT,
  response_body TEXT,
  created_at TIMESTAMP NOT NULL,
  expires_at TIMESTAMP NOT NULL
);
CREATE INDEX idx_expires ON idempotency_keys(expires_at);
```

#### Mapping từng cột với Request/Response

| Cột | Vai trò | Lấy từ đâu |
|---|---|---|
| `key` | Định danh duy nhất 1 lần "thử" request. PRIMARY KEY → không trùng. | **Header** `Idempotency-Key` (client tự sinh UUID) |
| `request_hash` | Vân tay body → phát hiện key reuse với body khác | `sha256(canonical(body))` |
| `status` | `IN_PROGRESS` (đang xử lý) / `COMPLETED` (xong) | Server set khi INSERT/UPDATE |
| `response_status` | HTTP status đã trả lần đầu (201, 422...) | Lưu sau khi xử lý |
| `response_body` | Response JSON đã trả lần đầu — để replay nguyên xi | Lưu sau khi xử lý |
| `created_at` | Thời điểm tạo | `NOW()` |
| `expires_at` | Khi nào dọn (cleanup job) | `created_at + 24h` |

#### Mapping với request thực tế

**Request HTTP**:
```http
POST /api/v1/transfers HTTP/1.1
Idempotency-Key: 550e8400-e29b-41d4-a716-446655440000
Content-Type: application/json

{"from": "ACC_001", "to": "ACC_002", "amount": 5000, "currency": "USD"}
```

**Row trong DB sau xử lý**:
| Cột | Giá trị |
|---|---|
| `key` | `550e8400-e29b-41d4-a716-446655440000` ← header |
| `request_hash` | `a3f5c8b2d1e9...` ← hash của body |
| `status` | `COMPLETED` |
| `response_status` | `201` |
| `response_body` | `{"transfer_id":"TXN_xyz",...}` |
| `created_at` | `2026-05-13 10:00:00` |
| `expires_at` | `2026-05-14 10:00:00` |

#### Lưu ý quan trọng về 2 cột `key` vs `request_hash`

- **`key`**: client tự sinh, server KHÔNG kiểm tra format. Mục đích = nhận diện request.
- **`request_hash`**: server tính từ body. Mục đích = phát hiện lỗi client reuse key.
- 2 thứ KHÔNG liên quan toán học — server hash body ≠ key.

#### Flow chi tiết — 4 kịch bản

##### Kịch bản 1: Happy path (lần đầu)

```
Client                       Server                          DB
  │── POST + Key K1 + Body ───►│                              │
  │                            ├─ hash = H1                   │
  │                            ├─ INSERT (K1, H1, IN_PROGRESS)►│ OK
  │                            ├─ Business logic              │
  │                            ├─ UPDATE status=COMPLETED ────►│
  │◄── 201 + response ─────────┤                              │
```

##### Kịch bản 2: Retry sau khi success (mất response do network)

```
Client                       Server                          DB
  │── POST + Key K1 + Body ───►│  (CÙNG K1, CÙNG body)        │
  │                            ├─ hash = H1                   │
  │                            ├─ INSERT → UNIQUE violation   │
  │                            ├─ SELECT WHERE key=K1 ────────►│
  │                            │◄── status=COMPLETED, hash=H1 │
  │                            ├─ Check hash khớp ✓           │
  │                            ├─ Return CACHED response      │
  │◄── 201 + same response ────┤  (KHÔNG xử lý lại business)  │
```

##### Kịch bản 3: Client retry quá sớm (request 1 chưa xong)

```
Client                       Server                          DB
  │── POST + Key K1 ──────────►│                              │
  │                            ├─ INSERT IN_PROGRESS ─────────►│
  │                            ├─ Business chạy chậm...       │
  │── POST + Key K1 (retry) ──►│                              │
  │                            ├─ INSERT → CONFLICT           │
  │                            ├─ SELECT → IN_PROGRESS        │
  │◄── 409 Conflict ───────────┤  "Request still processing"  │
  │  (client wait, retry sau)  │                              │
  │                            ├─ Business xong → COMPLETED   │
  │── POST + Key K1 (retry) ──►│                              │
  │                            ├─ SELECT → COMPLETED          │
  │◄── 201 + cached response ──┤                              │
```

##### Kịch bản 4: Reuse key với body KHÁC (BUG client)

```
Client                       Server                          DB
  │── POST K1 + Body{$50} ────►│                              │
  │                            ├─ hash = H1                   │
  │                            ├─ INSERT + COMPLETED          │
  │◄── 201 ───────────────────┤                              │
  │                            │                              │
  │── POST K1 + Body{$100} ───►│  (CÙNG K1 nhưng KHÁC body!)  │
  │                            ├─ hash = H2 (≠ H1)            │
  │                            ├─ INSERT → CONFLICT           │
  │                            ├─ SELECT → row.hash=H1        │
  │                            ├─ Check H1 ≠ H2 → REJECT      │
  │◄── 422 Unprocessable ──────┤  "Key reused with diff body" │
```

→ **Bảo vệ critical**: không có `request_hash` thì server sẽ trả response của $50 cho người đang muốn transfer $100 → **sai data**.

#### Code implementation (Python)

```python
import hashlib, json
from datetime import datetime, timedelta

def canonical_hash(body: dict) -> str:
    """Hash deterministic — sort keys, không whitespace."""
    canonical = json.dumps(body, sort_keys=True, separators=(',', ':'))
    return hashlib.sha256(canonical.encode('utf-8')).hexdigest()

def handle_request(idempotency_key: str, body: dict):
    body_hash = canonical_hash(body)
    
    with db.transaction():
        # Step 1: Atomic INSERT — chỉ thành công nếu key chưa tồn tại
        try:
            db.execute("""
                INSERT INTO idempotency_keys 
                  (key, request_hash, status, created_at, expires_at)
                VALUES (?, ?, 'IN_PROGRESS', NOW(), NOW() + INTERVAL '24 hours')
            """, idempotency_key, body_hash)
        except UniqueViolation:
            # Key đã tồn tại — xem xét row hiện tại
            row = db.fetch("SELECT * FROM idempotency_keys WHERE key = ?", 
                          idempotency_key)
            
            # Check 1: hash body có khớp không?
            if row.request_hash != body_hash:
                return 422, {"error": "Idempotency-Key reused with different body"}
            
            # Check 2: đang xử lý hay đã xong?
            if row.status == 'IN_PROGRESS':
                return 409, {"error": "Request still processing, retry later"}
            
            # status == 'COMPLETED' → replay response cũ
            return row.response_status, json.loads(row.response_body)
    
    # Step 2: Lần đầu — xử lý business
    try:
        result = process_business(body)   # ví dụ: do transfer
        status_code = 201
        response = result
    except BusinessError as e:
        status_code = 422
        response = {"error": str(e)}
    
    # Step 3: Lưu response để retry sau replay được
    db.execute("""
        UPDATE idempotency_keys 
        SET status='COMPLETED', response_status=?, response_body=?
        WHERE key=?
    """, status_code, json.dumps(response), idempotency_key)
    
    return status_code, response
```

#### Cleanup job (cron mỗi giờ)

```sql
DELETE FROM idempotency_keys WHERE expires_at < NOW();
```

Hoặc dùng **partitioning by month** + DROP partition cũ → nhanh hơn nhiều.

#### Bẫy phải tránh

1. ❌ **Không lưu `response_body`** → client retry sau success → server xử lý lại = double charge!
2. ❌ **Hash body không deterministic** (vd json random key order) → request giống logic nhưng hash khác → tạo 2 row.
3. ❌ **Không có `request_hash`** → client BUG reuse key trả response sai cho body khác.
4. ❌ **TTL quá ngắn** (1h) → client retry sau 1 ngày fail. Banking nên dùng 24-72h.
5. ❌ **Không cleanup expired** → table grow vô tận → query chậm.
6. ❌ **Server chết giữa `IN_PROGRESS`** → orphan row khoá key vĩnh viễn. Giải pháp: cron tìm `IN_PROGRESS` quá tuổi → cleanup, hoặc dùng `created_at + timeout < NOW()` để treat as failed.
7. ❌ **Idempotency check KHÔNG cùng transaction với business**: 
   ```
   1. INSERT idempotency (commit)
   2. Crash trước khi xử lý business
   → Row IN_PROGRESS treo vĩnh viễn
   ```
   Giải pháp: cùng transaction, hoặc soft-cleanup orphan rows.

#### Pitfall — Scope của key
- **Global scope**: 1 client dùng cùng key cho 2 API khác nhau (`/transfers` vs `/withdrawals`) → conflict.
- **Per-endpoint**: scope theo `(endpoint, key)` → tránh trùng cross-endpoint.
- **Per-user**: scope `(user_id, key)` → safe nhất.
```sql
PRIMARY KEY (user_id, key)  -- composite
```

### 1.10 Time & Ordering — Tại sao quan trọng

**Analogy**: 2 người ở 2 nước cùng comment vào 1 bài post lúc 10:00:00.000 giờ local. Server nào nhận đúng "ai trước ai sau"? Đồng hồ máy tính KHÔNG đồng bộ tuyệt đối — có thể lệch vài ms đến vài giây.

#### Wall clock vs Logical clock

**Wall clock (NTP)**: 
- Drift ~1ms/giờ là bình thường.
- VM migration có thể nhảy clock 100ms+.
- Leap second có thể gây nhảy/đứng 1s.
- **KHÔNG dùng wall clock cho ordering**.

**Lamport timestamp**:
- Mỗi node có counter, mỗi event ++.
- Khi nhận message: `counter = max(local, received) + 1`.
- Đảm bảo causal order, không đảm bảo total order.

**Vector clock**: 
- Mỗi node có vector `[N1, N2, ...]`, mỗi event tăng entry của mình.
- Phát hiện concurrent events (không thể so sánh).

**HLC (Hybrid Logical Clock)**:
- Kết hợp wall clock (cho human-readable) + logical counter (cho ordering).
- CockroachDB dùng.

**TrueTime (Google Spanner)**:
- GPS + atomic clock ở mỗi DC → bound uncertainty `~7ms`.
- API: `now()` trả về `[earliest, latest]`.
- Commit chờ đến khi `now().earliest > timestamp` để đảm bảo external consistency.
- Cho phép strong consistency global mà không cần coordinator centralized.

### 1.6 Consensus Algorithms
- **Paxos**: nền tảng lý thuyết, khó implement.
- **Raft**: dễ hiểu hơn — chia thành Leader Election, Log Replication, Safety.
  - Etcd, Consul, CockroachDB dùng Raft.
- **ZAB** (ZooKeeper Atomic Broadcast): tương tự Raft.
- **Câu hỏi hay**: "Raft chọn leader thế nào? Khi network partition xảy ra, điều gì xảy ra với cluster 5 node?"
  - Cần majority (3/5) để có leader → minority partition không thể write.
- **Split-brain**: phải có **fencing token** / quorum để tránh 2 leader cùng tồn tại.

### 1.7 Replication
- **Single-leader (Primary-Replica)**: đơn giản, conflict-free. Failover phức tạp.
  - Sync vs Async replication: sync an toàn, chậm; async nhanh, có thể mất data khi failover.
  - **Semi-sync** (MySQL): chờ ít nhất 1 replica ACK.
- **Multi-leader**: cần resolve conflict (LWW, CRDTs, application-level).
- **Leaderless** (Cassandra, Dynamo): quorum read/write. **R + W > N** để đảm bảo strong consistency.

### 1.8 Sharding / Partitioning
- **Range-based**: dễ scan, dễ hotspot (vd: shard theo timestamp).
- **Hash-based**: phân bố đều, không scan được range.
- **Consistent Hashing**: thêm/bớt node chỉ ảnh hưởng phần nhỏ. Dùng virtual nodes để đều hơn.
- **Geo-sharding**: shard theo region (compliance — GDPR, data residency).
- **Re-sharding**: bài toán khó, thường dùng **double-write** + **backfill**.

### 1.9 Idempotency
- **Định nghĩa**: gọi N lần = gọi 1 lần (về mặt side effect).
- **Pattern**: client gửi `Idempotency-Key` (UUID) → server lưu key + response trong N giờ.
- **Critical cho Fintech**: payment retry không được tạo double-charge.
- Storage: Redis (TTL) hoặc DB table với unique constraint.

### 1.10 Time & Ordering
- **Wall clock không tin cậy** — NTP drift, clock skew.
- **Logical clock**: Lamport timestamp, Vector clock.
- **Hybrid Logical Clock (HLC)**: dùng trong CockroachDB.
- **TrueTime (Spanner)**: dùng GPS + atomic clock → bounded uncertainty.

---

## 2. High Concurrency

### 2.1 Concurrency vs Parallelism

**Analogy**: 
- **Concurrency** = 1 đầu bếp nấu 3 món, xen kẽ luân phiên (lúc thì xào, lúc thì luộc, lúc thì chiên).
- **Parallelism** = 3 đầu bếp, mỗi người nấu 1 món.

| | Concurrency | Parallelism |
|---|---|---|
| Single core | ✓ | ✗ |
| Multi-core | ✓ | ✓ |
| Tăng throughput | Có (nếu IO-bound) | Có |
| Bottleneck | Switching overhead | Coordination |

### 2.2 Locking Strategies — Chi tiết

**Analogy**: 
- **Pessimistic**: Vào toilet thì khóa cửa → người sau phải chờ. **An toàn nhưng chậm**.
- **Optimistic**: Không khóa, vào dùng. Khi ra, kiểm tra xem "có ai động vào không" (qua version). Nếu có → làm lại từ đầu. **Nhanh khi ít người, chậm khi đông**.

#### Pessimistic Lock — Code mẫu (Postgres)
```sql
BEGIN;
SELECT balance FROM accounts WHERE id = 123 FOR UPDATE; -- lock row
-- check balance, calculate
UPDATE accounts SET balance = balance - 100 WHERE id = 123;
COMMIT;
```
- `FOR UPDATE NOWAIT`: không chờ, fail ngay nếu bị lock.
- `FOR UPDATE SKIP LOCKED`: bỏ qua row đã lock — hay dùng cho queue consumer.

#### Optimistic Lock — Code mẫu
```sql
-- Read
SELECT balance, version FROM accounts WHERE id = 123;
-- (version = 5, balance = 1000)

-- Update conditional
UPDATE accounts 
SET balance = balance - 100, version = version + 1
WHERE id = 123 AND version = 5;
-- Nếu affected_rows = 0 → conflict → retry hoặc fail
```

#### Hot Account Problem — Vấn đề kinh điển trong fintech

**Scenario**: Merchant lớn nhận 10,000 transaction/giây. Mọi transaction đều `UPDATE merchant.balance += amount` → 1 row bị contention cực kỳ cao → throughput tụt còn ~100/s.

**Giải pháp (theo thứ tự áp dụng)**:

1. **Sharded counter (Buckets)**:
```
merchant_balance_shards
  (merchant_id, shard_id, balance)
  
Write: UPDATE WHERE merchant_id=X AND shard_id=random(0..99)
Read:  SELECT SUM(balance) WHERE merchant_id=X
```
Trade-off: write nhanh, read chậm hơn (SUM 100 row).

2. **Queue + single-writer**:
```
[Transactions] → Kafka (partition key = merchant_id) → Single Consumer → Apply
```
- Tất cả write cho cùng merchant đi qua 1 consumer → không có contention.
- Latency cao hơn nhưng throughput không giới hạn.

3. **Aggregation window**:
- Gom 1000 transaction trong 100ms → 1 UPDATE +=sum.
- Trade-off: balance "thực" trễ 100ms.

4. **CRDT (Counter)**:
- Mỗi node có counter local, định kỳ merge.
- Eventual consistency.

### 2.3 Database Isolation Levels — Chi tiết với ví dụ

#### Các anomaly

**Dirty Read** (đọc data chưa commit):
```
T1: UPDATE balance = 200 (chưa commit)
T2: SELECT balance → 200
T1: ROLLBACK
T2 đã đọc giá trị KHÔNG TỒN TẠI thực sự.
```

**Non-repeatable Read** (đọc 2 lần khác nhau trong cùng tx):
```
T1: SELECT balance → 100
T2: UPDATE balance = 200; COMMIT
T1: SELECT balance → 200  -- KHÁC lần đầu!
```

**Phantom Read** (re-query cùng condition, số row khác):
```
T1: SELECT COUNT(*) WHERE type='premium' → 5
T2: INSERT (type='premium'); COMMIT
T1: SELECT COUNT(*) WHERE type='premium' → 6  -- xuất hiện row mới
```

**Lost Update** (2 tx đọc rồi write đè nhau):
```
T1: read balance=100
T2: read balance=100
T1: write balance = 100 - 50 = 50
T2: write balance = 100 - 30 = 70  -- mất transaction T1!
```

**Write Skew** (cả 2 tx đều thấy precondition đúng nhưng kết quả vi phạm constraint):
```
Quy định: phải có ít nhất 1 bác sĩ trực.
Hiện tại: Alice + Bob đều đang trực.
T1: Alice xin nghỉ → check "còn Bob" → OK, set Alice off.
T2: Bob xin nghỉ → check "còn Alice" → OK, set Bob off.
→ Không còn ai trực!
```

#### Bảng tổng hợp đầy đủ
| Level | Dirty | Non-repeat | Phantom | Lost Update | Write Skew |
|---|---|---|---|---|---|
| Read Uncommitted | ✓ | ✓ | ✓ | ✓ | ✓ |
| Read Committed | ✗ | ✓ | ✓ | ✓ | ✓ |
| Repeatable Read | ✗ | ✗ | ✓ (Postgres: ✗) | ✗ (Postgres) | ✓ |
| Snapshot Isolation | ✗ | ✗ | ✗ | ✗ | ✓ |
| Serializable | ✗ | ✗ | ✗ | ✗ | ✗ |

- **PostgreSQL "Repeatable Read"** = Snapshot Isolation (chống được phantom + lost update).
- **MySQL "Repeatable Read"** = không chống được write skew (cần `SELECT FOR UPDATE`).
- **PostgreSQL "Serializable"** = Serializable Snapshot Isolation (SSI) — chống được mọi anomaly, có thể abort tx.

#### Tại sao Repeatable Read KHÔNG đủ cho transfer tiền?

```sql
-- Repeatable Read mode
T1 (transfer 50 from A to B): read A.balance=100
T2 (transfer 80 from A to C): read A.balance=100
T1: 100 >= 50 ✓, UPDATE A.balance = 50, B += 50
T2: 100 >= 80 ✓, UPDATE A.balance = 20, C += 80
→ A bị âm (-30)! Cả 2 tx đều thấy precondition OK.
```

**Fix**: 
- `SELECT FOR UPDATE` (pessimistic).
- Hoặc Serializable level (Postgres SSI sẽ abort 1 tx).
- Hoặc optimistic với version check.

### 2.4 Deadlock — Vấn đề thực tế

**Scenario kinh điển — Transfer Money**:
```
T1: transfer A → B
   Lock A
   Lock B  ←─ chờ T2 release B

T2: transfer B → A
   Lock B
   Lock A  ←─ chờ T1 release A

→ DEADLOCK
```

**Giải pháp**:
1. **Order locks**: Luôn lock theo thứ tự `account_id ASC`.
```python
lock_order = sorted([from_id, to_id])
lock(lock_order[0])
lock(lock_order[1])
```

2. **Single statement update**: Tránh lock 2 row thủ công.
```sql
-- Atomic 2-row update
WITH 
  debit AS (UPDATE accounts SET balance = balance - 100 WHERE id = A RETURNING balance),
  credit AS (UPDATE accounts SET balance = balance + 100 WHERE id = B)
SELECT (SELECT balance FROM debit) >= 0 AS ok;
```

3. **Lock timeout**: Set `lock_timeout` để không treo vô hạn.
```sql
SET lock_timeout = '5s';
```

4. **Retry on deadlock**: DB sẽ tự rollback 1 transaction — app phải retry với backoff.

### 2.5 Lock-Free Programming

**Analogy**: Thay vì khóa cửa toilet (lock), bạn có 1 bảng "có ai trong đó không". Bạn check bảng, nếu trống thì viết tên mình lên. Nếu lúc bạn viết phát hiện đã có tên khác → xóa, làm lại.

#### CAS (Compare-And-Swap)

```
CAS(addr, expected, new):
  atomic {
    if *addr == expected:
      *addr = new
      return true
    else:
      return false
  }
```

#### ABA Problem
```
Thread 1: read X = A
          (preempt)
Thread 2: X = B
          X = A  (back to A)
Thread 1: CAS(X, A, C) → SUCCESS  -- nhưng đáng lẽ phải fail!
```

**Fix**: dùng **version tag** — `(value, version)`. Mỗi update tăng version. CAS check cả 2.

#### Redis WATCH/MULTI/EXEC (optimistic transaction)
```
WATCH balance_key
val = GET balance_key
if val < amount:
  UNWATCH; return error
MULTI
SET balance_key (val - amount)
EXEC
-- Trả nil nếu balance_key bị modify sau WATCH → retry
```

### 2.6 Thread Pool & Connection Pool — Tính toán

**Little's Law**: `L = λ × W`
- L = số request đang xử lý đồng thời (concurrency)
- λ = throughput (request/giây)
- W = latency (giây)

**Ví dụ**: Cần xử lý 1000 req/s, mỗi req 50ms → `L = 1000 × 0.05 = 50 concurrent`.

#### Thread Pool Sizing
- **CPU-bound** (image processing, compression): `N_threads ≈ N_cores + 1`.
- **IO-bound** (DB, HTTP call): `N_threads ≈ N_cores × (1 + wait/compute)`.
  - Ví dụ: 4 cores, mỗi req 90% chờ IO + 10% CPU → `4 × (1 + 9) = 40 threads`.

#### Connection Pool Sizing (PgBouncer)
- Postgres default `max_connections=100`. Mỗi connection ~10MB RAM.
- App với 50 instance, mỗi instance pool 20 → 1000 connection → vượt DB.
- **Giải pháp**: PgBouncer transaction pooling — multiplex N app connection vào M DB connection.

**Quy tắc**: `Tổng pool size ≤ DB max_connections × 0.8`.

### 2.7 Rate Limiting — Implementation chi tiết

#### Token Bucket (recommended)
**Analogy**: Cái xô có capacity C, mỗi giây nhỏ thêm R giọt. Mỗi request lấy 1 giọt. Xô cạn → reject.

```lua
-- Redis Lua script (atomic)
local key = KEYS[1]
local capacity = tonumber(ARGV[1])
local refill_rate = tonumber(ARGV[2])
local now = tonumber(ARGV[3])
local cost = tonumber(ARGV[4])

local bucket = redis.call('HMGET', key, 'tokens', 'last_refill')
local tokens = tonumber(bucket[1]) or capacity
local last_refill = tonumber(bucket[2]) or now

-- Refill
local elapsed = now - last_refill
tokens = math.min(capacity, tokens + elapsed * refill_rate)

if tokens < cost then
  return 0  -- Deny
end

tokens = tokens - cost
redis.call('HMSET', key, 'tokens', tokens, 'last_refill', now)
redis.call('EXPIRE', key, 3600)
return 1  -- Allow
```

#### So sánh 4 algorithm

| Algorithm | Burst | Smooth | Memory | Accuracy |
|---|---|---|---|---|
| Fixed Window | Có (2x ở biên) | Không | O(1) | Thấp |
| Sliding Log | Không | Có | O(N) | Cao |
| Sliding Counter | Có nhẹ | Có | O(1) | Khá |
| Token Bucket | Có (control được) | Có | O(1) | Cao |
| Leaky Bucket | Không | Có | O(1) | Cao |

#### Distributed Rate Limit — Pitfalls
- **Single Redis = SPOF**: dùng Redis Cluster + retry.
- **Network latency**: rate check thêm 1ms RTT — chấp nhận hay làm local + sync?
- **Multi-tier**: local in-memory cache 100ms + Redis truth source.

### 2.8 Backpressure — Chi tiết

**Analogy**: Cao tốc bị tắc. Có 4 cách:
- **Drop**: cho xe rẽ vào đường khác (drop log không quan trọng).
- **Buffer**: cho xe đậu ở parking (in-memory queue) — đầy thì sao? OOM!
- **Block**: chặn xe ở entrance (synchronous block) — xe chờ ngoài cao tốc.
- **Persist**: cho xe vào kho rộng (Kafka) — lâu xử lý cũng được.

#### Implementation patterns
```
Reactor pattern (Java Project Reactor):
  Flux.range(1, 1000000)
      .onBackpressureBuffer(10000, BackpressureOverflowStrategy.DROP_OLDEST)
      .subscribe(consumer);

gRPC streaming:
  Client gửi gRPC stream → server tự control flow qua window size.

Kafka:
  Producer slow → broker block (max.block.ms expire → exception).
  Consumer slow → lag tăng → cần scale.
```

---

## 3. Distributed Lock

### 3.1 Tại sao cần — Use cases thực tế

**Analogy**: Phòng họp công ty chỉ có 1 cái → bạn phải đặt chỗ trước, mới được vào. Đó là lock.

**Use cases**:
1. **Cron job không trùng**: 5 instance cùng chạy, chỉ 1 instance được execute job (vd tính lãi cuối ngày).
2. **Leader election**: 1 service có 3 instance, chỉ 1 instance làm "master" (vd ghi audit log).
3. **Prevent double processing**: Cùng 1 message từ Kafka có thể được consume 2 lần — lock theo message_id.
4. **Resource allocation**: Cấp seat máy bay, lock seat trước khi booking.
5. **Inventory deduction**: Trừ kho hàng — tránh oversell.

### 3.2 Redis-based (Single node) — Implementation đầy đủ

#### Acquire
```redis
SET lock:order:123 <unique_token> NX PX 30000
```
- `NX`: chỉ set nếu chưa tồn tại.
- `PX 30000`: TTL 30s — tránh deadlock khi process chết.
- `<unique_token>`: UUID, để chỉ owner mới release được.

#### Release (Lua script — atomic check-and-delete)
```lua
-- KEYS[1] = lock key, ARGV[1] = unique_token
if redis.call("GET", KEYS[1]) == ARGV[1] then
    return redis.call("DEL", KEYS[1])
else
    return 0
end
```
**Tại sao cần Lua script?** Nếu làm 2 bước riêng:
```
GET lock:order:123 → token
if token == my_token: DEL lock:order:123
```
Giữa GET và DEL, lock có thể expire + ai đó acquire lại → bạn DEL lock của người khác!

#### Auto-renewal (Watchdog pattern — Redisson)
```python
# Pseudocode
def acquire_with_renewal(key, token, ttl_ms=30000):
    if redis.set(key, token, nx=True, px=ttl_ms):
        # Khởi tạo background thread renew mỗi ttl_ms/3
        renewer = Thread(target=renew_loop, args=(key, token, ttl_ms))
        renewer.start()
        return Lock(key, token, renewer)
    return None

def renew_loop(key, token, ttl_ms):
    while not stopped:
        sleep(ttl_ms / 3)
        # Renew bằng Lua: chỉ extend nếu vẫn là owner
        script = """
        if redis.call('GET', KEYS[1]) == ARGV[1] then
            return redis.call('PEXPIRE', KEYS[1], ARGV[2])
        end
        return 0
        """
        redis.eval(script, [key], [token, ttl_ms])
```
Dùng khi: job dài (vd batch process 10 phút) mà không muốn set TTL quá dài.

### 3.3 Redlock — Multi-node Redis

**Quy trình**:
1. Lấy current time T1.
2. Try acquire lock trên N (vd 5) Redis node độc lập, mỗi node timeout ngắn (vd 50ms).
3. Tính `elapsed = T2 - T1`.
4. Nếu acquire được trên **majority** (≥3/5) **VÀ** `elapsed < TTL` → lock valid với time remaining = `TTL - elapsed`.
5. Nếu không → release trên tất cả node (kể cả node fail).

#### Critique của Martin Kleppmann (RẤT QUAN TRỌNG)
- Redlock dựa vào **time** để safety. Nhưng clock có thể nhảy (NTP, VM migration).
- Scenario hỏng:
```
Client_A acquire lock thành công.
Client_A GC pause 20s.
TTL (10s) hết → client khác acquire được.
Client_A wake up → tưởng còn lock → write data!
```
- **Giải pháp**: **Fencing token** ở storage layer (xem 3.6).

### 3.4 ZooKeeper-based — Strong consistency

**Quy trình**:
```
1. Client tạo ephemeral sequential znode:
   /locks/order_123/lock_0000000005

2. List tất cả children của /locks/order_123:
   lock_0000000003, lock_0000000004, lock_0000000005

3. Nếu znode của mình là smallest → hold lock.
   Nếu không → watch znode ngay trước (lock_0000000004).

4. Khi znode trước bị xóa (client kia release hoặc chết) → notify.
   Quay lại bước 2.

5. Khi release: xóa znode của mình.
```

**Ưu**: 
- Ephemeral → tự động release khi session chết (không cần TTL).
- Strong consistency (ZAB protocol).
- Không cần fencing token vì ZK đảm bảo session uniqueness.

**Nhược**:
- Setup ZK phức tạp.
- Throughput thấp hơn Redis (vài nghìn/s vs vài chục nghìn/s).

### 3.5 etcd-based

```go
// Pseudocode
session, _ := concurrency.NewSession(etcdClient, ttl=10s)
mutex := concurrency.NewMutex(session, "/locks/order_123")
mutex.Lock(ctx)
// critical section
mutex.Unlock(ctx)
session.Close()
```
- Lease tự renew bởi session.
- Strong consistency (Raft).
- API hiện đại, dễ dùng.
- Throughput tương đương ZK.

### 3.6 Database-based — Đơn giản nhất

**Method 1: Pessimistic lock**
```sql
BEGIN;
SELECT * FROM resource_locks WHERE key = 'order_123' FOR UPDATE NOWAIT;
-- critical section
COMMIT;
```

**Method 2: PostgreSQL Advisory Lock**
```sql
-- Session-scoped (release khi disconnect)
SELECT pg_advisory_lock(hashtext('order_123'));
-- critical section
SELECT pg_advisory_unlock(hashtext('order_123'));

-- Transaction-scoped (auto release khi commit/rollback)
SELECT pg_advisory_xact_lock(hashtext('order_123'));
```

**Method 3: Unique constraint table**
```sql
INSERT INTO active_locks (key, owner, expires_at) 
VALUES ('order_123', 'instance_1', NOW() + INTERVAL '30 seconds')
ON CONFLICT (key) DO NOTHING;
-- Kiểm tra affected rows
```

**Ưu**: Không thêm component. ACID guarantee.
**Nhược**: 
- Throughput thấp (vài trăm/s).
- Tăng load DB.
- Phù hợp khi traffic thấp + đã có DB.

### 3.7 Fencing Token Pattern — Giải pháp triệt để

**Vấn đề**: Bất kỳ distributed lock nào cũng có thể bị "stale lock holder" do GC pause / network delay. Token-based fencing là cách **duy nhất** đảm bảo an toàn.

**Implementation**:
```
1. Lock service phát hành lock + monotonically increasing token (33, 34, 35,...).
2. Storage layer track "highest_token_seen" cho mỗi resource.
3. Khi client write, gửi kèm token.
4. Storage check: token >= highest_token_seen → accept, update highest.
   Token < highest_token_seen → REJECT.
```

**Scenario**:
```
T0: Client_A acquire lock(order_123), token=33
T1: Client_A GC pause...
T15: Lock expire, Client_B acquire, token=34
T16: Client_B write(order_123, token=34) → storage: highest=34, OK
T20: Client_A wake up, write(order_123, token=33) → REJECTED (33 < 34) ✓
```

**Storage layer support**:
- Postgres: `UPDATE x SET ... WHERE token >= current_token`.
- DynamoDB: ConditionExpression.
- Cassandra: lightweight transaction `IF token >= ?`.

### 3.8 So sánh & lựa chọn

| Method | Latency | Throughput | Safety | Complexity |
|---|---|---|---|---|
| Redis single | Thấp (~1ms) | Rất cao | Thấp (1 node fail = mất lock) | Thấp |
| Redlock | Trung bình | Cao | Trung bình (clock dependent) | Trung bình |
| ZooKeeper | Cao (5-10ms) | Trung bình | Cao | Cao |
| etcd | Cao (5-10ms) | Trung bình | Cao | Trung bình |
| DB pessimistic | Cao | Thấp | Cao | Thấp |

**Khuyến nghị cho fintech**:
- **Critical (financial)**: ZooKeeper/etcd + fencing token.
- **Best-effort (cron, cache rebuild)**: Redis single.
- **Đơn giản, traffic thấp**: DB advisory lock.

### 3.9 Pitfalls — Checklist

1. ❌ Không có TTL → process chết = deadlock vĩnh viễn.
2. ❌ TTL quá ngắn → bị expire giữa chừng (cần watchdog).
3. ❌ Không kiểm tra owner khi release → release lock của người khác.
4. ❌ Tin tưởng lock 100% → quên fencing token ở storage.
5. ❌ Lock granularity sai — lock cả bảng thay vì lock 1 row → contention.
6. ❌ Không monitor lock contention → bottleneck ẩn.

---

## 4. Message Broker: Kafka vs RabbitMQ

### 4.1 So sánh nhanh

**Analogy**:
- **Kafka** = Cuốn nhật ký (log book) — ghi lại tất cả, ai đọc thì đọc, không xóa. Như "thư viện báo" — bạn vào đọc số nào tùy ý, báo vẫn ở đó.
- **RabbitMQ** = Bưu điện — gửi thư đến đúng địa chỉ, đưa xong thì xé biên lai. Không lưu lại sau khi giao.

| | Kafka | RabbitMQ |
|---|---|---|
| Mô hình | Distributed log | Smart broker, dumb consumer |
| Routing | Topic + partition (đơn giản) | Exchange (direct/topic/fanout/header) |
| Ordering | Per-partition | Per-queue |
| Throughput | Rất cao (millions/s) | Cao (tens of thousands/s) |
| Retention | Lưu lâu (giờ/ngày/forever), replay được | Xóa khi ACK |
| Use case | Event streaming, log, analytics, CDC | Task queue, RPC, complex routing, RPC reply |
| Push/Pull | Consumer **pull** | Broker **push** |
| Latency | ~5-10ms (sync) | <1ms (push) |
| Acks | Per-batch | Per-message |
| Backpressure | Tự nhiên (pull) | Cần prefetch limit |

**Khi nào dùng cái nào?**
- **Kafka**: event sourcing, audit log, change data capture (CDC), analytics pipeline, high-throughput.
- **RabbitMQ**: task queue (gửi email, render PDF), RPC pattern, complex routing logic, low-latency.

### 4.2 Kafka — Architecture chi tiết

```
                    ┌─────────────────────┐
                    │   Topic: payments   │
                    ├─────────────────────┤
Producer ──→        │ Partition 0: 1→2→3→ │ ──→ Consumer Group A: [C1, C2]
            ──→     │ Partition 1: 1→2→3→ │
            ──→     │ Partition 2: 1→2→3→ │ ──→ Consumer Group B: [C1, C2, C3]
                    └─────────────────────┘
                    Mỗi partition replicate 3 nodes (RF=3)
                    1 leader + 2 follower
```

#### Topic / Partition / Offset
- **Topic**: logical channel.
- **Partition**: sub-channel, là **unit of parallelism**. Message trong 1 partition có order.
- **Offset**: vị trí của message trong partition (counter).
- **Key**: dùng để hash → đẩy vào partition cố định (đảm bảo order theo key).

#### Replication & ISR
- **Replication factor (RF)**: thường 3.
- **Leader**: nhận read/write. **Follower**: replicate từ leader.
- **ISR (In-Sync Replicas)**: follower đang theo kịp leader (lag < threshold).
- **min.insync.replicas**: số ISR tối thiểu để write thành công.
  - Set `min.insync.replicas=2` + `acks=all` + RF=3 → chịu được 1 node fail mà không mất data.

#### Producer config — Banking-grade
```properties
acks=all                      # Chờ ISR ACK
enable.idempotence=true       # Tránh duplicate khi retry (PID + sequence)
max.in.flight.requests=5      # Vẫn giữ ordering (idempotent producer cho phép)
retries=Integer.MAX_VALUE     # Retry vô tận
delivery.timeout.ms=120000    # Tổng thời gian tối đa
compression.type=lz4          # Giảm bandwidth
linger.ms=10                  # Batch thêm 10ms để gom nhiều message
batch.size=32768              # Batch tối đa 32KB
```

#### Consumer config
```properties
enable.auto.commit=false      # Manual commit để control
isolation.level=read_committed # Chỉ đọc message đã commit (kafka tx)
max.poll.records=500          # Số message poll/lần
session.timeout.ms=30000      # Timeout coi như consumer chết
heartbeat.interval.ms=3000    # Heartbeat đến broker
```

#### Consumer Group & Rebalancing
**Rule**: 
- Mỗi partition chỉ assign cho **1 consumer** trong cùng group.
- Số consumer > số partition → consumer dư idle.
- Khi consumer join/leave → **rebalance** → tất cả consumer pause vài giây.

**Cooperative Rebalance** (mới, từ 2.4): chỉ revoke partition cần reassign, không stop-the-world.

**Static membership**: set `group.instance.id` → consumer reconnect không gây rebalance (dùng cho stateful consumer).

### 4.3 Delivery Guarantees — Chi tiết

#### At-most-once (commit trước process)
```python
msg = consumer.poll()
consumer.commit()  # Commit ngay
process(msg)       # Nếu fail ở đây → message mất
```
Dùng khi: metrics, logging — chấp nhận mất.

#### At-least-once (commit sau process)
```python
msg = consumer.poll()
process(msg)       # Nếu fail → restart từ offset cũ → process lại
consumer.commit()
```
Dùng khi: hầu hết case + **idempotent consumer** ở downstream.

#### Exactly-once trong Kafka (Kafka Transaction)
```python
producer.init_transactions()
producer.begin_transaction()
producer.send(output_topic, processed_msg)
producer.send_offsets_to_transaction(offsets, "consumer_group")
producer.commit_transaction()  # Atomic: output + offset commit
```
- Chỉ hoạt động **trong** Kafka (read từ topic A, ghi vào topic B + commit offset).
- KHÔNG đảm bảo exactly-once **end-to-end** (vd Kafka → DB → external API).

#### Exactly-once end-to-end (thực tế)
**At-least-once + Idempotent Consumer**:
```python
def consume(msg):
    msg_id = msg.headers['message-id']
    if redis.set(f"processed:{msg_id}", 1, nx=True, ex=86400):
        process(msg)  # Idempotent business logic
    # else: đã process rồi, skip
    consumer.commit()
```

#### Câu hỏi hay
**Q: "Tại sao Kafka exactly-once không phải exactly-once thật?"**
A: Vì 2 generals problem — không thể có agreement deterministic qua network unreliable. Kafka transaction chỉ atomic **trong Kafka cluster**. Khi consumer process xong nhưng chết trước commit → restart sẽ process lại. End-to-end EOS PHẢI dùng idempotent consumer.

### 4.4 RabbitMQ — Chi tiết Exchange Types

#### Direct Exchange
```
Producer → [direct exchange "orders"] 
            ├─ routing_key="payment" → Queue A
            ├─ routing_key="shipping" → Queue B
```

#### Topic Exchange (pattern matching)
```
"order.payment.completed" → match "order.payment.*" → Queue A
                          → match "order.#" → Queue B
"order.shipping.delayed" → match "order.shipping.delayed" → Queue C
                         → match "order.#" → Queue B
```
- `*` match 1 từ, `#` match 0+ từ.

#### Fanout Exchange (broadcast)
```
Producer → [fanout] → Queue A, B, C, D (all)
```

#### Headers Exchange
Match theo header thay vì routing key — ít dùng, phức tạp.

#### Reliability Pattern — Publisher
```python
channel.confirm_delivery()  # Bật publisher confirm
try:
    channel.basic_publish(
        exchange='orders',
        routing_key='payment',
        body=msg,
        properties=BasicProperties(
            delivery_mode=2,  # Persistent (lưu disk)
            message_id=uuid4(),
            timestamp=now()
        ),
        mandatory=True  # Fail nếu không route được
    )
except UnroutableError:
    # Không queue nào nhận
    handle_unroutable()
```

#### Reliability Pattern — Consumer
```python
def callback(ch, method, properties, body):
    try:
        process(body)
        ch.basic_ack(delivery_tag=method.delivery_tag)
    except RetryableError:
        ch.basic_nack(delivery_tag=method.delivery_tag, requeue=True)
    except FatalError:
        ch.basic_nack(delivery_tag=method.delivery_tag, requeue=False)  # → DLX

channel.basic_qos(prefetch_count=10)  # Tối đa 10 unack message
channel.basic_consume(queue='payments', on_message_callback=callback)
```

#### Quorum Queue (recommended 2024+)
- Dùng Raft consensus.
- HA tự động, không cần mirror manual.
- Disk-based by default.
- Thay thế Mirrored Queue (deprecated).

### 4.5 Dead Letter Queue (DLQ) — Pattern hoàn chỉnh

#### RabbitMQ DLX
```python
# Main queue config
channel.queue_declare(
    queue='payments',
    arguments={
        'x-dead-letter-exchange': 'payments.dlx',
        'x-dead-letter-routing-key': 'failed',
        'x-message-ttl': 60000,         # Optional: TTL
        'x-max-length': 10000           # Optional: max size
    }
)

# DLX
channel.exchange_declare(exchange='payments.dlx', exchange_type='direct')
channel.queue_declare(queue='payments.dead')
channel.queue_bind(queue='payments.dead', exchange='payments.dlx', routing_key='failed')
```

**Khi nào message vào DLQ**:
1. Consumer reject với `requeue=False`.
2. Message expire (TTL).
3. Queue đầy (max-length).

#### Kafka DLQ (tự build)
```python
MAX_RETRIES = 3

def consume(msg):
    retry_count = int(msg.headers.get('retry-count', 0))
    try:
        process(msg)
    except Exception as e:
        if retry_count < MAX_RETRIES:
            # Retry topic với delay
            producer.send('payments.retry', msg.value, 
                         headers={'retry-count': retry_count + 1})
        else:
            producer.send('payments.dlq', msg.value,
                         headers={'error': str(e), 'original-topic': msg.topic})
        consumer.commit()
```

#### DLQ Processing
- Manual review (admin dashboard).
- Replay tool: đọc DLQ → re-publish main topic sau khi fix bug.
- Alert khi DLQ count > threshold.

### 4.6 Message Ordering — Vấn đề & Giải pháp

#### Retry phá ordering — Vấn đề kinh điển
```
Topic partition 0: msg1, msg2, msg3 (cùng user)
Consumer: process msg1 ✓, process msg2 FAIL → retry async, process msg3 ✓
→ Thứ tự bị đảo: msg1 → msg3 → msg2
```

**Giải pháp**:
1. **Stop-the-line**: msg2 fail → stop consumer của partition đó. Pause cho đến khi msg2 success hoặc đẩy DLQ.
2. **Re-queue cùng partition**: msg2 fail → publish lại vào cùng partition + cuối queue. Nhưng phá ordering.
3. **Sequence number per user**: consumer check `expected_seq` — nếu nhận msg out-of-order → buffer + chờ.

#### Order trên Kafka — Pattern
```python
def producer_send(user_id, event):
    # Hash user_id → cố định partition → đảm bảo order theo user
    producer.send('events', key=user_id, value=event)
```

#### Strict ordering trong RabbitMQ
- Chỉ đảm bảo: 1 queue + 1 consumer + không requeue.
- Đa consumer + competing → không ordering.
- Pattern: dùng **consistent hash exchange plugin** để route theo key → 1 queue/user.

### 4.7 Outbox Pattern — Chi tiết (CỰC KỲ QUAN TRỌNG)

#### Vấn đề
```python
def transfer():
    db.update("UPDATE accounts SET balance = balance - 100 WHERE id = 'A'")
    kafka.send("TransferCompleted", {...})  # 
    # Nếu Kafka fail → DB đã update nhưng event KHÔNG publish → downstream miss
    # Nếu DB commit fail sau Kafka → event publish nhưng business KHÔNG xảy ra
```

#### Outbox Solution
```sql
CREATE TABLE outbox (
    id BIGSERIAL PRIMARY KEY,
    aggregate_type VARCHAR(50),   -- 'Account', 'Transfer'
    aggregate_id VARCHAR(50),     -- '123'
    event_type VARCHAR(50),       -- 'TransferCompleted'
    payload JSONB,
    created_at TIMESTAMP DEFAULT NOW(),
    published_at TIMESTAMP NULL    -- NULL = chưa publish
);
CREATE INDEX idx_unpublished ON outbox(id) WHERE published_at IS NULL;
```

```python
def transfer():
    with db.transaction():
        db.execute("UPDATE accounts SET balance = balance - 100 WHERE id = 'A'")
        db.execute("INSERT INTO outbox(...) VALUES (..., 'TransferCompleted', ...)")
    # COMMIT: cả 2 hoặc không có gì
```

#### Outbox Publisher — 2 cách

**Cách 1: Polling**
```python
def publish_loop():
    while True:
        batch = db.execute("""
            SELECT * FROM outbox 
            WHERE published_at IS NULL 
            ORDER BY id 
            LIMIT 100 
            FOR UPDATE SKIP LOCKED
        """)
        for row in batch:
            kafka.send(row.event_type, row.payload, key=row.aggregate_id)
            db.execute("UPDATE outbox SET published_at = NOW() WHERE id = ?", row.id)
        sleep(100ms)
```
- `FOR UPDATE SKIP LOCKED`: nhiều publisher chạy parallel mà không bị contention.
- **Duplicate risk**: publisher có thể publish thành công nhưng chết trước update → duplicate. Cần idempotent consumer.

**Cách 2: CDC (Change Data Capture)**
- Tool: Debezium đọc **WAL** (PostgreSQL) hoặc **binlog** (MySQL).
- Mỗi INSERT vào `outbox` → Debezium tự publish Kafka.
- **Ưu**: low latency (~ms), không cần polling.
- **Nhược**: setup Debezium connector phức tạp; phụ thuộc replication slot.

#### Inbox Pattern (mặt còn lại)
```sql
CREATE TABLE inbox (
    message_id VARCHAR(64) PRIMARY KEY,
    processed_at TIMESTAMP NOT NULL
);
```
```python
def consume(msg):
    with db.transaction():
        try:
            db.execute("INSERT INTO inbox(message_id, processed_at) VALUES (?, NOW())", msg.id)
        except UniqueViolation:
            return  # Đã process
        process(msg)  # Business logic
```

### 4.8 Schema Evolution với Avro + Schema Registry

**Vấn đề**: Topic chạy 6 tháng, schema thay đổi (thêm field, đổi type). Consumer cũ vs producer mới phải tương thích.

**Compatibility modes**:
- **Backward**: consumer mới đọc được data cũ (xóa field optional, thêm field có default).
- **Forward**: consumer cũ đọc được data mới (thêm field optional).
- **Full**: cả hai.

**Best practices**:
- Field mới luôn có `default`.
- Không đổi type, không rename — thêm field mới rồi deprecate field cũ.
- Avro/Protobuf — strong typing, hơn JSON.

### 4.9 Monitoring & Alerting

#### Kafka
- **Consumer lag**: số message chưa consume. Alert khi lag > threshold.
- **Under-replicated partitions**: ISR < RF → có node fail.
- **Offline partitions**: KHÔNG có leader — outage!
- **Request latency P99**.
- **Broker disk usage**.

#### RabbitMQ
- **Queue depth** (số message pending).
- **Consumer count** = 0 trong queue đang có message → alert.
- **Connection count**, **channel count**.
- **Memory & disk alarm** (RabbitMQ tự pause publisher khi vượt).

### 4.10 Kafka Streams / Flink

**Use cases stream processing**:
- **Fraud detection**: aggregate transactions trong 5 phút.
- **Real-time dashboard**: count by region.
- **Enrichment**: join transaction stream với user profile.

**Kafka Streams** (library, embedded):
```java
StreamsBuilder builder = new StreamsBuilder();
builder.stream("transactions")
    .filter((k, v) -> v.amount > 10000)
    .groupBy((k, v) -> v.userId)
    .windowedBy(TimeWindows.of(Duration.ofMinutes(5)))
    .count()
    .toStream()
    .to("high-value-counts");
```

**Flink** (cluster, mạnh hơn):
- Stateful with checkpointing (state backend RocksDB).
- Event-time processing với watermark.
- Exactly-once với 2-phase commit sink.

---

## 5. Database & Storage at Scale

### 5.1 Index — Hiểu sâu

**Analogy**: Index = mục lục cuốn sách. Tìm theo mục lục nhanh; đọc tuần tự cả sách = full scan.

#### B-Tree Index
- Cấu trúc cây cân bằng, depth thường 3-4 levels (cho table tỷ row).
- Hỗ trợ: `=`, `<`, `>`, `BETWEEN`, `LIKE 'abc%'` (prefix), `ORDER BY`.
- KHÔNG hỗ trợ: `LIKE '%abc'` (suffix), function trên column (vd `LOWER(name)`).

#### Composite Index — Leftmost Prefix Rule
```sql
CREATE INDEX idx_user ON orders(user_id, status, created_at);

-- Dùng được index:
WHERE user_id = 1
WHERE user_id = 1 AND status = 'paid'
WHERE user_id = 1 AND status = 'paid' AND created_at > '...'
WHERE user_id = 1 AND created_at > '...'  -- partial (chỉ dùng user_id phần)

-- KHÔNG dùng được index:
WHERE status = 'paid'              -- không có prefix user_id
WHERE created_at > '...'            -- không có prefix
```

**Quy tắc thiết kế composite index**:
1. Equality columns trước (cardinality cao trước).
2. Range column cuối.
3. ORDER BY columns đặt theo thứ tự index.

#### Covering Index (Index-only scan)
```sql
-- Query thường:
SELECT order_id, status FROM orders WHERE user_id = 123;
-- → index lookup + table lookup (slow)

-- Covering index:
CREATE INDEX idx_cov ON orders(user_id) INCLUDE (order_id, status);
-- → chỉ đọc index, không cần table → cực nhanh
```

#### Index Types — When to use
| Type | Use case |
|---|---|
| B-Tree | Default, hầu hết case |
| Hash | Equality only (Postgres ít dùng) |
| GIN | Full-text search, JSONB, array |
| GIST | Geospatial, range |
| BRIN | Time-series với data ordered (1000x nhỏ hơn B-tree) |
| Bitmap (Oracle/Postgres internal) | Low cardinality, OLAP |

#### Index Pitfalls
1. **Too many indexes**: mỗi index làm chậm INSERT/UPDATE/DELETE.
2. **Unused indexes**: kiểm tra `pg_stat_user_indexes` (`idx_scan = 0` → xóa).
3. **Bloat**: UPDATE/DELETE nhiều → index có "dead tuple" → cần REINDEX hoặc `CREATE INDEX CONCURRENTLY` thay thế.
4. **Function trên column phá index**:
```sql
-- BAD
WHERE LOWER(email) = 'abc@x.com'  -- không dùng index
-- GOOD
CREATE INDEX idx ON users(LOWER(email));  -- functional index
-- hoặc lưu lowercase sẵn
```

### 5.2 Query Optimization — Đọc EXPLAIN

#### Đọc Postgres EXPLAIN ANALYZE
```
EXPLAIN ANALYZE SELECT * FROM orders WHERE user_id = 123 AND status = 'paid';

Index Scan using idx_user_status on orders  (cost=0.43..8.45 rows=1 width=...)
                                            (actual time=0.020..0.025 rows=3 loops=1)
  Index Cond: (user_id = 123 AND status = 'paid')
Planning Time: 0.123 ms
Execution Time: 0.045 ms
```

**Đọc gì**:
- **Cost** = ước tính (start..total).
- **Actual time** = thực tế (first..total).
- **rows** = ước tính vs thực tế — chênh lệch lớn → statistics outdated, run `ANALYZE`.
- **loops** = số lần execute (nested loop).
- **Buffers** (với `BUFFERS true`): cache hit vs disk read.

**Scan types** (chậm → nhanh):
1. **Seq Scan**: đọc cả table — slow trên table to.
2. **Bitmap Heap Scan**: phù hợp với multiple conditions.
3. **Index Scan**: dùng index, ra ít row.
4. **Index Only Scan**: covering index, không touch table.

**Join types**:
1. **Nested Loop**: tốt khi outer table nhỏ.
2. **Hash Join**: tốt khi cả 2 đều to, fit RAM.
3. **Merge Join**: tốt khi cả 2 đã sort.

#### N+1 Query — Vấn đề kinh điển
```python
# BAD - 1 query lấy users, N query lấy orders
users = db.query("SELECT * FROM users LIMIT 100")
for user in users:
    user.orders = db.query("SELECT * FROM orders WHERE user_id = ?", user.id)
# Total: 101 queries

# GOOD - 2 queries
users = db.query("SELECT * FROM users LIMIT 100")
orders = db.query("SELECT * FROM orders WHERE user_id IN (?)", [u.id for u in users])
# Group lại trong app
```

ORM giải pháp: `eager loading` / `JOIN FETCH`.

#### Slow Query Investigation Workflow
1. Identify (slow query log, pg_stat_statements).
2. `EXPLAIN ANALYZE`.
3. Check index → tạo nếu thiếu.
4. Check statistics → `ANALYZE table_name`.
5. Rewrite query (subquery → JOIN, LIMIT, push filter sớm).
6. Denormalize nếu cần.

### 5.3 Scaling Strategy — Chi tiết

#### Read Replica Lag Management
```python
# Strategy 1: Sticky to primary sau write
def write_then_read(user_id, data):
    primary.write(data)
    redis.set(f"recent_write:{user_id}", 1, ex=5)  # 5s
    # ...
def read(user_id):
    if redis.exists(f"recent_write:{user_id}"):
        return primary.read(user_id)
    return replica.read(user_id)

# Strategy 2: Wait LSN
def write_then_read(data):
    lsn = primary.write_returning_lsn(data)
    replica.wait_for_lsn(lsn, timeout=1s)
    return replica.read(...)

# Strategy 3: Use causal token
# Client lưu max LSN đã thấy, gửi kèm mọi read
```

#### Sharding chi tiết
**Strategies**:

1. **Hash-based**: `shard = hash(user_id) % N`.
   - Đều, nhưng range query khó.
   - Re-shard cực kỳ phức tạp (~hash function đổi).

2. **Range-based**: `[A-F] shard 1, [G-M] shard 2,...`.
   - Hỗ trợ range scan.
   - Risk: hot range.

3. **Directory-based**: lookup table `user_id → shard_id`.
   - Linh hoạt, re-shard dễ.
   - Lookup table có thể là bottleneck.

4. **Consistent hashing**: thêm node chỉ rebalance 1/N.

**Cross-shard query** — vấn đề:
```
SELECT COUNT(*) FROM orders WHERE status = 'paid';
→ Phải query tất cả N shard rồi aggregate.
```
Solutions:
- Scatter-gather (slow nhưng đơn giản).
- Tracking counter riêng (Redis/Cassandra).
- OLAP system (ClickHouse, BigQuery).

### 5.4 NoSQL — Chọn đúng

#### Decision tree
```
Cần ACID transaction?
├─ YES → SQL (Postgres/MySQL/Spanner/CockroachDB)
└─ NO
   ├─ Strict schema?
   │  ├─ YES → SQL
   │  └─ NO → Document DB (MongoDB, Couchbase)
   ├─ Time-series / IoT / Log?
   │  └─ → Cassandra, ScyllaDB, TimescaleDB
   ├─ Cache / Session?
   │  └─ → Redis, Memcached
   ├─ Graph relationship (social, fraud)?
   │  └─ → Neo4j, Neptune
   └─ Search?
      └─ → Elasticsearch, Opensearch
```

#### NoSQL trong fintech — hạn chế
- **Eventual consistency** = nguy hiểm cho balance.
- **Transaction giới hạn** (MongoDB: multi-doc tx có nhưng overhead).
- Thường dùng cho: read model, audit log, search, analytics — **không phải core ledger**.

### 5.5 PostgreSQL nâng cao

#### MVCC & VACUUM
- Mỗi UPDATE = INSERT new + mark old as "dead".
- VACUUM cleanup dead tuples, mark space reusable.
- **Autovacuum**: chạy nền, tự trigger theo threshold.
- **Transaction ID wraparound**: nếu không VACUUM trong ~2 tỷ tx → DB **stop accept write**! Monitor `pg_stat_database.datfrozenxid`.

#### Long-running Transaction — Vấn đề
- Block VACUUM → table bloat.
- Giữ row lock → block writer khác.
- Replication lag.

**Detect**: 
```sql
SELECT pid, age(clock_timestamp(), xact_start), query
FROM pg_stat_activity
WHERE xact_start IS NOT NULL
ORDER BY xact_start;
```

**Kill**: `SELECT pg_cancel_backend(pid)` (mềm) hoặc `pg_terminate_backend(pid)` (cứng).

#### Partitioning
```sql
CREATE TABLE transactions (
    id BIGSERIAL,
    amount DECIMAL,
    created_at TIMESTAMP NOT NULL
) PARTITION BY RANGE (created_at);

CREATE TABLE transactions_2026_01 PARTITION OF transactions
FOR VALUES FROM ('2026-01-01') TO ('2026-02-01');
-- ...
```
Benefits:
- Drop partition cũ thay vì DELETE → cực nhanh.
- Query với WHERE created_at = X → chỉ scan 1 partition.
- Index nhỏ hơn → fit RAM.

#### Connection Pooling — PgBouncer
- **Session mode**: 1 client = 1 server conn (giống direct).
- **Transaction mode**: 1 conn dùng cho 1 transaction, multiplex nhiều client. **Khuyến nghị**.
  - Hạn chế: không dùng được prepared statement, advisory lock session-scoped.
- **Statement mode**: 1 conn = 1 statement. Cực giới hạn.

### 5.6 Concurrency Control — Vấn đề Hot Row

**Recap**: Như đã nói ở 2.2, hot row là vấn đề lớn của fintech. Tóm tắt các pattern:

| Pattern | Throughput | Real-time accuracy | Complexity |
|---|---|---|---|
| Single row UPDATE | Thấp | Tuyệt đối | Thấp |
| Sharded counter | Cao | Tuyệt đối (read SUM) | Trung bình |
| Queue + single consumer | Rất cao | Tuyệt đối nhưng latency | Cao |
| Aggregation buffer | Rất cao | Trễ ms-s | Trung bình |
| CRDT | Rất cao | Eventual | Cao |

### 5.7 Database Migration — Zero Downtime

**Expand-Contract Pattern**:
```
Phase 1 (Expand):
  - ALTER TABLE add column nullable
  - Deploy app version V1 (vẫn dùng column cũ)
  
Phase 2 (Migrate):
  - Backfill: copy data old_col → new_col (batch, không khóa)
  - Deploy app V2 (write cả 2, read old_col)
  - Deploy app V3 (write cả 2, read new_col)
  
Phase 3 (Contract):
  - Deploy app V4 (chỉ dùng new_col)
  - ALTER TABLE drop old_col
```

**Rules**:
- Không ALTER table với LOCK (Postgres: `CREATE INDEX CONCURRENTLY`, `ALTER TABLE ... SET NOT NULL` với `CHECK constraint` trước).
- Backfill theo batch nhỏ (1000 row/batch, sleep 100ms giữa các batch) để không spike load.
- Always có rollback plan.

### 5.8 Backup & Restore

- **Logical backup** (pg_dump): export SQL, slow nhưng cross-version.
- **Physical backup** (pg_basebackup, file snapshot): fast restore, same version.
- **PITR (Point-in-time recovery)**: backup full + WAL archive → restore tới timestamp bất kỳ.
- **Test restore** định kỳ — nhiều công ty backup nhưng KHÔNG bao giờ test → đến khi cần thì fail.

---

## 6. Caching Strategies

### 6.1 Cache Patterns — Chi tiết với code

**Analogy**: Tủ lạnh nhà bạn = cache, siêu thị = DB. Lấy đồ ăn nhanh từ tủ lạnh, hết thì ra siêu thị mua + nhét vào tủ.

#### Cache-aside (Lazy Loading) — Phổ biến nhất
```python
def get_user(user_id):
    user = redis.get(f"user:{user_id}")
    if user:
        return user                          # HIT
    user = db.query("SELECT * FROM users WHERE id = ?", user_id)  # MISS
    redis.set(f"user:{user_id}", user, ex=3600)
    return user

def update_user(user_id, data):
    db.update(...)
    redis.delete(f"user:{user_id}")          # Invalidate
```
**Ưu**: đơn giản, cache chỉ chứa data đang dùng. **Nhược**: lần đầu chậm (cold cache).

#### Write-through
```python
def update_user(user_id, data):
    db.update(...)
    redis.set(f"user:{user_id}", data, ex=3600)  # Update cùng lúc
```
**Ưu**: cache luôn fresh. **Nhược**: write chậm (chờ cả 2), write data có thể không bao giờ read.

#### Write-behind (Write-back)
```python
def update_user(user_id, data):
    redis.set(f"user:{user_id}", data)
    redis.lpush("dirty_queue", f"user:{user_id}")
# Background worker flush dirty_queue → DB
```
**Ưu**: write rất nhanh. **Nhược**: nếu Redis chết → mất data. Risky cho fintech.

#### Refresh-ahead
- Background job refresh hot key TRƯỚC khi expire.
- Tránh cold miss latency.

### 6.2 Write Order Problem — DB vs Cache

**Vấn đề kinh điển**:
```
T1: write DB (balance=200)
T2: write cache (balance=200)

vs

T1: write cache (balance=200)
T2: write DB (balance=200)
```

#### Race condition phổ biến
```
Thread A: write DB balance=200
Thread B: write DB balance=300
Thread B: write cache balance=300
Thread A: write cache balance=200   ← BUG! Cache thấy 200 nhưng DB là 300
```

#### Pattern an toàn — Cache Delete (chứ không phải Update)
```python
def update(user_id, data):
    db.update(...)
    redis.delete(f"user:{user_id}")  # Delete, không update
# Read tiếp theo sẽ MISS → fetch DB → set cache
```

#### Vẫn còn race
```
Thread A read (cache miss) → query DB → old_value
Thread B update DB + delete cache
Thread A set cache → old_value  ← STALE!
```

#### Giải pháp triệt để: **Cache-Aside với Distributed Lock + Double Delete**
```python
def update(user_id, data):
    redis.delete(f"user:{user_id}")        # Delete 1
    db.update(...)
    sleep(50ms)                             # Đợi inflight read
    redis.delete(f"user:{user_id}")        # Delete 2 (lazy)
```

Hoặc dùng **Cache Invalidation từ CDC**:
- Debezium đọc binlog/WAL → invalidate cache atomically.

### 6.3 Cache Problems — Chi tiết & Giải pháp

#### Cache Stampede / Thundering Herd
**Scenario**: Key hot expire lúc 12:00:00. 1000 request cùng MISS → 1000 query DB → DB sập.

**Giải pháp**:

1. **Single-flight (mutex on miss)**:
```python
def get(key):
    val = redis.get(key)
    if val: return val
    
    lock = redis.set(f"lock:{key}", "1", nx=True, ex=10)
    if lock:
        try:
            val = db.query(...)
            redis.set(key, val, ex=3600)
            return val
        finally:
            redis.delete(f"lock:{key}")
    else:
        sleep(50ms)
        return redis.get(key)  # Người khác đã set
```

2. **Probabilistic Early Expiration**:
```python
def get(key):
    val, ttl_left = redis.get_with_ttl(key)
    if val and ttl_left > random_jitter():
        return val  # Vẫn còn nhiều thời gian → dùng cache
    # Gần expire → refresh trước
    return refresh(key)
```

3. **Stale-while-revalidate**:
- Trả cache cũ ngay (best-effort), kick async job refresh.
- Phù hợp cho data không critical.

#### Cache Penetration (data không tồn tại)
**Scenario**: Hacker query `user_id = -1, -2, -3,...` → mọi request MISS → đè DB.

**Giải pháp**:
1. **Cache null result**:
```python
val = redis.get(key)
if val == "NULL_MARKER": return None
if val: return val
val = db.query(...)
redis.set(key, val or "NULL_MARKER", ex=60)  # TTL ngắn cho null
```

2. **Bloom filter**:
- Check trước khi query DB: "key có thể tồn tại không?".
- False positive OK (vẫn query DB), false negative không (chắc chắn không có).

#### Cache Avalanche (mass expire)
**Scenario**: Sau deploy/restart, cache rỗng → mọi request đè DB. Hoặc nhiều key expire cùng giây.

**Giải pháp**:
1. **TTL jitter**: `ex = 3600 + random(0, 600)`.
2. **Cache warming**: trước khi deploy, prefetch hot data.
3. **Multi-tier cache**: Local (Caffeine, in-process) + Redis. Khi Redis chết, local còn.

#### Hot Key (1 key quá nóng)
**Scenario**: Celeb post viral → key `post:123` nhận 100k req/s → 1 Redis shard chết.

**Giải pháp**:
1. **Multi-tier**: local cache TTL 1s. Giảm 1000x request đến Redis.
2. **Read replica**: Redis có read-only replica, scale reader.
3. **Key sharding**: `post:123:r1`, `post:123:r2`,... — read random suffix, write tất cả.
4. **Move to CDN**: nếu là static content.

### 6.4 Redis — Chi tiết

#### Data Structures — Use cases fintech
| Type | Use case |
|---|---|
| String | Simple cache, counter (INCR) |
| Hash | Object cache (user profile) |
| List | Queue, recent items |
| Set | Tags, unique visitor |
| Sorted Set | Leaderboard, time-based events, sliding window rate limit |
| Stream | Event log, Kafka-lite |
| HyperLogLog | Approximate count (1% error, 12KB) |
| Bitmap | User activity flag (1 bit/user/day) |
| Geo | Location (driver, store) |

#### Persistence — RDB vs AOF
- **RDB**: snapshot định kỳ. Fast restart, có thể mất data giữa 2 snapshot.
- **AOF**: append log mọi command. Restart chậm nhưng ít mất data.
- **Hybrid** (RDB-AOF, Redis 4+): khuyến nghị.
- **fsync policy**: 
  - `always`: mỗi command fsync — chậm, an toàn.
  - `everysec` (default): mỗi giây — balance.
  - `no`: OS quyết — nhanh, có thể mất nhiều.

#### Cluster — Hashing
- 16384 hash slots, distributed across master nodes.
- `CRC16(key) % 16384 = slot`.
- Cluster aware client redirect khi MOVED/ASK.
- **Hash tag**: `{user:123}.profile`, `{user:123}.orders` → cùng slot → MULTI/transaction được.

#### Eviction Policy
| Policy | Behavior |
|---|---|
| `noeviction` | Reject write khi đầy (default) |
| `allkeys-lru` | Evict LRU bất kỳ |
| `volatile-lru` | LRU trong key có TTL |
| `allkeys-lfu` | LFU (frequency-based, Redis 4+) |
| `volatile-ttl` | Evict key gần expire trước |

Cho cache → `allkeys-lru` hoặc `allkeys-lfu`.
Cho session store → `noeviction` (không được mất).

#### Pipeline vs Transaction
```python
# Pipeline (batch network, không atomic)
pipe = redis.pipeline()
pipe.set("a", 1)
pipe.set("b", 2)
pipe.execute()

# Transaction (MULTI/EXEC, atomic)
pipe = redis.pipeline(transaction=True)
pipe.set("a", 1)
pipe.set("b", 2)
pipe.execute()  # Atomic, nhưng không rollback nếu 1 command fail
```

#### Pub/Sub vs Streams
| | Pub/Sub | Streams |
|---|---|---|
| Persist | Không | Có |
| Replay | Không | Có |
| Consumer group | Không | Có |
| Multiple subscriber | Có (fanout) | Có (group: load balance, multi-group: fanout) |
| Use case | Real-time notif | Event log, Kafka-lite |

### 6.5 Cache Consistency — Khi nào không cache

**KHÔNG cache** khi:
- Data thay đổi quá thường xuyên (TTL = vài giây → cache vô nghĩa).
- Strong consistency bắt buộc (vd balance trong checkout).
- Privacy / per-user data nhỏ (overhead cache > benefit).

**Cache** khi:
- Read >> write (10:1 trở lên).
- Latency-sensitive.
- Data không đổi thường xuyên.

---

## 7. Distributed Transactions & Saga

### 7.1 Vấn đề cơ bản

**Analogy**: Bạn muốn đổi căn hộ. Cần: bán nhà cũ (Service A) + mua nhà mới (Service B) + đăng ký hộ khẩu (Service C). Nếu B fail (không mua được nhà) → phải undo A (mua lại nhà cũ?) → phức tạp!

Trong monolith dùng ACID transaction là xong. Trong microservice — **không thể**.

### 7.2 Two-Phase Commit (2PC) — Cổ điển

```
Coordinator                Participants (A, B, C)
    │                              │
    │── prepare? ─────────────────→│
    │←─── ready/abort ─────────────│
    │                              │
    │── commit/abort ─────────────→│
    │←─── ack ─────────────────────│
```

**Pseudocode**:
```python
# Phase 1: Prepare
def prepare_all():
    for participant in participants:
        result = participant.prepare()
        if result == "abort":
            for p in participants:
                p.abort()
            return ABORT
    return OK

# Phase 2: Commit
def commit_all():
    for participant in participants:
        participant.commit()
```

**Vấn đề chí tử**:
1. **Coordinator crash sau prepare**: participant đã lock resource, chờ commit vĩnh viễn.
2. **Synchronous**: tất cả participant phải online + lock cùng lúc → latency cao.
3. **Không scale**: vài service OK, vài chục service → throughput < 10/s.
4. **Blocking**: lock resource trong suốt quá trình.

**Khi nào dùng**: legacy DB với XA transaction. Hầu hết microservice TRÁNH 2PC.

### 7.3 Saga Pattern — Khuyến nghị

**Ý tưởng**: Thay vì 1 transaction phân tán, chia thành chuỗi **local transaction** + **compensating action** cho mỗi bước.

#### Choreography — Event-driven
```
Order Service:
  - Create order (status=PENDING)
  - Publish "OrderCreated"

Payment Service: subscribe "OrderCreated"
  - Charge card
  - Publish "PaymentCompleted" (or "PaymentFailed")

Inventory Service: subscribe "PaymentCompleted"
  - Reserve stock
  - Publish "InventoryReserved" (or "InventoryFailed")

Shipping Service: subscribe "InventoryReserved"
  - Create shipment
  - Publish "ShipmentCreated"

Order Service: subscribe "ShipmentCreated"
  - Update order status = CONFIRMED

# Compensation flow (vd PaymentFailed):
Order Service: subscribe "PaymentFailed"
  - Update order status = CANCELLED
```

**Ưu**: Loose coupling, dễ thêm service mới.
**Nhược**: Khó track flow (debug nhìn 5 service), risk dependency cycle, "spaghetti event".

#### Orchestration — Central coordinator
```python
class OrderSaga:
    def execute(self, order_id):
        try:
            payment_id = payment_service.charge(order_id)
            try:
                reservation_id = inventory_service.reserve(order_id)
                try:
                    shipment_id = shipping_service.create(order_id)
                    order_service.confirm(order_id)
                except:
                    inventory_service.release(reservation_id)  # Compensate
                    raise
            except:
                payment_service.refund(payment_id)  # Compensate
                raise
        except:
            order_service.cancel(order_id)
```

Thực tế dùng framework: **Temporal**, **Camunda**, **AWS Step Functions**, **Cadence**.

#### Saga với Temporal — Code mẫu thực tế
```python
@workflow.defn
class TransferMoneyWorkflow:
    @workflow.run
    async def run(self, request: TransferRequest):
        # Step 1: Debit
        await workflow.execute_activity(
            debit_account, request.from_account, request.amount,
            start_to_close_timeout=timedelta(seconds=30),
            retry_policy=RetryPolicy(maximum_attempts=3)
        )
        
        try:
            # Step 2: Credit
            await workflow.execute_activity(
                credit_account, request.to_account, request.amount,
                start_to_close_timeout=timedelta(seconds=30)
            )
        except ActivityError:
            # Compensate
            await workflow.execute_activity(
                refund_account, request.from_account, request.amount
            )
            raise

        # Step 3: Notify
        await workflow.execute_activity(
            notify_user, request.from_account, "Transfer completed"
        )
```

Temporal tự handle:
- State persistence (workflow có thể chạy nhiều ngày).
- Retry với backoff.
- Compensation tracking.
- Visualization.

#### So sánh
| | Choreography | Orchestration |
|---|---|---|
| Coupling | Loose | Tight to orchestrator |
| Debug | Khó | Dễ |
| Add new service | Dễ | Phải update orchestrator |
| SPOF | Không (event bus) | Orchestrator |
| Workflow visibility | Không centralized | Có |
| Phù hợp | 2-3 service, simple | 4+ service, complex |

### 7.4 TCC (Try-Confirm-Cancel)

**Ý tưởng**: Reserve trước, commit sau. Mỗi service expose 3 API.

**Ví dụ chuyển tiền**:
```
Try phase:
  - Account A: TRY debit → reserve $100 (balance: 1000 → available 900, reserved 100)
  - Account B: TRY credit → reserve incoming $100

Confirm phase (cả 2 try success):
  - Account A: CONFIRM → balance: 1000 - 100 = 900, reserved 0
  - Account B: CONFIRM → balance += 100

Cancel phase (có 1 try fail):
  - Account A: CANCEL → restore reserved
  - Account B: CANCEL → drop reservation
```

**So với Saga**:
- TCC: lock resource (reserve) trong try phase → ngắn term.
- Saga: không lock, chỉ compensate sau.

**TCC use case**: Inventory reservation, seat booking, payment hold.

**Pitfalls**:
- **Empty Confirm/Cancel** (idempotency edge case): Try chưa run nhưng Confirm/Cancel được gọi → phải handle.
- **Hanging**: Try thành công nhưng Confirm/Cancel chưa được gọi → cần timeout + auto-cancel.

### 7.5 Saga Pitfalls & Best Practices

#### Compensating Action không phải lúc nào "undo" được
**Vấn đề**: 
- Đã gửi email "đơn hàng confirmed" → không thể "unsend".
- Đã in vé máy bay vật lý.

**Giải pháp**:
- **Forward recovery**: gửi compensating event ("đơn hàng đã hủy") thay vì rollback.
- **Pivot transaction**: bước cuối cùng có thể fail → đặt nó cuối để limit damage.

#### Semantic Lock
- Đánh dấu resource đang trong saga (state=PENDING).
- Service khác query thấy PENDING → biết là tạm.
- Khi saga complete → state=CONFIRMED hoặc rollback.

#### Idempotent Saga Steps
- Mỗi step phải idempotent vì có thể retry.
- Compensating action cũng phải idempotent.

#### Saga Patterns chi tiết
| Pattern | Use case |
|---|---|
| Compensatable transaction | Có thể rollback semantic |
| Pivot transaction | Bước go/no-go — sau bước này không rollback |
| Retriable transaction | Idempotent, có thể retry |

**Quy tắc**: Compensatable trước, Pivot ở giữa, Retriable cuối.

### 7.6 Eventual Consistency với Outbox + Idempotent Consumer

**Pattern phổ biến nhất** trong microservice fintech:

```
[Service A] 
  ├─ DB transaction:
  │    UPDATE account SET balance -= 100
  │    INSERT INTO outbox(event='TransferDebited', ...)
  └─ Outbox publisher → Kafka

[Service B]
  ├─ Consumer Kafka
  ├─ Check inbox dedup (xem 4.7)
  ├─ DB transaction:
  │    INSERT INTO inbox(message_id, ...)
  │    UPDATE account SET balance += 100
  │    INSERT INTO outbox(event='TransferCredited', ...)
  └─ Outbox publisher → Kafka
```

**Đảm bảo**:
- At-least-once delivery + inbox dedup = effectively exactly-once.
- Mỗi service strong consistency local.
- Eventual consistency global (vài giây - vài phút).

### 7.7 Khi nào KHÔNG dùng distributed transaction

**Câu hỏi tiên quyết**: "Có cần distributed transaction thật không?"

Thường có thể tránh bằng:
1. **Service boundary lại**: gom 2 service thành 1 nếu data quá liên quan.
2. **Eventual consistency với compensation**: chấp nhận trễ.
3. **Workflow async**: user không cần kết quả immediate.

**Câu trả lời senior**: "Distributed transaction là code smell — thường là service boundary sai." Nếu thực sự cần → Saga + Outbox + Idempotent.

---

## 8. Resilience Patterns

### 8.1 Circuit Breaker — Chi tiết

**Analogy**: Cầu dao điện. Bình thường ON. Khi short circuit → tự ngắt (OFF) để bảo vệ. Sau 1 lúc thử ON lại — nếu vẫn lỗi thì OFF tiếp.

#### State Machine
```
       fail rate > threshold
CLOSED ─────────────────────→ OPEN
   ↑                            │
   │  success                   │ after timeout
   │                            ↓
   └────────── HALF-OPEN ────────
              (cho phép limited request thử)
```

#### Config thực tế
```python
@circuit_breaker(
    failure_threshold=50,        # 50% error rate
    minimum_calls=20,             # Cần ít nhất 20 call để tính
    sliding_window=60,            # Window 60s
    open_timeout=30,              # OPEN trong 30s
    half_open_max_calls=5         # HALF-OPEN cho 5 call thử
)
def call_payment_gateway(req):
    return http.post("https://gateway/pay", req)
```

#### Khi circuit OPEN — Fallback
```python
def get_recommendations(user_id):
    try:
        return recommend_service.get(user_id)
    except CircuitBreakerOpen:
        return CACHED_DEFAULTS  # Hoặc empty list
```

#### Pitfalls
- **Threshold quá thấp** → flap (open/close liên tục).
- **Window quá dài** → phản ứng chậm.
- **KHÔNG có fallback** → vẫn fail từ phía user góc.
- **Per-instance vs distributed**: thường per-instance đủ; distributed circuit breaker (Hystrix dashboard) hiếm cần.

### 8.2 Retry with Backoff — Code chi tiết

#### Exponential Backoff with Jitter
```python
def retry_with_backoff(func, max_attempts=5, base_delay=0.1, max_delay=10):
    for attempt in range(max_attempts):
        try:
            return func()
        except RetryableError as e:
            if attempt == max_attempts - 1:
                raise
            
            # Exponential + jitter
            delay = min(base_delay * (2 ** attempt), max_delay)
            jittered = random.uniform(0, delay)  # Full jitter (AWS recommend)
            
            time.sleep(jittered)
    raise MaxRetriesExceeded()
```

**Jitter variants** (Marc Brooker AWS):
- **No jitter**: `delay = base * 2^n` — synchronized retry storm.
- **Equal jitter**: `delay/2 + random(0, delay/2)`.
- **Full jitter** (recommended): `random(0, delay)`.
- **Decorrelated jitter**: `random(base, prev*3)` — dùng cho heavily contended.

#### Retry Budget — Tránh retry storm
```
Server overload → request fail → client retry → tăng load → càng overload
```

**Adaptive retry**:
- Token bucket cho retry: mỗi success +1 token, retry tốn 5 token.
- Khi token cạn → KHÔNG retry, fail fast.

```python
class RetryBudget:
    def __init__(self, capacity=100, refill_rate=0.1):
        self.tokens = capacity
        self.capacity = capacity
        self.refill_rate = refill_rate
    
    def try_retry(self):
        self.refill()
        if self.tokens >= 5:
            self.tokens -= 5
            return True
        return False
    
    def on_success(self):
        self.tokens = min(self.capacity, self.tokens + 1)
```

#### Idempotency requirement
- **CHỈ retry** safe (GET, PUT, DELETE) hoặc có idempotency key (POST với key).
- Retry POST không có idempotency = nguy hiểm.

### 8.3 Timeout — Cấu hình chi tiết

**Quy tắc vàng**: Mọi external call PHẢI có timeout. KHÔNG có default infinite.

#### Cascading Timeout
```
Client (10s) → API Gateway (8s) → Service A (5s) → Service B (3s) → DB (1s)
```
- Mỗi level timeout < level trước → khi callee timeout, caller vẫn có thời gian retry/fallback.
- Nếu Service B = 10s và Service A = 5s → A timeout trước → B vẫn chạy → wasted work.

#### Total Request Timeout (Deadline propagation)
```python
# gRPC pattern
def call_chain(deadline):
    remaining = deadline - now()
    if remaining < 0:
        raise DeadlineExceeded
    return service.call(timeout=remaining, deadline=deadline)
```

Tránh: A call B (5s) → B retry 3 lần (3 × 5s = 15s) → vượt request budget.

### 8.4 Bulkhead — Cô lập

**Analogy**: Tàu thủy chia thành nhiều khoang kín. 1 khoang thủng không làm chìm cả tàu.

#### Thread pool bulkhead
```python
# BAD: 1 pool cho mọi downstream
common_pool = ThreadPool(100)

# GOOD: Pool riêng theo downstream
payment_pool = ThreadPool(30)
inventory_pool = ThreadPool(30)
notification_pool = ThreadPool(20)
```

Khi payment chậm → chỉ 30 thread bị block, các service khác vẫn chạy.

#### Connection pool bulkhead
- Postgres pool riêng cho critical query vs analytics query.
- Redis pool riêng cho cache vs rate limit.

#### Tenant bulkhead
- SaaS multi-tenant: rate limit per tenant để 1 tenant abuse không làm chết tenant khác.

### 8.5 Fallback / Graceful Degradation

**Hierarchy of fallbacks** (theo thứ tự thử):
1. **Cached value**: Redis có dữ liệu cũ.
2. **Default value**: Empty list, "Coming soon".
3. **Static fallback**: HTML static "Service temporarily unavailable".
4. **Reject with helpful error**: HTTP 503 với retry-after.

#### Ví dụ trang chủ banking app
- Balance (CRITICAL): KHÔNG fallback, hiển thị lỗi.
- Recent transactions (IMPORTANT): cached, hiển thị "as of 5 phút trước".
- Recommended products (NICE TO HAVE): fallback empty, không hiển thị.
- Promotional banner (NICE TO HAVE): fallback default banner.

### 8.6 Load Shedding & Adaptive Concurrency

**Khi system overload**:
- Reject low-priority request (vd anonymous user) trước.
- Vẫn serve VIP/critical user.

#### Pattern Priority Queue
```python
priorities = {
    'critical': PriorityQueue(),  # Auth, payment
    'normal': PriorityQueue(),    # Browse
    'background': PriorityQueue() # Analytics
}

def select_request():
    for pri in ['critical', 'normal', 'background']:
        if not priorities[pri].empty():
            return priorities[pri].get()
```

#### Adaptive Concurrency (Netflix concurrency-limits)
- Đo latency P99 → khi tăng → có dấu hiệu overload → giảm concurrency limit.
- Khi latency ổn → tăng dần concurrency.

### 8.7 Health Check — Đúng cách

#### Liveness vs Readiness
```python
# Liveness: Process còn sống không?
@app.get("/health/live")
def liveness():
    return {"status": "ok"}  # Chỉ kiểm tra process

# Readiness: Process sẵn sàng nhận traffic không?
@app.get("/health/ready")
def readiness():
    if not db.is_connected():
        return {"status": "not ready", "reason": "db"}, 503
    if not redis.is_connected():
        return {"status": "not ready", "reason": "redis"}, 503
    return {"status": "ok"}
```

#### Deep Health Check — Cẩn thận
**BAD**:
```python
@app.get("/health/ready")
def ready():
    db.query("SELECT 1")
    redis.ping()
    payment_service.health()  # ← downstream check
    notification_service.health()
    return ok
```
Nếu downstream chết → service tự mark unhealthy → bị remove khỏi LB → cascading failure (service không trace request được).

**GOOD**: Chỉ check trực tiếp dependency, không transitive.

#### Startup Probe (K8s)
- Tách biệt liveness khi container đang khởi tạo (vd cache warm up 60s).
- Nếu không có → liveness fail trong lúc startup → bị restart liên tục.

### 8.8 Chaos Engineering

**Pattern Netflix Simian Army**:
- **Chaos Monkey**: random kill instance.
- **Latency Monkey**: inject latency.
- **Chaos Gorilla**: kill entire AZ.

**Bắt đầu với fault injection**:
- HTTP middleware random 1% return 503.
- Network: tc/iptables drop 5% packet.
- Tools: Chaos Mesh, Gremlin, Litmus.

**Quy tắc**: Bắt đầu ở staging, có rollback button, schedule giờ ít traffic.

### 8.9 Observability cho Resilience

**Golden Signals** (SRE):
- **Latency**: P50, P99, P99.9.
- **Traffic**: requests/sec.
- **Errors**: error rate %.
- **Saturation**: CPU, memory, queue depth.

**RED method** (request-focused):
- **R**ate
- **E**rrors
- **D**uration

**USE method** (resource-focused):
- **U**tilization
- **S**aturation
- **E**rrors

---

## 9. Fintech-Specific Patterns

### 9.1 Money Handling — Chi tiết

**Tại sao KHÔNG dùng float**:
```python
>>> 0.1 + 0.2
0.30000000000000004   # ← BUG!

>>> 0.1 + 0.2 == 0.3
False
```
Float dùng binary base → không biểu diễn chính xác 0.1, 0.2.

#### Cách lưu money đúng

**Option 1: Integer minor unit (recommended)**
```python
# Lưu cent (USD), kobo (NGN), xu (VND)
balance = 12345  # = $123.45
amount_to_transfer = 5000  # = $50.00

# Hiển thị
display = f"${balance / 100:.2f}"
```
**Ưu**: Không bao giờ sai precision. Add/subtract đơn giản.
**Nhược**: Multiply/divide phức tạp (vd interest rate).

**Option 2: Decimal type**
```python
from decimal import Decimal, ROUND_HALF_EVEN

balance = Decimal("123.45")
rate = Decimal("0.05")
interest = (balance * rate).quantize(Decimal("0.01"), rounding=ROUND_HALF_EVEN)
```

```java
// Java
BigDecimal balance = new BigDecimal("123.45");
BigDecimal rate = new BigDecimal("0.05");
BigDecimal interest = balance.multiply(rate).setScale(2, RoundingMode.HALF_EVEN);
```

#### Rounding Modes
- **HALF_UP**: 1.5 → 2, 2.5 → 3 (gây bias lên).
- **HALF_EVEN (Banker's)**: 1.5 → 2, 2.5 → 2 (không bias). **Standard cho fintech**.
- **HALF_DOWN**: 1.5 → 1, 2.5 → 2.
- **DOWN (truncate)**: 1.9 → 1.

#### Currency
```sql
CREATE TABLE accounts (
    id BIGINT PRIMARY KEY,
    balance_minor BIGINT NOT NULL,  -- minor unit
    currency_code CHAR(3) NOT NULL  -- ISO 4217: USD, EUR, VND
);
```

**Quy tắc**: KHÔNG cộng/trừ amount khác currency mà không convert.

#### Currency Conversion
- Lưu **rate** + **timestamp** + **source** với mỗi conversion.
- Spread: rate buy vs rate sell khác nhau → lưu cả 2 hoặc rate + spread.
- **Rounding**: convert → round theo currency đích (USD scale 2, JPY scale 0, BHD scale 3).

### 9.2 Double-Entry Bookkeeping — Chi tiết với schema

**Concept core**: Mọi giao dịch là cặp **debit + credit** balance nhau. **Tổng debit = Tổng credit luôn luôn**.

**Analogy non-tech**: Bạn rút $100 từ ví (giảm $100) để gửi vào tiết kiệm ($100). Tổng tài sản KHÔNG đổi — chỉ chuyển vị trí. 2 entry phải khớp.

#### Schema chuẩn

```sql
-- Account: container of balance
CREATE TABLE accounts (
    id BIGSERIAL PRIMARY KEY,
    owner_id BIGINT,
    type VARCHAR(20),         -- 'USER_WALLET', 'CASH_RESERVE', 'FEE_INCOME', 'INTERCHANGE'
    currency CHAR(3),
    -- balance là DERIVED, không lưu ở đây (compute từ entries)
    -- Hoặc lưu cached + reconcile định kỳ
    created_at TIMESTAMP DEFAULT NOW()
);

-- Journal: 1 business transaction = 1 row
CREATE TABLE journals (
    id UUID PRIMARY KEY,
    external_ref VARCHAR(64),   -- idempotency key
    description TEXT,
    metadata JSONB,
    created_at TIMESTAMP DEFAULT NOW(),
    UNIQUE(external_ref)
);

-- Entries: 1 journal = N entries (≥ 2)
CREATE TABLE entries (
    id BIGSERIAL PRIMARY KEY,
    journal_id UUID NOT NULL REFERENCES journals(id),
    account_id BIGINT NOT NULL REFERENCES accounts(id),
    direction CHAR(1) NOT NULL CHECK (direction IN ('D', 'C')),  -- Debit/Credit
    amount BIGINT NOT NULL CHECK (amount > 0),  -- minor unit
    currency CHAR(3) NOT NULL,
    created_at TIMESTAMP DEFAULT NOW()
);
CREATE INDEX idx_entries_account ON entries(account_id);
CREATE INDEX idx_entries_journal ON entries(journal_id);

-- Balance: cached/materialized
CREATE TABLE account_balances (
    account_id BIGINT PRIMARY KEY REFERENCES accounts(id),
    balance BIGINT NOT NULL DEFAULT 0,
    version BIGINT NOT NULL DEFAULT 0
);
```

#### Ví dụ — Chuyển tiền A → B $50

```sql
BEGIN;

-- 1. Tạo journal (1 business event)
INSERT INTO journals(id, external_ref, description) 
VALUES ('jnl-001', 'transfer-abc-123', 'Transfer A to B');

-- 2. Tạo 2 entries (cân bằng)
INSERT INTO entries(journal_id, account_id, direction, amount, currency) VALUES
('jnl-001', <A_id>, 'D', 5000, 'USD'),   -- Debit A (giảm)
('jnl-001', <B_id>, 'C', 5000, 'USD');   -- Credit B (tăng)

-- 3. Update balance cache (atomic)
UPDATE account_balances 
SET balance = balance - 5000, version = version + 1 
WHERE account_id = <A_id> AND balance >= 5000;
-- Check affected_rows = 1, else ROLLBACK (insufficient balance)

UPDATE account_balances 
SET balance = balance + 5000, version = version + 1 
WHERE account_id = <B_id>;

COMMIT;
```

**Lưu ý**:
- Account `D` direction (Debit) tăng/giảm balance tùy account type (Asset/Liability). Convention chuẩn:
  - **Asset/Expense accounts**: Debit ↑, Credit ↓
  - **Liability/Equity/Revenue**: Debit ↓, Credit ↑
- Trong fintech app đơn giản: USER_WALLET là **Liability** của hệ thống → Credit user → balance tăng.

#### Ví dụ phức tạp — Charge $100 + fee $2.5

```
Journal: "Payment $100 with fee"
  Entry 1: Debit USER_WALLET (A)        $102.50  (A mất 102.50)
  Entry 2: Credit MERCHANT_WALLET (B)   $100.00  (B nhận 100)
  Entry 3: Credit FEE_INCOME            $2.50    (system thu 2.50)

Tổng D = 102.50 = Tổng C = 100.00 + 2.50 ✓
```

#### Lợi ích Double-Entry
1. **Self-balancing**: nếu tổng D ≠ tổng C → biết có lỗi.
2. **Audit trail**: mỗi entry trace ra journal → business reason.
3. **Reconciliation**: SUM(D) - SUM(C) = 0 cho cả hệ thống.
4. **Compliance**: standard kế toán toàn cầu → audit được.
5. **Reverse**: tạo journal ngược với entry đảo chiều — KHÔNG bao giờ DELETE.

#### Balance Calculation
**Option 1: Derived** (slow, accurate):
```sql
SELECT 
  SUM(CASE WHEN direction = 'C' THEN amount ELSE -amount END)
FROM entries 
WHERE account_id = ?;
```

**Option 2: Cached** (fast, cần reconcile):
- `account_balances` table như schema trên.
- Cron job hàng đêm: recompute từ entries, alert nếu khác cached.

**Option 3: Hybrid**:
- Cached balance + checkpoint hàng ngày.
- Real-time = cached.
- Historical = `checkpoint + entries từ checkpoint`.

### 9.3 Idempotency Key cho Payment — Flow đầy đủ

#### API Contract
```
POST /api/v1/transfers
Headers:
  Idempotency-Key: client-generated-uuid-v4
  Authorization: Bearer ...
Body:
  { "from": "acc_A", "to": "acc_B", "amount": 5000, "currency": "USD" }
```

#### Server Flow
```python
def transfer(req, idempotency_key):
    request_hash = sha256(canonical_json(req.body))
    
    with db.transaction():
        # Step 1: Atomic INSERT idempotency record
        try:
            db.execute("""
                INSERT INTO idempotency (key, request_hash, status, expires_at)
                VALUES (?, ?, 'IN_PROGRESS', NOW() + INTERVAL '24 hours')
            """, idempotency_key, request_hash)
        except UniqueViolation:
            # Key đã tồn tại → check
            record = db.fetch("SELECT * FROM idempotency WHERE key = ?", idempotency_key)
            
            if record.request_hash != request_hash:
                return 422, "Idempotency key reused with different body"
            
            if record.status == 'COMPLETED':
                return record.response_status, record.response_body  # Replay
            
            if record.status == 'IN_PROGRESS':
                return 409, "Request still processing, retry later"
        
        # Step 2: Business logic
        try:
            result = process_transfer(req)
            
            # Step 3: Save response
            db.execute("""
                UPDATE idempotency 
                SET status='COMPLETED', response_status=?, response_body=?
                WHERE key=?
            """, 200, result, idempotency_key)
            
            return 200, result
        
        except Exception as e:
            # Save failed response (idempotent fail)
            db.execute("""
                UPDATE idempotency 
                SET status='COMPLETED', response_status=?, response_body=?
                WHERE key=?
            """, 500, str(e), idempotency_key)
            raise
```

#### Edge cases
1. **Client retry trong khi server đang process**: return 409, client wait.
2. **Server crash sau khi INSERT idempotency nhưng trước commit business**: idempotency row tồn tại với `IN_PROGRESS` cũ → cần TTL hoặc orphan cleanup.
3. **Client gửi cùng key cho 2 request khác nhau** (bug client): hash khác → reject 422.

#### Idempotency vs Deduplication
- **Idempotency**: làm sao chắc chắn request lặp lại = không side effect mới.
- **Deduplication**: phát hiện duplicate event ở consumer (vd Kafka at-least-once).

Cả 2 đều cần unique identifier + storage.

### 9.4 Reconciliation — Chi tiết

**Vấn đề**: Internal ledger vs External truth (bank statement, payment gateway report) có thể lệch:
- Network failure → internal book transaction nhưng external chưa.
- External book transaction nhưng webhook fail → internal miss.
- Timing: end-of-day cutoff khác nhau giữa các hệ thống.

#### Reconciliation Process
```
1. Pull external report (csv/api) — vd Visa T+1 file.
2. Pull internal ledger trong cùng window.
3. Match theo: transaction_id, amount, currency, timestamp.
4. Phân loại:
   - MATCH: cả 2 có, khớp số → OK
   - MISSING_INTERNAL: external có, internal không → action: book missing
   - MISSING_EXTERNAL: internal có, external không → action: investigate (có thể delay)
   - AMOUNT_MISMATCH: cả 2 có, khác số → action: investigate
5. Generate report.
6. Auto-resolve theo rules cho cases simple.
7. Human review cho exception.
```

#### Schema
```sql
CREATE TABLE reconciliation_runs (
    id UUID PRIMARY KEY,
    run_date DATE,
    source VARCHAR(50),  -- 'VISA', 'STRIPE', 'PAYPAL'
    status VARCHAR(20),  -- 'IN_PROGRESS', 'COMPLETED', 'FAILED'
    matched_count INT,
    unmatched_count INT
);

CREATE TABLE reconciliation_exceptions (
    id UUID PRIMARY KEY,
    run_id UUID,
    type VARCHAR(30),  -- 'MISSING_INTERNAL', 'MISSING_EXTERNAL', 'MISMATCH'
    external_ref VARCHAR(100),
    internal_ref VARCHAR(100),
    external_amount BIGINT,
    internal_amount BIGINT,
    resolved BOOLEAN DEFAULT FALSE,
    resolution_notes TEXT
);
```

### 9.5 Audit Log — Compliance grade

**Yêu cầu**:
- Immutable (không sửa, không xóa).
- Tamper-evident (phát hiện nếu bị thay đổi).
- Comprehensive (mọi action quan trọng).
- Searchable.
- Retention theo regulation (5-10 năm cho fintech).

#### Schema
```sql
CREATE TABLE audit_log (
    id BIGSERIAL PRIMARY KEY,
    timestamp TIMESTAMP NOT NULL DEFAULT NOW(),
    actor_type VARCHAR(20),    -- 'USER', 'SYSTEM', 'ADMIN'
    actor_id VARCHAR(64),
    action VARCHAR(50),         -- 'LOGIN', 'TRANSFER', 'CHANGE_PASSWORD'
    resource_type VARCHAR(50),
    resource_id VARCHAR(64),
    before JSONB,
    after JSONB,
    ip_address INET,
    user_agent TEXT,
    request_id VARCHAR(64),     -- correlation
    metadata JSONB,
    hash VARCHAR(64)            -- hash(prev_hash + this_row) → tamper-evident chain
);
```

#### Tamper-evident chain
```python
def insert_audit(row):
    prev = db.fetch("SELECT hash FROM audit_log ORDER BY id DESC LIMIT 1")
    row.hash = sha256(prev.hash + canonical(row))
    db.insert("audit_log", row)
```

#### Storage
- Primary DB: searchable.
- Secondary: S3 with **Object Lock (WORM)** + Glacier cho retention dài.
- Kafka topic compacted: backup + stream to data warehouse.

### 9.6 PCI DSS Basics — Phải biết

**PCI DSS** = Payment Card Industry Data Security Standard. Áp dụng cho bất kỳ ai store/process/transmit credit card data.

#### Cardholder Data
- **PAN** (Primary Account Number): 16-digit card number → SENSITIVE.
- **Cardholder name**: sensitive (cùng với PAN).
- **Expiration date**: sensitive (cùng với PAN).
- **Service code**: sensitive.

#### Sensitive Authentication Data — KHÔNG BAO GIỜ STORE
- **CVV/CVV2** (3-digit on back).
- **Track data** (magnetic stripe).
- **PIN** / PIN block.

(Có thể tạm thời trong memory để authorize, nhưng KHÔNG persist).

#### 12 Requirements (overview)
1. Firewall config.
2. Không dùng vendor default password.
3. **Protect stored cardholder data** (encrypt).
4. **Encrypt transmission** of cardholder data.
5. Anti-malware.
6. Secure systems & applications.
7. **Restrict access** to data by business need-to-know.
8. **Unique ID** for each user.
9. Restrict physical access.
10. **Track and monitor** all access.
11. Regular security testing.
12. Security policy.

#### Pattern: Tokenization
```
User submit card → Tokenization service (PCI compliant zone) 
  → Replace PAN with token "tok_abc123"
  → Return token to app
App stores only token + last 4 digits + brand.
Khi cần charge → app gửi token → Payment gateway resolve token → charge real PAN.
```

App **không bao giờ** thấy real PAN → giảm scope PCI DSS audit.

### 9.7 Encryption — Patterns chi tiết

#### At Rest
- **Disk encryption** (LUKS, AWS EBS): bảo vệ disk physical.
- **Database TDE** (Transparent Data Encryption): encrypt data files.
- **Field-level encryption**: encrypt từng field nhạy cảm (SSN, account number).
- **Envelope encryption**: data encrypted with DEK; DEK encrypted with KEK (in KMS).

#### In Transit
- **TLS 1.2+ everywhere**. TLS 1.3 ưu tiên.
- **mTLS** giữa service nội bộ: cả 2 chiều xác thực bằng cert.
- **Certificate rotation**: tự động qua cert-manager / Vault.

#### Key Management
- **NEVER** hardcode key trong code.
- **KMS** (AWS KMS, GCP KMS, Vault) — key không bao giờ leave HSM.
- **Key rotation**: định kỳ (90 ngày cho data key, 1 năm cho master key).
- **Separation of duties**: dev không thấy production key.

### 9.8 Anti-Fraud / Risk

#### Multi-layer Detection
```
Layer 1 (sync, <50ms): Rule engine
  - Blacklist IP/device/card
  - Velocity: same card >5 charges in 5 min
  - Amount threshold

Layer 2 (sync, <200ms): ML model
  - Feature vector từ feature store
  - Score 0-1, threshold 0.7+

Layer 3 (async, minutes): Deep investigation
  - Graph analysis (link analysis)
  - Anomaly detection
  - Human review queue
```

#### Velocity Check Implementation
```python
def velocity_check(user_id, card_id):
    key = f"velocity:card:{card_id}"
    now = time.time()
    
    # Sliding window 5 minutes
    redis.zadd(key, {f"{now}:{uuid4()}": now})
    redis.zremrangebyscore(key, 0, now - 300)
    count = redis.zcard(key)
    
    if count > 5:
        raise VelocityExceeded()
```

#### Feature Store
- Pre-compute aggregated features (user 30-day avg, geo distance from last tx).
- Online store: low-latency lookup (Redis, DynamoDB).
- Offline store: training (S3 + Spark).
- **Feature parity**: online vs offline phải tính giống nhau.

### 9.9 KYC / AML

#### KYC (Know Your Customer)
**Step 1: Identity Verification**
- Document upload (ID card, passport).
- OCR + extract.
- Face matching: selfie vs photo on ID.
- Liveness detection: chống deepfake.

**Step 2: Risk Tier Assignment**
- Low risk: nhanh, limit thấp.
- High risk: enhanced due diligence (EDD), source of funds.

**Step 3: Ongoing Monitoring**
- Re-verify sau N năm.
- Update khi có flag.

#### AML (Anti-Money Laundering)
**Patterns to detect**:
- **Structuring/Smurfing**: nhiều giao dịch nhỏ < threshold reporting.
- **Layering**: chuyển nhiều bước để che nguồn gốc.
- **Round amounts**: $10,000 chính xác = đáng nghi.
- **Geographic risk**: chuyển từ/đến quốc gia high-risk.

**Action**:
- **SAR (Suspicious Activity Report)**: file với FinCEN / cơ quan tương đương.
- **Freeze** account khi cần.

#### Sanction Screening
- **OFAC SDN list** (US Treasury).
- **EU Sanctions list**.
- **UN Sanctions**.
- Match theo name, DOB, country.
- Fuzzy matching (Levenshtein, Soundex) để bắt typo.

### 9.10 Settlement & Clearing

**Concepts non-tech**:
- **Authorization**: ngân hàng confirm "có tiền + cho phép" — chưa chuyển thực sự.
- **Capture**: yêu cầu chuyển tiền thật.
- **Settlement**: tiền thực sự chuyển giữa 2 ngân hàng (T+1, T+2).
- **Clearing**: net hóa các giao dịch để giảm số transfer thực tế.

#### Settlement Models
- **Real-time**: ngay lập tức (e-wallet nội bộ).
- **T+0**: trong ngày (Faster Payments UK).
- **T+1, T+2**: 1-2 ngày sau (credit card, SWIFT).
- **Net settlement**: gom nhiều tx, chỉ chuyển net (clearing house).

### 9.11 Refund Flow

```
Original: User pays Merchant $100
  → Card account: Debit user, Credit merchant
  → Settled T+1

Refund (full):
  - If within batch window (chưa settle): VOID
  - If settled: REFUND (new transaction ngược chiều)

Partial refund: refund < original amount, có thể nhiều lần
Multiple refund: total refund ≤ original
```

Idempotency cho refund: critical — double refund = mất tiền của merchant.

### 9.12 Common Pitfalls trong Fintech Backend

1. ❌ **Lưu balance ở 1 nơi duy nhất** → không reconcile được. Phải có entries (source of truth) + cached balance.
2. ❌ **DELETE/UPDATE entry** thay vì compensating entry → mất audit trail.
3. ❌ **Idempotency key TTL ngắn** (1h) → user retry sau hours bị fail.
4. ❌ **Float cho money** → precision bug khi scale lớn.
5. ❌ **Cross-currency arithmetic** không convert → balance bị poisoned.
6. ❌ **Không lock when debit** → race → overdraft.
7. ❌ **Log full PAN/CVV** → fail PCI audit.
8. ❌ **Không có rate limit per account** → abuse, fraud.
9. ❌ **Webhook không idempotent** → double-credit.
10. ❌ **Không monitor reconciliation gap** → discrepancy phát hiện sau N tháng.

---

## 10. System Design — Bài tập điển hình

### 10.0 Framework chung khi answer System Design

**6 bước cứng** (đừng nhảy bước):
1. **Clarify requirements** (5 phút):
   - Functional: feature gì?
   - Non-functional: scale (DAU, QPS), latency, availability, consistency.
   - Constraints: budget, team, existing tech stack.
2. **Capacity estimation** (5 phút):
   - QPS = DAU × request/user / 86400. Peak = avg × 3-5.
   - Storage = data size × retention.
   - Bandwidth = QPS × payload size.
3. **High-level architecture** (10 phút):
   - Vẽ box (services), arrow (data flow).
   - Start simple, scale sau.
4. **Deep dive** (20 phút):
   - Data model.
   - API design.
   - Critical flows.
5. **Identify bottleneck & scale** (10 phút):
   - Database hot spot.
   - Cache strategy.
   - Async vs sync.
6. **Trade-offs & follow-up** (5 phút):
   - Operational concerns: monitoring, deployment.
   - What changes if scale 10x?

### 10.1 Design Payment System — Chi tiết

#### Requirements
- **Functional**: Accept payment (card, bank, wallet), refund, status query, webhook.
- **Non-functional**: 99.99% availability, P99 < 500ms, 100k QPS peak, no double-charge.

#### Architecture
```
                ┌─────────────┐
                │  API Gateway │ (auth, rate limit, request id)
                └──────┬──────┘
                       ↓
                ┌─────────────┐
                │ Payment API │ (idempotency, validation)
                └──────┬──────┘
        ┌──────────────┼──────────────┐
        ↓              ↓              ↓
  ┌──────────┐  ┌──────────┐   ┌──────────┐
  │  Ledger  │  │   Risk   │   │   Vault  │ (tokenize PAN)
  │ Service  │  │  Service │   └──────────┘
  └────┬─────┘  └────┬─────┘
       │             │
       │ outbox      │ event
       ↓             ↓
    ┌─────────────────────┐
    │   Kafka  (events)   │
    └──────────┬──────────┘
       ┌───────┼────────┬────────────┬──────────┐
       ↓       ↓        ↓            ↓          ↓
   Notification  Webhook  Reconcile  Analytics  Bank Connector
                                                (external API)
```

#### Data Model
```sql
-- Payment intent: 1 attempt
CREATE TABLE payments (
    id UUID PRIMARY KEY,
    idempotency_key VARCHAR(64) UNIQUE,
    user_id BIGINT,
    merchant_id BIGINT,
    amount BIGINT,             -- minor unit
    currency CHAR(3),
    status VARCHAR(20),         -- 'CREATED', 'AUTHORIZED', 'CAPTURED', 'FAILED', 'REFUNDED'
    payment_method VARCHAR(20), -- 'CARD', 'BANK', 'WALLET'
    token VARCHAR(64),          -- tokenized payment method
    failure_code VARCHAR(50),
    created_at TIMESTAMP,
    updated_at TIMESTAMP
);

-- Ledger (xem section 9.2): journals + entries.

-- State machine event log
CREATE TABLE payment_events (
    id BIGSERIAL,
    payment_id UUID,
    from_status VARCHAR(20),
    to_status VARCHAR(20),
    reason TEXT,
    actor VARCHAR(50),  -- 'USER', 'SYSTEM', 'BANK', 'ADMIN'
    created_at TIMESTAMP
);
```

#### Critical Flow — Charge card
```
1. Client POST /payments + Idempotency-Key
2. API: validate (amount > 0, currency supported)
3. Idempotency check (atomic INSERT)
4. Risk check (sync, blocking, <100ms)
   - If REJECT → status=FAILED, return
5. Tokenize PAN if not already tokenized
6. Begin DB tx:
   a. INSERT payment (status=CREATED)
   b. Reserve in user wallet (Debit reservation account)
   c. INSERT outbox: "PaymentCreated"
   COMMIT
7. Outbox → Kafka → Bank Connector
8. Bank Connector: call gateway, get auth_code
9. Bank Connector: update payment status=AUTHORIZED (via API)
10. Webhook: notify client
```

**Failure handling**:
- Bank timeout → status=PENDING, polling job kiểm tra status.
- Bank decline → status=FAILED, release reservation.
- Network blip → retry with idempotency key.

#### Scale to 100k QPS
- Payment API stateless → horizontal scale.
- Ledger DB sharded by `user_id` hash.
- Hot merchant (millions of payments/day) → sharded counter trong merchant balance.
- Kafka partitions = expected consumer count.

### 10.2 Design Order Matching Engine (Trading)

#### Requirements
- Match buy/sell order with **price-time priority**.
- Latency < 100µs (microseconds!).
- 1M orders/s throughput.
- Recover from crash.

#### Why Single-Threaded?
- Multi-threading + lock = nondeterministic + slow.
- LMAX Disruptor pattern: 1 thread cho matching, lock-free ring buffer cho input.
- 6M ops/sec on 1 thread.

#### Order Book Data Structure
```python
class OrderBook:
    def __init__(self, symbol):
        self.symbol = symbol
        # Price → FIFO queue of orders
        self.bids = SortedDict(reverse=True)  # highest first
        self.asks = SortedDict()                # lowest first
    
    def add_order(self, order):
        if order.side == 'BUY':
            self.match_buy(order)
        else:
            self.match_sell(order)
    
    def match_buy(self, buy_order):
        while buy_order.remaining > 0 and self.asks:
            best_ask_price = self.asks.keys()[0]
            if buy_order.price < best_ask_price:
                break  # no match
            
            queue = self.asks[best_ask_price]
            sell_order = queue[0]
            
            match_qty = min(buy_order.remaining, sell_order.remaining)
            execute_trade(buy_order, sell_order, match_qty, best_ask_price)
            
            sell_order.remaining -= match_qty
            buy_order.remaining -= match_qty
            
            if sell_order.remaining == 0:
                queue.popleft()
                if not queue:
                    del self.asks[best_ask_price]
        
        if buy_order.remaining > 0:
            self.bids.setdefault(buy_order.price, deque()).append(buy_order)
```

#### Persistence & Recovery
- **WAL**: every order/trade append to log first.
- **Snapshot**: periodic full state dump.
- **Recovery**: restore latest snapshot + replay WAL.

#### Distribution
- 1 engine per symbol (BTCUSD, ETHUSD,...).
- Router shards by symbol.

### 10.3 Design Notification System

#### Requirements
- Multi-channel (SMS, email, push, in-app, voice).
- 100M users, 1M notifications/min peak.
- Template + personalization.
- User preferences (quiet hours, channel mute).
- Delivery tracking.

#### Architecture
```
[Producer Services] 
       ↓ (PostgreSQL outbox)
[Notification Ingestion API] 
       ↓
[Kafka: notifications topic]
       ↓
[Notification Service] 
  ├─ Load user preferences
  ├─ Apply quiet hours
  ├─ Dedup (cache hash 24h)
  ├─ Choose channel(s)
  ├─ Render template
  └─ Publish to channel-specific queue
       ↓
[Channel Workers]
  ├─ SMS Worker → Twilio
  ├─ Email Worker → SES
  ├─ Push Worker → FCM/APNS
  └─ In-app Worker → WebSocket
       ↓
[Delivery Tracking] → DB
[Webhook receiver] ← provider status updates
```

#### Schema
```sql
CREATE TABLE notifications (
    id UUID PRIMARY KEY,
    user_id BIGINT,
    template_id VARCHAR(50),
    data JSONB,
    channels TEXT[],     -- ['sms', 'email']
    priority INT,         -- 1=critical, 5=marketing
    dedup_key VARCHAR(100),
    status VARCHAR(20),
    created_at TIMESTAMP
);

CREATE TABLE deliveries (
    id UUID PRIMARY KEY,
    notification_id UUID,
    channel VARCHAR(20),
    provider VARCHAR(20),
    provider_message_id VARCHAR(100),
    status VARCHAR(20),   -- 'QUEUED', 'SENT', 'DELIVERED', 'FAILED', 'BOUNCED'
    attempts INT,
    last_attempt_at TIMESTAMP
);
```

#### Rate Limiting per user
- User chỉ nhận tối đa 10 notification/giờ (non-critical).
- Token bucket per user_id trong Redis.

### 10.4 Design Wallet System (E-Wallet)

#### Requirements
- 100M user wallet.
- Top-up, withdraw, P2P transfer, merchant payment.
- Multi-currency support.
- Real-time balance.
- Transaction history.

#### Core Data Model
```sql
-- Wallet
CREATE TABLE wallets (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT UNIQUE,
    status VARCHAR(20)  -- 'ACTIVE', 'FROZEN', 'CLOSED'
);

-- Per-currency balance
CREATE TABLE wallet_balances (
    wallet_id BIGINT,
    currency CHAR(3),
    available BIGINT DEFAULT 0,
    reserved BIGINT DEFAULT 0,  -- pending transactions
    version BIGINT DEFAULT 0,
    PRIMARY KEY(wallet_id, currency)
);

-- Ledger
CREATE TABLE transactions (...);  -- (xem 9.2)
CREATE TABLE entries (...);
```

#### Critical Path — P2P Transfer

**Sync flow** (cùng bank, real-time):
```python
def transfer(from_user, to_user, amount, currency, idempotency_key):
    # 1. Idempotency
    if existing := check_idempotency(idempotency_key):
        return existing
    
    # 2. Lock theo thứ tự để tránh deadlock
    locks = sorted([from_user, to_user])
    
    with db.transaction(), \
         redis.lock(f"wallet:{locks[0]}"), \
         redis.lock(f"wallet:{locks[1]}"):
        
        # 3. Check balance
        from_balance = db.fetch_for_update("wallet_balances", from_user, currency)
        if from_balance.available < amount:
            raise InsufficientBalance()
        
        # 4. Create journal + entries
        journal_id = uuid4()
        db.execute("INSERT INTO journals (...)")
        db.execute("INSERT INTO entries (journal=?, account=?, dir='D', amount=?)", 
                   journal_id, from_user, amount)
        db.execute("INSERT INTO entries (journal=?, account=?, dir='C', amount=?)", 
                   journal_id, to_user, amount)
        
        # 5. Update balance cache
        db.execute("UPDATE wallet_balances SET available -= ? WHERE wallet_id = ? AND currency = ?",
                   amount, from_user, currency)
        db.execute("UPDATE wallet_balances SET available += ? WHERE wallet_id = ? AND currency = ?",
                   amount, to_user, currency)
        
        # 6. Outbox
        db.execute("INSERT INTO outbox (event='TransferCompleted', ...)")
        
        # 7. Save idempotency
        save_idempotency(idempotency_key, journal_id)
    
    return {"journal_id": journal_id, "status": "COMPLETED"}
```

#### Hot Wallet Problem
**Scenario**: Top merchant wallet nhận 10k tx/s → contention.

**Solution**:
1. **Sub-account sharding**: merchant có 100 sub-account, route random.
2. **Async credit**: queue credit, batch process.
3. **CQRS**: read = cached, write = sharded.

### 10.5 Design Distributed Counter

**Naive**:
```sql
UPDATE counters SET value = value + 1 WHERE name = 'likes:post_123';
```
→ Single row contention, max ~1000 writes/s.

**Sharded counter**:
```sql
CREATE TABLE counter_shards (
    name VARCHAR(100),
    shard_id INT,           -- 0..N-1
    value BIGINT,
    PRIMARY KEY(name, shard_id)
);

-- Write: random shard
UPDATE counter_shards SET value = value + 1 
WHERE name = 'likes:post_123' AND shard_id = ?;  -- random

-- Read: sum
SELECT SUM(value) FROM counter_shards WHERE name = 'likes:post_123';
```

**Redis INCR + flush**:
```python
def increment(key):
    redis.incr(f"counter:{key}")
    if redis.incr(f"counter:{key}:dirty_flag", 0):
        return
    redis.set(f"counter:{key}:dirty_flag", 1, ex=10)
    # Background worker flush sau 10s

def flush_to_db():
    keys = redis.scan_match("counter:*:dirty_flag")
    for flag_key in keys:
        counter_key = flag_key.replace(":dirty_flag", "")
        delta = redis.getset(counter_key, 0)  # atomic get + reset
        db.execute("UPDATE counters SET value = value + ? WHERE name = ?", delta, counter_key)
```

### 10.6 Design Rate Limiter

#### Requirements
- 1M+ req/s, distributed.
- Per-user, per-IP, per-API-key, per-endpoint.
- < 5ms latency overhead.

#### Architecture
```
[Client] → [API Gateway with rate limit] → [Service]
              │
              ↓
        [Redis Cluster]
        (Lua script atomic)
```

#### Token Bucket trong Redis
(Đã có ở 2.7)

#### Distributed challenges
- **Single Redis** = SPOF + bottleneck.
- **Redis Cluster**: hash key → shard. Mỗi key 1 shard handle.
- **Local + remote**: local approximate (fast), remote (accurate). Có thể off by ε%.

#### Multi-tier limit
```python
def check_rate(user, endpoint, ip):
    if not check_token_bucket(f"ip:{ip}", 100, 60):     # 100/min per IP
        return REJECT
    if not check_token_bucket(f"user:{user}", 1000, 60): # 1000/min per user
        return REJECT
    if not check_token_bucket(f"endpoint:{endpoint}:{user}", 10, 60):
        return REJECT
    return ALLOW
```

### 10.7 Design Real-time Fraud Detection

#### Flow
```
Payment event → Kafka
                  ↓
           [Stream Processor (Flink)]
            ├─ Aggregate features:
            │   - User velocity (last 5min, 1h, 24h)
            │   - Geo distance from last tx
            │   - Amount vs user avg
            │   - Device fingerprint match
            ↓
           [Feature Store (Redis)] 
                  ↓
           [Fraud Service]
            ├─ Rule engine (sync)
            ├─ ML model scoring (sync, <100ms)
            └─ Decision: ALLOW | REVIEW | BLOCK
                  ↓
           [Payment Service] resume
```

#### Online vs Offline Feature
- **Online** (Redis): real-time aggregates, low latency.
- **Offline** (S3 + Spark): training feature, batch.
- **Parity**: cùng logic — phải đảm bảo.

#### Feedback Loop
- Case manager label "FRAUD" / "LEGIT".
- Daily retrain model.
- A/B test new model vs production model.

### 10.8 Design Money Transfer (Chuyển tiền A → B) — Full

#### Trường hợp 1: Cùng hệ thống (Wallet → Wallet)
**Sync, real-time** (đã chi tiết ở 10.4).

#### Trường hợp 2: Khác bank (qua interbank network)

```
User A (Bank X) → Transfer → User B (Bank Y)

Step 1: Bank X validates (KYC, limit, balance) — sync
Step 2: Bank X creates payment intent (status=INITIATED)
Step 3: Bank X holds amount (reserved)
Step 4: Bank X sends instruction via interbank network (SWIFT/NAPAS/Faster Payments)
Step 5: Network routes to Bank Y
Step 6: Bank Y credits B (or holds for AML check)
Step 7: Bank Y sends ACK to network
Step 8: Network notifies Bank X
Step 9: Bank X finalizes (status=COMPLETED, release hold → actual debit)
Step 10: Settlement happens later (T+0/T+1) via clearing house
```

**Pseudocode (Bank X side)**:
```python
@workflow.defn
class InterBankTransferWorkflow:
    @workflow.run
    async def run(self, req: TransferRequest):
        # Step 1: Validate
        await activity.execute(validate_kyc, req.user_id)
        await activity.execute(check_limit, req.user_id, req.amount)
        
        # Step 2-3: Hold balance
        hold_id = await activity.execute(hold_balance, req.from_account, req.amount)
        
        try:
            # Step 4-7: Send via interbank (could take seconds to hours)
            ack = await activity.execute(
                send_interbank_instruction, req,
                start_to_close_timeout=timedelta(hours=24)
            )
            
            if ack.status == 'ACCEPTED':
                # Step 9: Finalize
                await activity.execute(release_hold_and_debit, hold_id)
                await activity.execute(send_user_notification, req.user_id, 'SUCCESS')
            else:
                raise InterbankRejected(ack.reason)
        
        except Exception as e:
            # Compensate
            await activity.execute(release_hold_no_debit, hold_id)
            await activity.execute(send_user_notification, req.user_id, 'FAILED')
            raise
```

#### Failure Scenarios cần handle
| Scenario | Handling |
|---|---|
| Network call timeout | Don't assume failed — could still succeed. Retry with idempotency. |
| Bank Y rejects | Release hold, refund user. |
| Bank Y accepts but ACK lost | Reconcile T+1 — Bank X waits, queries by reference. |
| Duplicate request | Idempotency key in network instruction. |
| Settlement file mismatch | Manual investigation, may need adjustment journal. |

#### Reconciliation
Hàng ngày:
1. Pull file từ interbank network (T+1).
2. Match: file's `reference_id` vs internal payment.
3. Discrepancy:
   - File says SUCCESS, internal PENDING → mark internal COMPLETED.
   - File says FAILED, internal COMPLETED → INCIDENT, may need refund.
   - File missing internal → investigate.

### 10.9 Design ATM Cash Withdrawal

#### Why interesting?
- **Strong consistency required** — không cho phép withdraw quá balance.
- **High availability** — ATM offline = user bực.
- **Idempotency** — card swipe + cash dispense phải atomic.

#### Flow
```
1. Card insert, PIN verify (local, EMV chip)
2. ATM → Acquiring network → Card network (Visa) → Issuer (your bank)
3. Issuer: 
   - Check card valid, not blocked
   - Lock account (transactional)
   - Check balance + daily limit
   - DEBIT balance + RESERVE for settlement
   - Return APPROVED
4. ATM dispenses cash + prints receipt
5. ATM sends ACK to network
6. Issuer marks transaction COMPLETED
```

#### Failure cases
- **APPROVED nhưng cash kẹt**: ATM gửi REVERSAL → issuer refund.
- **APPROVED nhưng ACK fail**: issuer không biết user nhận tiền chưa → reconcile T+1 với network.
- **Network down**: ATM offline mode (cho phép withdraw nhỏ với risk).

#### Edge case nổi tiếng
- **Stand-in processing**: khi issuer down, card network có thể "đứng thay" approve theo rule. Khi issuer up, settle sau → có thể overdraft. Bank ăn rủi ro này.

### 10.10 Design Distributed ID Generator

**Why need**: UUID quá dài, AUTO_INCREMENT không scale cross-shard, cần ID có order (sortable).

#### Snowflake ID (Twitter)
```
64 bits:
  1 bit: unused
  41 bits: timestamp (ms since epoch) → 69 years
  10 bits: machine ID → 1024 machines
  12 bits: sequence (per ms) → 4096 ids/ms/machine
```

```python
def generate_id(machine_id):
    timestamp = current_ms()
    if timestamp == last_timestamp:
        sequence = (sequence + 1) & 0xFFF
        if sequence == 0:
            # Sequence cạn trong 1ms → wait
            timestamp = wait_next_ms(last_timestamp)
    else:
        sequence = 0
    last_timestamp = timestamp
    
    return (timestamp << 22) | (machine_id << 12) | sequence
```

**Pitfalls**:
- **Clock skew**: machine clock đi lùi → có thể generate duplicate ID! Detection + halt.
- **Machine ID assignment**: dùng ZK/etcd lease.

---

## 10A. Observability — Logs, Metrics, Tracing

### 10A.1 Tại sao quan trọng — Senior signal
> "You can't improve what you can't measure."

Trong interview senior, **luôn nhắc observability ngay từ đầu thiết kế**, không phải afterthought. Đây là tín hiệu phân biệt mid vs senior engineer.

### 10A.2 Three Pillars

#### Logs — What happened
- **Structured logging** (JSON) > free-text.
- **Context fields**: timestamp, level, service, trace_id, user_id, request_id.
- **Sampling**: log all errors, sample 1% info.
- **Log levels**: ERROR (action required), WARN (suspicious), INFO (business event), DEBUG (dev only).
- **Sensitive data**: KHÔNG log password, PAN, CVV, token. Redact at source.

```json
{
  "timestamp": "2026-05-12T10:00:00Z",
  "level": "INFO",
  "service": "payment",
  "trace_id": "abc-123",
  "span_id": "def-456",
  "user_id": "u_789",
  "event": "transfer_initiated",
  "amount": 5000,
  "currency": "USD"
}
```

Stack: **ELK** (Elasticsearch + Logstash + Kibana), **Loki** (Grafana), **Splunk**.

#### Metrics — How much
- **Time-series numeric data**.
- 4 types:
  - **Counter**: monotonic increase (request count).
  - **Gauge**: current value (memory used).
  - **Histogram**: distribution (latency).
  - **Summary**: quantile (P99 latency).

**Golden Signals** (Google SRE):
1. **Latency** (P50, P99, P99.9).
2. **Traffic** (req/sec).
3. **Errors** (% non-2xx).
4. **Saturation** (CPU, memory, queue depth).

**RED method** (request-focused): Rate / Errors / Duration.
**USE method** (resource-focused): Utilization / Saturation / Errors.

Stack: **Prometheus + Grafana**, **Datadog**, **CloudWatch**.

#### Traces — Where time went
- Distributed trace = waterfall của spans across services.
- **Trace ID** = correlation across services.
- **Sampling**: 100% là quá đắt → sample 1-10% + 100% errors.

```
Trace abc-123 (450ms total)
├─ API Gateway (10ms)
├─ Payment Service (400ms)
│  ├─ Auth check (20ms)
│  ├─ DB query [SLOW!] (300ms)
│  └─ Risk service (80ms)
│      └─ ML inference (70ms)
└─ Response (40ms)
```

Stack: **OpenTelemetry** (standard), **Jaeger**, **Zipkin**, **Tempo**, **AWS X-Ray**.

### 10A.3 SLI / SLO / SLA

- **SLI (Indicator)**: metric thực tế (vd availability = success/total).
- **SLO (Objective)**: target nội bộ (vd 99.95% success).
- **SLA (Agreement)**: cam kết với customer (vd 99.9% — chậm hơn SLO để có buffer).

**Error budget**:
- SLO 99.9% → cho phép 0.1% error = 43 phút downtime/tháng.
- Còn budget → ship feature. Cạn budget → freeze, focus reliability.

### 10A.4 Alerting

**Alert on symptoms, not causes**:
- BAD: "CPU > 80%" (cause, có thể OK).
- GOOD: "P99 latency > 500ms for 5 minutes" (symptom user thấy).

**Alert fatigue**: 
- Mỗi alert phải actionable.
- Có runbook (steps to investigate/fix).
- Severity tiering (P0 wake-up, P1 next-day).

### 10A.5 Distributed Tracing — Implementation

```python
# OpenTelemetry instrument
from opentelemetry import trace
tracer = trace.get_tracer(__name__)

@app.post("/transfer")
def transfer(req):
    with tracer.start_as_current_span("transfer") as span:
        span.set_attribute("user_id", req.user_id)
        span.set_attribute("amount", req.amount)
        
        with tracer.start_as_current_span("validate"):
            validate(req)
        
        with tracer.start_as_current_span("debit"):
            debit(req.from_account, req.amount)
        
        # Propagate context automatically (HTTP headers)
        with tracer.start_as_current_span("call_risk_service"):
            response = http.post("https://risk/check", req)
```

**Context propagation**: `traceparent` header (W3C standard) chuyển trace_id giữa services.

---

## 10B. API Design — REST, gRPC, GraphQL

### 10B.1 REST — Best practices

#### Resource naming
```
GET    /api/v1/users               # list
GET    /api/v1/users/{id}          # detail
POST   /api/v1/users               # create
PUT    /api/v1/users/{id}          # replace
PATCH  /api/v1/users/{id}          # partial update
DELETE /api/v1/users/{id}          # delete

GET    /api/v1/users/{id}/orders   # nested
```

**Rules**:
- Noun, not verb. `/get-user` ❌, `/users/{id}` ✓.
- Plural noun.
- Action: nếu thật sự cần verb → POST /users/{id}/actions/verify.

#### HTTP Status Codes
- **2xx**: success.
  - 200 OK, 201 Created, 202 Accepted (async), 204 No Content.
- **3xx**: redirect.
- **4xx**: client error.
  - 400 Bad Request, 401 Unauthorized, 403 Forbidden, 404 Not Found, 409 Conflict, 422 Unprocessable.
  - 429 Too Many Requests (rate limit).
- **5xx**: server error.
  - 500 Internal, 502 Bad Gateway, 503 Service Unavailable, 504 Gateway Timeout.

#### Error Response Standard
```json
{
  "error": {
    "code": "INSUFFICIENT_BALANCE",
    "message": "Account balance is below the requested amount",
    "details": {
      "account_id": "acc_123",
      "requested": 100.00,
      "available": 50.00
    },
    "trace_id": "abc-123"
  }
}
```

#### Pagination
- **Offset/Limit**: `?offset=0&limit=20` — đơn giản, slow ở offset lớn.
- **Cursor**: `?cursor=eyJpZCI6MTAwfQ==&limit=20` — fast, stable, không jump page.
- **Page-based**: `?page=1&per_page=20` — UX-friendly nhưng same downside as offset.

**Recommendation**: cursor-based cho API public.

```json
{
  "data": [...],
  "pagination": {
    "next_cursor": "eyJpZCI6MTIwfQ==",
    "has_more": true
  }
}
```

#### Versioning
- **URL**: `/api/v1/...`, `/api/v2/...` — đơn giản, visible.
- **Header**: `Accept: application/vnd.api+json; version=2` — clean URL nhưng confusing.
- **Query param**: `?version=2` — anti-pattern.

**Best practice**: URL versioning, major version only, deprecate gracefully (6-12 months).

#### Idempotency
- GET, PUT, DELETE: idempotent by HTTP spec.
- POST: KHÔNG idempotent → cần Idempotency-Key header (xem 9.3).

### 10B.2 gRPC — Khi nào dùng

#### Ưu điểm
- **Performance**: HTTP/2, binary (Protobuf), multiplex.
- **Strong contract**: .proto file = source of truth.
- **Code generation**: client/server stub auto.
- **Streaming**: server-stream, client-stream, bidi-stream.

#### Nhược
- Browser support kém (cần gRPC-Web).
- Khó debug (binary).
- Less tooling than REST.

#### When
- **Internal microservice**: gRPC.
- **External API**: REST (broader compat).
- **Real-time streaming**: gRPC bidi.

### 10B.3 GraphQL — Khi nào

#### Ưu
- Client query đúng field cần → giảm over/under-fetch.
- 1 endpoint cho mọi query.
- Strong type system.

#### Nhược
- Complex caching (không như REST cache theo URL).
- N+1 query risk (cần DataLoader).
- Authorization phức tạp.
- Performance harder to reason about.

**When**: client diverse (mobile + web + 3rd party), data graph phức tạp (vd Facebook).

### 10B.4 BFF (Backend For Frontend)

```
Mobile App → [BFF Mobile] → [Microservices]
Web App    → [BFF Web]    →
3rd Party  → [Public API] →
```

BFF tailored cho mỗi client — aggregate, filter, transform. Tránh "1 API for all".

### 10B.5 Webhooks — Pattern

#### Best practices
1. **Sign payload**: HMAC SHA256 với shared secret. Client verify.
2. **Idempotency**: webhook có thể duplicate → client phải dedup.
3. **Retry**: exponential backoff, max 24h.
4. **Async**: client return 200 ngay, process async (tránh sender timeout).
5. **Verify origin**: IP allowlist hoặc signed token.

```python
def send_webhook(url, event):
    payload = json.dumps(event)
    signature = hmac.new(SECRET, payload.encode(), hashlib.sha256).hexdigest()
    
    headers = {
        'X-Event-Type': event.type,
        'X-Event-Id': event.id,
        'X-Signature': f'sha256={signature}',
        'X-Timestamp': str(int(time.time()))
    }
    
    return http.post(url, data=payload, headers=headers, timeout=10)
```

---

## 10C. Event Sourcing & CQRS

### 10C.1 Event Sourcing — Concept

**Truyền thống (CRUD)**: lưu **current state**, mỗi update = overwrite.
**Event Sourcing**: lưu **chuỗi event**. State = replay event.

**Analogy**: Sổ tiết kiệm — bạn không lưu "balance hiện tại" mà lưu mọi giao dịch (deposit, withdraw). Balance = sum tất cả entries. Đây là **double-entry bookkeeping = event sourcing**!

#### Schema
```sql
CREATE TABLE events (
    id BIGSERIAL PRIMARY KEY,
    aggregate_id UUID NOT NULL,
    aggregate_type VARCHAR(50),
    event_type VARCHAR(50),
    event_data JSONB,
    event_version INT,        -- schema version
    sequence_number BIGINT,   -- per aggregate, monotonic
    created_at TIMESTAMP DEFAULT NOW(),
    UNIQUE(aggregate_id, sequence_number)
);
```

#### Example — Account
```
Event 1: AccountOpened {owner: "Alice", currency: "USD"}
Event 2: MoneyDeposited {amount: 100}
Event 3: MoneyWithdrawn {amount: 30}
Event 4: MoneyDeposited {amount: 50}

State (replay):
  balance = 0 → 100 → 70 → 120
```

#### Snapshot (optimization)
- Replay 1M event → slow.
- Lưu snapshot mỗi N event hoặc mỗi N giờ.
- Load = latest snapshot + events từ snapshot.

```sql
CREATE TABLE snapshots (
    aggregate_id UUID PRIMARY KEY,
    state JSONB,
    last_sequence_number BIGINT,
    created_at TIMESTAMP
);
```

#### Ưu điểm Event Sourcing
1. **Audit trail miễn phí** — mọi thay đổi đều log.
2. **Time travel**: query state ở thời điểm bất kỳ.
3. **Replay**: bug fix → reprocess events.
4. **Multiple read models**: từ cùng event stream tạo nhiều view.
5. **Compliance**: chuẩn fintech (audit).

#### Nhược
- Complexity cao hơn CRUD.
- Schema evolution của event khó (event cũ vẫn phải decode).
- Eventual consistency.
- GDPR right-to-delete khó (event là immutable).

### 10C.2 CQRS — Command Query Responsibility Segregation

**Idea**: Tách **write model** (command) và **read model** (query) thành 2 schema khác nhau, optimize riêng.

```
Command → [Command Handler] → [Write DB (normalized)]
                                       ↓ (events)
                                  [Kafka]
                                       ↓
                          [Projector] → [Read DB (denormalized)]
                                              ↑
                                          [Query] ←
```

#### Ưu
- Write optimize cho transaction integrity.
- Read optimize cho query pattern (denormalized).
- Scale read và write độc lập.
- Match perfectly with Event Sourcing.

#### Nhược
- Eventual consistency (read trễ vs write).
- 2 model = maintain 2 thứ.
- Over-engineering cho simple CRUD app.

#### Khi nào dùng CQRS
- Read >> write (10:1+).
- Read pattern phức tạp (multiple views).
- Write logic phức tạp (workflow, business rules).

**Đừng dùng CQRS** nếu app đơn giản — overkill.

### 10C.3 Combine Event Sourcing + CQRS (banking)

```
[POST /transfer] 
    ↓
[Transfer Command Handler]
    ↓
[Write to events table:
   TransferRequested
   AccountDebited
   AccountCredited
   TransferCompleted]
    ↓
[Events → Kafka]
    ↓
[Projectors update read models:]
    ├─ accounts_view (current balance)
    ├─ transaction_history_view
    └─ analytics_view (daily totals)
```

Read API query `accounts_view` (fast), Write API append to events.

---

## 10D. Microservice Patterns & Disaster Recovery

### 10D.1 Service Boundaries (Domain-Driven Design)

#### Bounded Context
- 1 service = 1 bounded context (clear ownership of data + domain).
- Service KHÔNG share DB.
- Service communication qua API.

**Fintech examples**:
- Account Service (open, close, info).
- Wallet Service (balance, transfer).
- Payment Service (card, ACH).
- Risk Service (fraud, AML).
- Notification Service.

#### Anti-patterns
- **Distributed monolith**: nhiều service nhưng tight coupling, deploy together → worst of both worlds.
- **Data ownership confusion**: 2 service cùng write 1 table.
- **Chatty interface**: service A gọi B 10 lần để xử lý 1 request → latency cao.

### 10D.2 API Gateway

**Vai trò**:
- Single entry point.
- Auth, rate limit, request transform.
- Routing, load balance.
- API composition (aggregate multiple service call).

**Risk**: SPOF — phải HA.

Tools: **Kong**, **AWS API Gateway**, **Envoy**, **Tyk**.

### 10D.3 Service Mesh

**Vai trò**: cross-cutting concerns (mTLS, retry, circuit breaker, observability) ở **infrastructure level**, không phải code.

**Architecture**: sidecar proxy (Envoy) bên cạnh mỗi service.

Tools: **Istio**, **Linkerd**, **Consul Connect**.

**Trade-off**: thêm 1 layer → latency +1-2ms, ops complexity tăng.

### 10D.4 Service Discovery

**Static**: hardcode endpoint — bad.
**DNS-based**: service.namespace.svc.cluster.local (Kubernetes).
**Client-side discovery**: client query registry (Eureka, Consul) → choose instance.
**Server-side discovery**: LB query registry → forward.

### 10D.5 Configuration Management

**Twelve-Factor App**:
- Config in environment, not in code.
- Different config per env (dev/staging/prod).
- Secret separate from regular config.

Tools: **Vault** (secret), **Consul** (config), **AWS Parameter Store**, **K8s ConfigMap/Secret**.

**Hot reload**: change config without restart (cẩn thận concurrency).

### 10D.6 Deployment Strategies

| Strategy | Description | Use case |
|---|---|---|
| **Recreate** | Stop old, start new | Dev/staging |
| **Rolling update** | Replace pod-by-pod | Default K8s |
| **Blue-Green** | 2 env, switch traffic | Big releases, rollback fast |
| **Canary** | 5% traffic to new, monitor, ramp | Production critical |
| **Shadow/Mirror** | Mirror traffic to new, compare | Verify before switch |
| **Feature flag** | New code deployed, gate by flag | Decouple deploy from release |

### 10D.7 Disaster Recovery — RTO & RPO

#### Concepts
- **RTO (Recovery Time Objective)**: bao lâu mới back up sau disaster?
- **RPO (Recovery Point Objective)**: mất tối đa bao nhiêu data?

#### Strategies (theo cost)
| Strategy | RTO | RPO | Cost |
|---|---|---|---|
| Backup & restore | Hours-days | Hours | Low |
| Pilot light | Hours | Minutes | Medium |
| Warm standby | Minutes | Minutes | High |
| Multi-site active-active | Seconds | Seconds | Very high |

#### Backup
- **3-2-1 rule**: 3 copies, 2 different media, 1 offsite.
- **Encrypted** at rest.
- **Tested**: phải restore thử định kỳ.

#### Multi-region
- Active-Passive: 1 region serve, 1 standby.
- Active-Active: cả 2 serve → geo-distributed data, conflict resolution.
- Failover: DNS-based (slow, simple) vs Global Accelerator (fast).

### 10D.8 Capacity Planning

#### Workflow
1. **Measure baseline**: P99 latency, CPU, memory at current load.
2. **Stress test**: tăng load đến điểm break.
3. **Project growth**: business plan + buffer 2x.
4. **Scale plan**: 
   - Vertical: tăng instance size.
   - Horizontal: tăng số instance.
   - Database: read replica, sharding.

#### Tools
- **k6**, **Gatling**, **Locust**: load testing.
- **Chaos Monkey**: failure injection.

### 10D.9 Twelve-Factor App (recap)

1. Codebase: 1 repo per app.
2. Dependencies: explicit declare.
3. Config: in environment.
4. Backing services: treated as attached resources.
5. Build/Release/Run: separate stages.
6. Processes: stateless.
7. Port binding: self-contained.
8. Concurrency: scale via process model.
9. Disposability: fast startup + graceful shutdown.
10. Dev/prod parity.
11. Logs: as event streams to stdout.
12. Admin processes: one-off.

### 10D.10 Security Beyond PCI

#### OAuth 2.0 / OpenID Connect
- **Authorization Code flow**: web app.
- **PKCE**: mobile + SPA (Authorization Code with PKCE).
- **Client Credentials**: service-to-service.
- **DON'T**: Implicit flow (deprecated), Resource Owner Password (anti-pattern).

#### JWT
- Stateless token, self-contained.
- **Pitfalls**:
  - KHÔNG dùng `alg: none`.
  - KHÔNG put sensitive data (JWT is base64, NOT encrypted by default).
  - Short expiry + refresh token.
  - Revocation khó → cần blacklist (defeats stateless).

#### OWASP Top 10 (must know)
1. Broken Access Control.
2. Cryptographic Failures.
3. Injection (SQL, command).
4. Insecure Design.
5. Security Misconfiguration.
6. Vulnerable Components.
7. Identification/Auth Failures.
8. Software/Data Integrity Failures.
9. Logging & Monitoring Failures.
10. Server-Side Request Forgery (SSRF).

#### Secret Management
- **Never** commit secret to git (use `.gitignore`, pre-commit hooks).
- Vault dynamic secret (rotate auto).
- Audit access.

---

## 11. Behavioral / Senior-level questions

### 11.1 Câu hỏi thường gặp
1. "Kể về incident production nghiêm trọng nhất mà bạn xử lý."
   - Format STAR: Situation, Task, Action, Result.
   - Nhấn mạnh: root cause analysis, postmortem, action items.
2. "Bạn debug performance issue như thế nào?"
   - Layer: metric → log → trace → profile.
   - Tool: Grafana, Datadog, Jaeger, flame graph.
3. "Trade-off giữa consistency và availability trong dự án gần nhất?"
4. "Migrate từ monolith sang microservice — bạn làm thế nào?"
   - Strangler fig pattern, dual-write, traffic shifting.
5. "Schema migration zero-downtime?"
   - Expand-contract: add column nullable → backfill → app dùng cả 2 → app chỉ dùng mới → drop cũ.
6. "Làm sao đảm bảo data consistency khi có nhiều microservice?"
   - Outbox + Saga + Idempotent consumer.

### 11.2 Senior signal khi trả lời
- Luôn nói về **trade-off** — không có giải pháp hoàn hảo.
- Đặt câu hỏi làm rõ yêu cầu trước khi thiết kế.
- Đề cập đến **monitoring/observability** từ đầu (không phải afterthought).
- **Capacity estimation**: QPS, storage, bandwidth.
- **Failure modes**: cái gì có thể fail, recovery strategy.
- **Cost**: cloud bill, ROI của tech choice.

### 11.3 Câu hỏi nên hỏi interviewer
- Engineering culture: code review process, on-call rotation.
- Tech debt approach.
- Team size, team structure (Conway's law).
- Deployment cadence, CI/CD maturity.

---

## 12. Cheat sheet — Phải nhớ

### Numbers to know
- L1 cache: ~1ns
- L2 cache: ~3ns
- Main memory: ~100ns
- SSD random read: ~100µs
- Network roundtrip (same DC): ~500µs
- Disk seek: ~10ms
- Network roundtrip (cross continent): ~150ms
- 1 ngày = 86400 giây ≈ 10^5
- 1 Gbps ≈ 125 MB/s

### Capacity estimation example
- 10M DAU, mỗi user 100 request/ngày → 1B request/ngày → ~12k QPS average, peak ~5x → 60k QPS.

### Latency targets
- P50: median.
- P99: most users.
- P99.9: tail latency — quan trọng với UX vì 1 user gọi nhiều request → bị chạm tail nhiều lần.

### Acronyms
- **SLA / SLO / SLI**: Agreement (contract) / Objective (target) / Indicator (metric).
- **MTBF / MTTR**: Mean time between failures / to recover.
- **RTO / RPO**: Recovery Time / Point Objective.

---

## 13. Đề xuất luyện tập

1. **Mỗi ngày 1 system design**: 30-45 phút, viết whiteboard.
2. **Implement distributed lock với Redis** (Lua script + fencing token).
3. **Build outbox pattern** demo với PostgreSQL + Kafka + Debezium.
4. **Đọc lại**: 
   - *Designing Data-Intensive Applications* (Martin Kleppmann) — chương 5-9.
   - *Database Internals* (Alex Petrov).
   - Blog: Stripe Engineering, Uber Engineering, High Scalability.
5. **Practice giải thích bằng tiếng Anh** nếu công ty target là foreign/international.

---

> **Note cho ngày phỏng vấn**: 
> - Đừng đáp ngay — hỏi rõ requirement, scale, constraint. 
> - Vẽ diagram. 
> - Bắt đầu từ giải pháp đơn giản → identify bottleneck → scale up. 
> - Trade-off là điểm cộng — KHÔNG có "best solution".
