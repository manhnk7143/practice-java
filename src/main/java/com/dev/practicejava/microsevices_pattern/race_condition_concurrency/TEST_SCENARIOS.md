# Scenario 2 — Test Scenarios

> **Context:** Flash sale bán 100 voucher nhưng phát ra 137 cái (race condition / overselling bug).  
> **Base URL:** `http://localhost:1998`  
> **Tool gợi ý:** JMeter, Apache Bench (`ab`), hoặc bất kỳ HTTP client nào hỗ trợ concurrent request.

---

## Endpoint map

| Endpoint | Strategy | Voucher gợi ý |
|---|---|---|
| `POST /test/ms-partten/voucher/naive/{code}` | No lock — reproduces bug | VOUCHER001 |
| `POST /test/ms-partten/voucher/pessimistic/{code}` | SELECT FOR UPDATE | VOUCHER005 |
| `POST /test/ms-partten/voucher/optimistic/{code}` | @Version optimistic lock | VOUCHER006 |
| `POST /test/ms-partten/voucher/redisson/{code}` | Redisson RLock | VOUCHER007 |
| `POST /test/ms-partten/voucher/redis-incr/{code}` | RAtomicLong INCR | VOUCHER001 |
| `POST /test/ms-partten/voucher/idempotent/{code}` | RBucket SET NX | VOUCHER003/008/009 |
| `POST /test/ms-partten/voucher/sync-counter/{code}` | Re-sync Redis counter từ DB | bất kỳ |

---

## Q1 — Reproduce bug (no lock)

### TC-01 · Naive: race condition → used_count vượt limit

**Voucher:** VOUCHER001 (limit=100, used=0, ACTIVE)  
**Tool:** 200 concurrent threads

```
POST /test/ms-partten/voucher/naive/VOUCHER001
```

| | |
|---|---|
| **Input** | 200 request đồng thời, không header đặc biệt |
| **Expected HTTP** | Mix 200 OK + 500 (một số thread bị exception) |
| **Expected DB** | `used_count > 100` (overselling xảy ra) |
| **Assert** | `SELECT used_count FROM vouchers WHERE code='VOUCHER001'` → kết quả > 100 |
| **Goal** | Xác nhận race condition tồn tại trước khi áp giải pháp fix |

---

## Q2 — Fix strategies (4 cách)

### TC-02 · Pessimistic lock (SELECT FOR UPDATE)

**Voucher:** VOUCHER005 (limit=5, used=2, còn 3 lượt, FIXED_AMOUNT 50K)

```
POST /test/ms-partten/voucher/pessimistic/VOUCHER005
```

| | |
|---|---|
| **Input** | 50 request đồng thời |
| **Expected HTTP** | Đúng 3 request → 200 OK; 47 request còn lại → 500 (`DepletedException`) |
| **Expected DB** | `used_count = 5`, `status = 'DEPLETED'` |
| **Assert** | `SELECT used_count, status FROM vouchers WHERE code='VOUCHER005'` → `5 / DEPLETED` |

---

### TC-03 · Optimistic lock (@Version)

**Voucher:** VOUCHER006 (limit=10, used=5, còn 5 lượt, FIXED_AMOUNT 100K)

```
POST /test/ms-partten/voucher/optimistic/VOUCHER006
```

| | |
|---|---|
| **Input** | 50 request đồng thời |
| **Expected HTTP** | Đúng 5 request → 200 OK; phần còn lại → 409/500 (`ObjectOptimisticLockingFailureException`) |
| **Expected DB** | `used_count = 10`, `status = 'DEPLETED'` |
| **Ghi chú** | Caller phải retry khi nhận `OptimisticLockingFailure`; không retry → dưới 5 success cũng là hành vi đúng (không over) |

---

### TC-04 · Redisson RLock (distributed lock)

**Voucher:** VOUCHER007 (limit=20, used=10, còn 10 lượt, PERCENTAGE 30%)

```
POST /test/ms-partten/voucher/redisson/VOUCHER007
```

| | |
|---|---|
| **Input** | 100 request đồng thời |
| **Expected HTTP** | Đúng 10 request → 200 OK; 90 request còn lại → 500 (`DepletedException` hoặc `"Could not acquire lock"`) |
| **Expected DB** | `used_count = 20`, `status = 'DEPLETED'` |
| **Ghi chú** | Lock `waitTime=3s` — request chờ quá 3s sẽ fail với "Could not acquire lock" thay vì đợi mãi |

---

### TC-05 · Redis INCR counter

**Voucher:** VOUCHER001 (reset về `used=0, status=ACTIVE` trước khi test)

```
POST /test/ms-partten/voucher/redis-incr/VOUCHER001
```

| | |
|---|---|
| **Input** | 200 request đồng thời |
| **Expected HTTP** | Đúng 100 request → 200 OK; 100 request còn lại → 500 (`DepletedException`) |
| **Expected DB** | `used_count = 100`, `status = 'DEPLETED'` |
| **Expected Redis** | `GET voucher:counter:VOUCHER001` → `"100"` |
| **Ghi chú** | `INCR` là atomic — không bao giờ over 100 ngay cả khi 200 thread đồng thời |

---

## Q3 — Scale / High-demand test

### TC-06 · Scale: tranh 5 slot cuối (50k req / 5s)

**Voucher:** VOUCHER010 (limit=100, used=95, còn 5 lượt)

```
POST /test/ms-partten/voucher/pessimistic/VOUCHER010
   hoặc
POST /test/ms-partten/voucher/redis-incr/VOUCHER010
```

| | |
|---|---|
| **Input** | 500 request đồng thời |
| **Expected** | Đúng 5 SUCCESS; `used_count = 100`, `status = 'DEPLETED'` |

---

### TC-07 · Scale: tranh 2 slot cuối

**Voucher:** VOUCHER011 (limit=100, used=98, còn 2 lượt)

| | |
|---|---|
| **Input** | 500 request đồng thời |
| **Expected** | Đúng 2 SUCCESS; `used_count = 100`, `status = 'DEPLETED'` |

---

### TC-08 · Scale: tranh 1 slot cuối (hardest)

**Voucher:** VOUCHER012 (limit=100, used=99, còn 1 lượt)

| | |
|---|---|
| **Input** | 500 request đồng thời |
| **Expected** | Đúng 1 SUCCESS; `used_count = 100`, `status = 'DEPLETED'` |
| **Goal** | Mọi giải pháp lock phải pass case này: chỉ 1 winner, không over, không under |

---

### TC-09 · Burst: flash sale 2 tiếng (benchmark throughput)

**Voucher:** VOUCHER013 (limit=20, 2h window) và VOUCHER014 (limit=100, 2h window)

| | |
|---|---|
| **Input** | Gửi đủ request để fill hết limit trong 2h |
| **Expected** | `used_count == usage_limit`, không quá, `status = 'DEPLETED'` |
| **Goal** | Đo throughput của từng strategy (Redis INCR nhanh hơn DB lock?) |

---

## Q4 — Redis crash & recovery

### TC-10 · Redis crash → fallback về DB

**Voucher:** VOUCHER015 (limit=100, 5-minute window)  
**Điều kiện:** Redis đang chạy, đã có counter trong Redis

```
# Bước 1: claim bình thường (populate Redis counter)
POST /test/ms-partten/voucher/redis-incr/VOUCHER015

# Bước 2: kill Redis
docker stop redis

# Bước 3: tiếp tục claim (phải fallback về pessimistic DB lock)
POST /test/ms-partten/voucher/redis-incr/VOUCHER015
```

| | |
|---|---|
| **Expected khi Redis down** | 200 OK — service fallback về `claimPessimistic` |
| **Expected DB** | `used_count` tăng đúng, không mất claim |
| **Expected Log** | `[REDIS_INCR] Redis error '...', fallback to pessimistic` |

---

### TC-11 · Redis restart → sync counter từ DB

**Voucher:** VOUCHER016 (limit=100, 30-minute window)

```
# Bước 1: claim 10 lượt khi Redis còn sống
POST /test/ms-partten/voucher/redis-incr/VOUCHER016  (x10)

# Bước 2: restart Redis (counter mất)
docker stop redis && docker start redis

# Bước 3: sync lại counter từ DB
POST /test/ms-partten/voucher/sync-counter/VOUCHER016

# Bước 4: tiếp tục claim
POST /test/ms-partten/voucher/redis-incr/VOUCHER016
```

| | |
|---|---|
| **Expected sau sync** | `GET voucher:counter:VOUCHER016` → `"10"` (bằng DB.used_count) |
| **Expected claim tiếp theo** | Counter tiếp tục từ 11, không reset về 0 hay nhảy về 100 |

---

## Q5 — Idempotency (same userId không claim 2 lần)

> Tất cả case dưới dùng endpoint `/idempotent/{code}` với header `X-User-Id`.

### TC-12 · Double-click: 1 slot, 2 request cùng lúc

**Voucher:** VOUCHER003 (limit=1, used=0)

```
POST /test/ms-partten/voucher/idempotent/VOUCHER003
Header: X-User-Id: 42
```

| | |
|---|---|
| **Input** | 2 request đồng thời, cùng userId=42 |
| **Expected** | 1 request → 200 `{"success":true,...}`; 1 request → 500 `AlreadyClaimedException` |
| **Expected DB** | `used_count = 1`, `status = 'DEPLETED'` |
| **Expected Redis** | Key `voucher:idempotent:VOUCHER003:42` tồn tại với value `"1"` |

---

### TC-13 · Idempotency: cùng userId, 2 request tuần tự

**Voucher:** VOUCHER008 (limit=5, used=0)

```
# Request 1
POST /test/ms-partten/voucher/idempotent/VOUCHER008
Header: X-User-Id: 99

# Request 2 (cùng userId, sau đó)
POST /test/ms-partten/voucher/idempotent/VOUCHER008
Header: X-User-Id: 99
```

| | |
|---|---|
| **Expected request 1** | 200 OK, `used_count = 1` |
| **Expected request 2** | 500 `AlreadyClaimedException: "User 99 already claimed voucher: VOUCHER008"` |
| **Expected DB** | `used_count = 1` (không tăng lần 2) |

---

### TC-14 · Idempotency: nhiều userId khác nhau

**Voucher:** VOUCHER008 (limit=5, used=0)

```
POST /test/ms-partten/voucher/idempotent/VOUCHER008  (userId=1)
POST /test/ms-partten/voucher/idempotent/VOUCHER008  (userId=2)
POST /test/ms-partten/voucher/idempotent/VOUCHER008  (userId=3)
```

| | |
|---|---|
| **Expected** | Cả 3 đều 200 OK, `used_count = 3` |
| **Ghi chú** | Key idempotent là `voucherCode:userId` — userId khác nhau không block nhau |

---

### TC-15 · Idempotency + 1 slot: race giữa 2 userId khác nhau

**Voucher:** VOUCHER009 (limit=1, used=0, FIXED_AMOUNT 500K)

```
POST /test/ms-partten/voucher/idempotent/VOUCHER009  (userId=1) ┐ đồng thời
POST /test/ms-partten/voucher/idempotent/VOUCHER009  (userId=2) ┘
```

| | |
|---|---|
| **Expected** | 1 request → 200 OK; 1 request → 500 `DepletedException` |
| **Expected DB** | `used_count = 1`, `status = 'DEPLETED'` |

---

## Q6 — Validation rejection

> Các case dưới không cần concurrent — 1 request đơn là đủ.

### TC-16 · Voucher DEPLETED

| Voucher | Input | Expected |
|---|---|---|
| VOUCHER017 | `POST /voucher/pessimistic/VOUCHER017` | 500 `DepletedException: "Voucher depleted: VOUCHER017"` |
| VOUCHER018 | `POST /voucher/pessimistic/VOUCHER018` | 500 `DepletedException` |
| VOUCHER019 | `POST /voucher/pessimistic/VOUCHER019` | 500 `DepletedException` (limit=1, used=1) |
| VOUCHER020 | `POST /voucher/pessimistic/VOUCHER020` | 500 `DepletedException` — check status trước, không skip vì còn hạn ngày |

---

### TC-17 · Voucher EXPIRED

| Voucher | Input | Expected |
|---|---|---|
| VOUCHER021 | `POST /voucher/pessimistic/VOUCHER021` | 500 `ExpiredException: "Voucher expired: VOUCHER021"` |
| VOUCHER022 | `POST /voucher/pessimistic/VOUCHER022` | 500 `ExpiredException` |
| VOUCHER023 | `POST /voucher/pessimistic/VOUCHER023` | 500 `ExpiredException` — boundary: hết hạn đúng 1 ngày trước |
| VOUCHER024 | `POST /voucher/pessimistic/VOUCHER024` | 500 `ExpiredException` — còn quota nhưng phải reject do hết hạn |

---

### TC-18 · Voucher INACTIVE

| Voucher | Input | Expected |
|---|---|---|
| VOUCHER025 | `POST /voucher/pessimistic/VOUCHER025` | 500 `InactiveException: "Voucher inactive: VOUCHER025"` |
| VOUCHER026 | `POST /voucher/pessimistic/VOUCHER026` | 500 `InactiveException` |
| VOUCHER027 | `POST /voucher/pessimistic/VOUCHER027` | 500 `InactiveException` — limit=NULL không được throw NPE trước khi check status |
| VOUCHER028 | `POST /voucher/pessimistic/VOUCHER028` | 500 `InactiveException` — used=0, chưa dùng lần nào |

---

## Edge cases

### TC-19 · Unlimited quota (limit=NULL) — không NPE

**Voucher:** VOUCHER029 (limit=NULL, used=5000, ACTIVE)

```
POST /test/ms-partten/voucher/pessimistic/VOUCHER029
```

| | |
|---|---|
| **Expected** | 200 OK — skip quota check, `used_count = 5001` |
| **Assert** | Không throw `NullPointerException` khi so sánh `usageLimit` |

---

### TC-20 · Giảm 100% (discount=100%)

**Voucher:** VOUCHER030 (limit=1, used=0, PERCENTAGE 100%)

```
POST /test/ms-partten/voucher/pessimistic/VOUCHER030
```

| | |
|---|---|
| **Expected** | 200 OK, `used_count = 1`, `status = 'DEPLETED'` |
| **Ghi chú** | Khi implement `calculateDiscount`: finalPrice = 0, không âm |

---

### TC-21 · Min order không đạt (chưa implement calculateDiscount)

**Voucher:** VOUCHER031 (min_order=10,000,000, PERCENTAGE 20%)

> ⚠ `claim*` hiện tại không check min_order — sẽ cần khi implement `applyVoucher`.

| | |
|---|---|
| **Expected hiện tại** | 200 OK (claim thành công, chưa check min_order) |
| **Expected sau khi implement** | 400/500 `MinOrderNotMetException` nếu order < 10M |

---

### TC-22 · Voucher chưa bắt đầu (valid_from tương lai)

**Voucher:** VOUCHER033 (valid_from = ngày mai, status=ACTIVE)

```
POST /test/ms-partten/voucher/pessimistic/VOUCHER033
```

| | |
|---|---|
| **Expected** | 500 `NotYetValidException: "Voucher not yet valid: VOUCHER033"` |

---

### TC-23 · Flash 1 phút (race + time expiry đồng thời)

**Voucher:** VOUCHER034 (limit=50, valid window ≈ 30s còn lại)

```
POST /test/ms-partten/voucher/redis-incr/VOUCHER034  (50 concurrent threads)
```

| | |
|---|---|
| **Expected** | Một số thread → 200 OK; phần còn lại → `DepletedException` hoặc `ExpiredException` |
| **Goal** | Verify không có race giữa time check và quota check gây double-allow |

---

### TC-24 · Super Voucher (nhiều điều kiện cùng lúc)

**Voucher:** VOUCHER035 (PERCENTAGE 40%, cap=1M, min_order=5M, limit=20)

```
POST /test/ms-partten/voucher/redisson/VOUCHER035  (30 concurrent threads)
```

| | |
|---|---|
| **Expected** | Đúng 20 SUCCESS; 10 còn lại → `DepletedException` |
| **Expected DB** | `used_count = 20`, `status = 'DEPLETED'` |
| **Ghi chú** | Khi implement `calculateDiscount`: discount = min(orderAmount×40%, 1,000,000) |

---

## Thứ tự chạy test gợi ý

```
1.  TC-01  → Reproduce bug (Q1 naive) với VOUCHER001
2.  TC-02  → Pessimistic (VOUCHER005) — verify fix
3.  TC-03  → Optimistic (VOUCHER006) — verify fix
4.  TC-04  → Redisson (VOUCHER007) — verify fix
5.  TC-05  → Redis INCR (VOUCHER001 reset) — verify fix
6.  TC-06/07/08 → Scale test (VOUCHER010/011/012)
7.  TC-09  → Burst benchmark (VOUCHER013/014)
8.  TC-10  → Redis crash fallback (VOUCHER015)
9.  TC-11  → Redis recovery sync (VOUCHER016)
10. TC-12~15 → Idempotency (VOUCHER003/008/009)
11. TC-16~18 → Validation rejection (VOUCHER017~028)
12. TC-19~24 → Edge cases (VOUCHER029~035)
```

---

## DB verify helper

```sql
-- Kiểm tra kết quả sau mỗi test
SELECT code, used_count, usage_limit, status
FROM vouchers
WHERE code IN ('VOUCHER001','VOUCHER005','VOUCHER006','VOUCHER007')
ORDER BY code;

-- Reset một voucher để test lại
UPDATE vouchers SET used_count = 0, status = 'ACTIVE', version = 0
WHERE code = 'VOUCHER001';

-- Kiểm tra Redis counter khớp DB không
-- Redis CLI: GET voucher:counter:VOUCHER001
-- DB:        SELECT used_count FROM vouchers WHERE code='VOUCHER001'
```
