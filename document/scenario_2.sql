-- =============================================================
-- Scenario 2: Voucher Table Setup & Seed Data
-- Focus: "Flash sale bán 100 voucher nhưng phát ra 137 cái"
-- Test: race condition, concurrency lock, idempotency, edge cases
-- =============================================================
--
-- ╔══════════════════════════════════════════════════════════════╗
-- ║               FLOW TEST TỔNG QUAN — SCENARIO 2               ║
-- ╠══════════════════════════════════════════════════════════════╣
-- ║                                                              ║
-- ║  [Bước 1] Reproduce bug (Q1)                                 ║
-- ║  └─ Voucher : VOUCHER001 (limit=100, used=0, PERCENTAGE)     ║
-- ║  └─ Code    : claimVoucher() KHÔNG có lock                   ║
-- ║  └─ Test    : 200 thread đồng thời → assert used_count > 100 ║
-- ║  └─ Goal    : xác nhận race condition tồn tại                ║
-- ║                                                              ║
-- ║  [Bước 2] Implement & so sánh 4 cách fix (Q2)                ║
-- ║  └─ VOUCHER005 (còn 3 lượt) → Pessimistic lock               ║
-- ║  │    SELECT ... FOR UPDATE / @Lock(PESSIMISTIC_WRITE)       ║
-- ║  └─ VOUCHER006 (còn 5 lượt) → Optimistic lock                ║
-- ║  │    @Version → expect StaleObjectStateException → retry    ║
-- ║  └─ VOUCHER007 (còn 10 lượt) → Redisson RLock                ║
-- ║  │    distributed lock trước khi đọc + ghi                   ║
-- ║  └─ VOUCHER001 hoặc VOUCHER007 → Redis INCR                  ║
-- ║       INCR counter trên Redis thay vì đọc DB                 ║
-- ║  └─ Assert mỗi cách: used_count == usage_limit, không over   ║
-- ║                                                              ║
-- ║  [Bước 3] Scale test 50k req / 5s (Q3)                       ║
-- ║  └─ VOUCHER010 used=95/limit=100 → 50 thread tranh 5 slot    ║
-- ║  └─ VOUCHER011 used=98/limit=100 → 50 thread tranh 2 slot    ║
-- ║  └─ VOUCHER012 used=99/limit=100 → 50 thread tranh 1 slot    ║
-- ║  └─ VOUCHER013 Burst 20 lượt / 2h → benchmark throughput     ║
-- ║  └─ VOUCHER014 Burst 100 lượt / 2h → đo giải pháp nào nhanh  ║
-- ║  └─ Assert: #SUCCESS == số slot còn lại, không under/over    ║
-- ║                                                              ║
-- ║  [Bước 4] Redis INCR crash & recovery (Q4)                   ║
-- ║  └─ VOUCHER015 (countdown 5 phút)                            ║
-- ║  │    1. Claim bình thường → INCR Redis counter              ║
-- ║  │    2. docker stop redis  → Redis crash                    ║
-- ║  │    3. Service có fallback về DB không?                    ║
-- ║  └─ VOUCHER016 (countdown 30 phút)                           ║
-- ║       4. docker start redis → Redis restart                  ║
-- ║       5. Assert: Redis counter == DB.used_count (đã sync)    ║
-- ║                                                              ║
-- ║  [Bước 5] Idempotency / double-click (Q5)                    ║
-- ║  └─ VOUCHER003 limit=1/used=0 (PERCENTAGE)                   ║
-- ║  │    Cùng 1 userId bắn 2 request song song                  ║
-- ║  │    Assert: 1 SUCCESS + 1 REJECT, used_count = 1           ║
-- ║  └─ VOUCHER009 limit=1/used=0 (FIXED_AMOUNT)                 ║
-- ║  │    Tương tự với FIXED_AMOUNT type                         ║
-- ║  └─ VOUCHER008 limit=5/used=0                                ║
-- ║       Cùng userId gọi 2 lần, assert chỉ count 1 lần          ║
-- ║                                                              ║
-- ║  [Bước 6] Validation rejection (Q5/Q6)                       ║
-- ║  └─ VOUCHER017/018  DEPLETED  → VoucherDepletedException     ║
-- ║  └─ VOUCHER019      DEPLETED limit=1 → case sau race winner  ║
-- ║  └─ VOUCHER020      DEPLETED + còn hạn → check status TRƯỚC  ║
-- ║  └─ VOUCHER021/022  EXPIRED   → VoucherExpiredException      ║
-- ║  └─ VOUCHER023      EXPIRED boundary 1 ngày → off-by-one     ║
-- ║  └─ VOUCHER024      EXPIRED + còn quota → reject vì hết hạn  ║
-- ║  └─ VOUCHER025/026  INACTIVE  → VoucherInactiveException     ║
-- ║  └─ VOUCHER027      INACTIVE + limit=NULL → không NPE        ║
-- ║                                                              ║
-- ║  [Bước 7] Edge cases (Q2/Q3/Q6)                              ║
-- ║  └─ VOUCHER029 limit=NULL  → skip quota check, không NPE     ║
-- ║  └─ VOUCHER030 discount=100% → finalPrice = max(0, result)   ║
-- ║  └─ VOUCHER031 min_order=10M → order 5M → MinOrderException  ║
-- ║  └─ VOUCHER032 discount=0   → reject tại validation layer    ║
-- ║  └─ VOUCHER033 valid_from tương lai → NotYetValidException   ║
-- ║  └─ VOUCHER034 flash 1 phút → race: hết giờ + hết quota cùng ║
-- ║  └─ VOUCHER035 Super Voucher → test tất cả rule 1 lần        ║
-- ║                                                              ║
-- ╠══════════════════════════════════════════════════════════════╣
-- ║  MAPPING NHANH:  Q1→001  Q2→005/006/007  Q3→010~014          ║
-- ║                  Q4→015/016  Q5→003/009  Q6→017~028          ║
-- ║                  Edge→029/030/031/032/033/034/035            ║
-- ╚══════════════════════════════════════════════════════════════╝

DROP TABLE IF EXISTS vouchers;

CREATE TABLE vouchers (
    id              BIGSERIAL       PRIMARY KEY,
    code            VARCHAR(32)     NOT NULL UNIQUE,
    name            VARCHAR(255)    NOT NULL,
    description     TEXT,

    -- Loại giảm giá: 'PERCENTAGE' | 'FIXED_AMOUNT'
    discount_type   VARCHAR(20)     NOT NULL DEFAULT 'PERCENTAGE',
    discount_value  NUMERIC(12, 2)  NOT NULL,          -- % hoặc số tiền cố định

    min_order_value NUMERIC(12, 2)  NOT NULL DEFAULT 0, -- đơn tối thiểu để áp dụng
    max_discount     NUMERIC(12, 2)  DEFAULT NULL,       -- trần giảm tối đa (chỉ dùng khi PERCENTAGE)

    usage_limit     INT             DEFAULT NULL,        -- NULL = không giới hạn
    used_count      INT             NOT NULL DEFAULT 0,

    -- Trạng thái: 'ACTIVE' | 'INACTIVE' | 'EXPIRED' | 'DEPLETED'
    status          VARCHAR(20)     NOT NULL DEFAULT 'ACTIVE',

    valid_from      TIMESTAMP       NOT NULL,
    valid_until     TIMESTAMP       NOT NULL,

    version         BIGINT          NOT NULL DEFAULT 0,

    created_at      TIMESTAMP       NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMP       NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_vouchers_code   ON vouchers (code);
CREATE INDEX idx_vouchers_status ON vouchers (status);
CREATE INDEX idx_vouchers_valid  ON vouchers (valid_from, valid_until);

-- =============================================================
-- Seed Data — 35 vouchers, phân nhóm theo mục đích test
--
-- GROUP 1 (#001–#002)  ACTIVE   – happy path, test claim bình thường
-- GROUP 2 (#003–#016)  ACTIVE   – CORE: race condition / concurrency
-- GROUP 3 (#017–#020)  DEPLETED – test từ chối khi hết lượt
-- GROUP 4 (#021–#024)  EXPIRED  – test từ chối khi hết hạn
-- GROUP 5 (#025–#028)  INACTIVE – test từ chối khi bị tắt
-- GROUP 6 (edge)       ACTIVE/INACTIVE – edge case đặc biệt
-- =============================================================

INSERT INTO vouchers
    (code, name, description, discount_type, discount_value, min_order_value, max_discount, usage_limit, used_count, status, valid_from, valid_until)
VALUES

-- ─────────────────────────────────────────────────────────────
-- GROUP 1: Happy path — verify flow claim thành công, tính toán discount
-- ─────────────────────────────────────────────────────────────

-- Q2/Q6: base case để demo các giải pháp lock (pessimistic, optimistic, Redisson, Redis INCR)
('VOUCHER001', 'Flash 50% – 100 lượt',
    'Voucher gốc của Scenario 2: 100 lượt, giảm 50%',
    'PERCENTAGE', 50, 0, 500000, 100, 0, 'ACTIVE',
    NOW() - INTERVAL '1 day', NOW() + INTERVAL '30 days'),

-- Q2: test FIXED_AMOUNT (đối chiếu với PERCENTAGE về logic xử lý)
('VOUCHER002', 'Flash fix 200K – 100 lượt',
    'FIXED_AMOUNT tương đương để so sánh',
    'FIXED_AMOUNT', 200000, 500000, NULL, 100, 0, 'ACTIVE',
    NOW() - INTERVAL '1 day', NOW() + INTERVAL '30 days'),

-- ─────────────────────────────────────────────────────────────
-- GROUP 2: Race condition / Concurrency — CORE của Scenario 2
-- ─────────────────────────────────────────────────────────────

-- Q1: timeline race condition — 2 thread cùng thấy used_count < limit rồi cùng ghi
-- Q5: double-click idempotency — chỉ 1 slot, 2 request cùng lúc chỉ được 1 cái
('VOUCHER003', 'Race – còn đúng 1 lượt',
    'used=0/limit=1 — classic race: chỉ 1 trong N thread được phép claim',
    'PERCENTAGE', 20, 0, 200000, 1, 0, 'ACTIVE',
    NOW() - INTERVAL '1 day', NOW() + INTERVAL '30 days'),

-- Q5: double-click test — còn 2 lượt, user bấm 2 lần liên tiếp
('VOUCHER004', 'Race – còn 2 lượt',
    'used=1/limit=3 — double-click: user chỉ được nhận 1',
    'PERCENTAGE', 20, 0, 200000, 3, 1, 'ACTIVE',
    NOW() - INTERVAL '1 day', NOW() + INTERVAL '30 days'),

-- Q2 pessimistic lock demo: FIXED_AMOUNT, còn 3 lượt
('VOUCHER005', 'Race – còn 3 lượt',
    'used=2/limit=5 — demo SELECT FOR UPDATE (pessimistic lock)',
    'FIXED_AMOUNT', 50000, 100000, NULL, 5, 2, 'ACTIVE',
    NOW() - INTERVAL '1 day', NOW() + INTERVAL '30 days'),

-- Q2 optimistic lock demo: còn 5 lượt, @Version sẽ conflict khi 2 thread update
('VOUCHER006', 'Race – còn 5 lượt',
    'used=5/limit=10 — demo @Version optimistic lock, expect StaleObjectStateException',
    'FIXED_AMOUNT', 100000, 200000, NULL, 10, 5, 'ACTIVE',
    NOW() - INTERVAL '1 day', NOW() + INTERVAL '30 days'),

-- Q2 Redisson / Redis INCR demo: còn 10 lượt
('VOUCHER007', 'Race – còn 10 lượt',
    'used=10/limit=20 — demo Redisson RLock hoặc Redis INCR counter',
    'PERCENTAGE', 30, 300000, 300000, 20, 10, 'ACTIVE',
    NOW() - INTERVAL '2 days', NOW() + INTERVAL '30 days'),

-- Q5: idempotency key test — tổng 5 lượt, test "1 user không nhận 2 lần"
('VOUCHER008', 'Idempotency – 5 lượt total',
    'limit=5/used=0 — cùng userId gọi 2 lần chỉ count 1',
    'PERCENTAGE', 15, 0, 100000, 5, 0, 'ACTIVE',
    NOW() - INTERVAL '2 days', NOW() + INTERVAL '30 days'),

-- Q5: idempotency stress — 1 slot duy nhất, double-click phải reject lần 2
('VOUCHER009', 'Idempotency – 1 lượt total',
    'limit=1/used=0 — 1 slot, cùng user double-click: lần 2 phải bị từ chối',
    'FIXED_AMOUNT', 500000, 1000000, NULL, 1, 0, 'ACTIVE',
    NOW() - INTERVAL '3 days', NOW() + INTERVAL '30 days'),

-- Q3: scale test (50k req/5s) — gần hết lượt, tải cao
('VOUCHER010', 'High Demand – còn 5 lượt (100 total)',
    'used=95/limit=100 — simulate flash sale cuối: 50k req tranh 5 slot còn lại',
    'PERCENTAGE', 10, 0, 50000, 100, 95, 'ACTIVE',
    NOW() - INTERVAL '3 days', NOW() + INTERVAL '15 days'),

-- Q3: extreme case — còn 2 lượt trong 100
('VOUCHER011', 'High Demand – còn 2 lượt (100 total)',
    'used=98/limit=100 — worst case: 2 slot, 50k request đổ vào',
    'PERCENTAGE', 15, 0, 80000, 100, 98, 'ACTIVE',
    NOW() - INTERVAL '3 days', NOW() + INTERVAL '15 days'),

-- Q3: FIXED_AMOUNT variant cho high-demand test, còn đúng 1 slot
('VOUCHER012', 'High Demand – còn 1 lượt (100 total)',
    'used=99/limit=100 — 1 slot cuối, mọi giải pháp lock phải pass case này',
    'FIXED_AMOUNT', 50000, 0, NULL, 100, 99, 'ACTIVE',
    NOW() - INTERVAL '4 days', NOW() + INTERVAL '15 days'),

-- Q3: burst load test — 20 lượt, window 2 tiếng (flash sale ngắn)
('VOUCHER013', 'Burst – 20 lượt / 2h',
    'Burst test window ngắn: validate không bị thundering herd',
    'PERCENTAGE', 25, 200000, 200000, 20, 0, 'ACTIVE',
    NOW() - INTERVAL '1 hour', NOW() + INTERVAL '2 hours'),

-- Q3: burst load test lớn hơn — 100 lượt, window 2 tiếng
('VOUCHER014', 'Burst – 100 lượt / 2h',
    'Burst test lớn: đo throughput của giải pháp chosen (Redis INCR vs DB lock)',
    'PERCENTAGE', 25, 200000, 200000, 100, 0, 'ACTIVE',
    NOW() - INTERVAL '1 hour', NOW() + INTERVAL '2 hours'),

-- Q4: Redis INCR crash scenario — window còn 5 phút
-- Khi Redis crash, counter mất → test fallback về DB
('VOUCHER015', 'Countdown – hết hạn sau 5 phút',
    'Time-sensitive: test behavior khi Redis crash trong countdown',
    'FIXED_AMOUNT', 200000, 500000, NULL, 100, 0, 'ACTIVE',
    NOW() - INTERVAL '1 day', NOW() + INTERVAL '5 minutes'),

-- Q4: Redis crash recovery — test sync lại used_count từ DB sau khi Redis restart
('VOUCHER016', 'Countdown – hết hạn sau 30 phút',
    'Redis counter recovery: nếu Redis restart, used_count phải sync lại từ DB',
    'FIXED_AMOUNT', 200000, 500000, NULL, 100, 0, 'ACTIVE',
    NOW() - INTERVAL '1 day', NOW() + INTERVAL '30 minutes'),

-- ─────────────────────────────────────────────────────────────
-- GROUP 3: DEPLETED — đã hết lượt dùng
-- Dùng để: test service reject ngay, không cần check thêm
-- ─────────────────────────────────────────────────────────────

-- used_count == usage_limit → status DEPLETED
('VOUCHER017', 'Hết lượt – PERCENTAGE',
    'used=limit=50: service phải trả lỗi VOUCHER_DEPLETED',
    'PERCENTAGE', 10, 0, 50000, 50, 50, 'DEPLETED',
    NOW() - INTERVAL '5 days', NOW() + INTERVAL '25 days'),

('VOUCHER018', 'Hết lượt – FIXED_AMOUNT',
    'used=limit=30: verify FIXED_AMOUNT cũng bị reject khi DEPLETED',
    'FIXED_AMOUNT', 50000, 0, NULL, 30, 30, 'DEPLETED',
    NOW() - INTERVAL '3 days', NOW() + INTERVAL '27 days'),

-- 1 lượt, đã dùng → DEPLETED (case thực tế sau khi race condition winner đã claim)
('VOUCHER019', 'Hết lượt – giới hạn 1',
    'limit=1/used=1: case sau khi race condition winner đã claim slot duy nhất',
    'PERCENTAGE', 15, 0, 100000, 1, 1, 'DEPLETED',
    NOW() - INTERVAL '12 hours', NOW() + INTERVAL '29 days'),

-- DEPLETED nhưng còn hạn ngày — test order ưu tiên check status trước validity
('VOUCHER020', 'Hết lượt – vẫn còn hạn ngày',
    'DEPLETED + valid_until còn 30 ngày: phải check status trước, không skip vì còn hạn',
    'FIXED_AMOUNT', 100000, 200000, NULL, 10, 10, 'DEPLETED',
    NOW() - INTERVAL '2 days', NOW() + INTERVAL '28 days'),

-- ─────────────────────────────────────────────────────────────
-- GROUP 4: EXPIRED — hết hạn sử dụng
-- Dùng để: test service reject dựa theo valid_until < NOW()
-- ─────────────────────────────────────────────────────────────

('VOUCHER021', 'Hết hạn – PERCENTAGE',
    'valid_until = 30 ngày trước: reject VOUCHER_EXPIRED',
    'PERCENTAGE', 10, 0, 50000, 100, 30, 'EXPIRED',
    NOW() - INTERVAL '60 days', NOW() - INTERVAL '30 days'),

('VOUCHER022', 'Hết hạn – FIXED_AMOUNT',
    'valid_until = 15 ngày trước: FIXED_AMOUNT cũng bị reject khi EXPIRED',
    'FIXED_AMOUNT', 50000, 0, NULL, 200, 80, 'EXPIRED',
    NOW() - INTERVAL '45 days', NOW() - INTERVAL '15 days'),

-- boundary test — hết hạn đúng 1 ngày trước
('VOUCHER023', 'Hết hạn – boundary 1 ngày',
    'valid_until = hôm qua: off-by-one test cho timestamp comparison',
    'FIXED_AMOUNT', 100000, 200000, NULL, 30, 5, 'EXPIRED',
    NOW() - INTERVAL '30 days', NOW() - INTERVAL '1 day'),

-- EXPIRED nhưng còn lượt — không được claim dù còn quota
('VOUCHER024', 'Hết hạn – còn lượt chưa dùng',
    'EXPIRED + used=2/limit=10: còn quota nhưng phải reject do hết hạn',
    'PERCENTAGE', 30, 500000, 300000, 10, 2, 'EXPIRED',
    NOW() - INTERVAL '20 days', NOW() - INTERVAL '5 days'),

-- ─────────────────────────────────────────────────────────────
-- GROUP 5: INACTIVE — bị tắt thủ công
-- Dùng để: test service reject dù voucher còn hạn và còn lượt
-- ─────────────────────────────────────────────────────────────

('VOUCHER025', 'Tạm dừng – PERCENTAGE',
    'INACTIVE + còn hạn + còn lượt: phải reject VOUCHER_INACTIVE',
    'PERCENTAGE', 10, 0, 50000, 100, 20, 'INACTIVE',
    NOW() - INTERVAL '5 days', NOW() + INTERVAL '25 days'),

('VOUCHER026', 'Tạm dừng – FIXED_AMOUNT',
    'INACTIVE + còn hạn + còn lượt: FIXED_AMOUNT cũng bị reject',
    'FIXED_AMOUNT', 50000, 0, NULL, 200, 40, 'INACTIVE',
    NOW() - INTERVAL '2 days', NOW() + INTERVAL '28 days'),

-- INACTIVE + usage_limit = NULL — reject dù vô hạn lượt vì status INACTIVE
('VOUCHER027', 'Tạm dừng – unlimited quota',
    'INACTIVE + limit=NULL: reject dù vô hạn lượt vì bị tắt',
    'PERCENTAGE', 15, 0, 100000, NULL, 30, 'INACTIVE',
    NOW() - INTERVAL '10 days', NOW() + INTERVAL '20 days'),

-- INACTIVE, used=0 — voucher mới tạo, bị tắt trước khi dùng
('VOUCHER028', 'Tạm dừng – chưa dùng lần nào',
    'INACTIVE + used=0: tạo xong rồi tắt, chưa ai claim được',
    'FIXED_AMOUNT', 100000, 200000, NULL, 30, 0, 'INACTIVE',
    NOW() - INTERVAL '1 day', NOW() + INTERVAL '29 days'),

-- ─────────────────────────────────────────────────────────────
-- GROUP 6: Edge cases đặc biệt
-- ─────────────────────────────────────────────────────────────

-- Q2/Q3: usage_limit = NULL — logic phải skip quota check, không NullPointerException
('VOUCHER029', 'Unlimited – không giới hạn lượt',
    'limit=NULL: logic phải skip quota check, không được throw NullPointerException',
    'PERCENTAGE', 10, 0, NULL, NULL, 5000, 'ACTIVE',
    NOW() - INTERVAL '30 days', NOW() + INTERVAL '30 days'),

-- Edge: giảm 100% → finalPrice = 0, không âm, không overflow
('VOUCHER030', 'Giảm 100% – miễn phí hoàn toàn',
    'discount=100%: finalPrice không âm, không bị division/overflow',
    'PERCENTAGE', 100, 0, NULL, 1, 0, 'ACTIVE',
    NOW() - INTERVAL '1 day', NOW() + INTERVAL '30 days'),

-- Edge: min_order_value rất cao — order thấp hơn phải bị reject
('VOUCHER031', 'Min order 10 triệu',
    'min_order=10M: order < 10M phải bị từ chối với lỗi MIN_ORDER_NOT_MET',
    'PERCENTAGE', 20, 10000000, 2000000, 50, 0, 'ACTIVE',
    NOW() - INTERVAL '1 day', NOW() + INTERVAL '30 days'),

-- Edge: discount_value = 0 — data lỗi, phải bị chặn ở validation layer
('VOUCHER032', 'Zero discount – data lỗi',
    'discount=0: phải reject ở validation, không apply voucher giảm 0đ',
    'FIXED_AMOUNT', 0, 0, NULL, 100, 0, 'INACTIVE',
    NOW() - INTERVAL '1 day', NOW() + INTERVAL '30 days'),

-- Edge: valid_from trong tương lai — phải reject dù status = ACTIVE
('VOUCHER033', 'Future – chưa bắt đầu',
    'valid_from = ngày mai: reject VOUCHER_NOT_YET_VALID dù status=ACTIVE',
    'PERCENTAGE', 15, 0, 100000, 100, 0, 'ACTIVE',
    NOW() + INTERVAL '1 day', NOW() + INTERVAL '31 days'),

-- Edge: flash 1 phút — time window siêu hẹp, atomic check cả time + quota
('VOUCHER034', 'Flash 1 phút',
    '30s left: test race condition khi time-expiry + quota-race xảy ra đồng thời',
    'PERCENTAGE', 50, 0, 500000, 50, 0, 'ACTIVE',
    NOW() - INTERVAL '30 seconds', NOW() + INTERVAL '30 seconds'),

-- Edge: nhiều điều kiện cùng lúc — test tất cả validation rule trong 1 voucher
('VOUCHER035', 'Super Voucher – nhiều điều kiện',
    'discount=40%/cap=1M/min_order=5M/limit=20: test đủ mọi rule trong 1 voucher',
    'PERCENTAGE', 40, 5000000, 1000000, 20, 0, 'ACTIVE',
    NOW() - INTERVAL '1 day', NOW() + INTERVAL '30 days');

-- =============================================================
-- Verify
-- =============================================================
SELECT
    status,
    discount_type,
    COUNT(*)            AS total,
    MIN(discount_value) AS min_val,
    MAX(discount_value) AS max_val
FROM vouchers
GROUP BY status, discount_type
ORDER BY status, discount_type;

SELECT COUNT(*) AS grand_total FROM vouchers;  -- expect 35