# Networking từ số 0 đến làm được việc

> **Dành cho ai**: Người chưa biết gì về mạng, hoặc biết lõm bõm nhưng chưa có bức tranh tổng thể.
> Học hết bộ này thì đủ để **debug sự cố mạng trên production** — không dừng ở mức "biết khái niệm".
>
> **Không dành cho ai**: Người cần đào sâu kernel networking, BGP, eBPF. Đó là tầng tài liệu tiếp theo.
>
> **Cách học**: 19 bài, mỗi bài **1–2 tiếng**, một bài mỗi ngày. Gõ tay, đừng copy-paste.

---

## Tại sao bộ này khác

Hầu hết tài liệu mạng rơi vào một trong hai cực: hoặc quá lý thuyết (đọc xong vẫn không sửa được gì), hoặc quá thực dụng (một đống lệnh không có bộ khung để nhớ).

Bộ này đi **một mạch từ ẩn dụ tới production**. Mỗi khái niệm được mở bằng một hình ảnh đời thường, rồi mới tới lệnh thật, rồi tới cái bẫy mà bạn sẽ gặp lúc 2 giờ sáng.

**Một ẩn dụ duy nhất theo bạn suốt 19 bài**: mạng máy tính là một **hệ thống bưu chính**. [Bài 00](./00-cau-hoi-mo-dau-va-ban-do.md) dựng ẩn dụ đó, 18 bài sau chỉ là phóng to từng mắt xích.

---

## Lộ trình

### PHẦN 0 — Khởi động *(không cần biết kỹ thuật, không gõ lệnh nào)*

| # | Bài | Thời lượng |
|---|---|---|
| 00 | [Câu hỏi mở đầu và bản đồ toàn cảnh](./00-cau-hoi-mo-dau-va-ban-do.md) | ~50 phút |

### PHẦN I — Đi theo một gói tin *(mỗi bài là một chặng của lá thư)*

| # | Bài | Thời lượng | Lab |
|---|---|---|---|
| 01 | [Địa chỉ — IP và CIDR](./01-dia-chi-ip-va-cidr.md) | ~80 phút | 💻 |
| 02 | [Hàng xóm — MAC, ARP, DHCP](./02-hang-xom-mac-arp-dhcp.md) | ~80 phút | 💻 |
| 03 | [Ra khỏi nhà — routing, gateway, NAT](./03-ra-khoi-nha-routing-nat.md) | ~80 phút | 💻 |
| 04 | [Danh bạ — DNS](./04-danh-ba-dns.md) | ~90 phút | 💻 |
| 05 | [Số phòng — port, socket, bind address](./05-so-phong-port-va-bind.md) | ~90 phút | 💻 |
| 06 | [Chuyển phát — TCP và UDP](./06-chuyen-phat-tcp-udp.md) | ~90 phút | 💻 |
| 07 | [Ngôn ngữ — HTTP](./07-ngon-ngu-http.md) | ~80 phút | 💻 |
| 08 | [Niêm phong — TLS/HTTPS](./08-niem-phong-tls-https.md) | ~90 phút | 💻 |

### PHẦN II — Khi có nhiều máy *(bắt đầu là công việc DevOps)*

| # | Bài | Thời lượng | Lab |
|---|---|---|---|
| 09 | [Người gác cổng — firewall và conntrack](./09-nguoi-gac-cong-firewall.md) | ~90 phút | ⚙️ |
| 10 | [Vào server — SSH](./10-vao-server-ssh.md) | ~2 tiếng | 💻 |
| 11 | [Cổng vào hạ tầng — bastion host](./11-cong-vao-ha-tang-bastion.md) | ~90 phút | ⚙️ |
| 12 | [Chia tải — load balancer](./12-chia-tai-load-balancer.md) | ~2 tiếng | 💻 |
| 13 | [Mạng trên cloud — VPC, subnet, endpoint](./13-mang-tren-cloud.md) | ~90 phút | đọc |

### PHẦN III — Khi hệ thống chạy thật *(lỗi chỉ xuất hiện ở quy mô)*

| # | Bài | Thời lượng | Lab |
|---|---|---|---|
| 14 | [TCP khi scale — hàng đợi, TIME_WAIT, MTU](./14-tcp-khi-scale.md) | ~2 tiếng | ⚙️ |
| 15 | [HTTP khi vận hành — 5xx, log, timeout xếp tầng](./15-http-khi-van-hanh.md) | ~90 phút | 💻 |
| 16 | [Container và Kubernetes](./16-container-va-kubernetes.md) | ~60 phút | 💻 |

### PHẦN IV — Ráp lại

| # | Bài | Thời lượng |
|---|---|---|
| 17 | [Trả lời câu hỏi mở đầu — 15 bước](./17-rap-lai-15-buoc.md) | ~60 phút |
| 18 | [Quy trình debug và bộ công cụ](./18-quy-trinh-debug-va-cong-cu.md) | ~90 phút |

**💻 = chạy trọn trên laptop của bạn.** **⚙️ = cần một máy thứ hai** (1 VM là đủ — laptop của bạn làm client).

---

## Chuẩn bị môi trường

**Cho 16/19 bài — không cần dựng gì cả.** Chỉ cần một máy Linux (Ubuntu/Debian) hoặc WSL2 trên Windows:

```bash
sudo apt install -y iproute2 dnsutils netcat-openbsd curl \
     tcpdump mtr-tiny traceroute ipcalc lsof openssl nginx
```

**Dùng macOS?** Đọc và làm được phần lớn lab, nhưng một số lệnh khác tên:

| Linux | macOS |
|---|---|
| `ip addr` | `ifconfig` |
| `ip route` | `netstat -rn` |
| `ip neigh` | `arp -a` |
| `ss -tulpn` | `lsof -i -P \| grep LISTEN` |
| `ufw` | không có — cần Linux hoặc WSL2 |

Bài 09, 11, 14 dùng `ufw`/`ip link` nên **cần Linux thật**. Cách rẻ nhất: một VM Ubuntu 22.04 trên VirtualBox, laptop của bạn đóng vai client.

---

## Cách học cho hiệu quả

```
1. Đọc "Câu hỏi mở đầu"    → biết bài này để làm gì
2. Đọc nội dung (~40%)      → hiểu What & Why
3. LÀM LAB (~60%)           → gõ tay, không copy-paste
4. Làm phần "Tự kiểm tra"   → tự trả lời TRƯỚC khi mở đáp án
5. Tick checklist cuối bài  → chưa tick hết thì chưa sang bài sau
```

> Đọc mà không gõ thì hôm sau quên sạch. Các lab được thiết kế để **bạn tự tạo ra lỗi** rồi quan sát — khi đã tự tay làm ra "connection refused" và biến nó thành "timeout", bạn sẽ không bao giờ nhầm hai lỗi đó nữa.

---

## Tra nhanh — gặp triệu chứng này thì đọc bài nào

| Triệu chứng | Bài |
|---|---|
| `Connection refused` | 05 (bind address), 06 |
| `Connection timed out` | 06 → firewall ở 09 |
| `Connection reset` / `Broken pipe` | 06 |
| `Network is unreachable` / `No route to host` | 03 |
| `Cannot assign requested address` | 14 (TIME_WAIT) |
| `Too many open files` | 14 |
| Request nhỏ chạy, request lớn treo | 14 (MTU) |
| Mất gói rải rác, lúc được lúc không | 09 (conntrack) |
| Log server ghi 200, client báo timeout | 09 (NACL), 15 (timeout xếp tầng) |
| `Could not resolve host` | 04 |
| Đổi DNS rồi mà chưa có hiệu lực | 04 |
| `blocked by CORS policy` | 07 |
| 502 / 503 / 504 | 15 |
| `certificate has expired` / hostname mismatch | 08 |
| Browser vào được, service gọi nhau báo cert lỗi | 08 (thiếu chain) |
| App chỉ thấy IP của load balancer | 12 (X-Forwarded-For) |
| WebSocket bắt tay xong rồi rớt | 12 |
| `localhost` trong container không gọi được host | 16 |
| Service K8s có ClusterIP nhưng không ai trả lời | 16 (`kubectl get endpoints`) |
| Không biết bắt đầu từ đâu | 18 (quy trình 5 bước) |

---

## Quan hệ với các tài liệu khác trong repo

| Tài liệu | Vai trò |
|---|---|
| **Bộ này** | Lộ trình chính, từ zero tới làm được việc |
| [`ops/Networking.md`](../../../ops/Networking.md) | Bản tổng quan gọn trong một file — đọc lướt nếu muốn nắm bức tranh trong 2 tiếng |
| [`phase-0/networking/`](../networking/) | Cùng nội dung kỹ thuật, trình bày theo hướng tra cứu cho người đã có nền |

---

⬅️ [Quay lại Phase 0](../README.md)
