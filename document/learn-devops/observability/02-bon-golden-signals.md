# Bài 02 — Bốn golden signals

> **Bộ**: [Observability](./README.md) · **Thời lượng**: ~35 phút · **Bài trước**: [01](./01-log-truy-duoc.md) · **Bài tiếp**: [03 — Alert đáng tin](./03-alert-dang-tin.md)

---

## 🎯 Kết quả sau 35 phút

Một dashboard trả lời được câu *"hệ thống có khoẻ không"* **trong 10 giây**, không phải cuộn qua 40 biểu đồ:

```
┌─ myapp · 1 giờ qua ─────────────────────────────────────┐
│                                                          │
│  TRAFFIC       12.4 req/s      ▁▂▃▅▆▅▃▂▁▂▃▅              │
│  ERRORS        0.3 %           ▁▁▁▁▁▁▁▁▁▁▁▂    🟢        │
│  LATENCY p95   184 ms          ▂▂▃▂▂▃▂▂▂▃▂▂    🟢        │
│  SATURATION    heap 81 %       ▃▄▅▅▆▆▆▇▇▇▇▇    🟡        │
│                                                          │
└──────────────────────────────────────────────────────────┘
```

Bốn dòng. Nhìn màu là biết cần lo hay không.

---

## 🔨 Làm cho nó chạy

### Bốn truy vấn, mỗi signal một cái

Dùng lại setup từ [bài 00](./00-dashboard-dau-tien.md). Tạo dashboard mới với đúng 4 panel:

**1. Traffic** — đang có bao nhiêu tải?

```promql
sum(rate(http_server_requests_seconds_count{application="myapp"}[1m]))
```

**2. Errors** — bao nhiêu phần trăm hỏng?

```promql
sum(rate(http_server_requests_seconds_count{application="myapp",status=~"5.."}[1m]))
/ sum(rate(http_server_requests_seconds_count{application="myapp"}[1m])) * 100
```

**3. Latency** — chậm bao nhiêu? Vẽ **ba đường** cùng một panel:

```promql
histogram_quantile(0.50, sum by (le) (rate(http_server_requests_seconds_bucket{application="myapp"}[5m])))
histogram_quantile(0.95, sum by (le) (rate(http_server_requests_seconds_bucket{application="myapp"}[5m])))
histogram_quantile(0.99, sum by (le) (rate(http_server_requests_seconds_bucket{application="myapp"}[5m])))
```

**4. Saturation** — sắp hết cái gì? Với Spring Boot, ba thứ đáng nhìn nhất:

```promql
# Heap đang dùng (%)
sum(jvm_memory_used_bytes{application="myapp",area="heap"})
/ sum(jvm_memory_max_bytes{application="myapp",area="heap"}) * 100

# Connection pool đã dùng bao nhiêu phần
hikaricp_connections_active{application="myapp"} / hikaricp_connections_max{application="myapp"} * 100

# Thread pool
tomcat_threads_busy_threads{application="myapp"} / tomcat_threads_config_max_threads{application="myapp"} * 100
```

### Đặt ngưỡng màu

Trong Grafana, mỗi panel → **Thresholds**:

| Panel | 🟢 | 🟡 | 🔴 |
|---|---|---|---|
| Errors | < 1% | 1–5% | > 5% |
| Latency p95 | < 300ms | 300ms–1s | > 1s |
| Saturation | < 70% | 70–85% | > 85% |

Traffic **không đặt ngưỡng** — nó là ngữ cảnh, không phải vấn đề. Traffic cao không xấu; traffic cao *mà* error cao mới xấu.

### Thử làm nó đổi màu

```bash
# tạo tải bằng k6 đã có sẵn trong repo
k6 run --vus 50 --duration 60s k6/script.js
```

Nhìn latency p95 và saturation nhích lên. Đây là lúc dashboard chứng minh nó hoạt động.

---

## 🔍 Chuyện gì vừa xảy ra

Bốn signal này đến từ [Google SRE Book](https://sre.google/sre-book/monitoring-distributed-systems/), và chúng là **bộ tối thiểu đủ dùng**:

| Signal | Trả lời câu hỏi | Nếu chỉ có một cái này |
|---|---|---|
| **Latency** | Người dùng đợi bao lâu? | Biết trải nghiệm tệ hay không |
| **Traffic** | Đang chịu bao nhiêu tải? | Biết bối cảnh để hiểu ba cái kia |
| **Errors** | Bao nhiêu phần trăm hỏng? | Biết có sự cố hay không |
| **Saturation** | Sắp hết tài nguyên nào? | Biết **trước** khi sập |

**Saturation là cái báo sớm nhất.** Ba cái đầu cho biết *đang* có vấn đề; saturation cho biết *sắp* có. Heap 85% và tăng đều nghĩa là bro còn khoảng 20 phút trước khi OOM.

### Vì sao latency trung bình là con số vô nghĩa

```
100 request:
  99 request × 10ms
   1 request × 5000ms
  ────────────────────
  Trung bình = 59.9ms      ← "ổn mà"
  p95        = 10ms
  p99        = 5000ms      ← sự thật
```

Trung bình bị kéo bởi số đông và che mất phần đuôi. Mà phần đuôi mới là **người dùng đang chửi**.

Vẽ p50 / p95 / p99 cùng một panel cho bro thấy **hình dạng** của phân bố:

- Ba đường sát nhau → hệ thống ổn định, mọi người trải nghiệm như nhau
- p99 tách xa → có một nhóm nhỏ bị rất chậm. Thường là: cache miss, query thiếu index, hoặc GC pause

**Đừng cộng percentile lại.** `p95 của service A + p95 của service B ≠ p95 của toàn hệ thống`. Percentile không cộng được — muốn biết end-to-end thì phải đo end-to-end.

---

## ⚠️ Bẫy

> **1. Dashboard 40 panel.**
> Nhìn vào không biết bắt đầu từ đâu, nên không ai nhìn. Bốn signal trước, chi tiết để dashboard riêng — mở khi đã biết vấn đề nằm ở đâu.

> **2. Dùng latency trung bình.**
> Che mất phần đuôi. Luôn dùng percentile. Nếu công cụ chỉ cho trung bình thì đổi công cụ.

> **3. Đặt ngưỡng cho traffic.**
> Traffic là ngữ cảnh, không phải vấn đề. Alert "traffic tăng" sẽ nổ mỗi lần có chiến dịch marketing. Cái đáng alert là error hoặc latency **tăng theo** traffic.

> **4. Chỉ nhìn CPU cho saturation.**
> App Java hiếm khi hết CPU trước khi hết một thứ khác. Ba thứ cạn trước: **heap**, **connection pool**, **thread pool**. Thiếu ba cái này thì bro sẽ thấy app treo mà CPU vẫn 30%.

> **5. Dashboard đẹp mà không ai mở.**
> Dashboard phải nằm ở chỗ team nhìn thấy — màn hình chung, hoặc link ghim trong kênh chat. Dashboard phải mở 5 lớp menu mới tới thì coi như không có.

---

## ✅ Tự kiểm tra

**1.** API của bro có latency trung bình 60ms. Con số đó nói lên điều gì về trải nghiệm người dùng?

<details>
<summary>Đáp án</summary>

**Gần như không nói lên gì.**

Nó tương thích với cả hai kịch bản:
- Mọi request đều ~60ms → ai cũng hài lòng
- 99 request 10ms + 1 request 5 giây → có người đợi 5 giây và đang rất bực

Trung bình bị kéo bởi số đông và **che mất phần đuôi**. Phải nhìn p95 và p99.

Quy tắc: p95 nói về trải nghiệm của đa số; p99 nói về nhóm tệ nhất — và nhóm đó chính là người viết review 1 sao.
</details>

**2.** Vì sao saturation là signal báo sớm nhất trong bốn cái?

<details>
<summary>Đáp án</summary>

Vì ba cái kia đo **hậu quả**, saturation đo **nguyên nhân sắp tới**.

Latency tăng, error tăng nghĩa là **đã** có người bị ảnh hưởng. Còn heap 85% và tăng đều nghĩa là bro còn khoảng 20 phút trước khi OOM — đủ thời gian scale hoặc restart có kế hoạch.

Đó là lý do alert dựa trên saturation (disk sắp đầy, connection pool sắp cạn) có giá trị hơn alert dựa trên error: bro can thiệp **trước** khi user thấy gì.
</details>

**3.** App treo, request timeout, nhưng CPU chỉ 30%. Nhìn metric nào?

<details>
<summary>Đáp án</summary>

**Connection pool và thread pool** — hai thứ cạn trước CPU với app Java.

```promql
hikaricp_connections_pending{application="myapp"}    # đang xếp hàng chờ connection
tomcat_threads_busy_threads{application="myapp"}     # thread đang bận
```

Kịch bản điển hình: một query chậm giữ connection lâu → pool cạn → mọi request khác xếp hàng chờ → app "treo" trong khi CPU rảnh vì tất cả đều đang **đợi**, không phải đang **tính**.

Cùng loại vấn đề với accept queue ở [networking Bài 14](../networking/14-tcp-khi-scale.md) — nghẽn ở hàng đợi, không phải ở năng lực xử lý.
</details>

**4.** Vì sao không đặt alert cho traffic?

<details>
<summary>Đáp án</summary>

Vì **traffic cao không phải vấn đề** — có khi còn là tin vui.

Alert "traffic tăng 200%" sẽ nổ mỗi lần chạy chiến dịch marketing, mỗi lần được lên báo. Nổ vài lần vô ích là người ta tắt thông báo, và lúc có sự cố thật thì không ai thấy.

Traffic là **ngữ cảnh** để đọc ba signal kia: latency tăng lúc traffic tăng gấp 5 là bình thường; latency tăng lúc traffic không đổi mới là dấu hiệu xấu.

Cái đáng alert: **error rate**, **latency**, **saturation**. Bài 03 nói kỹ.
</details>

**5.** Service A có p95 = 100ms, service B có p95 = 150ms. Request đi qua cả hai thì p95 end-to-end là bao nhiêu?

<details>
<summary>Đáp án</summary>

**Không tính được từ hai con số đó.** Chắc chắn không phải 250ms.

Percentile **không cộng được**. Request nằm ở p95 của A không nhất thiết cũng nằm ở p95 của B — chúng là hai phân bố độc lập. Kết quả thật có thể thấp hơn hoặc cao hơn 250ms tuỳ vào tương quan giữa hai bên.

Muốn biết end-to-end thì phải **đo end-to-end**: đặt một histogram ở điểm vào (nginx hoặc gateway) đo toàn bộ hành trình.

Đây cũng là lý do distributed tracing tồn tại — khi chuỗi service dài, chỉ đo từng chặng là không đủ.
</details>

---

⬅️ [Bài 01](./01-log-truy-duoc.md) · [Mục lục](./README.md) · [Bài 03 — Alert đáng tin](./03-alert-dang-tin.md) ➡️
