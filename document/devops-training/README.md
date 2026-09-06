# DevOps Training — tự làm từ đầu tới cuối

> Dựa trên repo **[minhpq331/devops-training](https://github.com/minhpq331/devops-training)** và bài viết **["Từ backend học DevOps qua việc Do It Yourself"](https://viblo.asia/p/tu-backend-hoc-devops-qua-viec-do-it-yourself-aNj4vvk246r)** của tác giả **Minh Phạm**.
>
> Bản này giữ nguyên **dàn ý 15 module** và **phương pháp** của tác giả, chỉ đổi stack sang **Java/Spring Boot** và nối vào [bộ tài liệu networking](../operation-system/phase-0/networking-tu-zero/) đã có.

---

## Đây KHÔNG phải tutorial

Mỗi module chỉ có bốn thứ:

```
Mục tiêu            → đích đến là gì
Yêu cầu             → làm xong thì hệ thống phải như thế nào
Gợi ý               → đủ để bạn không bí, KHÔNG đủ để copy-paste
Tài liệu tự đọc     → link, bạn tự đọc tự rút ra
```

**Không có lời giải. Không có lệnh copy-paste.** Đó là chủ đích, không phải thiếu sót.

> *"You will learn by doing and make mistakes, not just by reading or watching tutorial videos."* — tác giả

Bạn sẽ Google, sẽ thử sai, sẽ làm hỏng, sẽ sửa. Đó là toàn bộ giá trị của bộ này. Nếu bạn muốn tài liệu giải thích cặn kẽ thì đó là việc của [bộ networking](../operation-system/phase-0/networking-tu-zero/) — đọc nó **khi cần**, không đọc trước.

---

## Ba nguyên tắc phải nhớ

**1. Học có mục đích.** *"Vì mình muốn đưa ứng dụng của mình online — nên mình sẽ học về hosting, domain, DNS."* Không học để dự trữ.

**2. Làm cách "nông dân" trước.** Bạn sẽ `scp` file lên server trước khi biết CI/CD, chạy app bằng `systemd` trước khi biết Docker, dựng Swarm trước khi lên Kubernetes. Mỗi bước lạc hậu **tạo ra một nỗi đau cụ thể**, và bước hiện đại tiếp theo chính là lời giải cho nỗi đau đó.

**3. Một sản phẩm duy nhất.** Cả 15 module xây đúng **một thứ**: ứng dụng của bạn, chạy thật, trên domain thật. Không có bài tập rời rạc nào.

---

## Chuẩn bị

| Cần | Ghi chú |
|---|---|
| **App của bạn** | ✅ [`practice-java`](../../pom.xml) — Spring Boot. Cần bổ sung **frontend SPA** |
| **VPS Ubuntu LTS** | Oracle Cloud free tier (rộng nhất), hoặc VPS ~5$/tháng |
| **Domain thật** | ~10$/năm. **Bắt buộc mua thật** — không có thì module 6, 7, 8 vô nghĩa |
| **Cloudflare** | Miễn phí, làm DNS provider |
| **GitLab / GitHub** | Cho module 9 |

---

## Lộ trình

### 🔨 Giai đoạn 1 — Một server, gõ tay hết

Không Docker. Không CI/CD. Kết thúc bằng `https://domain-cua-ban.com` chạy thật.

| # | Module | Xong khi |
|---|---|---|
| 1 | [Chuẩn bị dự án](./01-chuan-bi-du-an/) | App 3 tầng chạy local, tài liệu hoá, theo 12-Factor |
| 2 | [Dựng server](./02-dung-server/) | SSH key-only, root bị khoá, firewall bật, không tự khoá mình |
| 3 | [Cài dependencies](./03-cai-dependencies/) | DB chạy, không lộ ra internet, có user riêng |
| 4 | [Deploy backend](./04-deploy-backend/) | API chạy nền, tự restart sau reboot |
| 5 | [Deploy frontend](./05-deploy-frontend/) | FE gọi được BE từ trình duyệt |
| 6 | [Dựng domain](./06-dung-domain/) | Vào được app bằng tên miền |
| 7 | [Reverse proxy](./07-reverse-proxy/) | Một domain phục vụ cả FE và BE |
| 8 | [Cài SSL](./08-cai-ssl/) | HTTPS, auto-renew hoạt động |

### ⚙️ Giai đoạn 2 — Tự động hoá

| # | Module | Xong khi |
|---|---|---|
| 9 | [CI/CD cơ bản](./09-cicd-co-ban/) | Push code lên `dev` là tự deploy |

### 📦 Giai đoạn 3 — Đóng gói

| # | Module | Xong khi |
|---|---|---|
| 10 | [Deploy bằng Docker](./10-deploy-bang-docker/) | App chạy trong container, image gọn |
| 11 | [Deploy bằng Swarm](./11-deploy-bang-swarm/) | 3 replica, rolling update không downtime |
| 12 | [Logging](./12-logging/) | Log tập trung, truy được một request xuyên FE→BE |

### ☸️ Giai đoạn 4 — Kubernetes và vận hành

| # | Module | Xong khi |
|---|---|---|
| 13 | [Deploy bằng Kubernetes](./13-deploy-bang-kubernetes/) | Ingress + probe + limits, pod chết tự lên lại |
| 14 | [CI/CD nâng cao](./14-cicd-nang-cao/) | Build image → push → deploy, rollback được |
| 15 | [Monitoring](./15-monitoring/) | Alert nổ **trước** khi user phàn nàn |

---

## Cách làm mỗi module

```
1. Đọc "Mục tiêu" và "Yêu cầu"     → biết đích đến
2. THỬ TỰ LÀM TRƯỚC                → đừng mở "Gợi ý" vội
3. Bí thì mở "Gợi ý"               → vẫn phải tự tìm cách
4. Đọc "Tài liệu tự đọc"           → hiểu vì sao, không chỉ làm được
5. Ghi vào "Nhật ký"               → phần quan trọng nhất, xem dưới
6. Tick "Tự đánh giá"              → chưa đủ thì chưa sang module sau
```

### Nhật ký sự cố — đừng bỏ qua

Mỗi lần hỏng, ghi vào file `NHAT-KY.md` trong thư mục module đúng 4 dòng:

```
Triệu chứng     : app trả 502, nginx log ghi us=- ua=127.0.0.1:8080
Mình đoán       : app chết
Thật ra là      : app bind 127.0.0.1 nhưng nginx proxy tới IP LAN
Lần sau nhận ra : us=- và urt=- nghĩa là chưa từng kết nối được backend
```

Sau 4 tháng bạn có một cuốn sổ đáng giá hơn mọi khoá học. Đây cũng là thứ bạn mang ra kể khi phỏng vấn.

→ Dùng [`NHAT-KY-mau.md`](./NHAT-KY-mau.md) làm mẫu, copy vào từng thư mục module.

---

## Bảng tiến độ

| # | Module | Bắt đầu | Xong | Ghi chú |
|---|---|---|---|---|
| 1 | Chuẩn bị dự án | | | |
| 2 | Dựng server | | | |
| 3 | Cài dependencies | | | |
| 4 | Deploy backend | | | |
| 5 | Deploy frontend | | | |
| 6 | Dựng domain | | | |
| 7 | Reverse proxy | | | |
| 8 | Cài SSL | | | |
| 9 | CI/CD cơ bản | | | |
| 10 | Deploy bằng Docker | | | |
| 11 | Deploy bằng Swarm | | | |
| 12 | Logging | | | |
| 13 | Deploy bằng Kubernetes | | | |
| 14 | CI/CD nâng cao | | | |
| 15 | Monitoring | | | |

---

## Liên quan

- [Lộ trình tổng quan](../devops-roadmap.md) — bối cảnh, thời lượng, triết lý
- [Networking từ số 0](../operation-system/phase-0/networking-tu-zero/) — tra cứu khi cần, **đọc theo module chứ đừng đọc trước cả bộ**
