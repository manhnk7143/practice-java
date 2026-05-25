# K6 Performance Test — Idempotent API

## Cài đặt k6

```bash
# macOS
brew install k6

# Docker
docker pull grafana/k6
```

## Chạy test

> Đảm bảo Spring Boot đang chạy trên `localhost:8080` trước khi chạy.

### Chạy toàn bộ (3 scenarios)

```bash
k6 run k6/idempotent-performance-test.js
```

### Chỉ chạy scenario ramp-up (nhanh)

```bash
k6 run --env K6_SCENARIO=ramp_up \
       k6/idempotent-performance-test.js
```

### Server khác port hoặc host

```bash
k6 run --env BASE_URL=http://localhost:9090 \
       k6/idempotent-performance-test.js
```

### Xuất kết quả ra JSON

```bash
k6 run --out json=k6/results.json \
       k6/idempotent-performance-test.js
```

### Chạy bằng Docker

```bash
docker run --rm -i --network host \
  grafana/k6 run - < k6/idempotent-performance-test.js
```

## Các scenarios

| Scenario | Mô tả | Thời điểm |
|---|---|---|
| `ramp_up` | Tăng dần từ 0 → 100 VU, mỗi VU dùng key riêng | 0s – 2m30s |
| `idempotency_concurrent` | 20 VU, 200 iterations, 70% dùng chung 1 key | 2m30s – 3m30s |
| `spike` | Tăng đột ngột 10 → 100 RPS rồi hồi phục | 4m – 4m40s |

## Thresholds (pass/fail)

| Metric | Ngưỡng |
|---|---|
| `http_req_duration p(95)` | < 500ms |
| `http_req_duration p(99)` | < 1000ms |
| `http_req_failed` | < 5% |
| `success_rate` | > 95% |
| `response_time_ms p(90)` | < 400ms |

## Custom metrics

- `success_rate` — tỉ lệ request thành công
- `idempotent_hit_rate` — tỉ lệ duplicate key trả về 200
- `duplicate_requests` — số lần gửi key đã tồn tại
- `first_time_requests` — số request lần đầu
- `response_time_ms` — phân phối latency chi tiết
