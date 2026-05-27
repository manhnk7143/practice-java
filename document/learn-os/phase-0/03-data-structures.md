# Data Structures cho Systems — Tại sao chúng tồn tại

> Không học để làm LeetCode. Học để hiểu tại sao database, cache, queue
> được thiết kế như vậy — và tại sao bạn phải chọn đúng tool cho đúng vấn đề.

---

## Cách đọc file này

Mỗi data structure bắt đầu bằng **vấn đề** nó giải quyết. Nếu bạn hiểu vấn đề, bạn sẽ nhớ solution mãi. Nếu chỉ học solution → quên trong 1 tuần.

**Câu hỏi cho mỗi structure**:
1. Nó giải quyết vấn đề gì?
2. Trade-off là gì (không có cái gì tốt mọi mặt)?
3. Tool nào đang dùng nó trong thực tế?

---

## Mục lục

1. [B+Tree — Tại sao database cần index](#1-btree--tại-sao-database-cần-index)
2. [LSM Tree — Khi write quá nhiều](#2-lsm-tree--khi-write-quá-nhiều)
3. [Skip List — Redis Sorted Set](#3-skip-list--redis-sorted-set)
4. [Bloom Filter — Loại nhanh cái chắc chắn sai](#4-bloom-filter--loại-nhanh-cái-chắc-chắn-sai)
5. [Consistent Hashing — Thêm/xóa node không gây hỗn loạn](#5-consistent-hashing--thêmxóa-node-không-gây-hỗn-loạn)
6. [Ring Buffer — Throughput cao, zero allocation](#6-ring-buffer--throughput-cao-zero-allocation)
7. [Merkle Tree — Verify mà không cần download toàn bộ](#7-merkle-tree--verify-mà-không-cần-download-toàn-bộ)

---

## 1. B+Tree — Tại sao database cần index

### Vấn đề cần giải quyết

Bạn có bảng `users` với 50 triệu rows. Query:
```sql
SELECT * FROM users WHERE email = 'alice@example.com';
```

**Không có index** → database đọc từng row từ đầu đến cuối (Full Table Scan):
```
Đọc row 1: email = bob@... → không phải
Đọc row 2: email = charlie@... → không phải
...
Đọc row 50,000,000: email = alice@... → tìm thấy!

Thời gian: 50 triệu disk reads → vài giây đến vài phút
```

**Cần**: Cấu trúc giúp tìm đúng record với ít disk reads nhất có thể.

> **Hình dung**: Cần tìm "Nguyễn Văn A" trong cuốn danh bạ 1 triệu trang. Không ai lật từng trang — người ta dùng mục lục (tab chữ cái A-Z), rồi trong tab A lại có sub-index theo họ. Chỉ cần 3-4 bước nhảy là đến đúng trang. B+Tree chính là cấu trúc mục lục nhiều tầng đó.

### B+Tree — Cấu trúc

```
                [10 | 30 | 50]                    ← Internal node (mục lục)
               /    |    |    \
        [1-9] [11-29] [31-49] [51-99]             ← Leaf nodes (data thật)
           ↔      ↔       ↔      ↔
        (các leaf node nối nhau thành linked list)
```

**3 đặc điểm quan trọng**:

```
1. Mỗi node = 1 disk page (8KB–16KB)
   → Mỗi node chứa được 200-500 keys
   → 50 triệu records, branching factor 500 → chiều cao = log₅₀₀(50M) ≈ 4
   → Tìm 1 record: 4 disk reads, mỗi read ~0.1ms → tổng 0.4ms

2. Internal nodes chỉ chứa keys (không chứa data)
   → Fit nhiều keys hơn trong 1 page → cây thấp hơn

3. Leaf nodes được nối thành linked list
   → Range query không cần traverse lại từ root
   → WHERE age BETWEEN 20 AND 30: tìm node 20, rồi đi theo linked list
```

### Tại sao không dùng Hash Table?

```
Hash Table:
  - O(1) lookup → cực nhanh khi tìm 1 key cụ thể
  - KHÔNG hỗ trợ range query

  WHERE age = 25      → Hash tốt ✓
  WHERE age > 25      → Hash phải scan toàn bộ ✗
  ORDER BY age        → Hash không có thứ tự ✗

Database cần range query, ORDER BY, BETWEEN → B+Tree thắng
```

### Index trong thực tế — những điều hay bị hiểu sai

```sql
-- Tạo index
CREATE INDEX idx_email ON users(email);
CREATE INDEX idx_age_name ON users(age, name);  -- composite index

-- EXPLAIN — xem database có dùng index không
EXPLAIN SELECT * FROM users WHERE email = 'alice@example.com';
-- "Index Scan using idx_email" ← đang dùng index ✓
-- "Seq Scan" ← full table scan, cần thêm index ✗
```

**Composite index — thứ tự columns quan trọng**:
```sql
-- Index (age, name)
-- Dùng được cho:
WHERE age = 25                      ✓ (prefix match)
WHERE age = 25 AND name = 'Alice'   ✓ (full match)
WHERE age > 20 AND age < 30         ✓ (range trên cột đầu)

-- KHÔNG dùng được cho:
WHERE name = 'Alice'                ✗ (bỏ qua cột đầu)
-- Giống tìm trong danh bạ sắp theo họ-tên: có họ mà không có họ đầu thì không tìm được
```

**Index làm chậm write**:
```
Mỗi INSERT/UPDATE/DELETE → phải update tất cả B+Tree index
Bảng có 5 indexes → 1 write = 5 B+Tree updates

→ Đừng tạo index thừa
→ Index trên cột ít thay đổi (email, phone) tốt hơn cột thay đổi nhiều
```

### Clustered vs Non-clustered Index

```
Clustered Index (InnoDB Primary Key):
  Leaf node = actual row data
  Rows được sắp xếp vật lý theo PK
  → Primary key lookup: chỉ 1 B+Tree traversal

Non-clustered (Secondary) Index:
  Leaf node = PK value (không phải data)
  → Secondary key lookup: 2 lần traversal (secondary → PK → data)
  → "Double lookup" hay gọi là "bookmark lookup"

Covering Index (tối ưu):
  Index chứa tất cả columns mà query cần
  → Không cần lookup data row
  CREATE INDEX idx_cover ON orders(user_id, status, created_at);
  SELECT status, created_at FROM orders WHERE user_id = 1;
  → Chỉ đọc index, không đọc bảng → nhanh hơn đáng kể
```

---

## 2. LSM Tree — Khi write quá nhiều

### Vấn đề cần giải quyết

IoT sensor ghi 100,000 measurements/giây. Log system nhận 1 triệu events/giây. Với B+Tree:

```
Mỗi INSERT → tìm đúng leaf node (random disk seek) → update in-place
HDD: random I/O = ~100-200 IOPS → 100,000 inserts/s = không thể

Cần: Cấu trúc biến random writes → sequential writes
Sequential write tốt hơn random write:
  HDD: ~200 IOPS random  vs ~200 MB/s sequential = 1000x khác biệt
  SSD: ~100K IOPS random vs ~500 MB/s sequential = 5-10x khác biệt
```

> **Hình dung**: Giống 2 cách làm việc trong văn phòng giấy tờ.
> - B+Tree: Mỗi có thông tin mới → tìm đúng trang trong hồ sơ → sửa trực tiếp. Chính xác nhưng mất thời gian tìm kiếm.
> - LSM Tree: Tất cả thông tin mới ghi vào cuối một quyển nháp (append). Cuối ngày, sắp xếp quyển nháp rồi mới cập nhật hồ sơ chính thức. Ghi rất nhanh, nhưng đọc phải kiểm tra cả nháp lẫn hồ sơ.

### LSM Tree — Cách hoạt động từng bước

```
Write path (rất nhanh):
  1. Ghi vào WAL (Write-Ahead Log) — sequential write xuống disk
     → Đảm bảo không mất data nếu crash
  2. Ghi vào MemTable — sorted structure trong RAM
     → Không có disk I/O

  Khi MemTable đầy (vài MB):
  3. Flush MemTable → SSTable (Sorted String Table) trên disk
     → Sequential write → nhanh

Background (compaction):
  4. Merge các SSTables nhỏ thành SSTable lớn hơn
     → Xóa tombstones (deleted keys)
     → Tối ưu cho read

Read path (phức tạp hơn):
  1. Check MemTable (newest)
  2. Check SSTable Level 0 (newer)
  3. Check SSTable Level 1 (older)
  ...
  → Phải check nhiều nơi → read chậm hơn B+Tree
  → Bloom Filter giúp skip SSTables không chứa key (xem phần 4)
```

### Trade-off so với B+Tree

| | B+Tree | LSM Tree |
|--|--------|----------|
| Write | Chậm (random I/O) | Nhanh (sequential I/O) |
| Read | Nhanh (ít I/O) | Chậm hơn (check nhiều levels) |
| Disk space | Compact | Nhiều hơn (trước compaction) |
| CPU | Thấp | Cao hơn (compaction) |
| Use case | OLTP, read-heavy | Write-heavy, time-series |

### Ai dùng LSM Tree trong thực tế

```
RocksDB   → Facebook, được dùng trong: MyRocks (MySQL), TiKV (TiDB)
Cassandra → MemTable + SSTable, dùng cho write-heavy workload
HBase     → Hadoop ecosystem, large-scale data
LevelDB   → Google, embedded key-value (Chrome, Bitcoin node)
BadgerDB  → Go implementation, dùng trong Dgraph

Khi nào nên chọn Cassandra (LSM) thay vì MySQL (B+Tree)?
  - Write throughput quan trọng hơn read latency
  - Time-series data (sensor, log, event)
  - Không cần ACID transaction phức tạp
  - Scale across nhiều nodes
```

---

## 3. Skip List — Redis Sorted Set

### Vấn đề cần giải quyết

Cần một data structure hỗ trợ:
- **Insert/Delete/Search**: O(log N)
- **Range query theo score**: "lấy top 10", "lấy tất cả có score từ 1000-2000"
- **Concurrent access**: nhiều writer đồng thời

B+Tree có thể làm được, nhưng:
```
B+Tree insert/delete cần rebalancing (rotation, split, merge)
→ Phức tạp khi implement lock-free (concurrent) version
→ Cần lock cả subtree → bottleneck

Skip List insert/delete chỉ cần update pointers cục bộ
→ Dễ implement lock-free với CAS (Compare-And-Swap)
→ Concurrent performance tốt hơn
```

> **Hình dung**: Tìm nhà số 357 trên phố dài. Thay vì đi từng nhà, có hệ thống biển hiệu 3 tầng: tầng cao chỉ đánh mỗi 100 số (100, 200, 300...), tầng giữa mỗi 20 số, tầng đường chỉ mỗi nhà. Bước nhảy: nhìn tầng cao thấy 300 → xuống tầng giữa tìm 340 → đi từng nhà đến 357. Skip List là "hệ thống biển hiệu nhiều tầng" đó.

### Cấu trúc Skip List

```
Level 3: [1] ─────────────────────────> [50] ──────────> [NULL]
Level 2: [1] ──────> [20] ─────────────> [50] ──> [70] → [NULL]
Level 1: [1] ──> [10] ──> [20] ──> [30] ──> [50] ──> [70] → [NULL]
Level 0: [1] → [5] → [10] → [15] → [20] → [25] → [30] → ... (all nodes)

Tìm 25:
  Level 3: 1 → 50 (quá lớn, xuống tầng dưới tại node 1)
  Level 2: 1 → 20 → 50 (quá lớn, xuống tầng dưới tại node 20)
  Level 1: 20 → 30 (quá lớn, xuống tầng dưới tại node 20)
  Level 0: 20 → 25 ← tìm thấy!
```

### Thực hành — Redis Sorted Set trong thực tế

```bash
# Leaderboard game online
redis-cli

# Thêm player với điểm
ZADD leaderboard 1500 "player:alice"
ZADD leaderboard 2300 "player:bob"
ZADD leaderboard 1800 "player:charlie"
ZADD leaderboard 2100 "player:diana"

# Top 3 players (rank cao nhất)
ZREVRANGE leaderboard 0 2 WITHSCORES
# 1) "player:bob"      2300
# 2) "player:diana"    2100
# 3) "player:charlie"  1800

# Rank của alice (0-indexed từ thấp đến cao)
ZREVRANK leaderboard "player:alice"     # → 3 (hạng 4 từ trên)

# Players có điểm từ 1700 đến 2200
ZRANGEBYSCORE leaderboard 1700 2200 WITHSCORES

# Cập nhật điểm (incremental)
ZINCRBY leaderboard 500 "player:alice"  # alice +500 điểm

# Tất cả operations: O(log N)
# 1 triệu players: log₂(1M) ≈ 20 bước → vẫn cực nhanh
```

**Các use case thực tế của Sorted Set**:
```
- Leaderboard / ranking
- Rate limiting (sliding window: member=timestamp, score=timestamp)
- Task queue có priority (score=priority)
- Autocomplete (prefix search)
- "Người dùng online gần đây" (score=unix timestamp)
```

---

## 4. Bloom Filter — Loại nhanh cái chắc chắn sai

### Vấn đề cần giải quyết

Cassandra có 100 SSTables trên disk. Query `SELECT * FROM users WHERE id = 'xyz'`:
```
Phải check từng SSTable một: "Key xyz có trong SSTable này không?"
→ 100 disk reads chỉ để tìm 1 key
→ Nếu key không tồn tại: lãng phí 100 disk reads

Cần: Cách check nhanh "Key này CHẮC CHẮN không có trong SSTable này"
→ Nếu chắc chắn không có → skip, không cần đọc disk
```

> **Hình dung**: Bảo vệ hộp đêm nhìn mặt khách — không nhớ hết 100.000 thành viên nhưng nhớ "đặc điểm tổng hợp". Không khớp bất kỳ đặc điểm nào → chắc chắn không phải thành viên, mời ra ngay. Khớp → CÓ THỂ là thành viên, phải kiểm tra thẻ thật. Bloom Filter chỉ đảm bảo loại đúng "chắc chắn không" — không đảm bảo "chắc chắn có".

### Cơ chế hoạt động

```
Cấu trúc: Mảng bit kích thước m + k hàm hash

INSERT "alice@example.com":
  hash1("alice") = 3  → bit[3] = 1
  hash2("alice") = 7  → bit[7] = 1
  hash3("alice") = 12 → bit[12] = 1

INSERT "bob@example.com":
  hash1("bob") = 3   → bit[3] = 1 (đã set)
  hash2("bob") = 5   → bit[5] = 1
  hash3("bob") = 9   → bit[9] = 1

CHECK "charlie@example.com":
  hash1("charlie") = 3  → bit[3] = 1 ✓ (nhưng do alice và bob set)
  hash2("charlie") = 5  → bit[5] = 1 ✓ (do bob set)
  hash3("charlie") = 11 → bit[11] = 0 ✗
  → Kết quả: "DEFINITELY NOT EXISTS" ← chính xác 100%

CHECK "alice@example.com":
  hash1 = 3 → 1 ✓
  hash2 = 7 → 1 ✓
  hash3 = 12 → 1 ✓
  → Kết quả: "POSSIBLY EXISTS" ← phải verify bằng actual lookup
```

### Tính chất quan trọng

```
False Negative: KHÔNG BAO GIỜ xảy ra
  "Definitely not exists" → chắc chắn không có ← đây là giá trị cốt lõi

False Positive: CÓ THỂ xảy ra
  "Possibly exists" nhưng thực ra không có
  Tỉ lệ phụ thuộc vào kích thước mảng và số phần tử

Với 1 triệu elements, false positive rate 1%:
  Mảng bit: ~1MB RAM  (so với lưu 1M email strings: ~30MB)
  → 30x tiết kiệm RAM
```

### Tình huống thực tế

**Cassandra đọc data**:
```
Trước khi đọc SSTable → check Bloom Filter
  "Key này có CHẮC CHẮN không có trong SSTable không?"
  → Nếu có → skip SSTable (không đọc disk)
  → Nếu "có thể có" → đọc disk để confirm

Kết quả: giảm ~90% unnecessary disk reads cho non-existent keys
```

**Chrome Safe Browsing**:
```
Vấn đề: kiểm tra URL có độc hại không
Không muốn gửi mọi URL lên Google (privacy)
Không thể lưu toàn bộ blacklist local (hàng triệu URLs)

Giải pháp:
  1. Bloom Filter local (~10MB) chứa hash của URLs độc hại
  2. Check URL → "Possibly dangerous" → gửi lên Google để verify
  3. "Definitely safe" → không cần gọi server

→ 99%+ URLs safe → 99%+ requests không cần network call
```

**Rate limiting / Deduplication**:
```python
# "Email này đã từng được gửi welcome email chưa?"
# Không cần query database 100M records

from pybloom_live import BloomFilter

sent_emails = BloomFilter(capacity=100_000_000, error_rate=0.001)

def send_welcome_email(email):
    if email in sent_emails:
        # Có thể là false positive nhưng xác suất 0.1%
        # → Check database chỉ khi bloom filter nói "có thể đã gửi"
        if db.check_already_sent(email):
            return  # đã gửi rồi

    send_email(email)
    sent_emails.add(email)
    db.mark_sent(email)
```

---

## 5. Consistent Hashing — Thêm/xóa node không gây hỗn loạn

### Vấn đề cần giải quyết

Cache cluster có 3 nodes: Node 0, 1, 2. Key → node: `hash(key) % 3`

```
"user:1001" → hash = 4567 → 4567 % 3 = 1 → Node 1  ✓
"user:1002" → hash = 8901 → 8901 % 3 = 0 → Node 0  ✓

Giờ thêm Node 3 (4 nodes): hash(key) % 4

"user:1001" → hash = 4567 → 4567 % 4 = 3 → Node 3  ← MISS! (trước là Node 1)
"user:1002" → hash = 8901 → 8901 % 4 = 1 → Node 1  ← MISS! (trước là Node 0)

Hầu hết keys phải di chuyển sang node khác
→ Thundering herd: toàn bộ cache miss cùng lúc → database sập
```

> **Hình dung**: 3 kho hàng phục vụ khách theo vùng địa lý. Kho thứ 4 mở → chỉ khách gần kho 4 chuyển sang, còn lại không đổi. Simple hashing thì giống chia lại toàn bộ địa giới → tất cả khách phải chuyển kho cùng lúc → hỗn loạn.

### Consistent Hashing — Cơ chế

```
Hash ring: vòng tròn từ 0 đến 2^32

  Node B (hash("NodeB") = 100)
       ↗
  ─────────────────────
  ↑                   ↓
Node A              Node C
(hash=10)           (hash=200)
  ─────────────────────
       ↘
  (vòng quay tiếp về 0)

Mapping key → node:
  hash(key) → vị trí trên ring
  → Đi chiều kim đồng hồ, gặp node đầu tiên → đó là node chứa key

Thêm Node D (hash=150, giữa B và C):
  Keys có hash từ 101-150 chuyển từ C sang D
  Keys khác không thay đổi
  → Chỉ ~K/N keys phải migrate (K=total keys, N=số nodes)
```

### Virtual Nodes — Giải quyết phân phối không đều

```
Vấn đề: 3 nodes trên ring → phân phối có thể lệch
  Node A: hash 0-100     → chịu 10% ring
  Node B: hash 100-200   → chịu 10% ring
  Node C: hash 200-4B    → chịu 80% ring ← quá tải!

Giải pháp: Mỗi node được map tới 100-200 điểm trên ring (virtual nodes)
  Node A → hash("NodeA:1")=15, hash("NodeA:2")=543, hash("NodeA:3")=1023...
  → Phân phối đều hơn

Node die → load tự phân tán đều sang nhiều nodes (không dồn về 1 node)
```

### Thực tế với Redis Cluster

```bash
# Redis Cluster dùng biến thể: 16384 hash slots
# hash_slot = CRC16(key) % 16384

# 3 nodes:
# Node 1: slots 0-5460
# Node 2: slots 5461-10922
# Node 3: slots 10923-16383

# Kiểm tra key sẽ vào slot nào
redis-cli cluster keyslot "user:1001"
# → 10434 → Node 2

# Kiểm tra cluster info
redis-cli cluster info
redis-cli cluster nodes

# Thêm node mới (chỉ migrate 1/N slots)
redis-cli --cluster add-node new_host:6379 existing_host:6379
redis-cli --cluster reshard existing_host:6379
```

---

## 6. Ring Buffer — Throughput cao, zero allocation

### Vấn đề cần giải quyết

Message queue truyền thống (LinkedList + Lock):
```
Producer → lock → add to tail → unlock
Consumer → lock → remove from head → unlock

Vấn đề:
  - Lock contention: producer và consumer tranh lock → serialize
  - Heap allocation: mỗi message = 1 object được new() trên heap → GC pressure
  - Cache miss: LinkedList nodes nằm rải rác trong heap → CPU cache không hiệu quả

Cần: Queue không cần lock, không allocation, cache-friendly
```

> **Hình dung**: Băng chuyền hành lý sân bay — chạy vòng tròn liên tục, hành lý mới đặt lên một đầu, hành khách lấy ở đầu kia. Kích thước cố định, pre-allocated, không cần cấp phát thêm chỗ — chỉ 2 con trỏ head/tail chạy vòng quanh.

### Ring Buffer — Cơ chế

```
Khởi tạo: mảng kích thước N, pre-allocated
  [_][_][_][_][_][_][_][_]
   0  1  2  3  4  5  6  7
   ↑head                ↑tail

Producer ghi vào tail:
  [A][B][C][_][_][_][_][_]
   ↑head        ↑tail

Consumer đọc từ head:
  [_][_][C][_][_][_][_][_]
            ↑head  ↑tail

Khi tail = 7, tiếp theo wrap around về 0:
  tail = (tail + 1) % N
```

**Lock-free với single producer/consumer**:
```
Chỉ cần 2 atomic integers: head và tail
Producer: chỉ ghi tail (không đụng head)
Consumer: chỉ ghi head (không đụng tail)
→ Không cần lock (memory barrier đủ)

Multi-producer: cần CAS (Compare-And-Swap) để claim slot
```

### LMAX Disruptor — Ring Buffer thực chiến

```java
// Disruptor: Ring buffer cho financial trading system
// Throughput: ~25 million messages/sec

// Sai lầm hay gặp: False Sharing
// Nếu head và tail cùng cache line (64 bytes):
//   CPU 1 update head → invalidate cache line của CPU 2 (đang đọc tail)
//   CPU 2 phải refetch → cache thrashing

// Disruptor fix bằng padding:
class Sequence {
    long p1, p2, p3, p4, p5, p6, p7;  // padding
    volatile long value;
    long p9, p10, p11, p12, p13, p14;  // padding
}
// → head và tail nằm ở cache line khác nhau
```

### Kafka và Ring Buffer

```
Kafka partition = append-only log (tương tự ring buffer trên disk)
Nhưng khác ring buffer:
  - Retention policy thay vì size limit (không overwrite, giữ theo thời gian)
  - Multiple consumers đọc độc lập (mỗi consumer group có offset riêng)
  - Consumer tự quản lý offset

Kafka page cache:
  Write → OS page cache (in-memory ring-buffer-like structure)
  Background flush xuống disk
  Read gần đây → từ page cache, không đụng disk

→ Đây là lý do tại sao Kafka cần nhiều RAM:
  Càng nhiều RAM → page cache lớn hơn → read hit cache nhiều hơn → nhanh hơn
```

---

## 7. Merkle Tree — Verify mà không cần download toàn bộ

### Vấn đề cần giải quyết

Bạn download file 10GB. Muốn verify file có bị corrupt không:
```
Cách đơn giản: MD5/SHA256 toàn bộ file
  → Nếu sai: phải download lại toàn bộ 10GB

Cần: Biết CHÍNH XÁC phần nào bị corrupt để chỉ download lại phần đó
```

Hai Cassandra nodes cần sync data. Không biết bao nhiêu records khác nhau:
```
Cách đơn giản: gửi toàn bộ data để compare
  → Network và I/O overwhelming

Cần: Cách so sánh data lượng lớn với minimal network transfer
```

> **Hình dung**: Kiểm kê kho 10.000 mặt hàng. Thay vì kiểm từng thứ, chia kho thành 10 khu, mỗi khu tính tổng kiểm (checksum). Khu nào khác → đào sâu vào khu đó, chia thành 10 kệ, tính checksum kệ... Chỉ cần log₁₀(10.000) = 4 bước là tìm đúng mặt hàng sai. Merkle Tree là hệ thống checksum phân cấp đó.

### Cấu trúc Merkle Tree

```
                [Root Hash]
               H(H12 + H34)
              /             \
        [H12]               [H34]
       H(H1+H2)           H(H3+H4)
       /      \            /      \
    [H1]    [H2]       [H3]    [H4]
    H(D1)   H(D2)      H(D3)   H(D4)
      |       |           |       |
     D1      D2          D3      D4   ← Data blocks

Thay đổi D2:
  H2 thay đổi → H12 thay đổi → Root Hash thay đổi
  Nhìn Root Hash khác → biết có thay đổi
  Traverse xuống → tìm đúng D2 bị thay đổi
```

### Verify 1 phần tử — Merkle Proof

```
Chứng minh D2 thuộc về cây với Root Hash RH:
  Chỉ cần: H1, H34, RH (3 hashes thay vì toàn bộ tree)

  1. Tính H2 = hash(D2)
  2. Tính H12 = hash(H1 + H2)    ← H1 được cung cấp
  3. Tính RH' = hash(H12 + H34)  ← H34 được cung cấp
  4. So sánh RH' với RH

  → O(log N) hashes để verify 1 element
  → Bitcoin light client chỉ cần 80 bytes/block header để verify transaction
     (thay vì download toàn bộ block ~1MB)
```

### Ai dùng Merkle Tree trong thực tế

**Git** — Không thể fake commit history:
```bash
# Mỗi commit = Merkle tree của toàn bộ codebase
git cat-file -p HEAD
# tree abc123      ← root tree hash
# parent def456   ← parent commit
# author Alice ...
# Sửa 1 file → hash file đó thay đổi → tree hash thay đổi → commit hash thay đổi

# So sánh 2 commits hiệu quả
git diff HEAD~5 HEAD
# Git chỉ traverse những node khác hash → không cần compare từng file
```

**Cassandra — Anti-entropy repair**:
```
Mỗi node xây Merkle Tree cho từng token range của mình
Định kỳ: Node A và Node B so sánh Merkle Tree
  Root hash khác → traverse xuống → tìm range cụ thể bị lệch
  Chỉ sync data trong range đó

→ Thay vì gửi toàn bộ data để compare
→ Chỉ cần gửi O(log N) hashes để tìm ra sự khác biệt
```

---

## Tổng kết — Chọn đúng tool

| Vấn đề | Data Structure | Dùng ở đâu |
|--------|---------------|------------|
| Tìm nhanh + range query trên disk | B+Tree | MySQL/Postgres index |
| Write throughput cao | LSM Tree | Cassandra, RocksDB |
| Sorted set + range by score | Skip List | Redis Sorted Set |
| Loại nhanh "chắc chắn không có" | Bloom Filter | Cassandra SSTable, Chrome |
| Thêm/xóa cache node không gây storm | Consistent Hashing | Redis Cluster, Memcached |
| High-throughput queue, no GC | Ring Buffer | Kafka, LMAX Disruptor |
| Verify integrity + sync hiệu quả | Merkle Tree | Git, Cassandra repair |

---

## Checklist hoàn thành Phase 0.3

- [ ] Giải thích được tại sao B+Tree tốt hơn Binary Tree cho database (disk I/O)
- [ ] Biết tại sao `WHERE name = 'Alice'` không dùng được index `(age, name)`
- [ ] Giải thích trade-off LSM Tree vs B+Tree, khi nào chọn cái nào
- [ ] Dùng Redis Sorted Set để implement leaderboard
- [ ] Giải thích Bloom Filter: false positive là gì, false negative là gì, tại sao useful
- [ ] Giải thích vấn đề của simple hashing khi thêm node và consistent hashing giải quyết thế nào
- [ ] Giải thích tại sao Git không thể fake commit history (liên hệ Merkle Tree)
- [ ] Với mỗi tool (Cassandra, Redis, Kafka, Git) — biết data structure nào bên dưới và tại sao chọn nó
