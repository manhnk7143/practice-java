# Networking từ gốc — Zero to Production

> Dành cho **backend developer chuyển sang DevOps**: bạn đã viết code nhiều năm,
> nhưng chưa từng phải tự trả lời câu hỏi *"tại sao request này không tới được server kia"*.

Bộ này chia thành **15 bài, mỗi bài 1–2 tiếng**. Học một bài mỗi ngày, làm lab song song.
Đừng đọc gộp — phần lớn nội dung chỉ dính lại khi bạn tự tay gõ và tự tay làm hỏng.

---

## Lộ trình

**Vòng 1 — đủ để làm chủ MỘT server.** Bắt buộc, không bỏ bài nào.

| # | Bài | Thời lượng | Lab |
|---|-----|-----------|-----|
| 00 | [Tổng quan — Bản đồ của mọi thứ](./00-tong-quan-mo-hinh-phan-tang.md) | ~60 phút | — |
| 01 | [IP, CIDR và định tuyến](./01-ip-cidr-va-dinh-tuyen.md) | ~90 phút | Lab 1 |
| 02 | [DHCP, NAT và mạng trên cloud](./02-dhcp-nat-va-mang-tren-cloud.md) | ~90 phút | — |
| 03 | [TCP và bốn lỗi kết nối kinh điển](./03-tcp-va-4-loi-ket-noi.md) | ~90 phút | Lab 2, 4 |
| 04 | [TCP khi scale — hàng đợi, TIME_WAIT, MTU](./04-tcp-khi-scale.md) | ~2 tiếng | Lab 8 |
| 05 | [Firewall và bảng conntrack](./05-firewall-va-conntrack.md) | ~90 phút | Lab 3 |
| 06 | [SSH — kết nối server an toàn](./06-ssh.md) | ~2 tiếng | — |

**Vòng 2 — khi đã có nhiều server, có app chạy thật.**

| # | Bài | Thời lượng | Lab |
|---|-----|-----------|-----|
| 07 | [Bastion host — cổng vào hạ tầng](./07-bastion-host.md) | ~90 phút | — |
| 08 | [DNS — phân giải tên miền](./08-dns.md) | ~90 phút | Lab 5 |
| 09 | [HTTP — giao thức](./09-http-giao-thuc.md) | ~60 phút | — |
| 10 | [HTTP — vận hành và debug](./10-http-van-hanh-va-debug.md) | ~90 phút | — |
| 11 | [TLS/SSL — bảo mật kết nối](./11-tls-ssl.md) | ~90 phút | Lab 7 |
| 12 | [Load Balancer — phân tải và health check](./12-load-balancer.md) | ~2 tiếng | Lab 6 |

**Vòng 3 — bước sang container và Kubernetes.**

| # | Bài | Thời lượng | Lab |
|---|-----|-----------|-----|
| 13 | [Container và Kubernetes](./13-container-va-kubernetes.md) | ~60 phút | — |
| 14 | [Quy trình debug và bộ công cụ](./14-quy-trinh-debug-va-cong-cu.md) | ~90 phút | — |

> **Nhãn `[Cloud]`**: các mục có nhãn này nói về AWS/GCP. Nếu bạn đang học trên máy ảo
> VirtualBox và chưa có tài khoản cloud, **cứ bỏ qua, không sao cả** — quay lại khi đã có
> hạ tầng thật. Phần không có nhãn thì chạy được ở mọi nơi.
>
> **[Bài 14](./14-quy-trinh-debug-va-cong-cu.md) là bài tra cứu** — quay lại bất cứ lúc nào cần, không cần thuộc.

---

## Cách học

```
1. Đọc phần lý thuyết   (~40%)  → hiểu What & Why
2. Gõ tay từng lệnh     (~60%)  → KHÔNG copy-paste
3. Cố tình làm hỏng             → "điều gì xảy ra nếu tôi xoá dòng này?"
4. Tick checklist cuối bài      → chưa tick hết thì chưa sang bài sau
```

> Đọc mà không gõ thì hôm sau quên sạch. Các lab được đặt để **tự tạo ra lỗi** rồi quan sát —
> khi đã tự tay làm ra "connection refused" và biến nó thành "timeout",
> bạn sẽ không bao giờ nhầm hai lỗi đó nữa.

---

## Chuẩn bị môi trường — 2 máy ảo

```
VirtualBox / VMware, 2 VM Ubuntu Server 22.04, mỗi máy 2 card mạng:
  Adapter 1: NAT          → để tải package từ internet
  Adapter 2: Host-only    → để 2 VM nói chuyện với nhau

Đặt tên cho dễ nhớ:
  VM-A (client)  10.0.2.10      ← chỗ bạn gõ lệnh test
  VM-B (server)  10.0.2.20      ← chỗ chạy dịch vụ

Cài sẵn:  sudo apt install -y net-tools tcpdump nginx curl dnsutils netcat-openbsd
```

> Chưa dựng được 2 VM? Lab của [Bài 03](./03-tcp-va-4-loi-ket-noi.md) và [Bài 08](./08-dns.md)
> chạy được trên **một máy duy nhất** (dùng `localhost`). Lab của
> [Bài 01](./01-ip-cidr-va-dinh-tuyen.md), [Bài 05](./05-firewall-va-conntrack.md) và
> [Bài 12](./12-load-balancer.md) thì cần đủ 2 máy mới thấy rõ hiện tượng.

---

## Tra nhanh — gặp triệu chứng này thì đọc bài nào

| Triệu chứng | Đọc bài |
|---|---|
| `Connection refused` | [03](./03-tcp-va-4-loi-ket-noi.md) · bind address ở [01](./01-ip-cidr-va-dinh-tuyen.md) |
| `Connection timed out` | [03](./03-tcp-va-4-loi-ket-noi.md) → firewall ở [05](./05-firewall-va-conntrack.md) |
| `Connection reset` / `Broken pipe` | [03](./03-tcp-va-4-loi-ket-noi.md) |
| `Network is unreachable` / `No route to host` | [01](./01-ip-cidr-va-dinh-tuyen.md) |
| `Cannot assign requested address` | TIME_WAIT ở [04](./04-tcp-khi-scale.md) |
| `Too many open files` | [04](./04-tcp-khi-scale.md) |
| Request nhỏ chạy, request lớn treo | MTU ở [04](./04-tcp-khi-scale.md) |
| Mất gói rải rác, lúc được lúc không | conntrack ở [05](./05-firewall-va-conntrack.md) |
| Log server ghi 200, client báo timeout | NACL ở [05](./05-firewall-va-conntrack.md) · timeout xếp tầng ở [10](./10-http-van-hanh-va-debug.md) |
| `Could not resolve host` | [08](./08-dns.md) |
| Đổi DNS rồi mà chưa có hiệu lực | [08](./08-dns.md) |
| `blocked by CORS policy` | [09](./09-http-giao-thuc.md) |
| 502 / 503 / 504 | [10](./10-http-van-hanh-va-debug.md) |
| `certificate expired` / `hostname mismatch` | [11](./11-tls-ssl.md) |
| Browser vào được, service gọi nhau báo cert lỗi | thiếu chain ở [11](./11-tls-ssl.md) |
| App chỉ thấy IP của load balancer | X-Forwarded-For ở [12](./12-load-balancer.md) |
| WebSocket bắt tay xong rồi rớt | [12](./12-load-balancer.md) |
| `localhost` trong container không gọi được host | [13](./13-container-va-kubernetes.md) |
| Service K8s có ClusterIP nhưng không ai trả lời | `kubectl get endpoints` ở [13](./13-container-va-kubernetes.md) |
| Không biết bắt đầu từ đâu | quy trình 5 bước ở [14](./14-quy-trinh-debug-va-cong-cu.md) |

---

## Checklist hoàn thành

Mỗi bài có checklist riêng ở cuối bài. Coi như xong Phase 0.2 khi tick hết **cả 15 bài** —
và quan trọng hơn: khi bạn **tự tay tạo ra được** mọi lỗi trong bảng tra ở trên, thay vì chỉ đọc về chúng.

---

⬅️ [Quay lại Phase 0](../README.md)
