-- =============================================================
-- Scenario 2: Voucher Table Setup & Seed Data (100 vouchers)
-- =============================================================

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

    created_at      TIMESTAMP       NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMP       NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_vouchers_code   ON vouchers (code);
CREATE INDEX idx_vouchers_status ON vouchers (status);
CREATE INDEX idx_vouchers_valid  ON vouchers (valid_from, valid_until);

-- =============================================================
-- Seed: 100 vouchers phục vụ nhiều kịch bản test
-- Phân nhóm:
--   #001–#020  ACTIVE  – giảm theo %,      còn hạn, còn lượt
--   #021–#040  ACTIVE  – giảm cố định,     còn hạn, còn lượt
--   #041–#055  ACTIVE  – gần hết lượt / vừa đủ lượt để test race-condition
--   #056–#065  DEPLETED – hết lượt dùng
--   #066–#075  EXPIRED  – quá hạn sử dụng
--   #076–$085  INACTIVE – bị tắt thủ công
--   #086–#100  Edge-case (min-order cao, discount 100%, không giới hạn lượt…)
-- =============================================================

INSERT INTO vouchers
    (code, name, description, discount_type, discount_value, min_order_value, max_discount, usage_limit, used_count, status, valid_from, valid_until)
VALUES

-- ─────────────────────────────────────────────
-- GROUP 1: ACTIVE | PERCENTAGE | còn hạn, còn lượt (#001–#020)
-- ─────────────────────────────────────────────
('VOUCHER001', 'Giảm 5%',   'Giảm 5% đơn hàng',    'PERCENTAGE', 5,  0,      50000,  200, 0,  'ACTIVE', NOW() - INTERVAL '1 day', NOW() + INTERVAL '30 days'),
('VOUCHER002', 'Giảm 10%',  'Giảm 10% đơn hàng',   'PERCENTAGE', 10, 0,      100000, 200, 10, 'ACTIVE', NOW() - INTERVAL '1 day', NOW() + INTERVAL '30 days'),
('VOUCHER003', 'Giảm 15%',  'Giảm 15% đơn hàng',   'PERCENTAGE', 15, 100000, 150000, 150, 20, 'ACTIVE', NOW() - INTERVAL '2 days', NOW() + INTERVAL '25 days'),
('VOUCHER004', 'Giảm 20%',  'Giảm 20% đơn hàng',   'PERCENTAGE', 20, 200000, 200000, 100, 5,  'ACTIVE', NOW() - INTERVAL '2 days', NOW() + INTERVAL '20 days'),
('VOUCHER005', 'Giảm 25%',  'Giảm 25% đơn hàng',   'PERCENTAGE', 25, 300000, 250000, 80,  0,  'ACTIVE', NOW() - INTERVAL '3 days', NOW() + INTERVAL '15 days'),
('VOUCHER006', 'Giảm 30%',  'Giảm 30% đơn hàng',   'PERCENTAGE', 30, 400000, 300000, 50,  3,  'ACTIVE', NOW() - INTERVAL '3 days', NOW() + INTERVAL '10 days'),
('VOUCHER007', 'Giảm 35%',  'Giảm 35% đơn hàng',   'PERCENTAGE', 35, 500000, 350000, 40,  8,  'ACTIVE', NOW() - INTERVAL '4 days', NOW() + INTERVAL '60 days'),
('VOUCHER008', 'Giảm 40%',  'Giảm 40% đơn hàng',   'PERCENTAGE', 40, 500000, 400000, 30,  2,  'ACTIVE', NOW() - INTERVAL '4 days', NOW() + INTERVAL '60 days'),
('VOUCHER009', 'Giảm 45%',  'Giảm 45% đơn hàng',   'PERCENTAGE', 45, 600000, 450000, 20,  1,  'ACTIVE', NOW() - INTERVAL '5 days', NOW() + INTERVAL '45 days'),
('VOUCHER010', 'Giảm 50%',  'Giảm 50% đơn hàng',   'PERCENTAGE', 50, 700000, 500000, 10,  0,  'ACTIVE', NOW() - INTERVAL '5 days', NOW() + INTERVAL '45 days'),
('VOUCHER011', 'Sale 5%',   'Flash sale 5%',        'PERCENTAGE', 5,  50000,  30000,  500, 100,'ACTIVE', NOW() - INTERVAL '1 hour', NOW() + INTERVAL '7 days'),
('VOUCHER012', 'Sale 8%',   'Flash sale 8%',        'PERCENTAGE', 8,  80000,  50000,  300, 50, 'ACTIVE', NOW() - INTERVAL '2 hours', NOW() + INTERVAL '7 days'),
('VOUCHER013', 'Sale 12%',  'Flash sale 12%',       'PERCENTAGE', 12, 120000, 80000,  200, 30, 'ACTIVE', NOW() - INTERVAL '3 hours', NOW() + INTERVAL '7 days'),
('VOUCHER014', 'Sale 18%',  'Flash sale 18%',       'PERCENTAGE', 18, 150000, 120000, 100, 10, 'ACTIVE', NOW() - INTERVAL '6 hours', NOW() + INTERVAL '3 days'),
('VOUCHER015', 'Sale 22%',  'Flash sale 22%',       'PERCENTAGE', 22, 200000, 150000, 50,  5,  'ACTIVE', NOW() - INTERVAL '12 hours', NOW() + INTERVAL '3 days'),
('VOUCHER016', 'Member 5%', 'Ưu đãi thành viên 5%', 'PERCENTAGE', 5,  0,      NULL,   1000,200,'ACTIVE', NOW() - INTERVAL '7 days', NOW() + INTERVAL '90 days'),
('VOUCHER017', 'Member 10%','Ưu đãi thành viên 10%','PERCENTAGE', 10, 100000, NULL,   500, 80, 'ACTIVE', NOW() - INTERVAL '7 days', NOW() + INTERVAL '90 days'),
('VOUCHER018', 'VIP 15%',   'Ưu đãi VIP 15%',      'PERCENTAGE', 15, 200000, NULL,   200, 20, 'ACTIVE', NOW() - INTERVAL '10 days', NOW() + INTERVAL '90 days'),
('VOUCHER019', 'VIP 20%',   'Ưu đãi VIP 20%',      'PERCENTAGE', 20, 500000, NULL,   100, 5,  'ACTIVE', NOW() - INTERVAL '10 days', NOW() + INTERVAL '90 days'),
('VOUCHER020', 'VIP 30%',   'Ưu đãi VIP 30%',      'PERCENTAGE', 30, 1000000,NULL,   50,  0,  'ACTIVE', NOW() - INTERVAL '15 days', NOW() + INTERVAL '90 days'),

-- ─────────────────────────────────────────────
-- GROUP 2: ACTIVE | FIXED_AMOUNT | còn hạn, còn lượt (#021–#040)
-- ─────────────────────────────────────────────
('VOUCHER021', 'Giảm 10K',  'Giảm 10,000đ',        'FIXED_AMOUNT', 10000,  50000,  NULL, 500, 0,   'ACTIVE', NOW() - INTERVAL '1 day', NOW() + INTERVAL '30 days'),
('VOUCHER022', 'Giảm 20K',  'Giảm 20,000đ',        'FIXED_AMOUNT', 20000,  80000,  NULL, 400, 20,  'ACTIVE', NOW() - INTERVAL '1 day', NOW() + INTERVAL '30 days'),
('VOUCHER023', 'Giảm 30K',  'Giảm 30,000đ',        'FIXED_AMOUNT', 30000,  100000, NULL, 300, 50,  'ACTIVE', NOW() - INTERVAL '2 days', NOW() + INTERVAL '25 days'),
('VOUCHER024', 'Giảm 50K',  'Giảm 50,000đ',        'FIXED_AMOUNT', 50000,  150000, NULL, 200, 80,  'ACTIVE', NOW() - INTERVAL '2 days', NOW() + INTERVAL '20 days'),
('VOUCHER025', 'Giảm 100K', 'Giảm 100,000đ',       'FIXED_AMOUNT', 100000, 300000, NULL, 100, 10,  'ACTIVE', NOW() - INTERVAL '3 days', NOW() + INTERVAL '15 days'),
('VOUCHER026', 'Giảm 150K', 'Giảm 150,000đ',       'FIXED_AMOUNT', 150000, 500000, NULL, 80,  5,   'ACTIVE', NOW() - INTERVAL '3 days', NOW() + INTERVAL '15 days'),
('VOUCHER027', 'Giảm 200K', 'Giảm 200,000đ',       'FIXED_AMOUNT', 200000, 700000, NULL, 50,  2,   'ACTIVE', NOW() - INTERVAL '4 days', NOW() + INTERVAL '10 days'),
('VOUCHER028', 'Giảm 300K', 'Giảm 300,000đ',       'FIXED_AMOUNT', 300000, 1000000,NULL, 30,  1,   'ACTIVE', NOW() - INTERVAL '4 days', NOW() + INTERVAL '10 days'),
('VOUCHER029', 'Giảm 500K', 'Giảm 500,000đ',       'FIXED_AMOUNT', 500000, 2000000,NULL, 10,  0,   'ACTIVE', NOW() - INTERVAL '5 days', NOW() + INTERVAL '7 days'),
('VOUCHER030', 'Giảm 1M',   'Giảm 1,000,000đ',     'FIXED_AMOUNT', 1000000,5000000,NULL, 5,   0,   'ACTIVE', NOW() - INTERVAL '5 days', NOW() + INTERVAL '7 days'),
('VOUCHER031', 'Ship 5K',   'Freeship 5,000đ',      'FIXED_AMOUNT', 5000,   0,      NULL, 1000,300, 'ACTIVE', NOW() - INTERVAL '1 day', NOW() + INTERVAL '60 days'),
('VOUCHER032', 'Ship 10K',  'Freeship 10,000đ',     'FIXED_AMOUNT', 10000,  50000,  NULL, 800, 200, 'ACTIVE', NOW() - INTERVAL '1 day', NOW() + INTERVAL '60 days'),
('VOUCHER033', 'Ship 15K',  'Freeship 15,000đ',     'FIXED_AMOUNT', 15000,  80000,  NULL, 600, 100, 'ACTIVE', NOW() - INTERVAL '2 days', NOW() + INTERVAL '45 days'),
('VOUCHER034', 'Ship 20K',  'Freeship 20,000đ',     'FIXED_AMOUNT', 20000,  100000, NULL, 400, 50,  'ACTIVE', NOW() - INTERVAL '2 days', NOW() + INTERVAL '45 days'),
('VOUCHER035', 'Ship 30K',  'Freeship 30,000đ',     'FIXED_AMOUNT', 30000,  150000, NULL, 200, 10,  'ACTIVE', NOW() - INTERVAL '3 days', NOW() + INTERVAL '30 days'),
('VOUCHER036', 'New 15K',   'Khách mới -15K',       'FIXED_AMOUNT', 15000,  0,      NULL, 500, 60,  'ACTIVE', NOW() - INTERVAL '7 days', NOW() + INTERVAL '90 days'),
('VOUCHER037', 'New 25K',   'Khách mới -25K',       'FIXED_AMOUNT', 25000,  50000,  NULL, 300, 40,  'ACTIVE', NOW() - INTERVAL '7 days', NOW() + INTERVAL '90 days'),
('VOUCHER038', 'New 50K',   'Khách mới -50K',       'FIXED_AMOUNT', 50000,  200000, NULL, 200, 20,  'ACTIVE', NOW() - INTERVAL '10 days', NOW() + INTERVAL '90 days'),
('VOUCHER039', 'Loyalty 75K','Tích điểm -75K',      'FIXED_AMOUNT', 75000,  300000, NULL, 100, 10,  'ACTIVE', NOW() - INTERVAL '10 days', NOW() + INTERVAL '60 days'),
('VOUCHER040', 'Loyalty 200K','Tích điểm -200K',    'FIXED_AMOUNT', 200000, 1000000,NULL, 50,  2,   'ACTIVE', NOW() - INTERVAL '15 days', NOW() + INTERVAL '60 days'),

-- ─────────────────────────────────────────────
-- GROUP 3: ACTIVE | Gần hết lượt – test concurrency / race condition (#041–#055)
-- ─────────────────────────────────────────────
('VOUCHER041', 'Race 1 lượt',   'Chỉ còn đúng 1 lượt',  'PERCENTAGE',  20, 0,      200000, 1,   0,  'ACTIVE', NOW() - INTERVAL '1 day', NOW() + INTERVAL '30 days'),
('VOUCHER042', 'Race 2 lượt',   'Chỉ còn 2 lượt',       'PERCENTAGE',  20, 0,      200000, 3,   1,  'ACTIVE', NOW() - INTERVAL '1 day', NOW() + INTERVAL '30 days'),
('VOUCHER043', 'Race 3 lượt',   'Chỉ còn 3 lượt',       'FIXED_AMOUNT',50000, 100000,NULL,  5,   2,  'ACTIVE', NOW() - INTERVAL '1 day', NOW() + INTERVAL '30 days'),
('VOUCHER044', 'Race 5 lượt',   'Chỉ còn 5 lượt',       'FIXED_AMOUNT',100000,200000,NULL,  10,  5,  'ACTIVE', NOW() - INTERVAL '1 day', NOW() + INTERVAL '30 days'),
('VOUCHER045', 'Race 10 lượt',  'Chỉ còn 10 lượt',      'PERCENTAGE',  30, 300000, 300000, 20,  10, 'ACTIVE', NOW() - INTERVAL '2 days', NOW() + INTERVAL '30 days'),
('VOUCHER046', 'Limit Exact 5', 'Chỉ 5 lượt tổng cộng', 'PERCENTAGE',  15, 0,      100000, 5,   0,  'ACTIVE', NOW() - INTERVAL '2 days', NOW() + INTERVAL '30 days'),
('VOUCHER047', 'Limit Exact 1', 'Chỉ 1 lượt tổng cộng', 'FIXED_AMOUNT',500000,1000000,NULL, 1,   0,  'ACTIVE', NOW() - INTERVAL '3 days', NOW() + INTERVAL '30 days'),
('VOUCHER048', 'High Demand A', 'Tải cao kịch bản A',    'PERCENTAGE',  10, 0,      50000,  100, 95, 'ACTIVE', NOW() - INTERVAL '3 days', NOW() + INTERVAL '15 days'),
('VOUCHER049', 'High Demand B', 'Tải cao kịch bản B',    'PERCENTAGE',  15, 0,      80000,  100, 98, 'ACTIVE', NOW() - INTERVAL '3 days', NOW() + INTERVAL '15 days'),
('VOUCHER050', 'High Demand C', 'Tải cao kịch bản C',    'FIXED_AMOUNT',50000,0,     NULL,   100, 99, 'ACTIVE', NOW() - INTERVAL '4 days', NOW() + INTERVAL '15 days'),
('VOUCHER051', 'Burst 20',      'Burst test 20 lượt',    'PERCENTAGE',  25, 200000, 200000, 20,  0,  'ACTIVE', NOW() - INTERVAL '1 hour', NOW() + INTERVAL '2 hours'),
('VOUCHER052', 'Burst 50',      'Burst test 50 lượt',    'PERCENTAGE',  25, 200000, 200000, 50,  0,  'ACTIVE', NOW() - INTERVAL '1 hour', NOW() + INTERVAL '2 hours'),
('VOUCHER053', 'Burst 100',     'Burst test 100 lượt',   'PERCENTAGE',  25, 200000, 200000, 100, 0,  'ACTIVE', NOW() - INTERVAL '1 hour', NOW() + INTERVAL '2 hours'),
('VOUCHER054', 'Countdown 5m',  'Còn 5 phút',            'FIXED_AMOUNT',200000,500000,NULL,  100, 0,  'ACTIVE', NOW() - INTERVAL '1 day', NOW() + INTERVAL '5 minutes'),
('VOUCHER055', 'Countdown 10m', 'Còn 10 phút',           'FIXED_AMOUNT',200000,500000,NULL,  100, 0,  'ACTIVE', NOW() - INTERVAL '1 day', NOW() + INTERVAL '10 minutes'),

-- ─────────────────────────────────────────────
-- GROUP 4: DEPLETED – đã hết lượt dùng (#056–#065)
-- ─────────────────────────────────────────────
('VOUCHER056', 'Hết lượt A',  NULL, 'PERCENTAGE',  10, 0,      50000,  50,  50,  'DEPLETED', NOW() - INTERVAL '10 days', NOW() + INTERVAL '20 days'),
('VOUCHER057', 'Hết lượt B',  NULL, 'PERCENTAGE',  20, 100000, 100000, 100, 100, 'DEPLETED', NOW() - INTERVAL '5 days',  NOW() + INTERVAL '25 days'),
('VOUCHER058', 'Hết lượt C',  NULL, 'FIXED_AMOUNT', 50000,  0,      NULL, 30,  30,  'DEPLETED', NOW() - INTERVAL '3 days',  NOW() + INTERVAL '27 days'),
('VOUCHER059', 'Hết lượt D',  NULL, 'FIXED_AMOUNT', 100000, 200000, NULL, 10,  10,  'DEPLETED', NOW() - INTERVAL '2 days',  NOW() + INTERVAL '28 days'),
('VOUCHER060', 'Hết lượt E',  NULL, 'PERCENTAGE',  30, 500000, 300000, 5,   5,   'DEPLETED', NOW() - INTERVAL '1 day',  NOW() + INTERVAL '29 days'),
('VOUCHER061', 'Hết lượt F',  NULL, 'FIXED_AMOUNT', 200000, 1000000,NULL, 3,   3,   'DEPLETED', NOW() - INTERVAL '1 day',  NOW() + INTERVAL '29 days'),
('VOUCHER062', 'Hết lượt G',  NULL, 'PERCENTAGE',  15, 0,      100000, 1,   1,   'DEPLETED', NOW() - INTERVAL '12 hours',NOW() + INTERVAL '29 days'),
('VOUCHER063', 'Hết lượt H',  NULL, 'FIXED_AMOUNT', 75000,  100000, NULL, 2,   2,   'DEPLETED', NOW() - INTERVAL '6 hours', NOW() + INTERVAL '29 days'),
('VOUCHER064', 'Hết lượt I',  NULL, 'PERCENTAGE',  50, 1000000,500000, 5,   5,   'DEPLETED', NOW() - INTERVAL '8 hours', NOW() + INTERVAL '29 days'),
('VOUCHER065', 'Hết lượt J',  NULL, 'FIXED_AMOUNT', 500000, 5000000,NULL, 1,   1,   'DEPLETED', NOW() - INTERVAL '3 hours', NOW() + INTERVAL '29 days'),

-- ─────────────────────────────────────────────
-- GROUP 5: EXPIRED – quá hạn sử dụng (#066–#075)
-- ─────────────────────────────────────────────
('VOUCHER066', 'Hết hạn A', NULL, 'PERCENTAGE',  10, 0,       50000,  100, 30, 'EXPIRED', NOW() - INTERVAL '60 days', NOW() - INTERVAL '30 days'),
('VOUCHER067', 'Hết hạn B', NULL, 'PERCENTAGE',  20, 100000,  100000, 50,  10, 'EXPIRED', NOW() - INTERVAL '90 days', NOW() - INTERVAL '60 days'),
('VOUCHER068', 'Hết hạn C', NULL, 'FIXED_AMOUNT', 50000,  0,      NULL,  200, 80, 'EXPIRED', NOW() - INTERVAL '45 days', NOW() - INTERVAL '15 days'),
('VOUCHER069', 'Hết hạn D', NULL, 'FIXED_AMOUNT', 100000, 200000, NULL,  30,  5,  'EXPIRED', NOW() - INTERVAL '30 days', NOW() - INTERVAL '1 day'),
('VOUCHER070', 'Hết hạn E', NULL, 'PERCENTAGE',  30, 500000,  300000, 10,  2,  'EXPIRED', NOW() - INTERVAL '20 days', NOW() - INTERVAL '5 days'),
('VOUCHER071', 'Hết hạn F', NULL, 'FIXED_AMOUNT', 200000, 1000000,NULL,  5,   0,  'EXPIRED', NOW() - INTERVAL '15 days', NOW() - INTERVAL '10 days'),
('VOUCHER072', 'Hết hạn G', NULL, 'PERCENTAGE',  15, 0,       100000, 50,  25, 'EXPIRED', NOW() - INTERVAL '100 days',NOW() - INTERVAL '70 days'),
('VOUCHER073', 'Hết hạn H', NULL, 'FIXED_AMOUNT', 75000,  100000, NULL,  20,  20, 'EXPIRED', NOW() - INTERVAL '50 days', NOW() - INTERVAL '20 days'),
('VOUCHER074', 'Hết hạn I', NULL, 'PERCENTAGE',  50, 1000000, 500000, 3,   1,  'EXPIRED', NOW() - INTERVAL '10 days', NOW() - INTERVAL '2 days'),
('VOUCHER075', 'Hết hạn J', NULL, 'FIXED_AMOUNT', 500000, 5000000,NULL,  1,   0,  'EXPIRED', NOW() - INTERVAL '5 days',  NOW() - INTERVAL '1 hour'),

-- ─────────────────────────────────────────────
-- GROUP 6: INACTIVE – bị tắt thủ công (#076–#085)
-- ─────────────────────────────────────────────
('VOUCHER076', 'Tạm dừng A', NULL, 'PERCENTAGE',  10, 0,       50000,  100, 20, 'INACTIVE', NOW() - INTERVAL '5 days', NOW() + INTERVAL '25 days'),
('VOUCHER077', 'Tạm dừng B', NULL, 'PERCENTAGE',  20, 100000,  100000, 50,  5,  'INACTIVE', NOW() - INTERVAL '3 days', NOW() + INTERVAL '27 days'),
('VOUCHER078', 'Tạm dừng C', NULL, 'FIXED_AMOUNT', 50000,  0,      NULL,  200, 40, 'INACTIVE', NOW() - INTERVAL '2 days', NOW() + INTERVAL '28 days'),
('VOUCHER079', 'Tạm dừng D', NULL, 'FIXED_AMOUNT', 100000, 200000, NULL,  30,  2,  'INACTIVE', NOW() - INTERVAL '1 day', NOW() + INTERVAL '29 days'),
('VOUCHER080', 'Tạm dừng E', NULL, 'PERCENTAGE',  30, 500000,  300000, 10,  0,  'INACTIVE', NOW() - INTERVAL '1 day', NOW() + INTERVAL '29 days'),
('VOUCHER081', 'Tạm dừng F', NULL, 'FIXED_AMOUNT', 200000, 1000000,NULL,  5,   0,  'INACTIVE', NOW() - INTERVAL '7 days', NOW() + INTERVAL '23 days'),
('VOUCHER082', 'Tạm dừng G', NULL, 'PERCENTAGE',  15, 0,       100000, NULL,30,  'INACTIVE', NOW() - INTERVAL '10 days',NOW() + INTERVAL '20 days'),
('VOUCHER083', 'Tạm dừng H', NULL, 'FIXED_AMOUNT', 75000,  100000, NULL,  NULL,15,  'INACTIVE', NOW() - INTERVAL '4 days', NOW() + INTERVAL '26 days'),
('VOUCHER084', 'Tạm dừng I', NULL, 'PERCENTAGE',  50, 1000000, 500000, 3,   0,  'INACTIVE', NOW() - INTERVAL '6 days', NOW() + INTERVAL '24 days'),
('VOUCHER085', 'Tạm dừng J', NULL, 'FIXED_AMOUNT', 500000, 5000000,NULL,  1,   0,  'INACTIVE', NOW() - INTERVAL '2 days', NOW() + INTERVAL '28 days'),

-- ─────────────────────────────────────────────
-- GROUP 7: Edge cases (#086–#100)
-- ─────────────────────────────────────────────

-- Không giới hạn lượt (NULL usage_limit)
('VOUCHER086', 'Unlimited %',  'Vô hạn lượt – 10%',       'PERCENTAGE',  10, 0,      NULL, NULL, 5000, 'ACTIVE', NOW() - INTERVAL '30 days', NOW() + INTERVAL '30 days'),
('VOUCHER087', 'Unlimited Fix','Vô hạn lượt – 50K',        'FIXED_AMOUNT', 50000,0,   NULL, NULL, 3000, 'ACTIVE', NOW() - INTERVAL '30 days', NOW() + INTERVAL '30 days'),

-- Giảm 100% (miễn phí hoàn toàn)
('VOUCHER088', 'Free 100%',    'Miễn phí 100% đơn hàng',   'PERCENTAGE', 100, 0, NULL, 1, 0, 'ACTIVE', NOW() - INTERVAL '1 day', NOW() + INTERVAL '30 days'),

-- Min-order rất cao
('VOUCHER089', 'Min 10M',      'Đơn tối thiểu 10 triệu',   'PERCENTAGE',  20, 10000000,2000000, 50, 0, 'ACTIVE', NOW() - INTERVAL '1 day', NOW() + INTERVAL '30 days'),
('VOUCHER090', 'Min 50M',      'Đơn tối thiểu 50 triệu',   'FIXED_AMOUNT', 5000000,50000000,NULL, 10,0, 'ACTIVE', NOW() - INTERVAL '1 day', NOW() + INTERVAL '30 days'),

-- Discount_value = 0 (lỗi dữ liệu – test validation)
('VOUCHER091', 'Zero Discount','Giảm 0đ – test validation', 'FIXED_AMOUNT', 0, 0, NULL, 100, 0, 'INACTIVE', NOW() - INTERVAL '1 day', NOW() + INTERVAL '30 days'),

-- Bắt đầu trong tương lai (chưa active)
('VOUCHER092', 'Future A',     'Bắt đầu sau 1 ngày',        'PERCENTAGE',  15, 0, 100000, 100, 0, 'ACTIVE', NOW() + INTERVAL '1 day',  NOW() + INTERVAL '31 days'),
('VOUCHER093', 'Future B',     'Bắt đầu sau 7 ngày',        'FIXED_AMOUNT', 50000,0,NULL,  200, 0, 'ACTIVE', NOW() + INTERVAL '7 days',  NOW() + INTERVAL '37 days'),

-- Khoảng thời gian rất ngắn (1 phút)
('VOUCHER094', '1-min Flash',  'Flash 1 phút',               'PERCENTAGE',  50, 0, 500000, 50, 0,  'ACTIVE', NOW() - INTERVAL '30 seconds', NOW() + INTERVAL '30 seconds'),

-- Khoảng thời gian rất dài (1 năm)
('VOUCHER095', '1-year Deal',  'Voucher 1 năm',              'PERCENTAGE',  5, 0, 30000, NULL, 0,  'ACTIVE', NOW() - INTERVAL '1 day', NOW() + INTERVAL '365 days'),

-- Max discount = 0 (không có trần)
('VOUCHER096', 'No Cap 30%',   'Giảm 30% không giới hạn trần','PERCENTAGE', 30,0, NULL, 50, 0, 'ACTIVE', NOW() - INTERVAL '1 day', NOW() + INTERVAL '30 days'),

-- Voucher dành riêng cho kênh mobile (mô phỏng bằng prefix code)
('MOB_VOUCHER01','Mobile Exclusive 10%','Chỉ dành cho app mobile','PERCENTAGE', 10, 0, 80000, 300, 45, 'ACTIVE', NOW() - INTERVAL '5 days', NOW() + INTERVAL '25 days'),
('MOB_VOUCHER02','Mobile Exclusive 30K','Chỉ dành cho app mobile','FIXED_AMOUNT',30000,100000,NULL,  200, 30, 'ACTIVE', NOW() - INTERVAL '5 days', NOW() + INTERVAL '25 days'),

-- Voucher dành cho web
('WEB_VOUCHER01','Web Exclusive 8%','Chỉ dành cho web',       'PERCENTAGE',  8,  0, 50000, 500, 100,'ACTIVE', NOW() - INTERVAL '3 days', NOW() + INTERVAL '27 days'),

-- Voucher combo: cả PERCENTAGE lẫn rất nhiều điều kiện
('VOUCHER100',  'Super Voucher','Giảm 40% tối đa 1M, đơn từ 5M','PERCENTAGE',40,5000000,1000000,20,0,'ACTIVE', NOW() - INTERVAL '1 day', NOW() + INTERVAL '30 days');

-- =============================================================
-- Verify
-- =============================================================
SELECT
    status,
    discount_type,
    COUNT(*)          AS total,
    MIN(discount_value) AS min_val,
    MAX(discount_value) AS max_val
FROM vouchers
GROUP BY status, discount_type
ORDER BY status, discount_type;

SELECT COUNT(*) AS grand_total FROM vouchers;