# Lộ trình học DevOps bằng cách tự làm (DIY)

> Dựa trên bài viết **["Từ backend học DevOps qua việc Do It Yourself"](https://viblo.asia/p/tu-backend-hoc-devops-qua-viec-do-it-yourself-aNj4vvk246r)** và repo **[minhpq331/devops-training](https://github.com/minhpq331/devops-training)** của tác giả Minh Phạm.
>
> Bản kế hoạch này giữ nguyên **dàn ý 15 module** và **triết lý** của tác giả, chỉ bổ sung ba thứ cho phù hợp với bạn: đổi stack Node.js → **Java/Spring Boot**, nối vào **bộ tài liệu networking** đã có, và **đề xuất nội dung cho 6 module tác giả chưa viết**.

---

## Phần I — Triết lý: vì sao học kiểu này

### 1. Học có mục đích, không học theo danh sách

Đây là điểm cốt lõi của tác giả:

> *"Vì mình muốn đưa ứng dụng của mình online — nên mình sẽ học về hosting, domain, DNS..."*

Ngược hẳn với cách học phổ biến là mở khoá học "DevOps roadmap 2026" rồi đi từ Linux → Docker → K8s → Terraform như một danh sách phải tick. Cách đó bạn học **công cụ**; cách này bạn học **vấn đề mà công cụ sinh ra để giải**.

Kiến thức chỉ dính lại khi nó gắn với một **trải nghiệm thật**. Bạn sẽ nhớ CORS mãi mãi nếu bạn tự tay dựng nginx rồi thấy frontend gọi backend bị chặn — chứ không phải vì đọc định nghĩa CORS.

### 2. Tự làm, tự sai

> *"You will learn by doing and make mistakes, not just by reading or watching tutorial videos."*

Repo của tác giả **cố tình không đưa lời giải**. Mỗi module chỉ có ba phần: **Requirements** (đích đến), **Instructions** (gợi ý, không phải hướng dẫn từng bước), **Useful resources** (link tự đọc).

Bạn phải tự Google, tự thử, tự hỏng, tự sửa. Đó là toàn bộ giá trị.

### 3. Đừng ngại làm cách "nông dân" trước

> *"Đừng ngại làm những thứ trông nông dân và lạc hậu trong lộ trình."*

Đây là ý hay nhất của bài viết. Bạn sẽ:

- Copy code lên server bằng **`scp`** trước khi biết CI/CD
- Chạy app bằng **`pm2`/`systemd`** trước khi biết Docker
- Dựng **Docker Swarm** trước khi lên Kubernetes

Nghe lạc hậu, nhưng mỗi bước "nông dân" đó **tạo ra một nỗi đau cụ thể**, và bước hiện đại tiếp theo chính là **lời giải cho nỗi đau đó**. Nhảy thẳng vào Kubernetes thì bạn có công cụ mà không có vấn đề — học thuộc YAML mà không hiểu vì sao nó tồn tại.

### 4. Không nhảy cóc

Tác giả nói rõ: hiểu các bước trước mới nắm được **"tại sao"** và **"như thế nào"** của bước sau. Thứ tự 15 module không phải ngẫu nhiên — nó là **chuỗi nhân quả**.

---

## Phần II — Chuẩn bị trước khi bắt đầu

| Thứ cần có | Ghi chú cho bạn |
|---|---|
| **Ứng dụng của chính bạn** | ✅ Đã có: [`practice-java`](../pom.xml) — Spring Boot. Cần bổ sung một **frontend SPA** (React/Vue) để đủ 3 tầng FE–BE–DB |
| **Server thật** | VPS Ubuntu LTS. Free tier: Oracle Cloud (rộng rãi nhất), AWS/GCP 12 tháng. Hoặc VPS rẻ ~5$/tháng |
| **Domain thật** | ~10$/năm (Namecheap, Cloudflare, Matbao). **Bắt buộc phải mua thật** — không có domain thì module 6, 7, 8 vô nghĩa |
| **Tài khoản Cloudflare** | Miễn phí, dùng làm DNS provider |
| **GitLab hoặc GitHub** | Tác giả dùng GitLab CI ở module 9 |
| **Fork repo training** | `github.com/minhpq331/devops-training` → làm bài trực tiếp trong fork của bạn |

> **Ngân sách tối thiểu**: ~10$/năm cho domain, còn lại dùng free tier. Đừng tiếc tiền domain — nó là thứ biến bài tập thành hệ thống thật.

### Điều chỉnh cho stack Java

Repo viết cho Node.js. Ánh xạ sang stack của bạn:

| Repo (Node.js) | Của bạn (Java) |
|---|---|
| `npm install` / `npm start` | `mvn package` → `java -jar app.jar` |
| `pm2` / `forever` | **`systemd` service** (chuẩn hơn cho Java) hoặc `supervisord` |
| `nvm` + `.nvmrc` | `sdkman` hoặc chỉ định JDK version trong Dockerfile |
| `.env` file | `application-{profile}.yml` + biến môi trường (Spring đọc được cả hai) |
| Build trên server | **Build artifact `.jar` trước rồi upload** — Java nặng, đừng build trên VPS 1GB RAM |

> ⚠️ **Bẫy riêng của Java trên VPS nhỏ**: JVM mặc định ăn RAM theo tỉ lệ máy. Trên VPS 1GB phải set `-Xmx256m` hoặc app bị OOM-kill. Đây sẽ là bài học đầu tiên của bạn ở module 4.

---

## Phần III — Lộ trình 15 module, chia 4 giai đoạn

### 🔨 GIAI ĐOẠN 1 — Một server, làm tay hết *(module 1–8)*

**Mục tiêu**: đưa app lên internet với domain thật và HTTPS, **không dùng Docker, không dùng CI/CD**. Mọi thứ gõ tay.

**Vì sao giai đoạn này quan trọng nhất**: đây là lúc bạn tích luỹ "nỗi đau" — deploy tay mệt thế nào, restart app rơi request ra sao, cấu hình nginx sai thì hỏng thế nào. Tất cả các giai đoạn sau là lời giải cho những nỗi đau này.

| # | Module | Mục tiêu | Ước lượng |
|---|---|---|---|
| 1 | **Preparing project** | App 3 tầng FE–BE–DB, tài liệu hoá schema + API + UI, tuân theo **12-Factor App**, gitflow | 3–5 ngày |
| 2 | **Setup a server** | VPS Ubuntu, tạo user sudo, **tắt root login**, SSH key-only, đổi port SSH, `ufw` | 2–3 ngày |
| 3 | **Setup dependencies** | Cài DB trên server, tìm **config folder + data folder**, tweak hiệu năng, **không bao giờ expose port DB ra internet** | 2–3 ngày |
| 4 | **Deploy backend** | `scp`/`rsync` artifact lên server, `.env`, chạy nền bằng `systemd`, tự restart khi crash/reboot | 3–4 ngày |
| 5 | **Deploy frontend** | Clone bằng **deploy key read-only**, build, serve static bằng nginx, FE gọi được BE | 2–3 ngày |
| 6 | **Setup domain** | Mua domain, trỏ NS về Cloudflare, tạo A record, **để DNS-only, chưa bật Proxy** | 1–2 ngày |
| 7 | **Setup reverse proxy** | nginx: `/` → FE, `/api/` → BE (strip prefix). Bonus: tách `api.domain.com` → **gặp CORS thật** | 4–6 ngày |
| 8 | **Setup SSL** | Certbot + ACME HTTP challenge, redirect 80→443, **auto-renew**. Bonus: wildcard qua DNS challenge | 2–3 ngày |

> **Module 7 là module khó nhất giai đoạn này** — tác giả cảnh báo thẳng. Nó dạy bạn `location` matching, `proxy_pass` với/không dấu `/`, và CORS. Tác giả nhấn mạnh: **đừng bypass CORS bằng `*`**, hãy hiểu và cấu hình đúng.

**Sau giai đoạn 1 bạn có**: `https://yourdomain.com` chạy thật, và một quy trình deploy tay dài dòng đến mức bạn *muốn* tự động hoá nó.

---

### ⚙️ GIAI ĐOẠN 2 — Tự động hoá việc gõ tay *(module 9)*

| # | Module | Mục tiêu | Ước lượng |
|---|---|---|---|
| 9 | **CI/CD basics** | Viết `deploy.sh` làm đúng những gì bạn vừa gõ tay. GitLab CI: SSH vào server, chạy script. Auto-deploy nhánh `dev`, **manual** cho `main` | 5–7 ngày |

**Điểm hay của module này**: tác giả bắt bạn viết **bash script trước**, rồi mới bọc CI quanh nó. Bạn hiểu CI/CD chỉ là "máy gõ hộ những lệnh bạn đã biết", không phải phép màu.

**Hai thử thách tác giả đặt ra**:
- Không được commit secret — dùng **GitLab CI variables**, không echo ra console
- Tìm cách **giảm downtime**: pull/build vào thư mục tạm rồi mới đổi, thay vì stop → build → start

---

### 📦 GIAI ĐOẠN 3 — Đóng gói và điều phối sơ khai *(module 10–12)*

> ⚠️ **Repo hiện chưa có nội dung cho module 10–15** (chỉ có tên trong README). Phần dưới là **đề xuất của mình** viết theo đúng format và tinh thần của tác giả.

| # | Module | Mục tiêu đề xuất | Ước lượng |
|---|---|---|---|
| 10 | **Deploy using Docker** | Viết Dockerfile **multi-stage** cho Spring Boot (build bằng Maven, run bằng JRE slim). Hiểu layer caching, `.dockerignore`, non-root user. Chạy app + DB bằng `docker compose`. So sánh: cái gì dễ hơn systemd, cái gì khó hơn | 5–7 ngày |
| 11 | **Deploy using Swarm** | `docker swarm init`, deploy stack, **scale 3 replica**, rolling update, healthcheck, overlay network, secret. Cảm nhận: "nhiều container trên nhiều máy" cần gì | 5–7 ngày |
| 12 | **Logging** | Log ra **stdout** (12-Factor), gom log tập trung: Loki + Promtail (nhẹ) hoặc ELK. Structured logging JSON. **Correlation ID** xuyên FE→BE | 5–7 ngày |

**Vì sao Swarm trước Kubernetes** — đây chính là ý "làm cái nông dân trước" của tác giả. Swarm dạy bạn **khái niệm** orchestration (service, replica, rolling update, overlay network, secret) với **1/10 độ phức tạp** của K8s. Sang K8s bạn chỉ phải học *cách khai báo mới*, không phải học lại *khái niệm*.

> 💡 Bro đã có sẵn [`docker-compose.yml`](../docker-compose.yml) với MySQL, Redis, Postgres, Kafka — **dùng lại được ngay** ở module 10.

---

### ☸️ GIAI ĐOẠN 4 — Kubernetes và vận hành thật *(module 13–15)*

| # | Module | Mục tiêu đề xuất | Ước lượng |
|---|---|---|---|
| 13 | **Deploy using Kubernetes** | k3s/kind trước, rồi managed cluster. Deployment, Service, Ingress, ConfigMap, Secret, **liveness/readiness probe**, resource limits, HPA | 2–3 tuần |
| 14 | **Advanced CI/CD** | Build image → push registry → deploy. **Blue-green / canary**. GitOps với ArgoCD. Rollback tự động. Quét bảo mật image | 1–2 tuần |
| 15 | **Monitoring** | Prometheus + Grafana + Alertmanager. **4 golden signals**. Alert đúng chỗ (cert sắp hết hạn, disk đầy, error rate). Uptime check từ ngoài | 1–2 tuần |

> 💡 Bro đã có [`deployment/dashboard-exporter-prometheus`](../deployment/) và Prometheus + Grafana trong compose — module 15 sẽ nhẹ hơn nhiều so với người bắt đầu từ 0.

---

## Phần IV — Nối với bộ tài liệu networking đã có

Đây là lợi thế lớn nhất của bro so với người mới bắt đầu: **bộ [networking-tu-zero](./operation-system/phase-0/networking-tu-zero/) 19 bài đã phủ sẵn phần lý thuyết** cho gần một nửa số module.

| Module training | Đọc trước bài nào | Vì sao |
|---|---|---|
| **2** Setup a server | [Bài 10 SSH](./operation-system/phase-0/networking-tu-zero/10-vao-server-ssh.md) · [Bài 09 Firewall](./operation-system/phase-0/networking-tu-zero/09-nguoi-gac-cong-firewall.md) | `sshd -t` trước khi reload, `ufw allow 22` trước khi enable — hai thứ cứu bạn khỏi mất server |
| **3** Setup dependencies | [Bài 05 Port & bind](./operation-system/phase-0/networking-tu-zero/05-so-phong-port-va-bind.md) · [Bài 09](./operation-system/phase-0/networking-tu-zero/09-nguoi-gac-cong-firewall.md) | Vì sao DB nên bind LAN chứ không `0.0.0.0`, và không bao giờ mở port ra internet |
| **4** Deploy backend | [Bài 05](./operation-system/phase-0/networking-tu-zero/05-so-phong-port-va-bind.md) | Bind `127.0.0.1` vs `0.0.0.0` — tác giả nhấn mạnh đúng điểm này |
| **5** Deploy frontend | [Bài 07 HTTP](./operation-system/phase-0/networking-tu-zero/07-ngon-ngu-http.md) | CORS — bạn sẽ gặp ngay ở đây |
| **6** Setup domain | [Bài 04 DNS](./operation-system/phase-0/networking-tu-zero/04-danh-ba-dns.md) | TTL, A record, NS record, vì sao đổi DNS chưa có hiệu lực ngay |
| **7** Reverse proxy | [Bài 12 Load balancer](./operation-system/phase-0/networking-tu-zero/12-chia-tai-load-balancer.md) · [Bài 07](./operation-system/phase-0/networking-tu-zero/07-ngon-ngu-http.md) | `proxy_set_header Host`, ba dòng keepalive, CORS preflight |
| **8** Setup SSL | [Bài 08 TLS](./operation-system/phase-0/networking-tu-zero/08-niem-phong-tls-https.md) | `fullchain.pem` vs `cert.pem`, SNI, alert cert 21 ngày |
| **9** CI/CD basics | [Bài 10 SSH](./operation-system/phase-0/networking-tu-zero/10-vao-server-ssh.md) | SSH key cho CI, deploy key, không commit secret |
| **12** Logging | [Bài 15 HTTP vận hành](./operation-system/phase-0/networking-tu-zero/15-http-khi-van-hanh.md) | `log_format` có `upstream_response_time` — **cấu hình trước khi cần** |
| **13** Kubernetes | [Bài 16 Container & K8s](./operation-system/phase-0/networking-tu-zero/16-container-va-kubernetes.md) · [Bài 14 MTU](./operation-system/phase-0/networking-tu-zero/14-tcp-khi-scale.md) | `kubectl get endpoints`, MTU 1450 của overlay |
| **15** Monitoring | [Bài 18 Debug](./operation-system/phase-0/networking-tu-zero/18-quy-trinh-debug-va-cong-cu.md) | Đo bằng bằng chứng, không đoán |

> **Cách dùng hai bộ cùng nhau**: đọc bài networking **ngay trước** khi làm module tương ứng — không đọc trước cả bộ. Đúng tinh thần "học có mục đích" của tác giả: học vì sắp cần dùng, không học để dự trữ.

---

## Phần V — Cách làm cho hiệu quả

### Quy tắc của tác giả

1. **Fork repo, làm bài trong fork của mình** — ghi note, command, config vào từng thư mục module.
2. **Đọc Requirements trước, đừng đọc Instructions vội.** Thử tự làm, bí mới mở gợi ý.
3. **Không copy lời giải từ internet mà không hiểu.** Tác giả nói thẳng về CORS: đừng bypass bằng `*`.
4. **Xin feedback sau mỗi module.** Tác giả sẵn sàng review — đây là phần "Who" của bài viết.

### Ba thứ mình khuyên thêm

**Ghi nhật ký sự cố.** Mỗi lần hỏng, ghi 4 dòng: *triệu chứng → mình đoán gì → thật ra là gì → lần sau nhận ra bằng dấu hiệu nào*. Sau 4 tháng bạn có một cuốn sổ đáng giá hơn mọi khoá học.

**Cố tình phá.** Sau khi mỗi module chạy được, dành 30 phút **làm nó hỏng**: tắt DB xem app báo gì, xoá default route, đổi cert sang cert hết hạn. Đây là cách các lab trong bộ networking được thiết kế, và nó hiệu quả.

**Đừng bỏ qua giai đoạn 1 vì "đã biết rồi".** Bro là backend dev nhiều năm nên rất dễ nghĩ module 1–5 là hiển nhiên. Nhưng nỗi đau của deploy tay chính là **nhiên liệu** cho các giai đoạn sau. Bỏ qua nó thì Docker và K8s chỉ còn là cú pháp.

---

## Phần VI — Ước lượng thời gian

| Giai đoạn | Module | Thời lượng |
|---|---|---|
| Chuẩn bị | mua domain, dựng VPS, viết FE | ~1 tuần |
| **1** — Một server, làm tay | 1–8 | ~5 tuần |
| **2** — Tự động hoá | 9 | ~1.5 tuần |
| **3** — Container & Swarm | 10–12 | ~4 tuần |
| **4** — Kubernetes & vận hành | 13–15 | ~6 tuần |
| | | **≈ 4 tháng** (1–2 giờ/ngày) |

Tác giả nói: *"Everything has a starting point... don't rush, take your time, and enjoy the learning process."* Con số trên là để bạn định hình, không phải để chạy đua.

---

## Bắt đầu ngay tuần này

```
□ Đọc bài viết gốc của tác giả (30 phút)
□ Fork github.com/minhpq331/devops-training
□ Mua domain (~10$) — đây là bước hay bị trì hoãn nhất
□ Đăng ký VPS free tier + tài khoản Cloudflare
□ Đọc Module 1 Requirements, đối chiếu với practice-java
□ Quyết định frontend: viết mới bằng React, hay dùng lại project cũ
```

Module 1 không cần server, không cần domain — làm được ngay hôm nay.

---

## Nguồn

- Bài viết: [Từ backend học DevOps qua việc Do It Yourself](https://viblo.asia/p/tu-backend-hoc-devops-qua-viec-do-it-yourself-aNj4vvk246r) — Minh Phạm
- Repo: [minhpq331/devops-training](https://github.com/minhpq331/devops-training)
- [12 Factor App](https://12factor.net/) — chuẩn được nhắc ở module 1
