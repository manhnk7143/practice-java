# K6 - Hướng Dẫn Performance Testing Từ Đầu

> **Dành cho ai?** Bạn đã biết lập trình cơ bản, biết API là gì, nhưng chưa từng làm performance testing.

---

## Mục lục

1. [K6 là gì? Tại sao cần nó?](#1-k6-là-gì-tại-sao-cần-nó)
2. [Các khái niệm cốt lõi](#2-các-khái-niệm-cốt-lõi)
3. [Cài đặt](#3-cài-đặt)
4. [Script đầu tiên - Hello World](#4-script-đầu-tiên---hello-world)
5. [Hiểu output khi chạy](#5-hiểu-output-khi-chạy)
6. [Virtual User (VU) là gì?](#6-virtual-user-vu-là-gì)
7. [Các loại load test](#7-các-loại-load-test)
8. [Metrics - Các chỉ số đo lường](#8-metrics---các-chỉ-số-đo-lường)
9. [Checks - Kiểm tra kết quả](#9-checks---kiểm-tra-kết-quả)
10. [Thresholds - Đặt ngưỡng pass/fail](#10-thresholds---đặt-ngưỡng-passfail)
11. [Scenarios - Kịch bản phức tạp](#11-scenarios---kịch-bản-phức-tạp)
12. [Ví dụ thực tế](#12-ví-dụ-thực-tế)

---

## 1. K6 là gì? Tại sao cần nó?

### Vấn đề thực tế

Bạn viết một API `/api/products`. Khi **1 người** gọi → nhanh, ổn định.  
Nhưng ngày sale lớn, **10.000 người** gọi cùng lúc → server có chịu nổi không?

→ Đó là lúc bạn cần **performance testing**.

### K6 là gì?

K6 là công cụ **load testing** (kiểm thử tải) mã nguồn mở do Grafana Labs phát triển.

```
Developer viết script (JavaScript)
       ↓
K6 tạo ra hàng nghìn "người dùng ảo"
       ↓
Các "người dùng ảo" đồng thời gọi API của bạn
       ↓
K6 đo thời gian phản hồi, tỷ lệ lỗi, throughput...
       ↓
Bạn biết hệ thống chịu được bao nhiêu tải
```

### So sánh với các công cụ khác

| Công cụ | Ngôn ngữ script | Ưu điểm |
|---------|-----------------|---------|
| **K6** | JavaScript | Nhẹ, dev-friendly, CI/CD dễ tích hợp |
| JMeter | GUI / XML | Phổ biến lâu đời, GUI trực quan |
| Locust | Python | Linh hoạt nếu bạn quen Python |
| Gatling | Scala | Hiệu năng cao, report đẹp |

---

## 2. Các khái niệm cốt lõi

### 2.1 Load Test vs Performance Test

Nhiều người dùng 2 từ này thay nhau, nhưng thực ra:

```
Performance Testing (tổng quát)
├── Load Testing        → Hệ thống chịu được bao nhiêu tải bình thường?
├── Stress Testing      → Hệ thống vỡ ở mức tải nào?
├── Spike Testing       → Hệ thống phản ứng khi tải tăng đột ngột?
├── Soak Testing        → Hệ thống ổn định khi chạy dài (8h, 24h)?
└── Smoke Testing       → Kiểm tra nhanh xem script có chạy được không?
```

### 2.2 Throughput

**Số request được xử lý trong 1 giây** (RPS - Requests Per Second).

```
Throughput = 100 RPS
→ Mỗi giây server xử lý được 100 request
```

### 2.3 Latency / Response Time

**Thời gian từ lúc gửi request đến lúc nhận response.**

```
Gửi request ──────────────────────── Nhận response
             ←── latency = 200ms ───→
```

### 2.4 Percentile (p95, p99)

Đây là khái niệm hay gây nhầm lẫn. Hãy hiểu đơn giản:

```
Giả sử có 100 request, sắp xếp thời gian phản hồi từ thấp đến cao:
[10ms, 12ms, 15ms, ..., 180ms, 250ms, 450ms, 2000ms, 5000ms]

p50 (median) = request thứ 50  → 80ms   (50% request nhanh hơn thế này)
p95          = request thứ 95  → 450ms  (95% request nhanh hơn thế này)
p99          = request thứ 99  → 2000ms (99% request nhanh hơn thế này)
```

**Tại sao không dùng average?**  
Average bị kéo lệch bởi outlier. p95 phản ánh trải nghiệm thực tế hơn.

```
Ví dụ: 99 request = 10ms, 1 request = 10000ms
Average = (99×10 + 10000) / 100 = 109ms  ← trông OK nhưng có 1 request rất tệ
p99     = 10000ms                         ← lộ ra vấn đề thật
```

---

## 3. Cài đặt

### macOS
```bash
brew install k6
```

### Ubuntu/Debian
```bash
sudo gpg -k
sudo gpg --no-default-keyring --keyring /usr/share/keyrings/k6-archive-keyring.gpg \
  --keyserver hkp://keyserver.ubuntu.com:80 --recv-keys C5AD17C747E3415A3642D57D77C6C491D6AC1D69
echo "deb [signed-by=/usr/share/keyrings/k6-archive-keyring.gpg] https://dl.k6.io/deb stable main" \
  | sudo tee /etc/apt/sources.list.d/k6.list
sudo apt-get update
sudo apt-get install k6
```

### Windows
```bash
winget install k6
# hoặc dùng Chocolatey:
choco install k6
```

### Docker (không cần cài)
```bash
docker run --rm -i grafana/k6 run - <script.js
```

### Kiểm tra cài đặt
```bash
k6 version
# Output: k6 v0.54.0 (...)
```

---

## 4. Script đầu tiên - Hello World

Tạo file `hello.js`:

```javascript
// 1. Import thư viện HTTP của k6
import http from 'k6/http';
import { sleep } from 'k6';

// 2. Cấu hình: bao nhiêu người dùng, chạy trong bao lâu
export const options = {
  vus: 10,        // 10 Virtual Users (người dùng ảo)
  duration: '30s', // chạy trong 30 giây
};

// 3. Hàm default: đây là "kịch bản" mỗi VU sẽ thực hiện
export default function () {
  // Gửi GET request
  http.get('https://test.k6.io');

  // Nghỉ 1 giây (mô phỏng người dùng thật không click liên tục)
  sleep(1);
}
```

### Chạy script:
```bash
k6 run hello.js
```

### Giải thích cấu trúc

```
Script k6 có 3 phần chính:

┌─────────────────────────────────────┐
│  import (các thư viện cần dùng)     │
├─────────────────────────────────────┤
│  export const options = { ... }     │  ← Cấu hình bài test
├─────────────────────────────────────┤
│  export default function() { ... }  │  ← Kịch bản mỗi VU chạy
└─────────────────────────────────────┘
```

---

## 5. Hiểu output khi chạy

Sau khi chạy, k6 hiển thị:

```
          /\      |‾‾| /‾‾/   /‾‾/
     /\  /  \     |  |/  /   /  /
    /  \/    \    |     (   /   ‾‾\
   /          \   |  |\  \ |  (‾)  |
  / __________ \  |__| \__\ \_____/ .io

  execution: local
     script: hello.js
     output: -

  scenarios: (100.00%) 1 scenario, 10 max VUs, 1m0s max duration (incl. graceful stop):
           * default: 10 looping VUs for 30s (gracefulStop: 30s)


running (0m30.1s), 00/10 VUs, 252 complete and 0 interrupted iterations
default ✓ [==============================] 10 VUs  30s

     data_received..................: 1.4 MB  47 kB/s
     data_sent......................: 25 kB   825 B/s
     http_req_blocked...............: avg=4.81ms  min=1µs    med=4µs    max=241ms  p(90)=7µs    p(95)=8µs
     http_req_connecting............: avg=1.8ms   min=0s     med=0s     max=91ms   p(90)=0s     p(95)=0s
     http_req_duration..............: avg=133ms   min=112ms  med=129ms  max=341ms  p(90)=153ms  p(95)=165ms
       { expected_response:true }...: avg=133ms   min=112ms  med=129ms  max=341ms  p(90)=153ms  p(95)=165ms
     http_req_failed................: 0.00%   ✓ 0        ✗ 252
     http_req_receiving.............: avg=196µs   min=47µs   med=143µs  max=6.17ms p(90)=375µs  p(95)=544µs
     http_req_sending...............: avg=19µs    min=7µs    med=16µs   max=125µs  p(90)=29µs   p(95)=35µs
     http_req_tls_handshaking.......: avg=2.71ms  min=0s     med=0s     max=137ms  p(90)=0s     p(95)=0s
     http_req_waiting...............: avg=133ms   min=112ms  med=129ms  max=341ms  p(90)=153ms  p(95)=165ms
     http_reqs......................: 252     8.37/s
     iteration_duration.............: avg=1.14s   min=1.11s  med=1.13s  max=1.35s  p(90)=1.16s  p(95)=1.17s
     iterations.....................: 252     8.37/s
     vus............................: 10      min=10     max=10
     vus_max........................: 10      min=10     max=10
```

### Giải mã từng dòng quan trọng:

| Metric | Ý nghĩa | Ví dụ trên |
|--------|---------|------------|
| `http_req_duration` | Tổng thời gian mỗi request | avg=133ms |
| `http_req_failed` | % request bị lỗi | 0.00% (tốt!) |
| `http_reqs` | Tổng số request / throughput | 252 req, 8.37 RPS |
| `iterations` | Số lần hàm default() chạy | 252 lần |
| `vus` | Số VU đang chạy | 10 VU |

### Breakdown của `http_req_duration`:

```
Browser gửi request
      │
      ├─ http_req_blocked    → Chờ TCP connection khả dụng
      ├─ http_req_connecting → Thiết lập TCP connection
      ├─ http_req_tls_handshaking → Bắt tay TLS (HTTPS)
      ├─ http_req_sending    → Gửi data lên server
      ├─ http_req_waiting    → Chờ server xử lý (TTFB)
      └─ http_req_receiving  → Nhận data về
      │
      = http_req_duration (tổng)
```

---

## 6. Virtual User (VU) là gì?

VU = Virtual User = **người dùng ảo**.

Mỗi VU là một **goroutine** (luồng nhẹ) chạy độc lập, liên tục lặp lại hàm `default()`.

```
VU 1: [request] → [sleep] → [request] → [sleep] → ...
VU 2: [request] → [sleep] → [request] → [sleep] → ...
VU 3:      [request] → [sleep] → [request] → ...
...
VU 10:          [request] → [sleep] → [request] → ...
         ─────────────────────────────────────────→ time
```

### Công thức tính throughput lý thuyết

```
RPS ≈ VU / (avg_request_duration + sleep_time)

Ví dụ: 10 VU, request mất 0.13s, sleep 1s
RPS ≈ 10 / (0.13 + 1) ≈ 8.85 RPS  ← khớp với output ở trên!
```

---

## 7. Các loại load test

### 7.1 Smoke Test — Kiểm tra script có chạy được không

```javascript
export const options = {
  vus: 1,
  duration: '1m',
};
```
→ Chỉ 1 VU, mục đích: xác nhận script đúng, API còn sống.

---

### 7.2 Load Test — Test tải bình thường

```javascript
export const options = {
  stages: [
    { duration: '2m', target: 100 },  // Tăng dần lên 100 VU trong 2 phút
    { duration: '5m', target: 100 },  // Giữ 100 VU trong 5 phút
    { duration: '2m', target: 0 },    // Giảm dần về 0
  ],
};
```

```
VU
100 │         ██████████████████
 50 │      ██                   ██
  0 │───███                       ███───
    └──────────────────────────────────→ time
       2m      5m                 2m
```

---

### 7.3 Stress Test — Tìm điểm giới hạn

```javascript
export const options = {
  stages: [
    { duration: '2m', target: 100 },
    { duration: '5m', target: 100 },
    { duration: '2m', target: 200 },  // Tăng tiếp
    { duration: '5m', target: 200 },
    { duration: '2m', target: 300 },  // Tăng tiếp nữa
    { duration: '5m', target: 300 },
    { duration: '5m', target: 0 },
  ],
};
```

→ Mục đích: tìm xem ở mức VU nào thì error rate tăng, response time tệ đi.

---

### 7.4 Spike Test — Test tải đột biến

```javascript
export const options = {
  stages: [
    { duration: '1m', target: 100 },   // Bình thường
    { duration: '10s', target: 1400 }, // Đột ngột tăng vọt!
    { duration: '3m', target: 1400 },  // Giữ mức cao
    { duration: '10s', target: 100 },  // Về bình thường
    { duration: '3m', target: 100 },
    { duration: '10s', target: 0 },
  ],
};
```

```
VU
1400│         ██████████████
 100│───██████               ████████────
   0│─                                   ─→ time
```

---

### 7.5 Soak Test — Test độ bền

```javascript
export const options = {
  stages: [
    { duration: '5m', target: 100 },
    { duration: '8h', target: 100 },  // Giữ tải trong 8 tiếng!
    { duration: '5m', target: 0 },
  ],
};
```

→ Phát hiện memory leak, connection pool cạn kiệt sau nhiều giờ.

---

## 8. Metrics — Các chỉ số đo lường

### Metrics có sẵn (built-in)

```javascript
// K6 tự thu thập, bạn chỉ cần đọc kết quả:

http_reqs              // Tổng số HTTP request
http_req_duration      // Thời gian hoàn thành request
http_req_failed        // Tỷ lệ request thất bại
http_req_blocked       // Thời gian chờ TCP connection
http_req_connecting    // Thời gian kết nối TCP
http_req_tls_handshaking  // Thời gian TLS handshake
http_req_sending       // Thời gian gửi data
http_req_waiting       // Thời gian chờ server (TTFB)
http_req_receiving     // Thời gian nhận data

vus                    // Số VU đang chạy
vus_max                // Số VU tối đa
iterations             // Số lần hàm default() được gọi
iteration_duration     // Thời gian mỗi iteration
```

### Custom Metrics — Tự định nghĩa chỉ số

```javascript
import http from 'k6/http';
import { Trend, Counter, Gauge, Rate } from 'k6/metrics';

// Định nghĩa metric tùy chỉnh
const loginDuration = new Trend('login_duration');    // Đo thời gian
const loginErrors   = new Counter('login_errors');    // Đếm số lần
const activeUsers   = new Gauge('active_users');      // Giá trị hiện tại
const successRate   = new Rate('login_success_rate'); // Tỷ lệ %

export default function () {
  const res = http.post('https://example.com/login', {
    username: 'test',
    password: 'test123',
  });

  // Ghi giá trị vào metric
  loginDuration.add(res.timings.duration);
  loginErrors.add(res.status !== 200 ? 1 : 0);
  successRate.add(res.status === 200);
}
```

### 4 loại metric

| Loại | Dùng khi | Ví dụ |
|------|----------|-------|
| `Trend` | Đo thời gian, hiển thị avg/min/max/p95 | Response time của 1 API |
| `Counter` | Đếm tổng cộng | Tổng số lỗi |
| `Gauge` | Giá trị tại thời điểm hiện tại | Số connection đang mở |
| `Rate` | Tỷ lệ true/false | Tỷ lệ thành công |

---

## 9. Checks — Kiểm tra kết quả

`check()` giống như assertion trong unit test — kiểm tra response có đúng không.

```javascript
import http from 'k6/http';
import { check } from 'k6';

export default function () {
  const res = http.get('https://test.k6.io');

  check(res, {
    // Tên check: hàm trả về true/false
    'status là 200':         (r) => r.status === 200,
    'body có chữ "welcome"': (r) => r.body.includes('welcome'),
    'response < 500ms':      (r) => r.timings.duration < 500,
  });
}
```

Output sẽ hiện:
```
✓ status là 200
✓ body có chữ "welcome"
✗ response < 500ms  ← fail!
```

### Lưu ý quan trọng

`check()` **không dừng script** khi fail. Nó chỉ ghi lại kết quả.  
Nếu muốn dừng khi lỗi, dùng `fail()`:

```javascript
import { check, fail } from 'k6';

const res = http.post('/login', { username: 'user', password: 'pass' });

if (!check(res, { 'login thành công': (r) => r.status === 200 })) {
  fail('Login thất bại, không thể tiếp tục!');
}

// Code dưới đây chỉ chạy nếu login thành công
const token = res.json('token');
```

---

## 10. Thresholds — Đặt ngưỡng pass/fail

Threshold quyết định bài test **pass** hay **fail**.  
K6 trả về exit code 0 (pass) hoặc 1 (fail) → dùng trong CI/CD.

```javascript
export const options = {
  thresholds: {
    // 95% request phải hoàn thành trong 500ms
    'http_req_duration': ['p(95)<500'],

    // Tỷ lệ lỗi phải dưới 1%
    'http_req_failed': ['rate<0.01'],

    // 99% request phải hoàn thành trong 1 giây
    'http_req_duration': ['p(99)<1000'],

    // Custom metric threshold
    'login_duration': ['avg<300', 'p(95)<500'],
  },
};
```

### Threshold theo tag

Đặt threshold riêng cho từng API:

```javascript
import http from 'k6/http';

export const options = {
  thresholds: {
    // Chỉ áp dụng cho request có tag name="homepage"
    'http_req_duration{name:"homepage"}': ['p(95)<200'],
    'http_req_duration{name:"api"}':      ['p(95)<500'],
  },
};

export default function () {
  http.get('https://example.com/', { tags: { name: 'homepage' } });
  http.get('https://example.com/api/data', { tags: { name: 'api' } });
}
```

---

## 11. Scenarios — Kịch bản phức tạp

Scenarios cho phép bạn định nghĩa nhiều luồng test chạy đồng thời.

```javascript
export const options = {
  scenarios: {
    // Kịch bản 1: Test trang chủ với 10 VU liên tục
    homepage_test: {
      executor: 'constant-vus',  // Giữ số VU cố định
      vus: 10,
      duration: '30s',
      exec: 'testHomepage',      // Gọi hàm nào
    },

    // Kịch bản 2: Test API với ramp-up
    api_test: {
      executor: 'ramping-vus',   // Tăng giảm VU theo stages
      startVUs: 0,
      stages: [
        { duration: '10s', target: 20 },
        { duration: '20s', target: 20 },
      ],
      exec: 'testAPI',
    },
  },
};

// Hàm cho kịch bản 1
export function testHomepage() {
  http.get('https://example.com/');
  sleep(1);
}

// Hàm cho kịch bản 2
export function testAPI() {
  http.get('https://example.com/api/products');
  sleep(0.5);
}
```

### Các loại Executor

| Executor | Dùng khi |
|----------|----------|
| `constant-vus` | Giữ số VU cố định |
| `ramping-vus` | Tăng/giảm VU theo stages (dùng nhiều nhất) |
| `constant-arrival-rate` | Giữ cố định X RPS bất kể bao nhiêu VU cần |
| `ramping-arrival-rate` | Tăng/giảm RPS theo stages |
| `per-vu-iterations` | Mỗi VU chạy N lần rồi dừng |
| `shared-iterations` | Tổng N iterations chia đều cho các VU |

---

## 12. Ví dụ thực tế

### Ví dụ 1: Test API đăng nhập + lấy dữ liệu

```javascript
import http from 'k6/http';
import { check, sleep } from 'k6';

export const options = {
  stages: [
    { duration: '1m', target: 50 },   // Ramp up
    { duration: '3m', target: 50 },   // Sustained load
    { duration: '1m', target: 0 },    // Ramp down
  ],
  thresholds: {
    http_req_duration: ['p(95)<1000'],  // 95% request < 1s
    http_req_failed:   ['rate<0.05'],   // Error rate < 5%
  },
};

// Dữ liệu test (chạy 1 lần trước khi VU bắt đầu)
export function setup() {
  console.log('Bắt đầu bài test...');
  return { baseUrl: 'https://api.example.com' };
}

export default function (data) {
  const { baseUrl } = data;

  // Bước 1: Đăng nhập
  const loginRes = http.post(`${baseUrl}/auth/login`, JSON.stringify({
    email: 'test@example.com',
    password: 'password123',
  }), {
    headers: { 'Content-Type': 'application/json' },
  });

  check(loginRes, {
    'login status 200':   (r) => r.status === 200,
    'có access token':    (r) => r.json('access_token') !== undefined,
  });

  if (loginRes.status !== 200) {
    return; // Không tiếp tục nếu login fail
  }

  const token = loginRes.json('access_token');

  sleep(1); // Nghỉ 1s như người dùng thật

  // Bước 2: Lấy danh sách sản phẩm
  const productsRes = http.get(`${baseUrl}/products`, {
    headers: { Authorization: `Bearer ${token}` },
  });

  check(productsRes, {
    'products status 200':   (r) => r.status === 200,
    'có dữ liệu products':   (r) => r.json('data').length > 0,
    'response < 500ms':      (r) => r.timings.duration < 500,
  });

  sleep(2);
}

export function teardown(data) {
  console.log('Kết thúc bài test.');
}
```

### Ví dụ 2: Test CRUD hoàn chỉnh

```javascript
import http from 'k6/http';
import { check, sleep } from 'k6';

const BASE_URL = 'https://jsonplaceholder.typicode.com';

export const options = {
  vus: 5,
  duration: '1m',
};

export default function () {
  // CREATE
  const createRes = http.post(`${BASE_URL}/posts`, JSON.stringify({
    title: `Post ${Date.now()}`,
    body: 'Nội dung bài viết',
    userId: 1,
  }), { headers: { 'Content-Type': 'application/json' } });

  check(createRes, { 'CREATE: status 201': (r) => r.status === 201 });
  const postId = createRes.json('id');

  sleep(0.5);

  // READ
  const readRes = http.get(`${BASE_URL}/posts/${postId}`);
  check(readRes, { 'READ: status 200': (r) => r.status === 200 });

  sleep(0.5);

  // UPDATE
  const updateRes = http.put(`${BASE_URL}/posts/${postId}`, JSON.stringify({
    title: 'Tiêu đề đã cập nhật',
    body: 'Body đã cập nhật',
    userId: 1,
  }), { headers: { 'Content-Type': 'application/json' } });

  check(updateRes, { 'UPDATE: status 200': (r) => r.status === 200 });

  sleep(0.5);

  // DELETE
  const deleteRes = http.del(`${BASE_URL}/posts/${postId}`);
  check(deleteRes, { 'DELETE: status 200': (r) => r.status === 200 });

  sleep(1);
}
```

---

## Tổng kết — Bắt đầu từ đâu?

```
Bước 1: Cài k6
        ↓
Bước 2: Viết Smoke Test (1 VU, 1 phút) để test script đúng
        ↓
Bước 3: Viết Load Test với stages ramp-up/sustain/ramp-down
        ↓
Bước 4: Thêm checks để validate response
        ↓
Bước 5: Thêm thresholds để có pass/fail rõ ràng
        ↓
Bước 6: Tích hợp vào CI/CD pipeline
        ↓
Bước 7: Visualize với Grafana + InfluxDB (nâng cao)
```

### Cheat sheet lệnh

```bash
k6 run script.js                          # Chạy bình thường
k6 run --vus 10 --duration 30s script.js  # Override options
k6 run --out json=result.json script.js   # Lưu kết quả ra file
k6 run --out influxdb=http://localhost:8086/k6 script.js  # Gửi vào InfluxDB
```

---

*Tài liệu này được thiết kế để đọc từ trên xuống dưới. Sau khi đọc xong, bạn có đủ nền tảng để viết performance test cho bất kỳ API nào.*
