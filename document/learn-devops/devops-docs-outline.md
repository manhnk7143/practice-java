# Dàn ý bộ tài liệu DevOps — bản để chọn

> Mục đích: bro chỉ mục nào, mình gen mục đó. Không gen trước cả loạt.
>
> Định dạng mỗi bài: **giống hệt [`networking/`](./networking/)** — câu hỏi mở đầu · ẩn dụ · nội dung · 🔬 lab tự phá · sai lầm kinh điển · tự kiểm tra có `<details>` · checklist. Kèm `index.html` + `build.py`.

---

## Hiện trạng — cái gì đã có, cái gì thiếu

| Chủ đề | Đang có | Dạng | Thiếu gì |
|---|---|---|---|
| **Networking** | `phase-0/networking/` — 19 bài, 10.800 dòng | ✅ đã chuẩn hoá | — |
| **Docker / Container** | `ops/Hands on container to k8s.md` Màn 0–8 · `ops/Docker...deep dive.md` mục 1–9 | ⚠️ 2 file lớn, chưa tách bài | Chưa có tự kiểm tra, chưa có web, thiếu phần Java/Spring |
| **Kubernetes** | `Hands on...` Màn 9–11 · `deep dive` mục 10–12 | ⚠️ như trên | Thiếu Ingress, resource/QoS, DNS `ndots`, debug có hệ thống |
| **CI/CD** | — | ❌ **không có gì** | Toàn bộ |
| **Observability** | Prometheus + Grafana trong `docker-compose.yml` | ❌ **không có tài liệu** | Toàn bộ |

**Nhận xét quan trọng**: `Hands on container to k8s.md` đã đúng tinh thần tác giả sẵn — chroot → namespace → cgroup → container thủ công → Docker, mỗi Màn tạo một nỗi đau mà Màn sau chữa. **Không cần viết lại**, chỉ cần tách bài + bổ sung.

---

## Đổi hướng: hai tốc độ, hai định dạng

Bản dàn ý đầu tiên đề xuất 40 bài / 16.200 dòng cho 4 bộ. **Đã bỏ.** Lý do:

> Networking cần sâu vì nó **vô hình** — không ai nhìn thấy TCP handshake, phải giải thích nhiều rồi mới làm được.
> Docker, K8s, CI/CD thì **nhìn thấy được ngay** — container chạy là thấy, pipeline xanh là thấy, dashboard có số là thấy.
> Áp cùng công thức nặng lên chúng là giết động lực học.

Nên từ đây chia làm **hai định dạng**:

| | Định dạng SÂU (networking) | Định dạng NHANH (phần còn lại) |
|---|---|---|
| Mở đầu | Câu hỏi mở đầu → ẩn dụ → lý thuyết | **🎯 Kết quả sau 30 phút** — thấy đích trước |
| Thân bài | 5–8 mục giải thích | 🔨 Làm cho chạy → 🔍 chuyện gì vừa xảy ra |
| Lab | Lab riêng cuối bài | Lab **chính là thân bài** |
| Tự kiểm tra | 10–15 câu | 4–5 câu |
| Độ dài | 350–470 dòng | **150–200 dòng** |

Điểm mấu chốt: mục **"Kết quả sau 30 phút" đứng ĐẦU bài**, không phải cuối. Người học thấy thành quả trước khi đọc dòng lý thuyết nào.

---

## Bộ C — CI/CD  ⭐ ưu tiên 1
`learn-devops/cicd/` · **5 bài** *(cắt từ 9)* · ~900 dòng · **viết mới hoàn toàn**
Phục vụ [devops-training](./devops-training/) module **9, 14**

| # | Bài | Kết quả sau 30 phút |
|---|---|---|
| 00 | Pipeline đầu tiên | Push code → thấy job chạy xanh trên GitLab/GitHub |
| 01 | Chuyện gì vừa xảy ra | Hiểu stage · job · runner · artifact — chỉ đủ để đọc được file YAML của mình |
| 02 | Secret và quyền | Pipeline deploy được mà không có dòng credential nào trong repo |
| 03 | Deploy tự động | Push nhánh `dev` → site đổi sau 2 phút, đo được downtime |
| 04 | Rollback và chiến lược | Deploy bản hỏng rồi quay về bản cũ trong một lệnh |

> Cắt: GitOps/ArgoCD (chỉ cần khi đã có K8s — nhét vào bộ B), "build tái lập được" và "test trong pipeline" (gộp vào bài 01 và 03).

---

## Bộ D — Observability  ⭐ ưu tiên 2
`learn-devops/observability/` · **4 bài** *(cắt từ 8)* · ~750 dòng · **viết mới hoàn toàn**
Phục vụ module **12, 15**

| # | Bài | Kết quả sau 30 phút |
|---|---|---|
| 00 | Dashboard đầu tiên | Grafana hiện latency + error rate của app **thật** của bạn |
| 01 | Log truy được | Lấy một mã correlation ID, tìm ra mọi dòng log của request đó |
| 02 | Bốn golden signals | Dashboard trả lời được "hệ thống khoẻ không" trong 10 giây |
| 03 | Alert đáng tin | Tắt một pod → điện thoại bạn rung trong 2 phút |

> Lợi thế: [`docker-compose.yml`](../../docker-compose.yml) đã có sẵn Prometheus, Grafana và 5 exporter. Bài 00 là **cắm app vào cái đang chạy**, không dựng lại từ đầu.
>
> Cắt: "ba trụ cột" lý thuyết, tracing (để sau), chọn Loki vs ELK (gộp vào bài 01).

---

## Bộ A — Docker  ⭐ ưu tiên 3
`learn-devops/docker/` · **1 bài viết mới** + tách bài từ tài liệu có sẵn

**Không viết lại.** [`ops/Hands on container to k8s.md`](../ops/Hands%20on%20container%20to%20k8s.md) Màn 1–8 đã đúng tinh thần và đủ sâu. Việc cần làm:

| Việc | Chi tiết |
|---|---|
| Tách Màn 1–8 thành bài riêng | Nội dung giữ nguyên, chỉ chia file + thêm điều hướng |
| **Viết mới 1 bài**: Java/Spring trong container | JVM không đọc được cgroup limit · layered jar · graceful shutdown — thứ tài liệu hiện tại thiếu |
| Thêm tự kiểm tra 4–5 câu mỗi bài | |
| Thêm `index.html` + `build.py` | |

---

## Bộ B — Kubernetes  ⭐ ưu tiên 4
`learn-devops/kubernetes/` · **2 bài viết mới** + tách bài

Tương tự — [`Hands on...`](../ops/Hands%20on%20container%20to%20k8s.md) Màn 9–11 đã có 11 lab về K8s.

| Việc | Chi tiết |
|---|---|
| Tách Màn 9–11 thành bài riêng | |
| **Viết mới 2 bài** | Ingress (nginx của module 7 dưới dạng YAML) · Resource & QoS (vì sao pod bị OOMKilled dù limit còn dư) |
| Gộp GitOps từ bộ C vào đây | Đúng chỗ hơn — chỉ có nghĩa khi đã có cluster |
| Thêm tự kiểm tra + web | |

---

## Tổng quan sau khi cắt

| Bộ | Trước | Sau | Viết mới |
|---|---|---|---|
| C — CI/CD | 9 bài | **5 bài** | 100% |
| D — Observability | 8 bài | **4 bài** | 100% |
| A — Docker | 11 bài | tách + **1 bài mới** | ~10% |
| B — Kubernetes | 12 bài | tách + **2 bài mới** | ~15% |
| | 40 bài · 16.200 dòng | **12 bài viết mới · ~2.400 dòng** | |

Giảm **85% khối lượng đọc thêm**, mà không mất nội dung nào — vì phần Docker/K8s vốn đã có sẵn.

---

## Các mốc thấy được thành quả

Sắp lại theo *"bao lâu thì có cái để khoe"*:

| Tuần | Mốc | Cảm giác |
|---|---|---|
| 1 | SSH bằng key vào server của mình, firewall bật | Bắt đầu có gì đó |
| **2** | **App chạy trên internet, bạn bè vào được bằng IP** | 🎉 win đầu tiên |
| 3 | Có domain riêng trỏ về server | 🎉 khoe được |
| **4** | **`https://domain-cua-ban.com` — khoá xanh** | 🎉🎉 mốc lớn |
| **5** | **Push code là tự deploy** | 🎉🎉 hết gõ tay |
| 7 | App chạy trong container | |
| 9 | Dashboard hiện số liệu thật, alert nổ được | 🎉 |
| 12 | Chạy trên Kubernetes, giết pod nó tự lên | 🎉🎉🎉 |

Ba mốc đậm nằm trong **5 tuần đầu**. Đó là lý do giai đoạn 1 không nên rút ngắn thêm — nhưng mọi thứ sau nó thì nên.

---

## Cách yêu cầu

> *"Gen bộ C"* — cả 5 bài CI/CD
> *"Gen bộ D bài 00–01"* — hai bài đầu Observability
> *"Tách bộ A"* — chia `Hands on...` Màn 1–8 thành bài riêng

Mỗi lần gen xong mình chạy `build.py` và báo số liệu kiểm tra.
