# Bài 00 — Tổng quan — Bản đồ của mọi thứ

> **Bộ tài liệu**: Phase 0 → [Networking](./README.md) · **Thời lượng**: ~60 phút
> **Bài trước**: — (bài đầu tiên) · **Bài tiếp**: [Bài 01](./01-ip-cidr-va-dinh-tuyen.md)

Đây là bài quan trọng nhất của cả bộ. Mọi bài sau chỉ là **phóng to một ô** trong bản đồ vẽ ở đây. Học xong bài này bạn chưa sửa được lỗi nào, nhưng sẽ biết **đi tìm lỗi ở đâu** — và đó là nửa công việc.

## Học xong bài này bạn sẽ

- Kể được 4 tầng TCP/IP và địa chỉ đặc trưng của từng tầng
- Nhìn một triệu chứng lỗi là chỉ ra được nó thuộc tầng nào, dùng lệnh gì
- Hiểu vì sao luôn phải debug từ tầng thấp lên tầng cao
- Phân biệt L4 LB và L7 LB — khái niệm dùng lại suốt các bài sau

---

**Vấn đề bạn sẽ gặp**: Ai đó bảo "lỗi tầng 4 chứ không phải tầng 7", hoặc "dùng L4 LB hay L7 LB?". Quan trọng hơn: **mọi sự cố mạng đều nằm gọn ở một tầng cụ thể** — xác định đúng tầng là đã giải quyết được nửa vấn đề, vì mỗi tầng có bộ công cụ riêng.

> **Hình dung**: Gửi một lá thư quốc tế.
> **Nội dung thư** là thứ bạn thật sự muốn truyền đạt (tầng 7 — HTTP).
> **Phong bì ghi tên người nhận** để đúng người trong nhà mở ra (tầng 4 — port).
> **Địa chỉ nhà** để bưu điện định tuyến toàn cầu (tầng 3 — IP).
> **Chiếc xe máy giao chặng cuối** chỉ biết đi từ bưu cục tới nhà bạn (tầng 2 — MAC).
>
> Người viết thư không cần biết xe nào chở. Người lái xe không cần đọc nội dung thư. Mỗi tầng chỉ làm việc của mình.

## Bốn tầng cần thuộc

Thực tế người ta hay nhắc "mô hình OSI 7 tầng" (hay gặp khi phỏng vấn), nhưng khi làm việc thật chỉ dùng **4 tầng TCP/IP** này:

```
┌──────────────────────────────────────────────────────────────────┐
│ Tầng 7 — APPLICATION                                             │
│   HTTP, HTTPS, DNS, SSH, SMTP                                    │
│   Đơn vị: request / response                                     │
│   Địa chỉ: URL, hostname                                         │
├──────────────────────────────────────────────────────────────────┤
│ Tầng 4 — TRANSPORT                                               │
│   TCP (đảm bảo, có thứ tự) / UDP (nhanh, không đảm bảo)          │
│   Đơn vị: segment                                                │
│   Địa chỉ: PORT (22, 80, 443, 8080...)                           │
├──────────────────────────────────────────────────────────────────┤
│ Tầng 3 — NETWORK                                                 │
│   IP, ICMP — định tuyến giữa các mạng khác nhau, toàn cầu        │
│   Đơn vị: packet                                                 │
│   Địa chỉ: IP (10.0.1.50)                                        │
├──────────────────────────────────────────────────────────────────┤
│ Tầng 2 — DATA LINK                                               │
│   Ethernet, WiFi, ARP — chỉ đi được TRONG một mạng cục bộ        │
│   Đơn vị: frame                                                  │
│   Địa chỉ: MAC (aa:bb:cc:dd:ee:ff)                               │
└──────────────────────────────────────────────────────────────────┘
```

**Dữ liệu được bọc lồng nhau** (encapsulation) — đây là lý do `tcpdump` in ra nhiều lớp thông tin cho cùng một gói:

```
Khi bạn gửi:                          Bên nhận bóc ngược lại:

    [ GET /users ]                    ← tầng 7 đọc nội dung
   [TCP| GET /users ]                 ← tầng 4 xem port, ghép thứ tự
  [IP|TCP| GET /users ]               ← tầng 3 xem IP, định tuyến
 [ETH|IP|TCP| GET /users ]            ← tầng 2 xem MAC, giao chặng cuối
```

## Bảng tra: tầng nào hỏng → triệu chứng gì → dùng lệnh gì

Đây là bảng quan trọng nhất của cả tài liệu. Quy trình debug ở [Bài 14](./14-quy-trinh-debug-va-cong-cu.md) chính là bảng này.

```
Tầng  Hỏng ở đây thì triệu chứng            Lệnh kiểm tra
────────────────────────────────────────────────────────────────────────
 2    Máy cùng mạng LAN không thấy nhau     ip neigh, ip link
      Trùng IP, cáp/interface down
────────────────────────────────────────────────────────────────────────
 3    "Network unreachable"                 ping, ip route, traceroute, mtr
      "No route to host"
      Ping không tới được
────────────────────────────────────────────────────────────────────────
 4    "Connection refused"  → app chưa chạy  nc -zv, ss -tlnp, telnet
      "Connection timed out" → firewall
      "Connection reset"
────────────────────────────────────────────────────────────────────────
 7    Kết nối được nhưng trả 4xx/5xx        curl -v, log của app
      Chậm, sai dữ liệu, lỗi TLS/cert       openssl s_client
────────────────────────────────────────────────────────────────────────
DNS   "Could not resolve host"              dig, nslookup, getent hosts
      (nằm ở tầng 7 nhưng thường phải        (dùng IP thay tên: chạy được
       kiểm tra riêng, rất sớm)               → chắc chắn lỗi DNS)
```

> **Nguyên tắc vàng khi debug**: luôn đi **từ tầng thấp lên tầng cao**. Tầng dưới hỏng thì tầng trên chắc chắn hỏng theo — sửa tầng 7 trong khi tầng 3 đang gãy là mất thời gian vô ích. Tìm ra **tầng thấp nhất đang hỏng**, đó chính là thủ phạm.

## L4 vs L7 — hai loại Load Balancer

Khái niệm này dùng liên tục ở [Bài 12](./12-load-balancer.md), gốc rễ nằm ở chỗ **LB đọc tới tầng nào**:

```
L4 LB (tầng 4) — chỉ nhìn IP và PORT, KHÔNG mở gói tin ra đọc
  → Nhanh, nhẹ, chuyển tiếp được mọi giao thức (kể cả không phải HTTP)
  → KHÔNG biết URL là gì, KHÔNG chèn được header
  → Ví dụ: AWS NLB, HAProxy chế độ tcp, nginx stream

L7 LB (tầng 7) — mở gói ra ĐỌC nội dung HTTP
  → Định tuyến theo path: /api → backend A, /images → backend B
  → Chèn được header (X-Forwarded-For), kết thúc TLS, nén, cache
  → Tốn CPU hơn, chỉ hiểu HTTP
  → Ví dụ: AWS ALB, nginx, Traefik, Kubernetes Ingress
```

> Hệ quả trực tiếp bạn sẽ gặp ở [Bài 12](./12-load-balancer.md): **L4 LB không ghi được `X-Forwarded-For`** vì nó không hề đọc HTTP. Muốn biết IP client thật phía sau L4 LB thì phải dùng PROXY protocol.

## Tầng 2 trong thực tế — MAC và ARP

Tầng 3 định tuyến bằng IP, nhưng để **thật sự đẩy được gói tin đi một chặng**, máy cần biết địa chỉ MAC của thiết bị kế tiếp. ARP làm nhiệm vụ dịch IP → MAC.

```
Máy A (10.0.1.50) muốn gửi cho 10.0.1.60 (cùng subnet):

A hét lên toàn mạng LAN:  "Ai đang giữ 10.0.1.60? Cho tôi xin MAC!"   (ARP request)
Máy B đáp:                "Tôi đây, MAC của tôi là aa:bb:cc:dd:ee:ff"  (ARP reply)
A lưu vào bảng ARP cache, rồi mới gửi frame đi.

Nếu đích KHÁC subnet (ví dụ 8.8.8.8):
A không hỏi MAC của 8.8.8.8 — vô nghĩa, nó ở tận đâu.
A hỏi MAC của DEFAULT GATEWAY, rồi giao gói cho gateway lo tiếp.
```

```bash
ip neigh show           # bảng ARP — IP nào ứng với MAC nào
# 10.0.1.60 dev eth0 lladdr aa:bb:cc:dd:ee:ff REACHABLE
# 10.0.1.61 dev eth0 FAILED     ← không ai trả lời: máy tắt hoặc IP sai

ip link show            # trạng thái interface: UP hay DOWN
ip neigh flush all      # xoá cache ARP khi nghi thông tin cũ
```

> **Khi nào bạn thật sự cần tới ARP**: hai máy bị đặt trùng IP (bảng ARP nhảy qua lại giữa hai MAC), hoặc máy cùng mạng LAN không thấy nhau dù IP cấu hình đúng. Trên cloud thì hiếm gặp vì hạ tầng ảo hoá lo hết — nhưng trên máy ảo tự dựng và mạng công ty thì gặp thường xuyên.

## Port — cửa vào của tầng 4

Một máy chỉ có một IP, nhưng chạy nhiều dịch vụ. Port là cách phân biệt gói tin này dành cho dịch vụ nào.

```
0    - 1023   Well-known: cần quyền root mới bind được
1024 - 49151  Registered: dịch vụ thông dụng
49152- 65535  Ephemeral: hệ điều hành tự cấp cho CLIENT khi gọi đi
              (Linux thực tế dùng 32768-60999, xem Bài 04 — TIME_WAIT)
```

Bảng port phải thuộc, vì bạn sẽ đọc chúng trong firewall rule hằng ngày:

```
22   SSH          80   HTTP         443  HTTPS
53   DNS          25   SMTP         123  NTP
3306 MySQL        5432 PostgreSQL   6379 Redis
27017 MongoDB     9092 Kafka        8080 HTTP app (quy ước)
```

> Một kết nối TCP được định danh bằng **4 giá trị**: `IP nguồn : port nguồn → IP đích : port đích`. Đây là lý do một server chỉ mở port 443 mà phục vụ được hàng vạn client cùng lúc — mỗi client dùng một port nguồn khác nhau, nên 4 giá trị đó không bao giờ trùng.

## TCP, UDP và ICMP — ba giao thức cần phân biệt

```
TCP  — Có bắt tay, đảm bảo tới nơi, đúng thứ tự, tự gửi lại khi mất
       Dùng cho: HTTP, SSH, database — mọi thứ cần chính xác
       Giá phải trả: chậm hơn, tốn 1 vòng bắt tay trước khi gửi dữ liệu

UDP  — Gửi và quên. Không bắt tay, không đảm bảo, không thứ tự
       Dùng cho: DNS, NTP, video call, game, QUIC/HTTP3
       Được lợi: không có độ trễ bắt tay, mất gói thì bỏ qua luôn

ICMP — KHÔNG phải để truyền dữ liệu, mà để BÁO LỖI và chẩn đoán
       ping chạy bằng ICMP echo request/reply
       traceroute trên Linux thì KHÔNG — mặc định gửi UDP (xem hệ quả 3 bên dưới)
       Cũng là cách mạng báo "gói quá lớn" (xem MTU ở Bài 04)
```

> **Ba hệ quả rất thực tế**:
> 1. **DNS chạy trên UDP port 53**, chỉ chuyển sang TCP khi response quá lớn (> 512 byte). Firewall chỉ mở TCP/53 mà quên UDP/53 → DNS hỏng theo kiểu rất khó hiểu: truy vấn nhỏ thì được, truy vấn lớn thì không.
> 2. **Nhiều nơi chặn sạch ICMP** vì nghĩ là bảo mật. Hậu quả: `ping` fail dù dịch vụ vẫn chạy tốt (nên **ping fail không kết luận được gì**), và tệ hơn là làm hỏng cơ chế dò MTU — xem [Bài 04](./04-tcp-khi-scale.md).
> 3. **`traceroute` mặc định KHÔNG dùng ICMP.** Trên Linux nó gửi **UDP tới dải port cao (33434+)** rồi chờ ICMP "time exceeded" đi ngược về; chỉ `mtr` và `tracert` của Windows mới dùng ICMP echo. Hệ quả: mở ICMP đầy đủ rồi mà `traceroute` vẫn im lặng là chuyện bình thường — thứ đang bị chặn là UDP. Muốn dò đúng đường mà dịch vụ thật đi thì dùng `traceroute -I` (ICMP) hoặc `traceroute -T -p 443` (TCP).

---

## Checklist bài 00

- [ ] Kể được 4 tầng và địa chỉ đặc trưng của mỗi tầng (MAC / IP / port / hostname)
- [ ] Nhìn một triệu chứng lỗi, chỉ ra được nó thuộc tầng nào và dùng lệnh gì để kiểm tra
- [ ] Giải thích được vì sao phải debug từ tầng thấp lên tầng cao
- [ ] Phân biệt L4 LB vs L7 LB, và vì sao L4 LB không ghi được `X-Forwarded-For`
- [ ] Giải thích được ARP làm gì, và vì sao gói đi ra internet lại hỏi MAC của gateway
- [ ] Phân biệt TCP / UDP / ICMP, biết DNS chạy trên UDP port 53

---

[📚 Mục lục](./README.md) · [Bài 01 — IP, CIDR và định tuyến](./01-ip-cidr-va-dinh-tuyen.md) ➡️
