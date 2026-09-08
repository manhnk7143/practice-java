# Bài 00 — Dashboard đầu tiên

> **Bộ**: [Observability](./README.md) · **Thời lượng**: ~30 phút · **Bài tiếp**: [01 — Log truy được](./01-log-truy-duoc.md)

---

## 🎯 Kết quả sau 30 phút

Grafana hiện số liệu của **app Spring Boot thật** của bro — không phải demo, không phải dữ liệu mẫu:

```
┌─ myapp ────────────────────────────────────────────┐
│  Request/giây      12.4                            │
│  Tỉ lệ lỗi 5xx     0.3 %                           │
│  Latency p95       184 ms                          │
│  Heap đang dùng    412 MB / 512 MB   ⚠             │
└────────────────────────────────────────────────────┘
```

Bro bắn một request lỗi, biểu đồ nhích lên trong vòng 15 giây.

---

## 🔨 Làm cho nó chạy

Lợi thế lớn: [`docker-compose.yml`](../../../docker-compose.yml) của bro **đã có sẵn** Prometheus, Grafana và 5 exporter. Bài này chỉ cắm app vào cái đang chạy.

### Bước 1 — App phun ra metric

Thêm vào `pom.xml`:

```xml
<dependency>
  <groupId>org.springframework.boot</groupId>
  <artifactId>spring-boot-starter-actuator</artifactId>
</dependency>
<dependency>
  <groupId>io.micrometer</groupId>
  <artifactId>micrometer-registry-prometheus</artifactId>
</dependency>
```

`application.yml`:

```yaml
management:
  endpoints.web.exposure.include: health,prometheus   # CHỈ hai cái này
  metrics.tags.application: myapp
  endpoint.health.probes.enabled: true
```

Khởi động app, kiểm tra:

```bash
curl -s localhost:8080/actuator/prometheus | head -20
```

Thấy hàng trăm dòng `jvm_memory_used_bytes{...}` là được.

### Bước 2 — Prometheus đi lấy

Thêm vào `prometheus.yml`:

```yaml
scrape_configs:
  - job_name: myapp
    metrics_path: /actuator/prometheus
    scrape_interval: 15s
    static_configs:
      - targets: ['host.docker.internal:8080']   # Linux: dùng IP docker0
```

Reload Prometheus, mở `http://localhost:9090/targets` — job `myapp` phải là **UP**.

### Bước 3 — Vẽ 3 panel

Grafana → **New dashboard**. Ba truy vấn PromQL, chỉ cần ba cái này:

```promql
# 1. Request mỗi giây
sum(rate(http_server_requests_seconds_count{application="myapp"}[1m]))

# 2. Tỉ lệ lỗi 5xx (%)
sum(rate(http_server_requests_seconds_count{application="myapp",status=~"5.."}[1m]))
/ sum(rate(http_server_requests_seconds_count{application="myapp"}[1m])) * 100

# 3. Latency p95 (giây)
histogram_quantile(0.95,
  sum by (le) (rate(http_server_requests_seconds_bucket{application="myapp"}[5m])))
```

### Bước 4 — Làm nó nhúc nhích

```bash
# bắn 200 request bình thường
for i in $(seq 200); do curl -s -o /dev/null localhost:8080/api/health; done

# bắn 20 request vào endpoint không tồn tại
for i in $(seq 20); do curl -s -o /dev/null localhost:8080/khong-ton-tai; done
```

Đợi 15–30 giây. Biểu đồ nhích. **Giờ bro có mắt.**

> Bro đã có sẵn `k6` trong repo — dùng nó để tạo tải thật thay vì vòng `for`, biểu đồ sẽ đẹp hơn nhiều.

---

## 🔍 Chuyện gì vừa xảy ra

**Prometheus dùng mô hình kéo (pull), không phải đẩy.** App chỉ mở một endpoint HTTP và ngồi im; Prometheus tự đến lấy mỗi 15 giây. Hệ quả: app không cần biết Prometheus tồn tại, và Prometheus chết thì app vẫn chạy bình thường.

**Micrometer đã đo sẵn mọi thứ.** Bro không viết dòng code đo nào. Actuator + Micrometer tự cung cấp: HTTP request theo status và latency, JVM heap và GC, thread pool, HikariCP connection pool. Hàng trăm metric miễn phí.

**`rate()` là hàm bro sẽ dùng nhiều nhất.** Metric kiểu counter chỉ tăng, giá trị thô của nó vô nghĩa (*"đã có 1.284.221 request từ lúc khởi động"*). `rate(...[1m])` biến nó thành *"bao nhiêu request mỗi giây trong 1 phút qua"* — thứ thật sự dùng được.

**`histogram_quantile` cho percentile.** Latency **trung bình** che mất phần đuôi: 99 request 10ms + 1 request 5 giây → trung bình 60ms, nghe ổn, trong khi có người đợi 5 giây. Bài 02 nói kỹ.

---

## ⚠️ Bẫy

> **1. Expose toàn bộ actuator ra ngoài.**
> `include: "*"` mở luôn `/actuator/env` (lộ toàn bộ config kể cả password) và `/actuator/heapdump` (tải về được cả bộ nhớ). Chỉ mở `health` và `prometheus`, và chặn ở tầng nginx/ingress.

> **2. Label có cardinality cao.**
> Đưa user ID hoặc URL có tham số vào label là tạo ra hàng triệu time series, giết Prometheus. Spring dùng **URI template** (`/users/{id}`) chứ không phải URI thật — đừng phá điều đó bằng custom metric.

> **3. `scrape_interval` quá ngắn.**
> 1 giây nghe "realtime" nhưng làm Prometheus ngốn disk và CPU. 15 giây là chuẩn công nghiệp, đủ nhanh cho mọi alert thực tế.

> **4. Không có `application` label.**
> Nhiều app cùng đẩy metric mà không phân biệt được của ai. Dòng `metrics.tags.application` giải quyết.

---

## ✅ Tự kiểm tra

**1.** Vì sao Prometheus dùng pull thay vì để app đẩy metric lên?

<details>
<summary>Đáp án</summary>

Vài lý do thực dụng:

- **App không cần biết Prometheus tồn tại.** Cấu hình nằm một chỗ (Prometheus), không rải khắp các app.
- **Phát hiện app chết dễ hơn.** Scrape fail = app không phản hồi. Với mô hình push, "không nhận được gì" có thể là app chết, mạng lỗi, hoặc app chưa gửi.
- **Không sợ đàn app đè chết** hệ thống giám sát khi có sự cố diện rộng.

Đánh đổi: job chạy ngắn (batch, cron) chết trước khi kịp bị scrape — trường hợp đó dùng Pushgateway.
</details>

**2.** Vì sao `http_server_requests_seconds_count` thô là con số vô dụng?

<details>
<summary>Đáp án</summary>

Vì nó là **counter** — chỉ tăng từ lúc app khởi động. Thấy `1.284.221` không nói lên gì: app chạy 3 tháng hay 3 phút? Đang bận hay đang rảnh?

`rate(...[1m])` biến nó thành **tốc độ**: bao nhiêu request mỗi giây trong 1 phút qua. Đó mới là thứ so sánh được và vẽ biểu đồ được.

Và `rate()` còn tự xử lý việc counter reset về 0 khi app restart — tính tay thì sẽ ra số âm.
</details>

**3.** Bro thêm label `user_id` vào metric để biết ai gọi nhiều nhất. Chuyện gì xảy ra?

<details>
<summary>Đáp án</summary>

**Cardinality bùng nổ.** Prometheus tạo một time series riêng cho **mỗi tổ hợp label**. 100.000 user × 20 endpoint × 5 status = 10 triệu time series.

Hậu quả: Prometheus ngốn RAM tới mức OOM, truy vấn chậm dần rồi timeout, và có khi kéo sập cả hệ thống giám sát đúng lúc bro cần nó nhất.

**Quy tắc**: label chỉ dùng cho giá trị có **tập hợp nhỏ và cố định** — status code, endpoint template, tên service. Muốn biết ai gọi nhiều thì đó là việc của **log**, không phải metric.
</details>

**4.** Vì sao không được expose toàn bộ actuator?

<details>
<summary>Đáp án</summary>

Vài endpoint lộ thông tin nghiêm trọng:

- `/actuator/env` — **toàn bộ biến môi trường và config**, kể cả password DB
- `/actuator/heapdump` — tải về được **cả bộ nhớ** của app, trong đó có token, session, dữ liệu người dùng
- `/actuator/configprops` — cấu hình chi tiết
- `/actuator/shutdown` — tắt app (may là mặc định tắt)

Chỉ mở `health` (cho probe) và `prometheus` (cho scrape). Và chặn cả hai ở tầng nginx/ingress để chúng chỉ truy cập được từ mạng nội bộ.
</details>

---

⬅️ [Mục lục](./README.md) · [Bài 01 — Log truy được](./01-log-truy-duoc.md) ➡️
