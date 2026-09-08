# Học DevOps — từ backend developer

> Toàn bộ tài liệu, lộ trình và bài thực hành cho hành trình từ backend sang DevOps.
> Dựa trên phương pháp **"Do It Yourself"** của [Minh Phạm](https://viblo.asia/p/tu-backend-hoc-devops-qua-viec-do-it-yourself-aNj4vvk246r).

---

## Bắt đầu từ đâu

Nếu bro chưa biết mở file nào trước, đọc đúng thứ tự này:

| | Đọc gì | Bao lâu | Vì sao |
|---|---|---|---|
| 1 | [`devops-roadmap.md`](./devops-roadmap.md) | 20 phút | Biết mình đang đi đâu, 4 giai đoạn là gì |
| 2 | [`ops/Networking.md`](../ops/Networking.md) — **chỉ Phần I** (§1–4) | 40 phút | Ẩn dụ bưu chính + hành trình lá thư. **Đừng đọc hết 1730 dòng** |
| 3 | [`phase-0/01-linux.md`](../operation-system/phase-0/01-linux.md) | ~2 tiếng | Thứ **duy nhất** nên nạp trước — mọi module đều gõ lệnh Linux |
| 4 | [`networking/Bài 00`](./networking/00-cau-hoi-mo-dau-va-ban-do.md) | 50 phút | Bản đồ 4 tầng. 18 bài còn lại **để dành** |
| 5 | → Bắt đầu [`devops-training/Module 01`](./devops-training/01-chuan-bi-du-an/) | | |

**Nguyên tắc xuyên suốt**: `devops-training/` là **trục**, tài liệu là thứ **tra khi bí**. Đừng đọc trước để dự trữ — mỗi module đã có mục *"Đọc trước nếu cần"* trỏ đúng bài.

---

## Có gì trong này

### 📋 Kế hoạch

| Tài liệu | Nội dung |
|---|---|
| [`devops-roadmap.md`](./devops-roadmap.md) | Lộ trình 4 giai đoạn · ước lượng thời gian · map module ↔ tài liệu |
| [`devops-docs-outline.md`](./devops-docs-outline.md) | Dàn ý các bộ tài liệu — cái nào đã có, cái nào chưa |

### 🔨 Thực hành — trục chính

| | Nội dung |
|---|---|
| [`devops-training/`](./devops-training/) | **15 module** theo repo [minhpq331/devops-training](https://github.com/minhpq331/devops-training), đổi stack sang Java/Spring Boot. Chỉ có *Yêu cầu + Gợi ý*, **không có lời giải** |

### 📚 Tài liệu tra cứu

| Bộ | Trạng thái | Phục vụ module |
|---|---|---|
| [`networking/`](./networking/) — 19 bài | ✅ **xong** · có [bản web](./networking/index.html) | 2–8, 12, 15 |
| [`cicd/`](./cicd/) — 5 bài | ✅ **xong** · có [bản web](./cicd/index.html) | 9, 14 |
| [`observability/`](./observability/) — 4 bài | ✅ **xong** · có [bản web](./observability/index.html) | 12, 15 |
| `docker/` | ⬜ chưa tách — nguồn: [`ops/Hands on...`](../ops/Hands%20on%20container%20to%20k8s.md) Màn 1–8 | 10, 11 |
| `kubernetes/` | ⬜ chưa tách — nguồn: Màn 9–11 | 13 |

---

## Các mốc thấy được thành quả

| Tuần | Mốc |
|---|---|
| 1 | SSH bằng key vào server của mình, firewall bật |
| **2** | **App chạy trên internet, bạn bè vào được bằng IP** 🎉 |
| 3 | Có domain riêng trỏ về server |
| **4** | **`https://domain-cua-ban.com` — khoá xanh** 🎉🎉 |
| **5** | **Push code là tự deploy** 🎉🎉 |
| 7 | App chạy trong container |
| 9 | Dashboard hiện số liệu thật, alert nổ được 🎉 |
| 12 | Chạy trên Kubernetes, giết pod nó tự lên 🎉🎉🎉 |

---

## Hai tốc độ, hai định dạng

| | Định dạng **sâu** | Định dạng **nhanh** |
|---|---|---|
| Dùng cho | `networking/` | `cicd/` · `observability/` · `docker/` · `kubernetes/` |
| Mở đầu | Câu hỏi mở đầu → ẩn dụ → lý thuyết | **🎯 Kết quả sau 30 phút** |
| Lab | Cuối bài | **Lab chính là thân bài** |
| Dài | 350–470 dòng | 150–200 dòng |

Networking cần sâu vì nó **vô hình** — không ai nhìn thấy TCP handshake. Docker, K8s, CI/CD thì **thấy kết quả ngay**, nên học nhanh hơn và không mất gì.

---

## Tài liệu liên quan ngoài thư mục này

| Đường dẫn | Vai trò |
|---|---|
| [`ops/Networking.md`](../ops/Networking.md) | Bản networking gọn trong một file — đọc lướt lấy bức tranh |
| [`ops/Hands on container to k8s.md`](../ops/Hands%20on%20container%20to%20k8s.md) | Hành trình chroot → namespace → cgroup → Docker → K8s. **Làm tuần tự**, không phải tra cứu |
| [`ops/Docker container k8s deep dive.md`](../ops/Docker%20container%20k8s%20deep%20dive.md) | Lý thuyết container — tra khi cần |
| [`phase-0/01-linux.md`](../operation-system/phase-0/01-linux.md) | Linux thực chiến |
