# Module 15 — Monitoring

> **Module trước**: [14 — CI/CD nâng cao](../14-cicd-nang-cao/) · [📚 Mục lục](../README.md)
>
> 🏁 Module cuối. Xong cái này là bạn có một hệ thống **vận hành được**, không chỉ chạy được.

---

## Mục tiêu

Bạn biết hệ thống có vấn đề **trước khi** người dùng phàn nàn. Và khi có sự cố, bạn nhìn dashboard là biết hỏng ở đâu — không phải SSH vào mò.

---

## Yêu cầu

- [ ] Prometheus thu thập metric từ: app, node, database, nginx/ingress
- [ ] Grafana có dashboard cho **4 golden signals**: latency, traffic, errors, saturation
- [ ] Alertmanager gửi cảnh báo về nơi bạn thật sự đọc (Telegram, Slack, email)
- [ ] Có ít nhất 5 alert **có ý nghĩa** (xem gợi ý)
- [ ] **Uptime check từ bên ngoài** — không tự giám sát chính mình
- [ ] **Alert cert hết hạn trước 21 ngày**
- [ ] Bạn đã **cố tình gây sự cố** và xác nhận alert thật sự nổ

---

## Gợi ý

**Bro đã có sẵn rất nhiều**: [`docker-compose.yml`](../../../docker-compose.yml) có Prometheus, Grafana, node-exporter, mysqld-exporter, postgres-exporter, redis-exporter. Và [`deployment/dashboard-exporter-prometheus`](../../../deployment/). Module này với bạn nhẹ hơn nhiều so với người bắt đầu từ 0 — việc chính là **đưa nó lên production** và **thêm alert**.

**Về Spring Boot metrics**: Actuator + Micrometer expose sẵn endpoint Prometheus. Bật lên là có ngay hàng trăm metric: JVM heap, GC, thread pool, HikariCP, HTTP request theo status và latency. Không cần viết gì.

**Về 4 golden signals** — đây là khung để không lạc trong hàng trăm metric:

| Signal | Câu hỏi | Metric gợi ý |
|---|---|---|
| **Latency** | Chậm không? | p50 / p95 / p99 (đừng dùng trung bình) |
| **Traffic** | Đang bao nhiêu tải? | request/giây |
| **Errors** | Bao nhiêu % hỏng? | tỉ lệ 5xx |
| **Saturation** | Sắp hết cái gì? | CPU, RAM, disk, connection pool |

**Về alert — nguyên tắc quan trọng nhất**: alert phải **hành động được**. Alert mà bạn không làm gì khi nhận được thì nên xoá. Alert nổ quá nhiều thì người ta tắt thông báo, và lúc có sự cố thật thì không ai thấy.

Năm alert đáng có đầu tiên:
1. Site không truy cập được từ bên ngoài
2. Tỉ lệ 5xx vượt ngưỡng trong X phút
3. Disk sắp đầy (cảnh báo ở 80%, không phải 95%)
4. Cert còn dưới 21 ngày
5. Pod restart liên tục / app OOM

**Vì sao uptime check phải từ ngoài**: nếu server sập, hệ thống giám sát chạy trên chính server đó cũng sập — không ai báo cho bạn. Dùng dịch vụ ngoài: UptimeRobot (free), Better Stack, hoặc tự dựng ở nơi khác.

---

## Bẫy riêng của Spring Boot

- **Actuator endpoint không được lộ ra internet.** `/actuator/env` và `/actuator/heapdump` lộ toàn bộ config và bộ nhớ. Chỉ expose `health` và `prometheus`, và chặn ở tầng ingress.
- **Metric có cardinality cao giết Prometheus.** Đưa user ID hoặc URL có tham số vào label là bạn tạo ra hàng triệu time series. Dùng URI template (`/users/{id}`), không phải URI thật.
- Đo latency bằng **trung bình** thì vô nghĩa — nó che mất phần đuôi. Luôn dùng percentile.

---

## Đọc trước nếu cần

- [Bài 18 — Quy trình debug và bộ công cụ](../../operation-system/phase-0/networking-tu-zero/18-quy-trinh-debug-va-cong-cu.md) — mục 5: đưa ra bằng chứng thay vì cảm giác. Đây chính là tinh thần của monitoring
- [Bài 08 — TLS](../../operation-system/phase-0/networking-tu-zero/08-niem-phong-tls-https.md) — vì sao alert cert phải đo từ bên ngoài, không tin `certbot.timer`

---

## Tài liệu tự đọc

- [Google SRE Book — Monitoring Distributed Systems](https://sre.google/sre-book/monitoring-distributed-systems/) — chương gốc về 4 golden signals
- [Spring Boot — Metrics](https://docs.spring.io/spring-boot/reference/actuator/metrics.html)
- [Prometheus — Alerting rules](https://prometheus.io/docs/prometheus/latest/configuration/alerting_rules/)
- [Awesome Prometheus Alerts](https://samber.github.io/awesome-prometheus-alerts/) — alert viết sẵn cho hầu hết mọi thứ
- [UptimeRobot](https://uptimerobot.com/) — uptime check miễn phí

---

## Tự đánh giá

- [ ] Dashboard trả lời được trong 10 giây: hệ thống đang khoẻ hay không
- [ ] Bạn **tắt một pod** → alert nổ trong vòng vài phút
- [ ] Bạn **đổ tải bằng k6** (đã có sẵn trong repo) → thấy latency và saturation tăng trên dashboard
- [ ] Bạn **làm đầy disk có kiểm soát** → alert nổ
- [ ] Alert đến đúng nơi bạn thật sự đọc, không phải email không ai mở
- [ ] Uptime check từ ngoài báo được ngay cả khi server sập hoàn toàn
- [ ] Mọi alert bạn có đều **hành động được** — không có cái nào bạn nhận rồi kệ

---

## Nhật ký

`NHAT-KY.md`

---

## 🏁 Hết lộ trình

Nhìn lại quãng đường: bạn bắt đầu bằng một app chạy trên localhost, kết thúc bằng một hệ thống chạy trên Kubernetes, có CI/CD, có log tập trung, có giám sát và cảnh báo — và **bạn tự tay dựng từng lớp một**.

Quan trọng hơn cả kết quả: bạn đã đi qua từng bước "nông dân" trước khi tới bước hiện đại, nên bạn biết **mỗi công cụ sinh ra để giải nỗi đau nào**. Đó là thứ mà người học K8s trước không có.

### Đọc lại nhật ký

Giờ mở toàn bộ `NHAT-KY.md` của 15 module ra đọc một lượt. Đó là tài sản giá trị nhất bạn có sau lộ trình này — và là thứ đáng mang ra kể nhất khi phỏng vấn.

### Đi tiếp từ đây

| Nhánh | Chủ đề |
|---|---|
| **Infrastructure as Code** | Terraform, Ansible — dựng lại toàn bộ hạ tầng bằng code |
| **Kubernetes sâu** | Operator, CRD, service mesh, NetworkPolicy, `ndots:5`, `externalTrafficPolicy` |
| **Bảo mật** | mTLS, secret management (Vault), image signing, RBAC |
| **Hiệu năng** | Load test có phương pháp, capacity planning, tối ưu chi phí cloud |
| **Vận hành** | On-call, postmortem, SLO/SLI, chaos engineering |
