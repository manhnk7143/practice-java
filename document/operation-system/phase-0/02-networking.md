# Networking từ gốc — Zero to Production

> Cách đọc file này: mỗi phần bắt đầu bằng **tình huống thực tế** bạn sẽ gặp,
> sau đó là cách xử lý từng bước. Lý thuyết chỉ xuất hiện để giải thích tại sao.

## Lộ trình đọc — đừng đọc một mạch từ đầu tới cuối

File này dài. Đọc hết trong một lần sẽ không nhớ được gì. Chia làm 3 vòng:

```
VÒNG 1 — Đủ để làm chủ MỘT server        → mục 0, 1, 2, 3, 4  +  Lab 1-4
         Đây là phần bắt buộc. Làm lab song song, đừng chỉ đọc.

VÒNG 2 — Khi đã có nhiều server / có app chạy thật
         → mục 5, 6, 7, 8, 9  +  Lab 5-7

VÒNG 3 — Khi bắt đầu đụng tới container và Kubernetes
         → mục 10

Mục 11 (công cụ) là tra cứu — quay lại bất cứ lúc nào cần.
```

> **Nhãn `[Cloud]`**: các mục có nhãn này nói về AWS/GCP. Nếu bạn đang học trên
> máy ảo VirtualBox và chưa có tài khoản cloud, **cứ bỏ qua, không sao cả** —
> quay lại khi đã có hạ tầng thật. Phần không có nhãn thì chạy được ở mọi nơi.

---

## Mục lục

0. [Mô hình phân tầng — Bản đồ của mọi thứ](#0-mô-hình-phân-tầng--bản-đồ-của-mọi-thứ)
1. [IP và CIDR — Nền tảng địa chỉ](#1-ip-và-cidr--nền-tảng-địa-chỉ)
2. [TCP — Kết nối và các lỗi kinh điển](#2-tcp--kết-nối-và-các-lỗi-kinh-điển)
3. [Firewall — Chặn và cho qua](#3-firewall--chặn-và-cho-qua)
4. [SSH — Kết nối server an toàn](#4-ssh--kết-nối-server-an-toàn)
5. [Bastion Host — Cổng vào hạ tầng](#5-bastion-host--cổng-vào-hạ-tầng)
6. [DNS — Phân giải tên miền](#6-dns--phân-giải-tên-miền)
7. [HTTP — Giao thức web](#7-http--giao-thức-web)
8. [TLS/SSL — Bảo mật kết nối](#8-tlsssl--bảo-mật-kết-nối)
9. [Load Balancer — Phân tải và Health Check](#9-load-balancer--phân-tải-và-health-check)
10. [Container và Kubernetes — Bước chuyển sang DevOps](#10-container-và-kubernetes--bước-chuyển-sang-devops)
11. [Công cụ debug network](#11-công-cụ-debug-network)
12. [Lab — Tự tay dựng và phá](#12-lab--tự-tay-dựng-và-phá)

---

## 0. Mô hình phân tầng — Bản đồ của mọi thứ

**Vấn đề bạn sẽ gặp**: Ai đó bảo "lỗi tầng 4 chứ không phải tầng 7", hoặc "dùng L4 LB hay L7 LB?". Quan trọng hơn: **mọi sự cố mạng đều nằm gọn ở một tầng cụ thể** — xác định đúng tầng là đã giải quyết được nửa vấn đề, vì mỗi tầng có bộ công cụ riêng.

> **Hình dung**: Gửi một lá thư quốc tế.
> **Nội dung thư** là thứ bạn thật sự muốn truyền đạt (tầng 7 — HTTP).
> **Phong bì ghi tên người nhận** để đúng người trong nhà mở ra (tầng 4 — port).
> **Địa chỉ nhà** để bưu điện định tuyến toàn cầu (tầng 3 — IP).
> **Chiếc xe máy giao chặng cuối** chỉ biết đi từ bưu cục tới nhà bạn (tầng 2 — MAC).
>
> Người viết thư không cần biết xe nào chở. Người lái xe không cần đọc nội dung thư. Mỗi tầng chỉ làm việc của mình.

### Bốn tầng cần thuộc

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

### Bảng tra: tầng nào hỏng → triệu chứng gì → dùng lệnh gì

Đây là bảng quan trọng nhất của cả tài liệu. Quy trình debug ở mục 11 chính là bảng này.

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

### L4 vs L7 — hai loại Load Balancer

Khái niệm này dùng liên tục ở mục 9, gốc rễ nằm ở chỗ **LB đọc tới tầng nào**:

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

> Hệ quả trực tiếp bạn sẽ gặp ở mục 9: **L4 LB không ghi được `X-Forwarded-For`** vì nó không hề đọc HTTP. Muốn biết IP client thật phía sau L4 LB thì phải dùng PROXY protocol.

### Tầng 2 trong thực tế — MAC và ARP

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

### Port — cửa vào của tầng 4

Một máy chỉ có một IP, nhưng chạy nhiều dịch vụ. Port là cách phân biệt gói tin này dành cho dịch vụ nào.

```
0    - 1023   Well-known: cần quyền root mới bind được
1024 - 49151  Registered: dịch vụ thông dụng
49152- 65535  Ephemeral: hệ điều hành tự cấp cho CLIENT khi gọi đi
              (Linux thực tế dùng 32768-60999, xem phần 2 — TIME_WAIT)
```

Bảng port phải thuộc, vì bạn sẽ đọc chúng trong firewall rule hằng ngày:

```
22   SSH          80   HTTP         443  HTTPS
53   DNS          25   SMTP         123  NTP
3306 MySQL        5432 PostgreSQL   6379 Redis
27017 MongoDB     9092 Kafka        8080 HTTP app (quy ước)
```

> Một kết nối TCP được định danh bằng **4 giá trị**: `IP nguồn : port nguồn → IP đích : port đích`. Đây là lý do một server chỉ mở port 443 mà phục vụ được hàng vạn client cùng lúc — mỗi client dùng một port nguồn khác nhau, nên 4 giá trị đó không bao giờ trùng.

### TCP, UDP và ICMP — ba giao thức cần phân biệt

```
TCP  — Có bắt tay, đảm bảo tới nơi, đúng thứ tự, tự gửi lại khi mất
       Dùng cho: HTTP, SSH, database — mọi thứ cần chính xác
       Giá phải trả: chậm hơn, tốn 1 vòng bắt tay trước khi gửi dữ liệu

UDP  — Gửi và quên. Không bắt tay, không đảm bảo, không thứ tự
       Dùng cho: DNS, NTP, video call, game, QUIC/HTTP3
       Được lợi: không có độ trễ bắt tay, mất gói thì bỏ qua luôn

ICMP — KHÔNG phải để truyền dữ liệu, mà để BÁO LỖI và chẩn đoán
       ping và traceroute chạy bằng ICMP
       Cũng là cách mạng báo "gói quá lớn" (xem MTU ở phần 2)
```

> **Hai hệ quả rất thực tế**:
> 1. **DNS chạy trên UDP port 53**, chỉ chuyển sang TCP khi response quá lớn (> 512 byte). Firewall chỉ mở TCP/53 mà quên UDP/53 → DNS hỏng theo kiểu rất khó hiểu: truy vấn nhỏ thì được, truy vấn lớn thì không.
> 2. **Nhiều nơi chặn sạch ICMP** vì nghĩ là bảo mật. Hậu quả: `ping` fail dù dịch vụ vẫn chạy tốt (nên **ping fail không kết luận được gì**), và tệ hơn là làm hỏng cơ chế dò MTU — xem phần 2.

---

## 1. IP và CIDR — Nền tảng địa chỉ

**Vấn đề bạn sẽ gặp**: Bạn mở file Terraform thấy `cidr_block = "10.0.0.0/16"`, mở Security Group thấy `source: 10.0.1.0/24`, mở Kubernetes thấy `podCIDR: 10.244.1.0/24`. Không hiểu mấy con số này thì mọi thứ về sau chỉ là copy-paste.

> **Hình dung**: IP là **địa chỉ nhà**. Subnet mask là ranh giới **khu phố** — nhà trong cùng khu phố nói chuyện trực tiếp với nhau, ra khỏi khu phố phải đi qua cổng (gateway). CIDR (`/24`) chỉ là cách ghi gọn xem khu phố đó rộng bao nhiêu.

### Đọc CIDR trong 30 giây

IPv4 có 32 bit. Số sau dấu `/` là **số bit dành cho phần mạng**, phần còn lại dành cho host.

```
10.0.1.50/24
         ↑
  24 bit đầu = phần mạng (10.0.1)
   8 bit cuối = phần host (.50) → 2^8 = 256 địa chỉ

Dải: 10.0.1.0  →  10.0.1.255
     ↑ network address (không gán cho máy)
                    ↑ broadcast (không gán cho máy)
     → dùng được 254 địa chỉ
```

Bảng tra nhanh — chỉ cần nhớ mấy dòng này:

```
/32  → 1 địa chỉ         (dùng khi chỉ định đúng 1 máy trong firewall rule)
/24  → 256 địa chỉ       (subnet phổ biến nhất)
/16  → 65.536 địa chỉ    (cỡ 1 VPC)
/8   → 16 triệu địa chỉ
/0   → tất cả mọi địa chỉ (0.0.0.0/0 = "toàn bộ internet")

Quy tắc: /số càng nhỏ → mạng càng rộng
```

> **Hai giá trị gặp hằng ngày trong DevOps**:
> `0.0.0.0/0` trong Security Group nghĩa là **mở cho cả internet** — thấy nó ở rule port 22 hay 3306 là phải giật mình.
> `10.0.1.50/32` nghĩa là **đúng một máy duy nhất** — dùng khi whitelist chính xác.

### Private IP — vì sao server nội bộ không có IP public

Ba dải này được quy ước là **private** (RFC 1918), không bao giờ định tuyến ra internet:

```
10.0.0.0/8        → 10.0.0.0    - 10.255.255.255    (hay dùng nhất cho VPC)
172.16.0.0/12     → 172.16.0.0  - 172.31.255.255    (Docker mặc định dùng dải này)
192.168.0.0/16    → 192.168.0.0 - 192.168.255.255   (mạng gia đình, router wifi)
```

Vài dải đặc biệt khác cũng nên biết:

```
127.0.0.0/8       → loopback, chỉ chính máy đó (127.0.0.1 = localhost)
169.254.0.0/16    → link-local
  169.254.169.254 → metadata endpoint của AWS/GCP/Azure
                    (từ trong EC2 curl vào đây lấy được IAM credentials
                     → cũng chính là mục tiêu của lỗ hổng SSRF)
```

### DHCP — máy nhận IP từ đâu

**Vấn đề bạn sẽ gặp**: Server sau khi reboot đổi IP, mọi thứ trỏ vào nó gãy hết. Hoặc container/VM không resolve được tên miền và bạn không hiểu `nameserver` trong `/etc/resolv.conf` từ đâu chui ra.

> **Hình dung**: DHCP như **lễ tân khách sạn**. Bạn check-in, lễ tân cấp cho số phòng (IP), chỉ đường ra cổng (gateway), đưa số tổng đài (DNS server). Số phòng có **thời hạn** (lease) — ở tiếp thì phải gia hạn, trả phòng thì số đó được cấp cho khách khác.

Quy trình 4 bước, viết tắt **DORA**:

```
Máy mới vào mạng, chưa có IP nào:

1. DISCOVER → máy hét lên toàn mạng: "có server DHCP nào không?"  (broadcast)
2. OFFER    → server DHCP đáp: "lấy 10.0.1.50 nhé, kèm gateway và DNS"
3. REQUEST  → máy: "OK tôi nhận 10.0.1.50"   (broadcast, để các DHCP server khác biết)
4. ACK      → server: "xác nhận, lease 3600 giây"

Sau đó máy tự gia hạn khi lease còn ~50%, thường không ai để ý.
```

**DHCP không chỉ cấp IP** — đây là chỗ nhiều người bỏ sót:

```
IP address        → 10.0.1.50/24
Default gateway   → 10.0.1.1        (ra khỏi subnet thì đi đường này)
DNS servers       → 10.0.0.2        ← ĐÂY chính là dòng nameserver
                                       trong /etc/resolv.conf ở phần 6
Search domain     → ap-southeast-1.compute.internal
NTP servers       → (đồng bộ thời gian)
```

→ Nghĩa là: **DNS sai có thể do DHCP sai**, không phải do file resolv.conf bị ai sửa tay.

### `[Cloud]` DHCP trên cloud — thứ bạn thật sự cần biết

Trên VPC bạn không dựng DHCP server, nhưng nó vẫn chạy ngầm và có vài hệ quả rất cụ thể:

```
Mỗi subnet AWS bị GIỮ LẠI 5 địa chỉ, không cấp cho máy nào:
  10.0.1.0    → network address
  10.0.1.1    → VPC router (default gateway)
  10.0.1.2    → VPC DNS resolver   ← nguồn của "nameserver 10.0.0.2"
  10.0.1.3    → dự phòng
  10.0.1.255  → broadcast

→ Subnet /24 chỉ dùng được 251 IP, KHÔNG phải 254.
→ Tính sai chỗ này là lúc scale lên mới phát hiện subnet không đủ chỗ.
```

**DHCP option set** (AWS) là nơi bạn đổi DNS server hoặc search domain cho cả VPC — ví dụ khi muốn dùng DNS server nội bộ của công ty thay vì DNS mặc định của AWS. Đây gần như là lần duy nhất bạn đụng tới DHCP một cách chủ động trên cloud.

**IP có đổi sau khi reboot không?** Phân biệt rõ hai loại, đây là nguồn gốc của rất nhiều sự cố:

```
Private IP (10.0.1.50)   → GIỮ NGUYÊN suốt vòng đời instance,
                           kể cả stop/start (gắn với ENI)

Public IP tự động        → ĐỔI mỗi lần stop/start
                           → muốn cố định phải dùng Elastic IP

Kết luận: đừng bao giờ hard-code public IP tự động vào config,
          DNS record, hay whitelist của đối tác.
```

### Debug DHCP

```bash
# Địa chỉ này do DHCP cấp hay đặt tĩnh?
ip -br addr show eth0
ip addr show eth0 | grep -E "inet |valid_lft"
# có chữ "dynamic" và valid_lft đếm ngược → DHCP cấp
# không có → IP tĩnh

# Xem lease hiện tại
cat /run/systemd/netif/leases/*          # systemd-networkd (Ubuntu 20.04+)
cat /var/lib/dhcp/dhclient.leases        # isc-dhcp-client (bản cũ hơn)

# Xin lại lease (khi nghi IP/DNS bị sai)
dhclient -r && dhclient          # release rồi renew
netplan apply                    # Ubuntu dùng netplan

# Xem DNS thực tế đang dùng và nó đến từ đâu
resolvectl status
# Link 2 (eth0)
#   DNS Servers: 10.0.0.2        ← do DHCP cấp
#   DNS Domain: ap-southeast-1.compute.internal

# Cấu hình tĩnh trên Ubuntu: /etc/netplan/*.yaml
#   dhcp4: no  +  addresses/gateway4/nameservers
```

> **Trong container và Kubernetes thì KHÔNG có DHCP.** Docker và CNI plugin tự quản lý việc cấp IP (gọi là IPAM), Kubernetes cấp IP cho pod qua CNI chứ không qua DHCP, và `/etc/resolv.conf` trong pod do kubelet ghi vào trỏ tới CoreDNS. Đừng đi tìm lease ở đó — xem phần 10.

### NAT — cầu nối giữa private và public

```
Server private (10.0.1.50) muốn gọi API ngoài internet:

10.0.1.50  →  NAT Gateway  →  Internet
              (đổi source IP thành IP public 203.0.113.5)

Bên ngoài nhìn thấy: request đến từ 203.0.113.5
NAT ghi nhớ ánh xạ để trả response về đúng 10.0.1.50
```

Hệ quả thực tế bạn sẽ gặp:

- Đối tác whitelist IP của bạn → phải đưa họ **IP của NAT Gateway**, không phải IP server.
- Log của service bên ngoài chỉ thấy một IP duy nhất cho toàn bộ server nội bộ.
- Chiều ngược lại (internet → server private) **không tự động hoạt động** — muốn thế phải có Load Balancer hoặc DNAT/port forwarding.

### Routing table — máy quyết định gửi gói đi đâu

**Vấn đề bạn sẽ gặp**: "Network is unreachable" dù IP cấu hình đúng. Hoặc server trong private subnet không gọi được ra internet dù NAT Gateway đã dựng.

Mỗi khi gửi một gói tin, kernel tra bảng định tuyến để trả lời đúng một câu hỏi: **gói này đẩy ra interface nào, giao cho ai?**

```bash
ip route
# default via 10.0.1.1 dev eth0                      ← không khớp dòng nào khác thì đi đây
# 10.0.1.0/24 dev eth0 proto kernel scope link       ← cùng subnet: gửi THẲNG, không qua gateway
# 172.17.0.0/16 dev docker0                          ← Docker tự thêm dòng này
```

Cách kernel chọn — **longest prefix match**: dòng nào có prefix **cụ thể nhất** (số sau `/` lớn nhất) mà vẫn khớp đích thì thắng.

```
Gửi tới 10.0.1.60  → khớp 10.0.1.0/24  → cùng mạng, gửi trực tiếp (dùng ARP)
Gửi tới 8.8.8.8    → không khớp dòng nào → dùng default (/0) → giao cho gateway 10.0.1.1

"default" chính là 0.0.0.0/0 — prefix ngắn nhất, nên luôn thua mọi dòng khác.
Nó là phương án cuối cùng, không phải phương án đầu tiên.
```

```bash
# Lệnh hữu ích nhất: hỏi thẳng kernel sẽ đi đường nào
ip route get 8.8.8.8
# 8.8.8.8 via 10.0.1.1 dev eth0 src 10.0.1.50
#         ↑ qua gateway này    ↑ ra cửa này  ↑ với IP nguồn này

ip route get 10.0.1.60
# 10.0.1.60 dev eth0 src 10.0.1.50    ← không có "via" = gửi thẳng, cùng subnet
```

> Thấy **"Network is unreachable"** nghĩa là bảng định tuyến **không có dòng nào khớp** — thường là thiếu default route. Khác hẳn với "No route to host" (có route nhưng chặng kế tiếp không trả lời, thường là vấn đề ARP/tầng 2).

### `[Cloud]` Public subnet vs Private subnet — khác nhau đúng một dòng route

Đây là khái niệm VPC quan trọng nhất, và nó đơn giản hơn nhiều người tưởng. Một subnet **không** có thuộc tính "public" hay "private" nào cả — tất cả nằm ở **default route trỏ vào đâu**:

```
PUBLIC SUBNET                          PRIVATE SUBNET
route: 0.0.0.0/0 → Internet Gateway    route: 0.0.0.0/0 → NAT Gateway
                                                          (đặt trong public subnet)

Máy ở đây CÓ THỂ có public IP          Máy ở đây chỉ có private IP
Internet gọi VÀO được                  Internet KHÔNG gọi vào được
                                       Nhưng vẫn gọi RA internet được (qua NAT)

Đặt gì: Load Balancer, Bastion,        Đặt gì: App server, Database
        NAT Gateway                            — tức là gần như mọi thứ
```

```
Kiến trúc chuẩn 2 tầng:

Internet
   │
   ├──► [Public subnet]  ALB + NAT Gateway
   │           │
   │           ▼
   └──────[Private subnet]  App servers ──► DB (private subnet khác)

App server không có IP public, không ai từ internet gọi thẳng vào được.
Nhưng nó vẫn tải được package, gọi được API bên ngoài — nhờ NAT Gateway.
```

> **Ba lỗi kinh điển ở chỗ này**:
> 1. Đặt NAT Gateway **trong private subnet** → chính NAT không ra được internet → cả subnet mất mạng.
> 2. Quên gắn Internet Gateway vào VPC → public subnet có public IP mà vẫn không đi đâu được.
> 3. Instance có public IP nhưng subnet thiếu route `0.0.0.0/0 → IGW` → có địa chỉ mà không có đường đi. **Có IP public không đủ, phải có route.**

### Bind address — nguyên nhân số một của "Connection refused"

Đây là kiến thức nhỏ nhưng gây ra nhiều sự cố nhất trong đời làm ops:

```
App bind 127.0.0.1:8080  → CHỈ chính máy đó gọi được
                           máy khác gọi vào = Connection refused

App bind 0.0.0.0:8080    → mọi network interface đều nhận
                           máy khác gọi được (nếu firewall cho phép)
```

```bash
# Kiểm tra app đang bind ở đâu
ss -tlnp | grep 8080
# LISTEN 0 128 127.0.0.1:8080  → chỉ localhost, đây là vấn đề
# LISTEN 0 128     0.0.0.0:8080  → nhận mọi nơi, OK
# LISTEN 0 128        [::]:8080  → IPv6 (thường kèm cả IPv4)
```

> **Bẫy IPv6**: `localhost` trên hệ thống hiện đại resolve ra **`::1` (IPv6) trước**, không phải `127.0.0.1`. Nếu app chỉ bind IPv4 mà bạn `curl http://localhost:8080` thì nhận "Connection refused" dù `ss` rõ ràng thấy port đang listen. Thử `curl http://127.0.0.1:8080` — vào được là đúng bệnh này.

### Lệnh cần thuộc

```bash
ip addr show              # xem IP của các interface
ip -br addr               # bản rút gọn, dễ đọc
ip route                  # bảng định tuyến — packet đi ra đường nào
ip route get 8.8.8.8      # packet tới 8.8.8.8 sẽ đi qua interface nào?

# Xem IP public thật của mình (sau NAT)
curl -s ifconfig.me
```

---

## 2. TCP — Kết nối và các lỗi kinh điển

**Vấn đề bạn sẽ gặp**: "Connection refused", "Connection timed out", "Connection reset by peer", "Broken pipe" — bốn lỗi này xuất hiện hàng ngày. Không hiểu TCP thì debug mò mẫm mãi không ra.

> **Hình dung**: TCP giống **dịch vụ chuyển phát có đảm bảo**. Bạn gửi 1 thùng hàng lớn → dịch vụ chia thành nhiều kiện nhỏ (packets), đánh số từng kiện, gửi đi nhiều đường, bên nhận ghép lại đúng thứ tự. Kiện nào mất → gửi lại. UDP thì giống thả kiện hàng xuống từ máy bay — không đảm bảo, mất thì thôi (dùng cho video call, game online vì thà mất frame còn hơn chờ).

### TCP 3-way Handshake — tại sao cần biết

Trước khi gửi bất kỳ byte dữ liệu nào, TCP phải "bắt tay" 3 bước:

```
Client                    Server
  |                          |
  |------- SYN ------------->|   "Tôi muốn kết nối, số thứ tự của tôi là X"
  |                          |
  |<------ SYN-ACK ----------|   "OK, số thứ tự của tôi là Y, tôi đã nhận X"
  |                          |
  |------- ACK ------------->|   "Tôi đã nhận Y, bắt đầu thôi"
  |                          |
  |======= DATA ============>|
```

> **Tại sao cần 3 bước mà không phải 2?**
> Mỗi bên có một **số thứ tự khởi tạo (ISN)** riêng, và cả hai ISN đều phải được xác nhận thì mới đồng bộ được.
> - Bước 2 về tới client → chứng minh chiều **client→server** thông (server đã nhận SYN), đồng thời ack ISN của client.
> - Bước 3 về tới server → chứng minh chiều **server→client** thông, đồng thời ack ISN của server.
>
> Thiếu bước 3 → server đã gửi ISN của mình đi nhưng không biết client có nhận được không, không thể bắt đầu truyền an toàn.

### Phân biệt 4 lỗi connection phổ biến nhất

**"Connection refused"** → Server chủ động nói "không có ai ở đây" (trả về RST ngay lập tức):
```
Nguyên nhân:
  1. App chưa start (port chưa được listen)
  2. App bind sai địa chỉ (bind 127.0.0.1 thay vì 0.0.0.0) ← xem phần 1
  3. Firewall REJECT packet (trả về RST thay vì im lặng)

Đặc điểm nhận dạng: lỗi trả về NGAY (< 1ms nếu cùng mạng), không phải chờ

Debug:
  ss -tlnp | grep <port>    # có ai đang listen port này không?
  # Nếu không có → app chưa chạy
  # Nếu có nhưng là 127.0.0.1 → bind sai địa chỉ
```

**"Connection timed out"** → Packet bị nuốt, không ai trả lời:
```
Nguyên nhân:
  1. Firewall DROP packet (không reject, chỉ im lặng)
  2. Server quá tải, SYN queue đầy
  3. Sai IP/hostname — packet đi nhầm chỗ
  4. Network issue giữa 2 bên

Đặc điểm nhận dạng: treo vài giây tới vài chục giây rồi mới báo lỗi
                    (client retry SYN nhiều lần trước khi bỏ cuộc)

Debug:
  ping <host>               # host có reachable không?
  traceroute <host>         # packet đi tới đâu bị mất?
  ss -s                     # phía server: SYN queue có đầy không?
```

> **Refused hay Timeout — đây là manh mối firewall quan trọng nhất**:
> Firewall cấu hình `REJECT` → bạn nhận "refused".
> Firewall cấu hình `DROP` → bạn nhận "timeout".
> Đa số firewall production dùng DROP (không tiết lộ thông tin cho kẻ scan). Nên **timeout thường nghĩa là firewall**, refused thường nghĩa là app.

**"Connection reset by peer" (RST)** → Đang kết nối thì bị cắt phũ phàng:
```
Nguyên nhân:
  1. App crash / bị OOM-killer giết giữa chừng
  2. Load balancer hoặc firewall giết idle connection quá thời hạn
  3. App chủ động close nhưng còn dữ liệu chưa đọc trong buffer
  4. Vượt quá backlog / connection limit của server

Khác broken pipe thế nào?
  RST   = phía kia gửi tín hiệu "huỷ ngay lập tức", bạn nhận được thông báo
  Broken pipe = bạn ghi vào connection đã đóng, lỗi phát sinh ở phía bạn
  (Thực tế: nhận RST → lần ghi tiếp theo sinh Broken pipe. Cùng một câu chuyện,
   hai thời điểm khác nhau.)

Debug:
  # Bắt đúng gói RST để biết ai là người reset
  tcpdump -nn -i any 'tcp[tcpflags] & tcp-rst != 0'
  dmesg | grep -i "killed process"     # có bị OOM-kill không?
```

**"Broken pipe"** → Connection đang dùng thì bị đóng giữa chừng:
```
Nguyên nhân:
  1. Server crash hoặc restart
  2. Timeout (idle connection bị kill bởi firewall/LB)
  3. Network interruption tạm thời

Giải pháp: implement reconnect logic, dùng connection pool với health check
```

### TIME_WAIT — vấn đề khi scale

> **Hình dung**: Sau khi cuộc gọi kết thúc, bạn không bỏ máy ngay mà đợi thêm một lúc phòng người kia gọi lại vì chưa nghe rõ câu cuối. TIME_WAIT là khoảng "đợi an toàn" đó — trên Linux là **60 giây**.

Hai điều quan trọng mà đa số bỏ qua:

1. **Chỉ bên chủ động đóng connection (active closer) mới vào TIME_WAIT.** Nếu client đóng trước thì port bị giữ ở phía client, không phải server.
2. **60 giây này hard-code trong kernel Linux** (`TCP_TIMEWAIT_LEN`), không có sysctl nào chỉnh được. Đừng mất công đi tìm.

```bash
# Kiểm tra có đang bị TIME_WAIT problem không
ss -s
# TIME-WAIT: 28000  ← nếu gần số port khả dụng là có vấn đề

# Xem range ephemeral port
cat /proc/sys/net/ipv4/ip_local_port_range
# 32768   60999  → 28231 ports

# Fix khi bị hết port
# /etc/sysctl.conf
net.ipv4.tcp_tw_reuse = 1                     # tái dùng TIME_WAIT socket
net.ipv4.ip_local_port_range = 10000 65535    # mở rộng range

sysctl -p    # apply ngay
```

> **Lưu ý 1**: `tcp_tw_reuse` chỉ tái dùng port cho **outgoing/active connections** (khi máy bạn là client gọi ra downstream). Nó KHÔNG giúp trường hợp server đang listen bị tích TIME_WAIT do phía client đóng kết nối liên tục — case đó phải xử lý ở phía client.

> **Lưu ý 2**: Đừng mở range xuống tận `1024`. Dải đó chứa nhiều cổng dịch vụ quen thuộc (5432 Postgres, 6379 Redis, 8080 app) — kernel có thể cấp một cổng làm ephemeral port đúng lúc app của bạn cần bind vào nó, gây lỗi "Address already in use" ngẫu nhiên rất khó tìm. Bắt đầu từ `10000` là an toàn.

> **Lưu ý 3**: Nếu tìm trên mạng thấy ai đó khuyên bật `tcp_tw_recycle` — **đừng**. Tham số đó làm hỏng kết nối từ client sau NAT và đã bị **xoá khỏi kernel từ phiên bản 4.12**.

**Case thực tế**: Microservice gọi downstream 1000 req/s, mỗi request tạo connection mới → sau 60s tích lũy 60.000 TIME_WAIT → hết port → "Cannot assign requested address".

### Keep-Alive và Connection Pool — cách fix đúng

Chỉnh sysctl chỉ là băng dán. Nguyên nhân gốc là **mỗi request tạo một TCP connection mới**, và mỗi connection tốn một lần 3-way handshake (chưa kể TLS handshake nếu là HTTPS).

```
Không keep-alive:                   Có keep-alive:
handshake → request → close         handshake → request → request → request → ...
handshake → request → close                    (tái dùng cùng 1 connection)
handshake → request → close

→ mỗi request tốn 1 RTT thừa        → chỉ tốn handshake 1 lần
→ tích luỹ TIME_WAIT                → gần như không sinh TIME_WAIT
```

Kiểm tra phía client của bạn đã bật chưa:

```
Java  — HttpClient/OkHttp/Apache HttpClient mặc định có pool, nhưng phải
        dùng lại cùng một instance. Tạo client mới mỗi request = mất hết tác dụng.
Go    — http.Client mặc định có pool. Nhưng PHẢI đọc hết và Close() response body,
        không thì connection không được trả về pool.
Nginx — khi làm reverse proxy phải khai báo thêm, xem phần 9.
```

### MTU — vì sao request nhỏ chạy tốt, request lớn treo cứng

**Vấn đề bạn sẽ gặp**: SSH vào server bình thường, nhưng `scp` file lớn thì đơ giữa chừng. `curl` nhận được header rồi đứng im. API trả JSON ngắn thì OK, JSON dài thì timeout. Đây là **triệu chứng đặc trưng của lỗi MTU** — và nếu không biết khái niệm này tồn tại thì gần như không thể đoán ra.

> **Hình dung**: MTU là **chiều cao tối đa của xe được chui qua hầm**. Xe cao hơn thì hoặc phải chia hàng sang xe thấp hơn (fragmentation), hoặc bị chặn lại và người ta báo về "hầm chỉ cao 1450 thôi" (ICMP). Nếu tín hiệu báo đó bị chặn mất, xe cứ chạy tới hầm rồi biến mất, không ai biết vì sao — hàng nhỏ đi lọt, hàng lớn mất tích.

```
MTU = kích thước tối đa của một gói tin đi qua interface

Ethernet chuẩn        1500 byte   ← mặc định gần như mọi nơi
K8s overlay (VXLAN)   1450 byte   ← bị trừ 50 byte cho lớp bọc thêm
WireGuard VPN         1420 byte
IPSec VPN             ~1400 byte

TCP tự thoả thuận MSS = MTU - 40 (trừ header IP và TCP)
```

**Vì sao lỗi này lại "im lặng"**: khi gói quá lớn gặp chặng có MTU nhỏ hơn, router phải gửi lại một gói **ICMP "fragmentation needed"** để báo bên gửi giảm kích thước. Cơ chế này gọi là **Path MTU Discovery**. Nhưng rất nhiều firewall **chặn sạch ICMP** vì tưởng làm vậy là an toàn → thông báo không bao giờ về tới nơi → bên gửi cứ gửi gói lớn, gói cứ bị vứt, không ai báo lỗi. Gọi là **PMTUD blackhole**.

```
Kết quả nhìn từ ngoài:
  Gói nhỏ  (SYN, header HTTP, JSON ngắn)  → lọt qua → mọi thứ "có vẻ ổn"
  Gói lớn  (body, file, JSON dài)         → biến mất → treo tới khi timeout
```

**Cách xác định**:

```bash
# Gửi gói với cờ "không được phép chia nhỏ" (-M do), kích thước tăng dần
# -s 1472 = 1472 + 28 byte header = đúng 1500
ping -M do -s 1472 10.0.2.10
# Thành công        → đường đi chịu được MTU 1500
# "Frag needed and DF set (mtu = 1450)" → đã tìm ra MTU thật của đường đi
# Im lặng rồi timeout, trong khi ping thường vẫn chạy → PMTUD blackhole

# Dò xuống cho tới khi qua được
ping -M do -s 1422 10.0.2.10     # thử mức 1450
ping -M do -s 1392 10.0.2.10     # thử mức 1420

# Xem MTU hiện tại của interface
ip link show eth0 | grep mtu
```

**Cách xử lý**:

```bash
# Cách 1: hạ MTU của interface cho khớp đường đi
ip link set dev eth0 mtu 1450          # tạm thời
# Vĩnh viễn: khai báo mtu trong /etc/netplan/*.yaml

# Cách 2 (tốt hơn khi làm gateway/VPN): MSS clamping
# Bảo TCP tự thoả thuận kích thước nhỏ hơn ngay từ lúc bắt tay,
# không phụ thuộc vào ICMP có tới được hay không
iptables -t mangle -A FORWARD -p tcp --tcp-flags SYN,RST SYN \
  -j TCPMSS --clamp-mss-to-pmtu

# Cách 3: đừng chặn ICMP type 3 code 4 ("fragmentation needed") trên firewall
```

> **Vì sao mục này quan trọng khi lên Kubernetes**: hầu hết CNI plugin dùng overlay network và tự hạ MTU xuống 1450. Nếu MTU của node bị cấu hình sai, bạn sẽ gặp đúng triệu chứng trên **giữa các pod với nhau** — và đi tìm nguyên nhân trong code ứng dụng thì không bao giờ ra.

---

## 3. Firewall — Chặn và cho qua

**Vấn đề bạn sẽ gặp**: Service chạy tốt trên máy local, deploy lên server thì timeout. Hoặc bạn vừa bật firewall và mất luôn SSH vào server.

> **Hình dung**: Firewall như **bảo vệ đứng cửa với một danh sách quy tắc, đọc từ trên xuống**. Quy tắc nào khớp trước thì áp dụng ngay, không đọc tiếp. Cuối danh sách là chính sách mặc định — thường là "không có tên trong danh sách thì không cho vào".

### Stateful — vì sao chỉ cần mở chiều vào

Firewall hiện đại **ghi nhớ connection** (stateful). Bạn chỉ cần cho phép chiều đi vào, chiều trả lời tự động được cho qua:

```
Rule: allow inbound port 443

Client → Server:443       ✓ khớp rule, cho qua
Server:443 → Client:51234 ✓ tự động cho qua (thuộc connection đã thiết lập)
                            KHÔNG cần viết rule riêng cho chiều ra
```

Điều này đúng với `ufw`, `iptables` (module conntrack) và **AWS Security Group**. Nhưng **KHÔNG đúng với AWS Network ACL** — xem phần dưới.

### ufw — dùng trên server đơn lẻ

```bash
# Xem trạng thái hiện tại (làm việc này TRƯỚC TIÊN, luôn luôn)
ufw status verbose

# Cho phép SSH — LÀM BƯỚC NÀY TRƯỚC KHI enable
ufw allow 22/tcp

# Chỉ cho phép một nguồn cụ thể
ufw allow from 10.0.0.10 to any port 22 proto tcp

# Cho phép cả một subnet
ufw allow from 10.0.1.0/24 to any port 8080 proto tcp

# Chính sách mặc định
ufw default deny incoming     # chặn hết chiều vào
ufw default allow outgoing    # cho phép chiều ra

ufw enable
ufw status numbered           # xem rule kèm số thứ tự
ufw delete 3                  # xoá rule số 3
```

> **CẢNH BÁO — cách mất server nhanh nhất**:
> Chạy `ufw default deny incoming && ufw enable` khi chưa có rule cho phép SSH → phiên SSH hiện tại có thể vẫn sống (nhờ stateful), nhưng **không kết nối mới nào vào được nữa**. Đóng terminal là mất server.
>
> Quy trình an toàn: `ufw allow 22/tcp` → `ufw status` xác nhận rule đã có → `ufw enable` → **mở một terminal MỚI test SSH** → xác nhận vào được rồi mới đóng terminal cũ.

### iptables — đọc để chẩn đoán

Bạn không cần viết iptables bằng tay (ufw/cloud firewall lo việc đó), nhưng cần đọc được khi debug:

```bash
iptables -L -n -v --line-numbers    # -n: không resolve DNS (nhanh hơn nhiều)
# Chain INPUT (policy DROP)          ← policy mặc định là DROP hay ACCEPT?
# pkts bytes target prot opt source        destination
#  142  8520 ACCEPT tcp  --  10.0.0.10/32  0.0.0.0/0  tcp dpt:22
#    0     0 DROP   tcp  --  0.0.0.0/0     0.0.0.0/0  tcp dpt:8080
#    ↑ cột pkts: rule này có thực sự khớp packet nào không

# Xem NAT rule (Docker sinh rất nhiều rule ở đây)
iptables -t nat -L -n
```

> Cột `pkts` là công cụ chẩn đoán mạnh nhất: nếu rule bạn nghĩ đang chặn mà số packet = 0, thì packet đã bị chặn ở rule khác hoặc chưa từng tới máy này.

### `[Cloud]` Security Group vs Network ACL

Đây là chỗ nhiều người mới lên cloud vấp:

```
                Security Group              Network ACL
Gắn vào         Instance/ENI                Subnet
Stateful?       CÓ                          KHÔNG
Rule            Chỉ có allow                Có cả allow và deny
Thứ tự          Không (gộp tất cả allow)    Có, xét theo số thứ tự tăng dần
Mặc định        Chặn hết inbound            Cho phép hết
```

> **Bẫy kinh điển của NACL**: vì **stateless**, nó không nhớ connection. Bạn mở inbound 443 nhưng quên mở **outbound cho dải ephemeral port (1024-65535)** → request đi vào được, response đi ra bị chặn → client thấy **timeout** dù server xử lý xong xuôi và log ghi 200 OK.
>
> Triệu chứng nhận dạng: log server bảo thành công, client bảo timeout. Gần như luôn là NACL hoặc firewall một chiều.

### Thứ tự kiểm tra khi nghi firewall

```
1. Trên chính server đích:  ss -tlnp | grep <port>    → app có listen không?
2. Từ chính server đích:    curl localhost:<port>     → app tự gọi mình được không?
3. Từ máy khác cùng subnet: nc -zv <ip> <port>        → firewall của OS?
4. Từ máy khác subnet khác: nc -zv <ip> <port>        → SG / NACL / route table?

Bước nào đầu tiên fail → tầng đó là thủ phạm.
```

---

## 4. SSH — Kết nối server an toàn

**Vấn đề bạn sẽ gặp**: Đây là thứ đầu tiên bạn dùng khi có server. SSH là cách duy nhất để vào server production. Cần hiểu để không bị lock out, bảo mật đúng cách, và setup automation.

> **Hình dung**: SSH giống **két sắt có 2 chìa khoá**. Chìa khoá riêng (private key) bạn giữ, chìa khoá công khai (public key) bạn để lại trên server. Khi kết nối, server thử mã hoá thứ gì đó bằng public key của bạn — nếu bạn giải mã được bằng private key → chứng minh bạn là người có cặp khoá đó mà không cần gửi password qua mạng.

### Cơ chế hoạt động của SSH key

```
1. Bạn tạo cặp key: private key (máy bạn) + public key (server)
2. Kết nối SSH:
   Client →  "Tôi muốn vào với key này" (gửi public key fingerprint)
   Server →  Kiểm tra ~/.ssh/authorized_keys
   Server →  Mã hoá challenge bằng public key, gửi cho client
   Client →  Giải mã bằng private key, gửi lại
   Server →  "Đúng rồi, vào đi"

→ Private key KHÔNG BAO GIỜ rời khỏi máy bạn
→ Không cần gửi password → không thể bị sniff
```

### Tình huống 1: Setup SSH key lần đầu (từng bước)

**Bước 1** — Tạo key pair trên máy local của bạn:
```bash
ssh-keygen -t ed25519 -C "your_email@example.com"
# -t ed25519: thuật toán hiện đại, mạnh hơn RSA 2048
# -C: comment để phân biệt keys

# Chương trình hỏi:
# Enter file: nhấn Enter để lưu vào ~/.ssh/id_ed25519 (mặc định)
# Enter passphrase: NÊN đặt passphrase (bảo vệ nếu máy bị lấy)

# Kết quả:
ls ~/.ssh/
# id_ed25519        ← private key (ĐỪNG BAO GIỜ share cái này)
# id_ed25519.pub    ← public key (copy lên server)
```

**Bước 2** — Copy public key lên server:
```bash
# Cách 1: Dùng ssh-copy-id (dễ nhất)
ssh-copy-id -i ~/.ssh/id_ed25519.pub user@server_ip

# Cách 2: Thủ công (khi ssh-copy-id không có)
cat ~/.ssh/id_ed25519.pub
# Copy output, rồi trên server:
mkdir -p ~/.ssh
chmod 700 ~/.ssh
echo "paste_public_key_here" >> ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys
```

> Quyền `700`/`600` không phải làm cho đẹp: sshd bật `StrictModes` mặc định sẽ **từ chối key** nếu thư mục hay file có quyền rộng hơn. Key đúng mà vẫn bị hỏi password thì kiểm tra chỗ này đầu tiên (`/var/log/auth.log` sẽ ghi rõ "bad ownership or modes").

**Bước 3** — Test kết nối:
```bash
ssh user@server_ip
# Lần đầu hỏi "Are you sure you want to continue connecting?"
# → Yes → lưu fingerprint vào ~/.ssh/known_hosts

# Khi cần xem chi tiết vì sao không vào được
ssh -v user@server_ip     # -vvv để chi tiết hơn nữa
```

**Bước 4** — Tắt đăng nhập bằng password (bảo mật):
```bash
# Trên server, sửa /etc/ssh/sshd_config
PasswordAuthentication no
PubkeyAuthentication yes

# BẮT BUỘC: kiểm tra cú pháp TRƯỚC khi áp dụng
sshd -t
# Không in ra gì = config hợp lệ. Có lỗi = SỬA XONG MỚI ĐƯỢC reload.

# Áp dụng
systemctl reload ssh      # trên Ubuntu unit tên là ssh.service
                          # (một số bản có alias sshd, kiểm tra bằng systemctl status ssh)

# Test trên tab terminal MỚI trước khi đóng tab cũ
ssh user@server_ip   # nếu vào được bằng key → ok
```

> **Vì sao `sshd -t` mới là biện pháp phòng lock-out thật sự**: nhiều tài liệu khuyên "dùng reload thay vì restart để không mất connection". Thực tế phiên SSH đang mở do **process con** phục vụ, nên restart cũng không cắt phiên hiện tại. Thứ giết bạn là **config sai cú pháp**: daemon không load được, phiên cũ vẫn sống nhưng **mọi kết nối mới đều hỏng**. `sshd -t` chặn đúng rủi ro đó.

### Tình huống 2: Quản lý nhiều server với SSH Config

Khi có 5+ server, gõ `ssh user@192.168.1.100` mãi rất tốn thời gian.

**Tạo file `~/.ssh/config`**:
```
# ~/.ssh/config

# Server production
Host prod
    HostName 10.0.1.100
    User ubuntu
    IdentityFile ~/.ssh/id_ed25519
    Port 22

# Server staging
Host staging
    HostName 10.0.2.100
    User ubuntu
    IdentityFile ~/.ssh/id_ed25519

# Database server (chỉ access qua bastion)
Host db-prod
    HostName 10.0.3.100
    User ubuntu
    IdentityFile ~/.ssh/id_ed25519
    ProxyJump bastion          # đi qua bastion host (xem phần 5)

# Bastion host
Host bastion
    HostName 203.0.113.10      # IP public
    User ubuntu
    IdentityFile ~/.ssh/id_ed25519
    ServerAliveInterval 60     # giữ connection không bị timeout

# Cấu hình mặc định cho tất cả
Host *
    ServerAliveInterval 120
    ServerAliveCountMax 3
    AddKeysToAgent yes
    IdentityFile ~/.ssh/id_ed25519
```

```bash
# Giờ kết nối chỉ cần:
ssh prod
ssh staging
ssh db-prod   # tự động đi qua bastion

# Thay vì:
ssh -i ~/.ssh/id_ed25519 ubuntu@10.0.1.100
```

> Trong SSH config, **giá trị đầu tiên khớp sẽ thắng** (khác với đa số file config khác). Vì vậy `Host *` phải đặt **cuối file** — đặt đầu file thì nó ghi đè mọi thứ bên dưới.

### Tình huống 3: SSH Agent — không phải nhập passphrase mỗi lần

```bash
# Khởi động ssh-agent
eval $(ssh-agent)

# Thêm key vào agent (nhập passphrase 1 lần duy nhất)
ssh-add ~/.ssh/id_ed25519

# Kiểm tra key đã được load
ssh-add -l

# Từ giờ ssh không hỏi passphrase nữa (trong session này)
ssh prod

# macOS: lưu vĩnh viễn vào Keychain
ssh-add --apple-use-keychain ~/.ssh/id_ed25519
# Trong ~/.ssh/config thêm:
Host *
    UseKeychain yes
    AddKeysToAgent yes
```

### Tình huống 4: SCP và SFTP — Copy file lên/xuống server

```bash
# SCP (Secure Copy) — copy file qua SSH
# Upload file lên server
scp localfile.txt user@server:/remote/path/

# Download file từ server
scp user@server:/remote/path/file.txt ./local/

# Copy cả thư mục
scp -r ./localdir/ user@server:/remote/path/

# Dùng alias trong SSH config
scp localfile.txt prod:/opt/myapp/

# RSYNC — tốt hơn SCP cho thư mục lớn (chỉ sync phần thay đổi)
rsync -avz --progress ./src/ prod:/opt/myapp/src/
# -a: archive mode (giữ permissions, timestamps)
# -v: verbose
# -z: compress trong khi transfer
# --progress: hiện tiến độ
```

> Trong rsync, dấu `/` cuối đường dẫn nguồn có ý nghĩa: `./src/` copy **nội dung bên trong** src, còn `./src` copy **cả thư mục src** vào đích. Nhầm chỗ này là ra `/opt/myapp/src/src/`.

### Tình huống 5: SSH Tunnel — Port forwarding

Rất hữu ích khi cần access service trong mạng nội bộ từ máy local.

```bash
# Local Port Forwarding: bind port local → forward tới remote
# Ví dụ: access database (port 5432) trong mạng nội bộ từ máy local
ssh -L 5433:db-server:5432 bastion
# Giờ kết nối localhost:5433 = kết nối db-server:5432 qua bastion

# Trong thực tế:
ssh -L 5433:10.0.3.100:5432 ubuntu@bastion
# Mở pgAdmin/TablePlus → connect localhost:5433

# Remote Port Forwarding: ngược lại (ít dùng hơn)
# Forward port từ server về máy local

# Dynamic Port Forwarding: SOCKS proxy
ssh -D 8080 bastion
# Cấu hình browser dùng SOCKS proxy localhost:8080
# → Tất cả traffic browser đi qua bastion

# Giữ tunnel chạy background
ssh -fNL 5433:db-server:5432 bastion
# -f: background
# -N: không chạy command (chỉ tunnel)
```

> Trong `-L 5433:db-server:5432`, tên `db-server` được **phía bastion phân giải**, không phải máy bạn. Nên dùng tên/IP mà bastion nhìn thấy được.

### Tình huống 6: Bị lock out khỏi server — phòng tránh và xử lý

**Phòng tránh** (làm trước khi cấu hình SSH hoặc firewall):
```bash
# 1. Luôn giữ 1 terminal session đang mở khi sửa sshd_config hoặc firewall
# 2. LUÔN validate config trước khi áp dụng
sshd -t
# 3. Test bằng tab terminal MỚI trước khi đóng tab cũ
# 4. Dùng tmux/screen để session không bị kill nếu disconnect
# 5. Đặt "cầu chì": tự động khôi phục nếu 10 phút nữa bạn không huỷ lệnh
echo "cp /etc/ssh/sshd_config.bak /etc/ssh/sshd_config && systemctl reload ssh" \
  | at now + 10 minutes
# vào được bình thường → atrm <job_id> để huỷ cầu chì
```

**Xử lý khi bị lock out**:
```bash
# Option 1: Cloud provider console (AWS EC2 Instance Connect, GCP Serial Console)
# → Không qua SSH, vào thẳng console

# Option 2: AWS Systems Manager Session Manager (xem phần 5)
# → Hoạt động qua SSM agent, không cần port 22

# Option 3: Rescue mode / Recovery mode
# → Reboot server vào recovery mode, mount disk, sửa /etc/ssh/sshd_config

# Option 4: Nếu có user khác với key khác còn vào được
ssh other_user@server
sudo nano /etc/ssh/sshd_config
```

### SSH Security — Những thứ phải làm trên mọi server

```bash
# /etc/ssh/sshd_config

# 1. Tắt login bằng password
PasswordAuthentication no

# 2. Tắt login root trực tiếp
PermitRootLogin no

# 3. Chỉ cho phép user cụ thể SSH
AllowUsers deploy ubuntu

# 4. Đổi port mặc định (giảm brute force noise)
Port 2222
# Không bảo mật thêm nhiều, nhưng giảm log noise đáng kể
# Nhớ mở port mới trên firewall TRƯỚC khi reload

# 5. Giới hạn thử đăng nhập
MaxAuthTries 3

# 6. Idle timeout
ClientAliveInterval 300    # gửi keepalive mỗi 5 phút
ClientAliveCountMax 2      # 2 lần không reply → disconnect (10 phút idle)

# Validate rồi mới reload
sshd -t && systemctl reload ssh
```

---

## 5. Bastion Host — Cổng vào hạ tầng

**Vấn đề bạn sẽ gặp**: Có 10 server trong mạng nội bộ, tất cả đều expose SSH ra internet → bề mặt tấn công lớn. Hoặc công ty yêu cầu audit tất cả access vào hạ tầng.

> **Hình dung**: Bastion host giống **cổng bảo vệ duy nhất** vào khu chung cư bảo mật. Tất cả khách muốn vào đều phải qua cổng này — bảo vệ kiểm tra, ghi danh sách. Các toà nhà bên trong (server nội bộ) không có cửa trực tiếp ra ngoài đường.

### Tại sao cần Bastion Host?

```
Không có Bastion:
Internet → [SSH] → Server A (IP public)
Internet → [SSH] → Server B (IP public)
Internet → [SSH] → DB Server (IP public) ← nguy hiểm!

Mỗi server phải tự bảo vệ. 1 server bị compromise → lateral movement dễ.

Có Bastion:
Internet → [SSH] → Bastion Host (IP public, hardened)
                        ↓
                   Server A (chỉ IP nội bộ)
                   Server B (chỉ IP nội bộ)
                   DB Server (chỉ IP nội bộ, không có IP public)

Chỉ 1 điểm expose → dễ monitor, dễ audit, dễ hardening.
```

### Tình huống 1: Setup Bastion Host cơ bản

**Kiến trúc mục tiêu**:
```
Laptop (bạn)
    ↓ SSH (key auth)
Bastion (10.0.0.10 — public IP)
    ↓ SSH (key auth, internal network)
App Server (10.0.1.10 — private IP only)
DB Server  (10.0.2.10 — private IP only)
```

**Bước 1** — Cấu hình Bastion server (hardening):
```bash
# Trên Bastion server
# /etc/ssh/sshd_config
PermitRootLogin no
PasswordAuthentication no
AllowUsers deploy
MaxAuthTries 3

AllowTcpForwarding yes      # BẮT BUỘC — ProxyJump cần cái này
AllowAgentForwarding no     # KHÔNG cần, và bật lên là tự tạo rủi ro (xem tình huống 2)

# Không cần chạy app gì trên bastion
# Minimal packages installed

sshd -t && systemctl reload ssh
```

**Bước 2** — Cấu hình firewall trên các server nội bộ:
```bash
# Trên App Server: chỉ nhận SSH từ Bastion
ufw allow from 10.0.0.10 to any port 22 proto tcp
ufw default deny incoming
ufw enable
```

> **Đọc kỹ trước khi chạy**: nếu bạn đang SSH thẳng vào App Server (không qua bastion), lệnh trên sẽ khoá bạn ra khỏi chính máy đó ngay khi đóng terminal. Đảm bảo đường vào qua bastion đã hoạt động **trước**, và giữ terminal cũ mở tới khi test xong.

**Bước 3** — Cấu hình SSH config trên máy local:

```
# ~/.ssh/config

Host bastion
    HostName 203.0.113.10       # Public IP của bastion
    User deploy
    IdentityFile ~/.ssh/id_ed25519
    ServerAliveInterval 60

Host app-server
    HostName 10.0.1.10          # Private IP
    User ubuntu
    IdentityFile ~/.ssh/id_ed25519
    ProxyJump bastion           # đi qua bastion tự động

Host db-server
    HostName 10.0.2.10          # Private IP
    User ubuntu
    IdentityFile ~/.ssh/id_ed25519
    ProxyJump bastion
```

**Bước 4** — Kết nối:
```bash
ssh app-server
# Tự động: Laptop → Bastion → App Server (1 lệnh duy nhất)

# Không cần SSH 2 bước như ngày xưa:
# ssh bastion   →   ssh app-server   ← cách cũ, không dùng nữa
```

### Tình huống 2: Vì sao ProxyJump thay thế Agent Forwarding

Ngày xưa để SSH từ bastion vào server nội bộ mà không copy private key lên bastion, người ta dùng **agent forwarding** (`ssh -A`):

```bash
ssh -A bastion
# Từ trong bastion: ssh app-server  (mượn key từ máy local)
```

> **Vấn đề của cách này**: khi agent được forward, **bất kỳ ai có quyền root trên bastion** đều có thể dùng socket agent của bạn để SSH đi bất cứ đâu mà key của bạn mở được — trong lúc bạn đang kết nối. Bastion bị chiếm là toàn bộ hạ tầng bị chiếm theo.

`ProxyJump` giải quyết triệt để: bastion chỉ đóng vai trò **đường ống TCP**, quá trình xác thực diễn ra **đầu cuối giữa máy local và server đích**. Key của bạn không bao giờ hiện diện trên bastion dưới bất kỳ hình thức nào.

```
Agent forwarding:  Laptop --[key có thể bị mượn]--> Bastion --> App Server
ProxyJump:         Laptop ==[mã hoá đầu cuối, bastion chỉ chuyển tiếp]==> App Server
```

→ **Kết luận**: dùng `ProxyJump`, để `AllowAgentForwarding no` trên bastion. Chỉ dùng `-A` khi thật sự bắt buộc và với máy bạn hoàn toàn tin tưởng.

### Tình huống 3: Database access qua SSH Tunnel

Developer cần dùng GUI tool (TablePlus, DataGrip) để query database production.

```bash
# Bước 1: Tạo tunnel
ssh -fNL 15432:10.0.2.10:5432 bastion
# -f: chạy background
# -N: không execute command
# 15432: port local
# 10.0.2.10:5432: đích (tên/IP này do BASTION phân giải)

# Bước 2: Kết nối bằng GUI tool
# Host: localhost
# Port: 15432
# → Traffic: Máy local → Bastion → DB Server

# Bước 3: Khi xong, kill tunnel
pgrep -af "ssh -fNL"
kill <pid>

# Cách gọn hơn: dùng SSH config
Host db-tunnel
    HostName 10.0.2.10
    User ubuntu
    ProxyJump bastion
    LocalForward 15432 localhost:5432
    ExitOnForwardFailure yes    # báo lỗi ngay nếu port 15432 đã bị chiếm
                                # (không có dòng này, tunnel im lặng thất bại
                                #  và bạn kết nối nhầm vào DB khác đang giữ port)
```

### Tình huống 4: Audit log — ai vào lúc mấy giờ

```bash
# Trên Bastion server
# Xem log SSH login
journalctl -u ssh --since "today"
grep "Accepted publickey" /var/log/auth.log

# Xem session hiện tại
who
w

# Lịch sử login
last | head -20

# Cài thêm auditd để log chi tiết hơn
apt install auditd
# Xem command nào được chạy bởi ai
ausearch -ua deploy --start today
```

### `[Cloud]` Bastion kiểu mới — AWS Session Manager (không cần mở port SSH)

Xu hướng hiện tại là **bỏ hẳn bastion host truyền thống**: không mở port 22, không quản lý SSH key, mọi phiên đều được ghi log vào CloudTrail và phân quyền bằng IAM.

```bash
# Cài AWS CLI + Session Manager plugin
aws ssm start-session --target i-1234567890abcdef0

# Port forwarding tới service chạy TRÊN CHÍNH instance đó
aws ssm start-session \
  --target i-1234567890abcdef0 \
  --document-name AWS-StartPortForwardingSession \
  --parameters '{"portNumber":["8080"],"localPortNumber":["18080"]}'

# Port forwarding tới host KHÁC (RDS, ElastiCache...) — dùng document khác:
aws ssm start-session \
  --target i-1234567890abcdef0 \
  --document-name AWS-StartPortForwardingSessionToRemoteHost \
  --parameters '{"host":["mydb.abc123.ap-southeast-1.rds.amazonaws.com"],
                 "portNumber":["5432"],"localPortNumber":["15432"]}'
```

> Nhầm hai document này là lỗi rất hay gặp: `AWS-StartPortForwardingSession` chỉ forward tới port **trên chính instance**. Muốn chọc tới RDS — trường hợp phổ biến hơn hẳn — phải dùng bản `...ToRemoteHost` kèm tham số `host`.

---

## 6. DNS — Phân giải tên miền

**Vấn đề bạn sẽ gặp**: Đổi DNS record nhưng mãi không có hiệu lực. Service không kết nối được dù server vẫn chạy. Deploy xong bị "Could not resolve host".

> **Hình dung**: DNS như **danh bạ điện thoại toàn cầu**. Bạn nhớ tên "google.com" (dễ nhớ), DNS tra ra số điện thoại "142.250.185.46" (IP) để gọi. TTL là "hạn sử dụng của tờ danh bạ đã photo" — dù số điện thoại thay đổi, bạn vẫn gọi số cũ cho đến khi tờ danh bạ hết hạn.

### DNS Resolution — Từng bước diễn ra gì

```
Bạn gõ "api.example.com" trên browser:

Bước 0: Kiểm tra /etc/hosts
  → Đây KHÔNG phải cache mà là file override tĩnh, luôn được đọc trước
  → Có khớp → dùng luôn, không hỏi ai cả

Bước 1: Kiểm tra cache local
  → Browser cache (vài giây)
  → OS cache (systemd-resolved)
  → Nếu có → dùng ngay, không cần hỏi ai

Bước 2: Hỏi Recursive Resolver (thường là 8.8.8.8 hoặc của ISP)
  → Resolver cũng có cache
  → Nếu có → trả về ngay

Bước 3: Resolver hỏi Root Nameserver
  → "api.example.com" → TLD là .com
  → Root trả về: "Hỏi a.gtld-servers.net"

Bước 4: Resolver hỏi .com TLD Nameserver
  → Trả về: "Hỏi ns1.cloudflare.com (nameserver của example.com)"

Bước 5: Resolver hỏi Authoritative Nameserver của example.com
  → Trả về: "api.example.com = 10.0.1.100, TTL=300"

Bước 6: Resolver cache kết quả (theo TTL), trả về cho bạn

Toàn bộ: < 100ms lần đầu, ~0ms những lần sau (đã cache)
```

### Các loại record cần biết

```
A       → tên miền  →  IPv4          api.example.com → 10.0.1.100
AAAA    → tên miền  →  IPv6
CNAME   → tên miền  →  tên miền khác  www.example.com → example.com
MX      → mail server
TXT     → text tuỳ ý (xác thực domain, SPF/DKIM cho email)
NS      → nameserver quản lý zone này
```

> **Bẫy CNAME ở apex domain**: chuẩn DNS **cấm** đặt CNAME ở đỉnh zone (`example.com`, không có subdomain), vì apex bắt buộc phải có sẵn record NS và SOA. Nên khi muốn trỏ `example.com` vào một AWS ALB (thứ chỉ cho bạn hostname, không cho IP tĩnh) thì CNAME không dùng được. Giải pháp là record giả lập riêng của từng nhà cung cấp: **ALIAS** (Route 53 gọi là Alias record), **ANAME**, hoặc **CNAME flattening** (Cloudflare). Với `www.example.com` thì CNAME bình thường vẫn tốt.

### Tình huống 1: Đổi DNS record — tại sao chưa có hiệu lực?

```bash
# Kiểm tra TTL hiện tại của record
dig api.example.com +noall +answer
# api.example.com.  300  IN  A  10.0.1.100
#                   ↑
#     Hỏi qua resolver: đây là số giây CÒN LẠI trong cache
#     Hỏi thẳng authoritative: đây là TTL gốc được cấu hình

# Xem record ở authoritative nameserver (bỏ qua cache)
dig api.example.com @ns1.cloudflare.com +noall +answer

# Kiểm tra từ nhiều resolver khác nhau
dig api.example.com @8.8.8.8         # Google DNS
dig api.example.com @1.1.1.1         # Cloudflare DNS
dig api.example.com @9.9.9.9         # Quad9 DNS
```

**Quy trình đúng khi cần migrate DNS**:
```
T-24h: Giảm TTL xuống 60 giây (chờ cache cũ expire)
T-0:   Đổi IP record
T+1m:  Kiểm tra bằng dig
T+5m:  Hầu hết user đã nhận IP mới
T+24h: Tăng TTL trở lại (300-3600)

Không làm bước giảm TTL trước → có thể mất nhiều giờ để rollback nếu lỗi
```

> Lưu ý thêm: kết quả **NXDOMAIN cũng được cache** (theo TTL trong record SOA, gọi là negative caching). Tạo record mới rồi truy cập ngay mà báo không tìm thấy, thì đợi hết negative TTL chứ không phải bạn cấu hình sai.

### Tình huống 2: Ứng dụng Java không nhận IP mới sau khi đổi DNS

Đây là sự cố kinh điển và rất khó đoán nếu không biết trước: **JVM có cache DNS riêng, bỏ qua hoàn toàn TTL của record**.

```
networkaddress.cache.ttl          mặc định 30 giây
                                  (là VĨNH VIỄN nếu chạy có SecurityManager)
networkaddress.cache.negative.ttl mặc định 10 giây
```

Hệ quả: sau khi failover DNS, `dig` trên chính server đó trả về IP mới, mọi service khác đã chuyển sang IP mới, nhưng riêng app Java vẫn đang nã request vào IP cũ đã chết.

```bash
# Cách 1: đặt trong $JAVA_HOME/conf/security/java.security
networkaddress.cache.ttl=5

# Cách 2: system property khi khởi động
java -Dsun.net.inetaddr.ttl=5 -jar app.jar

# Cách 3 (tốt nhất cho app hiện đại): dùng HTTP client có sẵn cơ chế
# refresh DNS theo connection pool, và không giữ connection quá lâu
```

> Bài học tổng quát vượt ra ngoài Java: **runtime và connection pool có thể cache DNS lâu hơn TTL rất nhiều**. Sau mỗi lần đổi DNS, phải kiểm tra ở tầng ứng dụng chứ không chỉ bằng `dig`.

### Tình huống 3: Debug DNS trong container / server

```bash
# Xem server đang dùng DNS nào
cat /etc/resolv.conf
# nameserver 127.0.0.53   → systemd-resolved
# nameserver 10.0.0.2     → VPC DNS (AWS/GCP)
# Dòng này do DHCP ghi vào, không phải ai đó sửa tay — xem phần 1.
# DNS sai bất thường trên cả một subnet → nghi DHCP option set trước tiên.

# Flush DNS cache
systemd-resolve --flush-caches          # Ubuntu 20.04
resolvectl flush-caches                 # Ubuntu 22.04+

# Trace đường đi DNS đầy đủ
dig api.example.com +trace

# Kiểm tra reverse DNS (IP → domain, quan trọng cho email)
dig -x 10.0.1.100

# Kiểm tra MX record (email)
dig example.com MX

# Trong container không có dig/nslookup? Cài nhanh hoặc dùng getent
getent hosts api.example.com
```

> Trong container, `/etc/resolv.conf` **do runtime sinh ra**, không phải copy từ host. Với Kubernetes nó trỏ tới CoreDNS và có thêm `search` domain đặc thù — xem phần 10.

### Tình huống 4: /etc/hosts — Override DNS cục bộ

```bash
# /etc/hosts được check TRƯỚC khi hỏi DNS
# Dùng cho: development, testing, bypass DNS

cat /etc/hosts
# 127.0.0.1  localhost
# 10.0.1.100 api.example.com   ← override: api.example.com → IP này

# Dùng cho testing: trỏ production domain về staging server
sudo nano /etc/hosts
# Thêm: 10.0.2.100 api.example.com

# Sau khi test xong nhớ xóa, không để lại!
```

> Với `curl` có cách sạch hơn, không cần sửa file hệ thống — chỉ ảnh hưởng đúng lệnh đó:
> ```bash
> curl --resolve api.example.com:443:10.0.2.100 https://api.example.com/health
> ```
> Rất hợp để test một backend cụ thể phía sau load balancer mà vẫn giữ đúng hostname cho TLS và routing.

---

## 7. HTTP — Giao thức web

**Vấn đề bạn sẽ gặp**: API trả về 502, 503, 504 không biết do đâu. Response chậm không biết bottleneck ở bước nào. Cần debug request/response mà không có source code.

> **Hình dung**: HTTP như **hệ thống đặt món ở nhà hàng**. Client (khách) gọi món (request), server (bếp) nấu xong bưng lên (response). HTTP/1.1 = 1 bồi bàn phục vụ 1 bàn, chờ món 1 xong mới gọi món 2. HTTP/2 = bồi bàn mang nhiều món cùng lúc. HTTP/3 = bồi bàn chạy trên làn đường riêng không bị tắc.

### Cấu trúc một request/response — thứ bạn nhìn thấy trong `curl -v`

```
REQUEST                                RESPONSE
─────────────────────────────────      ─────────────────────────────────
GET /api/users?page=2 HTTP/1.1         HTTP/1.1 200 OK
Host: api.example.com          ←bắt    Content-Type: application/json
Content-Type: application/json  buộc   Content-Length: 1024
Authorization: Bearer eyJhbG...        Cache-Control: max-age=300
User-Agent: curl/8.0                   Set-Cookie: session=abc; HttpOnly
                                        ← DÒNG TRỐNG ngăn header với body
{"name": "Alice"}                      {"users": [...]}
```

Header `Host` là bắt buộc từ HTTP/1.1 — nhờ nó mà **một IP phục vụ được nhiều domain**. Đây cũng là thứ nginx dùng để chọn `server_name`, và là lý do phải có `proxy_set_header Host $host;` khi làm reverse proxy (mục 9): quên dòng đó thì backend nhận sai tên miền và trả về nhầm site.

**Các header gặp hằng ngày**:

```
Content-Type      Body là kiểu gì — application/json, text/html, multipart/form-data
                  → Gửi JSON mà quên header này là nguyên nhân số 1 của lỗi 400/415
Authorization     Bearer <token> hoặc Basic <base64>
Accept            Client muốn nhận kiểu gì
Content-Length    Độ dài body — sai giá trị này thì kết nối treo
User-Agent        Client là ai (browser, curl, SDK)
Set-Cookie        Server yêu cầu browser lưu cookie
X-Request-ID      Không chuẩn nhưng nên có: truy vết 1 request qua nhiều service
Retry-After       Đi kèm 429/503 — server bảo "đợi N giây rồi thử lại"
```

### Cache — Cache-Control và ETag

```
Server trả lần đầu:
  Cache-Control: max-age=300          ← "dùng lại trong 300 giây, đừng hỏi lại"
  ETag: "v3-abc123"                   ← "phiên bản" của nội dung này

Sau 300 giây, browser hỏi lại kèm:
  If-None-Match: "v3-abc123"

  → Nội dung chưa đổi: server trả 304 Not Modified, KHÔNG kèm body (tiết kiệm băng thông)
  → Nội dung đã đổi:   server trả 200 kèm body mới và ETag mới
```

```
Các giá trị Cache-Control cần phân biệt:
  no-store        → tuyệt đối không lưu ở đâu cả (dữ liệu nhạy cảm)
  no-cache        → ĐƯỢC lưu, nhưng phải hỏi lại server trước mỗi lần dùng
                    (tên gọi gây hiểu nhầm — nó KHÔNG có nghĩa là "cấm cache")
  max-age=3600    → dùng thoải mái trong 1 giờ
  private         → chỉ browser được cache, CDN/proxy thì không
```

### CORS — lỗi mà chỉ browser mới gặp

**Vấn đề bạn sẽ gặp**: `curl` gọi API ngon lành, Postman cũng ngon lành, nhưng mở web lên thì console đỏ lòm `blocked by CORS policy`. Backend dev bảo "API tôi chạy tốt mà", frontend dev bảo "API lỗi".

**Cả hai đều đúng.** CORS là cơ chế **do browser áp đặt**, không phải do server. `curl` không có khái niệm CORS nên không bao giờ báo lỗi này — đó chính là lý do hai bên cãi nhau.

```
Trang web ở https://app.example.com gọi API ở https://api.example.com
→ KHÁC ORIGIN (khác domain/port/scheme đều tính là khác)
→ Browser chặn lại trừ khi API cho phép rõ ràng
```

```
Request đơn giản (GET, POST form):
  Browser gửi luôn, kèm header  Origin: https://app.example.com
  Server phải đáp   Access-Control-Allow-Origin: https://app.example.com
  Thiếu header này → browser vứt response đi, JS không đọc được
  (Lưu ý: server VẪN ĐÃ XỬ LÝ request. CORS chặn ở chiều ĐỌC KẾT QUẢ,
   không chặn ở chiều gửi đi — nên đừng coi CORS là cơ chế bảo mật cho API.)

Request phức tạp (PUT/DELETE, có header Authorization, Content-Type: application/json):
  Browser gửi TRƯỚC một request OPTIONS để xin phép — gọi là PREFLIGHT
    OPTIONS /api/users
    Access-Control-Request-Method: PUT
    Access-Control-Request-Headers: authorization, content-type
  Server phải đáp:
    Access-Control-Allow-Origin: https://app.example.com
    Access-Control-Allow-Methods: GET, POST, PUT, DELETE
    Access-Control-Allow-Headers: authorization, content-type
    Access-Control-Max-Age: 86400        ← cache preflight, đỡ gọi 2 lần mỗi request
  Chỉ khi OPTIONS trả về OK, browser mới gửi request thật.
```

```bash
# Tự kiểm tra preflight bằng curl — mô phỏng đúng thứ browser làm
curl -X OPTIONS https://api.example.com/users \
  -H "Origin: https://app.example.com" \
  -H "Access-Control-Request-Method: PUT" \
  -i
# Xem response có đủ các header Access-Control-Allow-* không
```

> **Ba cái bẫy hay gặp**: (1) API cần cookie/credential thì `Access-Control-Allow-Origin: *` **không hợp lệ** — phải ghi origin cụ thể và thêm `Access-Control-Allow-Credentials: true`. (2) Nginx đứng trước app dễ nuốt mất request OPTIONS hoặc làm rơi header khi trả lỗi 4xx/5xx. (3) Thấy lỗi CORS trong khi thực chất API trả 500 — browser che mất lỗi thật, hãy mở tab Network xem response gốc.

### HTTP/1.1, HTTP/2, HTTP/3 — khác nhau thật sự ở đâu

```
HTTP/1.1  Mỗi connection xử lý MỘT request tại một thời điểm
          → Request nặng chặn hết các request sau (head-of-line blocking)
          → Browser lách bằng cách mở 6 connection song song cho mỗi domain
          → Mỗi connection tốn một lần bắt tay TCP + TLS

HTTP/2    Nhiều request chạy song song TRÊN CÙNG một connection (multiplexing)
          → Chỉ cần 1 lần bắt tay, header được nén (HPACK)
          → Thực tế luôn đi kèm TLS
          → VẪN CÒN head-of-line blocking ở TẦNG TCP: mất 1 gói là
            toàn bộ các luồng trên connection đó phải chờ gửi lại

HTTP/3    Chạy trên QUIC, mà QUIC chạy trên UDP thay vì TCP
          → Mất gói chỉ ảnh hưởng đúng luồng đó, các luồng khác chạy tiếp
          → Bắt tay nhanh hơn (gộp cả TLS vào), hỗ trợ 0-RTT khi kết nối lại
          → Đổi mạng (wifi → 4G) không đứt kết nối
          → Vì là UDP nên một số firewall doanh nghiệp chặn mất
```

```bash
# Kiểm tra server đang dùng version nào
curl -sI --http2 https://example.com | head -1     # HTTP/2 200
curl -sI --http3 https://example.com | head -1     # HTTP/3 200 (curl phải build kèm HTTP/3)
```

> Với hạ tầng thông thường: **bật HTTP/2 ở lớp ngoài cùng** (CDN, ALB, nginx) là đủ, phần giao tiếp nội bộ giữa proxy và app cứ để HTTP/1.1 kèm keep-alive. HTTP/2 giúp nhiều nhất cho trang web nhiều tài nguyên nhỏ, gần như không giúp gì cho API nội bộ ít request lớn.

### Tình huống 1: Debug HTTP request bằng curl

```bash
# Xem tất cả — headers, body, timing
curl -v https://api.example.com/users

# Đo timing chi tiết (rất hữu ích khi tìm bottleneck)
curl -w "
    DNS Lookup:    %{time_namelookup}s
    TCP Connect:   %{time_connect}s
    TLS Handshake: %{time_appconnect}s
    First Byte:    %{time_starttransfer}s
    Total:         %{time_total}s
    Response Code: %{http_code}
" -o /dev/null -s https://api.example.com/users

# Output ví dụ:
#   DNS Lookup:    0.003s   ← DNS resolve
#   TCP Connect:   0.023s   ← Network latency
#   TLS Handshake: 0.087s   ← TLS overhead
#   First Byte:    1.234s   ← Server processing time ← vấn đề ở đây nếu cao
#   Total:         1.267s

# Các mốc này là CỘNG DỒN, không phải thời lượng từng bước.
# Muốn biết TLS thật sự tốn bao lâu: time_appconnect - time_connect

# Gửi POST request
curl -X POST https://api.example.com/users \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer <token>" \
  -d '{"name": "Alice", "email": "alice@example.com"}' \
  -v

# Test nhiều lần, lấy average
for i in {1..10}; do
  curl -s -w "%{time_total}\n" -o /dev/null https://api.example.com/health
done | awk '{sum+=$1} END {print "avg:", sum/NR "s"}'
```

### Tình huống 2: Đọc HTTP status code — chẩn đoán nhanh

```
2xx — Thành công
  200 OK             → bình thường
  201 Created        → tạo resource thành công (response của POST)
  204 No Content     → thành công nhưng không có body (DELETE)

3xx — Redirect
  301 Moved Permanently → SEO redirect, browser cache rất lâu (cẩn thận khi dùng)
  302 Found             → redirect tạm thời
  304 Not Modified      → "dùng cache đi, không có gì mới"

4xx — Lỗi từ phía Client
  400 Bad Request    → input sai format
  401 Unauthorized   → chưa đăng nhập / token hết hạn
  403 Forbidden      → đã đăng nhập nhưng không có quyền
  404 Not Found      → resource không tồn tại
  409 Conflict       → duplicate (tạo user với email đã tồn tại)
  422 Unprocessable  → validate fail (email sai format)
  429 Too Many Req   → bị rate limit (đọc header Retry-After)

5xx — Lỗi từ phía Server
  500 Internal Error → bug trong server, xem log ngay
  502 Bad Gateway    → proxy KHÔNG lấy được response hợp lệ từ upstream
  503 Unavailable    → không có backend nào phục vụ được / rate limit / maintenance
  504 Gateway Timeout → upstream nhận request nhưng không response kịp timeout
```

**Phân biệt 502 vs 503 vs 504 — và cẩn thận vì mỗi LB khác nhau**:

```
Với NGINX:
  502 = nginx không lấy được response hợp lệ từ upstream. Bao gồm:
        - connect() failed (Connection refused) → app CHƯA START
        - upstream reset connection            → app crash giữa chừng
        - upstream sent invalid header         → app trả về rác
        - no live upstreams                    → tất cả backend đã bị mark down
  503 = KHÔNG phải do app chết. Thường là:
        - module limit_req / limit_conn chặn (rate limit)
        - chính app trả về 503
        - bạn cấu hình return 503 khi maintenance
  504 = kết nối được, gửi request được, nhưng app không trả lời
        trong proxy_read_timeout → slow query, external API treo, deadlock

Với AWS ALB:
  502 = target trả về response không hợp lệ / đóng connection đột ngột
  503 = KHÔNG CÓ TARGET NÀO HEALTHY  ← khác nginx ở đúng chỗ này
  504 = target không trả lời trong thời hạn
```

> Nhớ một câu cho gọn: **"app chưa start" thì nginx trả 502, còn ALB trả 503.** Đây là chỗ dễ chẩn đoán nhầm nhất khi chuyển giữa hai môi trường.

### Tình huống 3: Chuẩn bị log nginx TRƯỚC khi có sự cố

Log mặc định của nginx (`combined`) **không có thông tin về upstream**. Khi sự cố xảy ra mà chưa cấu hình, bạn sẽ không có dữ liệu để điều tra. Làm việc này ngay từ đầu:

```nginx
# /etc/nginx/nginx.conf — trong block http { }
log_format upstream_log '$remote_addr - $remote_user [$time_local] '
                        '"$request" $status $body_bytes_sent '
                        'rt=$request_time '            # tổng thời gian nginx xử lý
                        'uct=$upstream_connect_time '  # thời gian kết nối tới app
                        'urt=$upstream_response_time ' # thời gian app xử lý
                        'us=$upstream_status '         # status code app trả về
                        'ua=$upstream_addr';           # backend nào đã phục vụ

access_log /var/log/nginx/access.log upstream_log;
```

```
Cách đọc:
  rt cao + urt cao        → app chậm, điều tra phía app
  rt cao + urt thấp       → nginx hoặc network chậm, không phải app
  us=502, ua có địa chỉ   → đã chọn được backend nhưng backend hỏng
  us=-                    → không kết nối được backend nào
```

### Tình huống 4: Điều tra 504 Gateway Timeout

```bash
# Bước 1: Xem nginx log (đã cấu hình log_format ở trên)
tail -f /var/log/nginx/access.log
# "GET /api/orders" 504 rt=60.001 urt=60.000 ua=10.0.1.10:8080
#                            ↑ chạm đúng proxy_read_timeout → app treo, không phải nginx

# Bước 2: Xem app log tại thời điểm đó
journalctl -u myapp --since "5 minutes ago"

# Bước 3: Xem database có query nào đang chạy lâu
# PostgreSQL:
psql -c "SELECT pid, now() - query_start AS duration, query
         FROM pg_stat_activity
         WHERE state = 'active'
         ORDER BY duration DESC;"

# MySQL:
mysql -e "SHOW PROCESSLIST;"

# Bước 4: Kiểm tra app có bị stuck không
# Java — cách nên dùng, in ra stdout của lệnh, không đụng tới process:
jcmd <pid> Thread.print
jstack <pid>
# (kill -3 <pid> cũng in thread dump nhưng đẩy vào log của JVM, khó lấy hơn)

# Go:
curl http://localhost:6060/debug/pprof/goroutine?debug=2
# kill -SIGABRT <pid> cũng in goroutine dump NHƯNG làm crash luôn process
# → chỉ dùng khi chấp nhận mất service để lấy bằng chứng
```

### Timeout xếp tầng — nguyên tắc phải thuộc

Mỗi request đi qua nhiều tầng, **mỗi tầng có timeout riêng**. Đặt sai thứ tự là nguồn gốc của những sự cố khó hiểu nhất:

```
Client (30s)  >  LB/nginx (25s)  >  App (20s)  >  Database (15s)

Quy tắc: tầng NGOÀI phải có timeout LỚN HƠN tầng trong.
```

Vì sao quan trọng:

```
Đặt đúng:  DB timeout trước (15s) → app bắt được lỗi → trả 500 kèm message rõ ràng
                                  → log ghi đúng nguyên nhân → debug 5 phút xong

Đặt sai:   LB timeout trước (app 60s, LB 25s)
           → LB ngắt ở giây 25, trả 504 cho client
           → app VẪN CHẠY TIẾP tới giây 60, không biết client đã bỏ đi
           → log app ghi "thành công", log LB ghi 504
           → hai bên mâu thuẫn, mất hàng giờ mới lần ra
           → tệ hơn: nếu client retry, app đang gánh cả request cũ lẫn mới
```

> Khi thêm retry vào hệ thống, nhớ nhân lên: client retry 3 lần × timeout 30s = 90 giây tổng, và tải lên backend gấp 3 đúng lúc backend đang yếu. Retry phải đi kèm **exponential backoff** và chỉ áp dụng cho request **idempotent**.

---

## 8. TLS/SSL — Bảo mật kết nối

**Vấn đề bạn sẽ gặp**: HTTPS bị lỗi "certificate expired", "SSL handshake failed", "certificate is not trusted". Cần hiểu để debug và không bị outage vì cert hết hạn.

> **Hình dung**: TLS giống **nói chuyện qua ống truyền âm thanh được mã hoá**. Trước hết cần xác minh đang nói đúng người — Certificate là CMND do cơ quan có thẩm quyền (CA) cấp. Sau khi verify, 2 bên thoả thuận "mật mã" mà không cần truyền qua mạng (chỉ truyền đủ thông tin để cả 2 tự tính ra mật mã giống nhau).

### TLS Handshake — Diễn ra gì trong 100ms đầu

```
1. Client Hello:
   "Tôi support TLS 1.3, cipher: AES-256-GCM"
   + SNI: "tôi muốn nói chuyện với api.example.com"
   + Key share (TLS 1.3 gửi luôn từ bước này để tiết kiệm 1 vòng)

2. Server Hello + Certificate:
   "Dùng TLS 1.3 + AES-256-GCM.
    Đây là certificate của tôi (ký bởi Let's Encrypt)"

3. Client kiểm tra certificate:
   - Còn hạn không? (notBefore < now < notAfter)
   - Hostname khớp không? (CN hoặc SAN)
   - Chain hợp lệ không? (ký bởi CA tin tưởng)

4. Cả hai tính ra shared secret (ECDHE) mà không cần truyền qua mạng

5. Finished: xác nhận, bắt đầu encrypt data

TLS 1.3 hoàn tất trong 1 vòng (1-RTT); TLS 1.2 cần 2 vòng.
Đây là lý do nên bật TLS 1.3 — nhanh hơn thấy rõ, không chỉ an toàn hơn.
```

### SNI — vì sao luôn phải có `-servername`

Một server có thể phục vụ hàng trăm domain trên **cùng một IP**. Nhưng certificate phải được chọn **trước khi** dữ liệu HTTP được giải mã — lúc đó server chưa đọc được header `Host`. SNI giải quyết: client khai báo hostname ngay trong Client Hello, ở dạng chưa mã hoá.

```bash
# THIẾU -servername → server không biết bạn hỏi domain nào
# → trả về certificate MẶC ĐỊNH (thường của domain khác)
# → bạn chẩn đoán sai hoàn toàn: "cert sai domain!" trong khi cert vẫn đúng
openssl s_client -connect api.example.com:443              # ✗ thiếu

openssl s_client -connect api.example.com:443 \
  -servername api.example.com                              # ✓ đúng
```

> `curl` tự gửi SNI dựa trên URL nên không gặp vấn đề này. Chỉ `openssl s_client` mới cần khai báo tay — và đây đúng là nguyên nhân của rất nhiều chẩn đoán nhầm.

### Tình huống 1: Debug SSL certificate

```bash
# Kiểm tra certificate của domain
openssl s_client -connect api.example.com:443 -servername api.example.com

# Xem nhanh thông tin cert
echo | openssl s_client -servername api.example.com \
  -connect api.example.com:443 2>/dev/null \
  | openssl x509 -noout -text | grep -E "Subject:|Issuer:|Not Before:|Not After:|DNS:"

# Output quan trọng:
# Not After: Apr 21 00:00:00 2026 GMT  ← hết hạn khi nào
# Subject: CN = api.example.com         ← cert cấp cho domain nào
# DNS: api.example.com, *.example.com   ← SAN (Subject Alternative Names)

# Kiểm tra bằng curl
curl -v https://api.example.com 2>&1 | grep -E "SSL|TLS|expire|issuer"

# Script check expiry tất cả domains
for domain in api.example.com www.example.com; do
  expiry=$(echo | openssl s_client -servername $domain -connect $domain:443 2>/dev/null \
    | openssl x509 -noout -enddate | cut -d= -f2)
  echo "$domain expires: $expiry"
done
```

> **Chỉ browser mới nhìn CN, và cũng đã ngừng từ lâu.** Trình duyệt hiện đại và phần lớn thư viện chỉ xác thực theo **SAN**. Cert có CN đúng nhưng thiếu SAN tương ứng vẫn bị từ chối.

### Tình huống 2: Các lỗi SSL hay gặp và cách fix

**Lỗi: "certificate has expired"**
```bash
# Kiểm tra ngày hết hạn
echo | openssl s_client -connect api.example.com:443 2>/dev/null \
  | openssl x509 -noout -dates

# Let's Encrypt: tự động renew
certbot renew --dry-run   # test trước
certbot renew             # renew thật

# Kiểm tra certbot timer có chạy không
systemctl status certbot.timer
```

> Cert hết hạn gần như luôn là **lỗi quy trình, không phải lỗi kỹ thuật**: auto-renew đã hỏng từ nhiều tuần trước mà không ai biết. Hãy đặt **alert ở ngày còn lại 21 ngày**, đo từ bên ngoài (giám sát chính endpoint public), đừng chỉ tin `certbot.timer` đang enabled.

**Lỗi: "hostname mismatch"**
```bash
# Cert cấp cho www.example.com nhưng bạn đang dùng api.example.com
# Kiểm tra SAN
openssl x509 -noout -text -in cert.pem | grep -A1 "Subject Alternative Name"
# DNS:www.example.com  ← không có api.example.com → lỗi

# Fix: cấp cert mới bao gồm tất cả subdomains
certbot certonly -d example.com -d www.example.com -d api.example.com
```

> Wildcard `*.example.com` chỉ khớp **một cấp**: `api.example.com` khớp, còn `v2.api.example.com` thì không.

**Lỗi: "incomplete certificate chain"**
```bash
# Server chỉ gửi leaf cert, thiếu intermediate cert
# Browser tự fetch intermediate (thường OK)
# Nhưng curl, Java, Go, API client thường KHÔNG → lỗi

# Triệu chứng đặc trưng: mở browser thì xanh lè bình thường,
# nhưng service gọi nhau lại báo cert không tin cậy.

# Kiểm tra chain
openssl s_client -connect api.example.com:443 -servername api.example.com -showcerts

# Fix nginx: chỉ định fullchain
ssl_certificate /etc/letsencrypt/live/example.com/fullchain.pem;  # ← fullchain, không phải cert.pem
ssl_certificate_key /etc/letsencrypt/live/example.com/privkey.pem;
```

### Tình huống 3: Setup Let's Encrypt với Nginx

```bash
# Bước 1: Cài certbot
apt install certbot python3-certbot-nginx

# Bước 2: Lấy cert (certbot tự sửa nginx config)
certbot --nginx -d example.com -d www.example.com

# Bước 3: Kiểm tra auto-renew
certbot renew --dry-run

# Bước 4: Kiểm tra timer
systemctl list-timers | grep certbot
# certbot.timer → chạy 2 lần/ngày để check expiry
```

**Nginx config nên dùng sau khi có cert**:
```nginx
server {
    listen 443 ssl;
    http2 on;                      # nginx >= 1.25 dùng directive riêng
                                   # (cú pháp cũ "listen 443 ssl http2" đã deprecated)
    server_name example.com;

    ssl_certificate     /etc/letsencrypt/live/example.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/example.com/privkey.pem;

    # Chỉ TLS 1.2 và 1.3
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_prefer_server_ciphers off;    # với TLS 1.3, để client chọn là tốt nhất

    # Tái dùng session → giảm handshake cho client quay lại
    ssl_session_cache shared:SSL:10m;
    ssl_session_timeout 1d;
    ssl_session_tickets off;

    # HSTS: buộc browser chỉ dùng HTTPS, chặn tấn công hạ cấp
    # CẨN THẬN: bật rồi thì browser TỪ CHỐI vào bằng HTTP trong suốt max-age,
    # kể cả khi TLS của bạn hỏng. Test kỹ trước, bắt đầu bằng max-age nhỏ.
    add_header Strict-Transport-Security "max-age=31536000" always;
}

server {
    listen 80;
    server_name example.com;
    return 301 https://$host$request_uri;
}
```

---

## 9. Load Balancer — Phân tải và Health Check

**Vấn đề bạn sẽ gặp**: App chạy 1 server, deploy mới thì phải downtime. Scale không được vì 1 server không đủ. Cần HA (High Availability).

> **Hình dung**: Load balancer như **lễ tân bệnh viện đông bệnh nhân**. Thay vì tất cả xô vào 1 bác sĩ, lễ tân phân luồng vào các phòng. L4 LB = lễ tân nhìn số phòng (port) để phân. L7 LB = lễ tân đọc tờ khai bệnh (HTTP headers, URL path) để phân đúng chuyên khoa.

### Nginx làm Load Balancer — từng bước

**Bước 1** — Cấu hình upstream (backend servers):
```nginx
# /etc/nginx/sites-available/myapp

upstream backend {
    # Round robin (mặc định): lần lượt 1-2-3-1-2-3
    # max_fails=3     : 3 lần fail liên tiếp → mark down
    # fail_timeout=30s: giữ mark down 30 giây, rồi thử lại
    server 10.0.1.10:8080 max_fails=3 fail_timeout=30s;
    server 10.0.1.11:8080 max_fails=3 fail_timeout=30s;
    server 10.0.1.12:8080 max_fails=3 fail_timeout=30s;

    # Giữ connection tới backend để tái dùng (xem phần 2 — TIME_WAIT)
    keepalive 32;              # số idle connection giữ lại cho MỖI worker
    keepalive_timeout 60s;
}

server {
    listen 80;
    server_name api.example.com;

    location / {
        proxy_pass http://backend;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;

        # BẮT BUỘC để keepalive ở trên có tác dụng
        proxy_http_version 1.1;
        proxy_set_header Connection "";

        # Timeouts — nhớ nguyên tắc xếp tầng ở phần 7
        proxy_connect_timeout 5s;
        proxy_read_timeout 25s;
    }
}
```

> **Ba dòng dễ quên nhất, và hậu quả**:
> Thiếu `keepalive 32;`, hoặc thiếu `proxy_http_version 1.1;`, hoặc thiếu `proxy_set_header Connection "";` — thì nginx mở **connection mới cho từng request** tới backend. Đây chính xác là kịch bản TIME_WAIT ở phần 2, chỉ khác là nạn nhân bây giờ là server nginx của bạn. Cả ba phải có mặt cùng nhau.

> **NHƯNG — chính ba dòng đó làm chết WebSocket.** WebSocket cần giữ nguyên header `Upgrade` và cần `Connection: upgrade`, trong khi cấu hình keep-alive ở trên lại xoá trắng `Connection`. Hai nhu cầu xung đột trực tiếp, nên phải tách thành hai `location` riêng:
> ```nginx
> location /ws {
>     proxy_pass http://backend;
>     proxy_http_version 1.1;
>     proxy_set_header Upgrade    $http_upgrade;
>     proxy_set_header Connection "upgrade";     # KHÔNG phải "" như location thường
>     proxy_read_timeout 3600s;   # WS im lặng hàng giờ là bình thường,
> }                               # để 25s thì cứ vài phút lại rớt kết nối
> ```
> Triệu chứng khi làm sai: WebSocket bắt tay xong rồi rớt ngay, hoặc chạy được vài phút rồi đứt đều đặn.

**Bước 2** — Chọn algorithm phù hợp (chọn **một** trong các cách sau):
```nginx
# Cách 1 — Least connections: tốt hơn round-robin khi thời gian xử lý
#          mỗi request chênh lệch nhiều
upstream backend {
    least_conn;
    server 10.0.1.10:8080;
    server 10.0.1.11:8080;
}
```
```nginx
# Cách 2 — IP Hash: cùng client IP luôn vào cùng server (sticky session)
upstream backend {
    ip_hash;
    server 10.0.1.10:8080;
    server 10.0.1.11:8080;
}
```

> Trong cùng một file, **không được có hai block `upstream` trùng tên** — nginx sẽ báo lỗi khi load. Hai ví dụ trên là hai phương án thay thế nhau.
>
> Về `ip_hash`: nó chỉ là giải pháp tình thế. Sau NAT thì hàng nghìn user chung một IP nên tải phân bổ lệch, và thêm/bớt server làm xáo trộn ánh xạ. Hướng đúng là làm app **stateless**, đẩy session ra Redis — đây cũng là điều kiện bắt buộc trước khi lên Kubernetes.

### X-Forwarded-For — lấy lại IP thật của client

Khi có LB ở giữa, app nhìn thấy IP của **LB**, không phải của client. Mọi thứ dựa trên IP đều sai theo: log truy vết, rate limit, chặn theo địa lý, audit.

```
Client (203.0.113.50) → Nginx (10.0.0.5) → App
App thấy $remote_addr = 10.0.0.5     ← IP của nginx, vô dụng
IP thật nằm trong header X-Forwarded-For do nginx thêm vào
```

```nginx
# Nếu nginx của bạn đứng SAU một LB khác (ALB, Cloudflare),
# khai báo để nginx tự thay $remote_addr bằng IP client thật:
set_real_ip_from 10.0.0.0/16;      # dải IP của LB phía trước — TIN CẬY dải này
real_ip_header X-Forwarded-For;
real_ip_recursive on;
```

> **Cảnh báo bảo mật**: `X-Forwarded-For` chỉ là một header HTTP thông thường — **client hoàn toàn có thể tự bịa ra**. Nếu app tin XFF một cách vô điều kiện, kẻ tấn công vượt qua rate limit và IP blocklist chỉ bằng một dòng header.
>
> Nguyên tắc: chỉ tin XFF khi request **đến từ dải IP proxy bạn kiểm soát** (đó chính là việc `set_real_ip_from` làm), và luôn lấy giá trị **do proxy của bạn ghi vào**, không phải giá trị đầu chuỗi do client gửi lên.

> **Với L4 LB (TCP mode)** không có header HTTP nào để ghi vào. Giải pháp là **PROXY protocol**: LB chèn một dòng metadata trước dữ liệu TCP. Phải bật ở **cả hai phía** (`proxy_protocol` trong `listen` của nginx) — bật một bên thôi thì bên kia coi dòng metadata đó là rác và connection hỏng ngay.

### Rate limiting — chặn lạm dụng ngay tại LB

Chặn ở LB tốt hơn chặn trong app: request bị loại **trước khi** tốn tài nguyên của backend.

```nginx
# Khai báo "vùng đếm" — trong block http { }
# $binary_remote_addr: đếm theo IP client (dạng nhị phân cho gọn bộ nhớ)
# zone=api:10m       : vùng nhớ 10MB, đủ cho khoảng 160.000 IP
# rate=10r/s         : cho phép 10 request mỗi giây trên mỗi IP
limit_req_zone $binary_remote_addr zone=api:10m rate=10r/s;

server {
    location /api/ {
        limit_req zone=api burst=20 nodelay;
        limit_req_status 429;      # mặc định nginx trả 503, nhưng 429 mới đúng nghĩa
        proxy_pass http://backend;
    }
}
```

```
Ý nghĩa của burst và nodelay:
  Không có burst      → vượt 10r/s là loại ngay, rất khắc nghiệt với traffic tự nhiên
  burst=20            → cho phép dồn tối đa 20 request, xử lý dần theo nhịp 10r/s
                        (request phải XẾP HÀNG chờ → client thấy chậm)
  burst=20 nodelay    → cho 20 request vượt mức chạy NGAY, không bắt chờ,
                        rồi mới siết lại → đây là lựa chọn hợp lý nhất cho API
```

> **Nhớ đặt `set_real_ip_from` trước** (xem mục ngay trên). Nếu không, nginx đếm theo IP của LB phía trước — toàn bộ người dùng bị gom vào một "IP" duy nhất, và bạn vừa tự chặn hết khách của mình.

> Đi kèm 429 nên trả header `Retry-After: 30` để client biết đường chờ. Client tử tế sẽ tuân theo thay vì retry dồn dập làm mọi thứ tệ hơn.

### Health Check — Liveness vs Readiness

Đây là khái niệm quan trọng nhất của phần này, và là nền tảng trực tiếp cho Kubernetes.

```
READINESS — "tôi có sẵn sàng NHẬN traffic không?"
  Fail → LB rút khỏi pool, NGỪNG gửi request tới
       → process VẪN CHẠY, có cơ hội tự hồi phục
  Nên kiểm tra: kết nối được DB? cache? đã warm-up xong? đang draining?

LIVENESS  — "tôi còn SỐNG không, hay đã treo hẳn?"
  Fail → RESTART process (Kubernetes giết pod)
  Nên kiểm tra: DUY NHẤT việc process còn phản hồi được
                KHÔNG kiểm tra dependency bên ngoài
```

> **Vì sao tách hai cái là sống còn**: giả sử bạn để liveness kiểm tra cả kết nối database. Database chậm 30 giây → **toàn bộ pod** trượt liveness → Kubernetes giết sạch → khởi động lại → cùng lúc mở connection mới đè lên database đang yếu → chết sâu hơn → vòng lặp crash không thoát ra được.
>
> Nếu đó là **readiness**, hệ thống chỉ đơn giản ngừng nhận traffic, đợi database hồi phục, rồi tự quay lại. Một sự cố nhỏ thay vì một outage toàn phần.

```
Endpoint nên có:
  GET /health/live   → chỉ trả 200, không kiểm tra gì bên ngoài
  GET /health/ready  → kiểm tra DB, cache, trạng thái draining

Không nên:
- Chạy query nặng (health check gọi rất thường xuyên)
- Kiểm tra external service không quan trọng
- Dùng chung một endpoint cho cả hai mục đích
```

### Tình huống: Zero-downtime deploy

```bash
# Có 3 server: A, B, C. Deploy lần lượt từng server (rolling deploy).

# Bước 1: Remove server A khỏi load balancer
# upstream backend {
#     server 10.0.1.10:8080 down;   ← thêm "down"
#     server 10.0.1.11:8080;
#     server 10.0.1.12:8080;
# }
nginx -t && nginx -s reload     # LUÔN validate trước khi reload

# Bước 2: Chờ request đang xử lý trên A xong (connection draining)
ss -tn state established '( dport = :8080 )' | wc -l
# Đợi về 0 hoặc hết thời gian chờ tối đa (thường 30s)

# Bước 3: Deploy lên A
ssh A "systemctl stop myapp && deploy.sh && systemctl start myapp"

# Bước 4: Health check A — đợi READY, không chỉ đợi process chạy
until curl -sf http://10.0.1.10:8080/health/ready; do sleep 2; done

# Bước 5: Add A trở lại (bỏ "down", nginx -t && nginx -s reload)

# Bước 6: Chỉ khi A đã khoẻ mới lặp lại cho B, rồi C
```

> Để bước 2 thật sự không mất request, **app phải xử lý SIGTERM đúng cách**: nhận SIGTERM → lập tức trả readiness fail → xử lý nốt request đang chạy → mới thoát. App thoát ngay khi nhận SIGTERM sẽ làm rơi mọi request đang dở, và đây cũng chính là cách Kubernetes chấm dứt pod.

**Ba chiến lược deploy — tên gọi cần biết**:
```
Rolling      → thay từng phần như trên. Rẻ, nhưng có lúc chạy song song 2 version
               → API phải tương thích ngược
Blue-Green   → dựng full môi trường mới, gạt toàn bộ traffic sang một lần
               → rollback tức thì, nhưng tốn gấp đôi tài nguyên
Canary       → cho 5% traffic sang version mới, quan sát, rồi tăng dần
               → an toàn nhất, cần hệ thống đo lường tốt
```

---

## 10. Container và Kubernetes — Bước chuyển sang DevOps

**Vấn đề bạn sẽ gặp**: Mọi thứ ở trên bạn đã nắm trên server thật. Nhưng khi lên container và Kubernetes, cùng những lệnh đó lại cho kết quả khác, và bạn không biết mình đang đứng ở đâu trong mạng nữa.

> **Hình dung**: Phần này không có kiến thức mới về mạng. Nó chỉ **đổi tên và tự động hoá** những thứ bạn đã học: bridge network vẫn là subnet, Service vẫn là load balancer, Ingress vẫn là nginx, NetworkPolicy vẫn là firewall.

### Docker networking — ba điều phải biết

```
1. Mỗi container có network namespace RIÊNG
   → "localhost" TRONG container là chính container đó, KHÔNG phải host
   → Đây là nguyên nhân số một của "connection refused" khi mới dùng Docker

2. Mặc định container nằm trên bridge network (thường là 172.17.0.0/16)
   → Container cùng bridge do bạn tạo gọi nhau ĐƯỢC bằng TÊN container
   → Bridge mặc định của Docker thì KHÔNG có DNS theo tên

3. Publish port là DNAT
   docker run -p 8080:80
                 ↑    ↑
            host:8080 → container:80
   Không publish thì từ ngoài host không vào được, dù app trong container vẫn chạy
```

```bash
# App trong container muốn gọi service chạy trên HOST:
# ✗ localhost:5432        → tìm trong chính container, không thấy
# ✓ host.docker.internal:5432   (Docker Desktop Mac/Windows)
# ✓ IP của docker0 bridge, thường 172.17.0.1  (Linux)

# Lệnh debug
docker network ls
docker network inspect bridge
docker exec -it <container> ss -tlnp     # app trong container bind ở đâu?
docker port <container>                  # port nào đang được publish?
```

> Nhắc lại phần 1: app trong container mà bind `127.0.0.1` thì **publish port cũng vô ích** — traffic từ ngoài vào không tới được. Trong container gần như luôn phải bind `0.0.0.0`.

### Kubernetes networking — bản đồ khái niệm

```
Mỗi Pod có IP riêng, các Pod gọi thẳng nhau được không cần NAT.
NHƯNG Pod IP THAY ĐỔI mỗi lần pod được tạo lại → đừng bao giờ hard-code.

Service = tên ổn định + load balancer đứng trước một nhóm pod
  ClusterIP     → chỉ gọi được từ trong cluster (mặc định)
  NodePort      → mở một port trên MỌI node (30000-32767)
  LoadBalancer  → xin LB thật từ cloud (ALB/NLB) — mỗi service một LB, tốn tiền
  Ingress       → MỘT LB dùng chung, định tuyến theo hostname/path
                  → chính là nginx ở phần 9, được quản lý bằng khai báo YAML
```

**DNS trong cluster** — CoreDNS, tuân theo quy tắc đặt tên cố định:

```
<service>.<namespace>.svc.cluster.local

Trong cùng namespace:     http://payment-api:8080
Khác namespace:           http://payment-api.billing:8080
Tên đầy đủ:               http://payment-api.billing.svc.cluster.local:8080
```

```bash
# Debug DNS trong cluster
kubectl run tmp --rm -it --image=nicolaka/netshoot -- bash
# Trong shell đó:
nslookup payment-api.billing
curl -v http://payment-api.billing:8080/health

# Xem Service đã tìm thấy pod nào chưa — LỆNH QUAN TRỌNG NHẤT
kubectl get endpoints payment-api
# ENDPOINTS <none>  → Service không khớp pod nào!
#                     99% là do label selector sai, hoặc pod chưa READY
```

> `kubectl get endpoints` trả về `<none>` là triệu chứng cần thuộc lòng. Service trong Kubernetes gom pod bằng **label selector**; selector sai một ký tự thì Service vẫn tồn tại, vẫn có ClusterIP, vẫn resolve DNS được — nhưng không có backend nào phía sau. Triệu chứng bên ngoài giống hệt "app chết".

### Bảng ánh xạ — thứ đã học ↔ thứ tương ứng trong K8s

```
Server truyền thống              Kubernetes
─────────────────────────────────────────────────────────────
IP tĩnh của server           →   Service ClusterIP (Pod IP thì đổi liên tục)
/etc/hosts, DNS record       →   CoreDNS + tên Service
nginx upstream               →   Service + Endpoints
nginx reverse proxy          →   Ingress Controller
ufw / Security Group         →   NetworkPolicy
health check của LB          →   readinessProbe
"app còn sống không"         →   livenessProbe
rolling deploy thủ công      →   Deployment (rolling update sẵn có)
SSH vào server xem log       →   kubectl logs / kubectl exec
```

> Điểm mấu chốt cần nhớ khi chuyển sang DevOps: **các khái niệm mạng không đổi, chỉ có cách khai báo là đổi** — từ gõ lệnh trên từng máy sang mô tả trạng thái mong muốn bằng YAML. Ai nắm chắc phần 1-9 sẽ thấy Kubernetes chỉ là lớp tự động hoá; ai bỏ qua sẽ mãi debug bằng cách đoán.

---

## 11. Công cụ debug network

### Quy trình debug 5 bước khi network có vấn đề

Luôn đi **từ tầng thấp lên tầng cao**. Tìm được bước đầu tiên fail là khoanh vùng xong vấn đề.
Đây chính là bảng "tầng nào hỏng → lệnh nào" ở [mục 0](#0-mô-hình-phân-tầng--bản-đồ-của-mọi-thứ), viết lại thành quy trình.

```
Bước 1: Tầng 3 (IP) — Host có reachable không?
  ping <host>
  (ICMP có thể bị chặn dù TCP vẫn thông → ping fail chưa kết luận được gì)

Bước 2: Tầng 4 (TCP) — Port có mở không?
  nc -zv <host> <port>
  → refused = có host, không có app     (xem phần 2)
  → timeout = firewall                  (xem phần 3)

Bước 3: Tầng 7 (App) — Service có respond không?
  curl -v http://<host>:<port>/health

Bước 4: DNS — Tên miền có resolve đúng không?
  dig <hostname>
  (Nếu bước 1-3 dùng IP thì OK mà dùng tên thì fail → chắc chắn DNS)

Bước 5: Route — Packet đi qua đâu?
  traceroute <host>
  mtr <host>
```

### Các lệnh hay dùng nhất

```bash
# === ss — xem connections ===
ss -tlnp                    # TCP listening ports + process
ss -tnp                     # TCP established connections
ss -s                       # tổng quan (số connection theo state)
ss -tnp dst 10.0.1.10       # connections tới IP cụ thể
ss -tn state time-wait | wc -l    # đếm TIME_WAIT (xem phần 2)

# === Mạng có THẬT SỰ tệ không? — bằng chứng thay vì cảm giác ===
ss -ti                      # chi tiết từng connection: rtt, cwnd, retrans
# rtt:12.5/3.2  → độ trễ trung bình 12.5ms, dao động 3.2ms
# retrans:0/15  → đang gửi lại 0, tổng cộng đã phải gửi lại 15 gói

nstat -az | grep -i retrans        # tổng số segment phải gửi lại
netstat -s | grep -i retrans       # cách cũ, cùng thông tin
# Tỷ lệ retransmit > 1% tổng số gói gửi đi = mạng có vấn đề THẬT
# Dưới 0.1% = mạng bình thường, đi tìm nguyên nhân ở chỗ khác

ip -s link show eth0        # đếm lỗi ở tầng 2
# RX: errors dropped / TX: errors dropped
# Các số này > 0 và tăng dần → lỗi phần cứng, driver, hoặc quá tải interface

# === tcpdump — capture packet ===
# LUÔN dùng -nn: không resolve IP và port thành tên
# (nếu không, tcpdump tự gọi DNS và làm nhiễu chính cái bạn đang bắt)
tcpdump -nn -i eth0 port 80                 # capture HTTP
tcpdump -nn -i eth0 host 10.0.1.10          # capture theo IP
tcpdump -nn -i any -c 100 port 8080         # -c 100: dừng sau 100 gói
tcpdump -nn -i eth0 -w /tmp/capture.pcap    # save để mở bằng Wireshark

# Chỉ bắt gói RST — ai đang reset connection của bạn? (xem phần 2)
tcpdump -nn -i any 'tcp[tcpflags] & tcp-rst != 0'

# Chỉ bắt SYN — xem client có thật sự gửi request tới không
tcpdump -nn -i any 'tcp[tcpflags] & tcp-syn != 0 and port 8080'

# === netcat — Swiss Army Knife ===
nc -zv 10.0.1.10 5432       # test port 5432 có mở không
nc -l 8888                  # listen trên port 8888 (debug)
nc 10.0.1.10 8888           # connect tới server vừa listen

# === mtr — traceroute realtime ===
mtr -n api.example.com
# Xem: Loss%, Avg latency từng hop
# Hop nào bắt đầu có loss VÀ giữ nguyên tới cuối → network issue thật ở đó
# Loss chỉ ở 1 hop giữa rồi hết → router đó hạ ưu tiên ICMP, KHÔNG phải lỗi

# === nmap — scan port ===
nmap -p 80,443,8080 10.0.1.10        # scan port cụ thể
nmap -p 1-1000 10.0.1.10             # scan range
# Chỉ scan hạ tầng của chính bạn — trên cloud việc này có thể kích hoạt cảnh báo bảo mật

# === iftop — bandwidth realtime ===
iftop -i eth0 -n     # bandwidth theo connection, -n: không resolve hostname
```

### Tình huống tổng hợp: "Microservice A không gọi được Service B"

```bash
# Đang ở trên server A
# Target: service B tại 10.0.2.10:8080

# Bước 1: Ping
ping -c 3 10.0.2.10
# OK → có thể reach L3

# Bước 2: Test port
nc -zv 10.0.2.10 8080
# Connection refused → service B chưa start hoặc bind sai
# Connection timed out → firewall block

# Bước 3: Nếu TIMEOUT, kiểm tra firewall (xem phần 3)
# Trên server B:
iptables -L -n -v | grep 8080     # cột pkts có tăng không?
ufw status | grep 8080
# Trên cloud: kiểm tra cả Security Group VÀ Network ACL

# Bước 4: Nếu REFUSED, kiểm tra service B
ssh B "ss -tlnp | grep 8080"
# Không có dòng nào → service chưa start
ssh B "systemctl status service-b"

# Bước 5: Service đã chạy mà vẫn refused?
ssh B "ss -tlnp | grep 8080"
# Local Address: 127.0.0.1:8080 → chỉ bind localhost, không nhận external!
# Fix: đổi bind address thành 0.0.0.0 trong config service B

# Bước 6: Port thông nhưng app vẫn báo lỗi?
curl -v http://10.0.2.10:8080/health
# Kết nối được nhưng trả 502/503/504 → vấn đề ở tầng app (xem phần 7)
# Treo rồi timeout → app nhận request nhưng không xử lý xong (thread pool cạn?)
```

---

## 12. Lab — Tự tay dựng và phá

> Đọc mà không gõ thì hôm sau quên sạch. Phần này để **tự tạo ra lỗi** rồi quan sát —
> khi đã tự tay làm ra "connection refused" và biến nó thành "timeout",
> bạn sẽ không bao giờ nhầm hai lỗi đó nữa.

### Chuẩn bị — 2 máy ảo

```
VirtualBox / VMware, 2 VM Ubuntu Server 22.04, mỗi máy 2 card mạng:
  Adapter 1: NAT          → để tải package từ internet
  Adapter 2: Host-only    → để 2 VM nói chuyện với nhau

Đặt tên cho dễ nhớ:
  VM-A (client)  10.0.2.10      ← chỗ bạn gõ lệnh test
  VM-B (server)  10.0.2.20      ← chỗ chạy dịch vụ

Cài sẵn:  sudo apt install -y net-tools tcpdump nginx curl dnsutils netcat-openbsd
```

> Không có sẵn 2 VM? Lab 2, 4, 5 chạy được trên **một máy duy nhất** (dùng `localhost`). Lab 1, 3, 6 thì cần đủ 2 máy mới thấy rõ hiện tượng.

---

### Lab 1 — Địa chỉ, định tuyến, và tầng 2

**Mục tiêu**: nhìn thấy tận mắt quyết định định tuyến ở mục 0 và mục 1.

```bash
# Trên VM-A
ip -br addr                      # IP của mình là gì, trên interface nào
ip route                         # có mấy đường đi, default trỏ đâu

# Kernel sẽ đi đường nào? So sánh 2 lệnh này:
ip route get 10.0.2.20           # cùng subnet
ip route get 8.8.8.8             # ra internet

ping -c 3 10.0.2.20              # gọi VM-B
ip neigh show                    # sau khi ping, bảng ARP đã có MAC của B
```

**Quan sát được gì**:
- `ip route get 10.0.2.20` **không có** chữ `via` → gửi thẳng, không qua gateway.
- `ip route get 8.8.8.8` **có** `via <gateway>` → phải nhờ gateway chuyển tiếp.
- Trước khi ping thì `ip neigh` chưa có VM-B; sau khi ping thì xuất hiện dòng `REACHABLE` kèm MAC. Đó chính là ARP đã chạy.

**Tự phá**: `sudo ip route del default` rồi `ping 8.8.8.8` → nhận **"Network is unreachable"**. Đây là lỗi thiếu route, khác hẳn timeout. Khôi phục: `sudo ip route add default via <gateway>` hoặc `sudo netplan apply`.

---

### Lab 2 — Tự tạo ra "Connection refused"

**Mục tiêu**: hiểu bind address là gì, vì sao nó gây ra nhiều sự cố nhất.

```bash
# Trên VM-B — chạy web server chỉ bind localhost
python3 -m http.server 8080 --bind 127.0.0.1

# Trên VM-B, mở terminal thứ 2:
ss -tlnp | grep 8080             # thấy 127.0.0.1:8080
curl -s -o /dev/null -w "%{http_code}\n" http://127.0.0.1:8080   # 200 — tự gọi mình OK

# Trên VM-A:
curl http://10.0.2.20:8080       # ← Connection refused
```

Giờ đổi cách bind:

```bash
# Trên VM-B — Ctrl+C rồi chạy lại với 0.0.0.0
python3 -m http.server 8080 --bind 0.0.0.0
ss -tlnp | grep 8080             # giờ là 0.0.0.0:8080

# Trên VM-A:
curl http://10.0.2.20:8080       # ← chạy được
```

**Quan sát được gì**: app **không hề thay đổi**, port **không hề thay đổi**, `ss` vẫn báo đang listen — chỉ mỗi địa chỉ bind khác nhau mà từ chỗ hỏng thành chạy. Đây đúng là tình huống làm nhiều người mất hàng giờ.

**Câu hỏi tự kiểm tra**: lỗi trả về **ngay lập tức** hay phải chờ? Vì sao? *(Đáp án ở mục 2 — server chủ động gửi RST.)*

---

### Lab 3 — Biến "refused" thành "timeout" (quan trọng nhất)

**Mục tiêu**: tự tay chứng minh quy tắc *REJECT → refused, DROP → timeout* ở mục 2 và 3.

```bash
# Trên VM-B — LUÔN mở SSH TRƯỚC, nếu không sẽ tự khoá mình
sudo ufw allow 22/tcp
sudo ufw --force enable
sudo ufw status verbose

# Giữ python3 -m http.server 8080 --bind 0.0.0.0 đang chạy
```

```bash
# Trên VM-A — đo thời gian, đây mới là điều cần thấy
time nc -zv 10.0.2.20 8080
```

Bây giờ thử lần lượt hai kiểu chặn trên VM-B:

```bash
# ── Kiểu 1: REJECT — chặn nhưng có trả lời ──
sudo ufw reject 8080/tcp
```
```bash
# Trên VM-A:
time nc -zv 10.0.2.20 8080
# → "Connection refused", real ~0.00s     ← trả lời NGAY
```

```bash
# ── Kiểu 2: DROP — chặn và im lặng ──
# Trên VM-B:
sudo ufw delete reject 8080/tcp
sudo ufw deny 8080/tcp            # trong ufw, "deny" chính là DROP
```
```bash
# Trên VM-A:
time nc -zv 10.0.2.20 8080
# → treo rất lâu rồi mới báo timeout, real ~2 phút
```

**Quan sát được gì**: **cùng một firewall, cùng một port, cùng một app đang chạy** — chỉ khác kiểu chặn mà thông báo lỗi hoàn toàn khác nhau. Từ giờ khi thấy timeout, phản xạ đầu tiên phải là *nghi firewall*, không phải nghi app.

**Dọn dẹp**: `sudo ufw delete deny 8080/tcp`

---

### Lab 4 — Nhìn thấy gói tin thật

**Mục tiêu**: biến 3-way handshake và RST từ hình vẽ thành thứ nhìn được.

```bash
# Trên VM-B — bắt gói, để chạy nền
sudo tcpdump -nn -i any port 8080
```

```bash
# Trên VM-A — kết nối bình thường (app đang chạy)
curl http://10.0.2.20:8080
```

Trên màn hình tcpdump sẽ hiện đúng thứ tự đã học ở mục 2:

```
10.0.2.10.51234 > 10.0.2.20.8080: Flags [S]      ← SYN
10.0.2.20.8080 > 10.0.2.10.51234: Flags [S.]     ← SYN-ACK
10.0.2.10.51234 > 10.0.2.20.8080: Flags [.]      ← ACK   ← xong 3 bước
10.0.2.10.51234 > 10.0.2.20.8080: Flags [P.]     ← dữ liệu HTTP mới bắt đầu
```

Giờ tắt app trên VM-B (Ctrl+C) rồi gọi lại từ VM-A:

```
10.0.2.10.51234 > 10.0.2.20.8080: Flags [S]      ← SYN
10.0.2.20.8080 > 10.0.2.10.51234: Flags [R.]     ← RST! Đây chính là "refused"
```

**Quan sát được gì**: "Connection refused" **không phải** một thông báo lỗi do phần mềm bịa ra — nó là **một gói tin RST có thật** trên đường truyền. Còn khi firewall DROP (làm lại Lab 3 trong lúc tcpdump đang chạy), bạn sẽ thấy **chỉ có SYN gửi đi lặp đi lặp lại, không có gì đáp lại** — đó là hình ảnh trực quan của timeout.

---

### Lab 5 — DNS và thứ tự phân giải

```bash
# Trên VM-A
dig example.com +noall +answer        # xem record và TTL
dig example.com +trace | tail -20     # đi từ root nameserver xuống

# /etc/hosts được đọc TRƯỚC DNS — tự chứng minh:
echo "10.0.2.20 myapp.local" | sudo tee -a /etc/hosts
curl http://myapp.local:8080          # trỏ về VM-B, không cần DNS server nào
getent hosts myapp.local              # xem hệ thống phân giải ra gì

# Cách sạch hơn, không sửa file hệ thống:
curl --resolve myapp.local:8080:10.0.2.20 http://myapp.local:8080

# Dọn: xoá dòng vừa thêm trong /etc/hosts
```

**Quan sát được gì**: `dig` **không đọc `/etc/hosts`** (nó hỏi thẳng DNS server), nhưng `curl` và `getent` thì có. Đây là lý do kinh điển của tình huống *"`dig` bảo IP này mà app lại đi vào IP khác"*.

---

### Lab 6 — Load Balancer và health check

**Mục tiêu**: dựng LB thật, rồi giết backend để xem `max_fails` hoạt động.

```bash
# Trên VM-B — chạy 2 backend giả, mỗi cái một port
mkdir -p /tmp/b1 /tmp/b2
echo "BACKEND-1" > /tmp/b1/index.html
echo "BACKEND-2" > /tmp/b2/index.html
(cd /tmp/b1 && python3 -m http.server 9001 --bind 0.0.0.0) &
(cd /tmp/b2 && python3 -m http.server 9002 --bind 0.0.0.0) &
```

```bash
# Trên VM-A — nginx làm load balancer
sudo tee /etc/nginx/sites-available/lab > /dev/null <<'EOF'
upstream lab_backend {
    server 10.0.2.20:9001 max_fails=2 fail_timeout=10s;
    server 10.0.2.20:9002 max_fails=2 fail_timeout=10s;
    keepalive 16;
}
server {
    listen 8000;
    location / {
        proxy_pass http://lab_backend;
        proxy_http_version 1.1;
        proxy_set_header Connection "";
        proxy_set_header Host $host;
        proxy_next_upstream error timeout http_502 http_503;
    }
}
EOF
sudo ln -sf /etc/nginx/sites-available/lab /etc/nginx/sites-enabled/lab
sudo nginx -t && sudo systemctl reload nginx     # LUÔN nginx -t trước

# Gọi 6 lần, xem phân tải
for i in $(seq 6); do curl -s http://localhost:8000/; done
# BACKEND-1 / BACKEND-2 / BACKEND-1 / ... ← round robin
```

Giờ giết một backend:

```bash
# Trên VM-B — tắt backend 1
kill %1        # hoặc: pkill -f "http.server 9001"
```
```bash
# Trên VM-A — gọi lại
for i in $(seq 6); do curl -s http://localhost:8000/; done
# Vài request đầu có thể chậm/lỗi, sau đó chỉ còn BACKEND-2
```

**Quan sát được gì**: nginx **tự phát hiện** backend chết sau `max_fails` lần lỗi và ngừng gửi request tới đó trong `fail_timeout`. Bật backend 1 lên lại, đợi qua 10 giây → traffic tự quay về. Đây chính là cơ chế phía sau zero-downtime deploy ở mục 9, và cũng là ý tưởng của readinessProbe trong Kubernetes.

**Tự phá**: xoá dòng `proxy_set_header Connection "";` rồi reload, chạy `ss -tn state time-wait | wc -l` trên VM-A trong lúc bắn nhiều request — số TIME_WAIT tăng vọt. Thêm lại → gần như bằng 0. Đây là bài học ở mục 2 hiện ra bằng con số.

---

### Lab 7 — TLS và các lỗi certificate

```bash
# Trên VM-B — tự ký một cert cho tên "myapp.local"
sudo openssl req -x509 -newkey rsa:2048 -nodes -days 365 \
  -keyout /tmp/key.pem -out /tmp/cert.pem \
  -subj "/CN=myapp.local" -addext "subjectAltName=DNS:myapp.local"

sudo tee /etc/nginx/sites-available/tls-lab > /dev/null <<'EOF'
server {
    listen 8443 ssl;
    server_name myapp.local;
    ssl_certificate     /tmp/cert.pem;
    ssl_certificate_key /tmp/key.pem;
    ssl_protocols TLSv1.2 TLSv1.3;
    location / { return 200 "TLS OK\n"; }
}
EOF
sudo ln -sf /etc/nginx/sites-available/tls-lab /etc/nginx/sites-enabled/tls-lab
sudo nginx -t && sudo systemctl reload nginx
```

```bash
# Trên VM-A — lần lượt tạo ra 3 lỗi kinh điển ở mục 8:

# 1. Cert không do CA tin cậy ký (vì mình tự ký)
curl https://10.0.2.20:8443/
# → "self-signed certificate"
curl -k https://10.0.2.20:8443/          # -k: bỏ qua kiểm tra, chỉ dùng khi test

# 2. Hostname mismatch — cert cấp cho myapp.local, ta gọi bằng IP
curl -k -v https://10.0.2.20:8443/ 2>&1 | grep -i "subject\|CN\|SAN"
curl --resolve myapp.local:8443:10.0.2.20 --cacert /tmp/cert.pem \
  https://myapp.local:8443/                # → khớp tên, chạy được

# 3. Xem cert bằng openssl — CÓ và KHÔNG có -servername
openssl s_client -connect 10.0.2.20:8443 -servername myapp.local </dev/null 2>/dev/null \
  | openssl x509 -noout -subject -dates -ext subjectAltName
```

**Quan sát được gì**: cùng một cert, cùng một server — gọi bằng IP thì lỗi, gọi bằng đúng tên trong SAN thì chạy. Đó chính là "hostname mismatch" ở mục 8, và là lý do phải luôn kèm `-servername`.

---

### Lab 8 — MTU blackhole (nâng cao)

**Mục tiêu**: tái hiện tình huống "gói nhỏ đi lọt, gói lớn mất tích" ở mục 2.

```bash
# Trên VM-A — tìm MTU thật của đường đi
ping -M do -s 1472 -c 2 10.0.2.20     # 1472+28 = 1500, thường OK
ip link show                          # xem MTU hiện tại

# Hạ MTU của VM-B xuống, nhưng CHẶN ICMP báo lỗi → tạo blackhole
# Trên VM-B:
sudo ip link set dev eth1 mtu 1400     # đổi tên interface cho đúng máy bạn
sudo iptables -A OUTPUT -p icmp --icmp-type fragmentation-needed -j DROP
```

```bash
# Trên VM-A:
ping -c 2 10.0.2.20                              # gói nhỏ: vẫn OK
ping -M do -s 1472 -c 2 10.0.2.20                # gói lớn: im lặng, không báo gì
curl -s -o /dev/null http://10.0.2.20:8080       # request nhỏ: OK
curl -s -o /dev/null http://10.0.2.20:8080/bigfile   # tải file lớn: treo
```

**Quan sát được gì**: đây đúng là kiểu sự cố khiến người ta đi đọc code ứng dụng suốt buổi. Ping chạy, port mở, app sống — nhưng dữ liệu lớn thì biến mất không dấu vết.

**Dọn dẹp**: `sudo iptables -D OUTPUT -p icmp --icmp-type fragmentation-needed -j DROP` và `sudo ip link set dev eth1 mtu 1500`.

---

### Sau khi làm hết lab

Bạn đã tự tay tạo ra **mọi lỗi mạng phổ biến nhất** thay vì chỉ đọc về chúng:
refused, timeout, RST, hostname mismatch, backend chết, MTU blackhole.
Lần sau gặp chúng trên production, bạn sẽ nhận ra ngay — vì đã từng tự làm ra chúng.

---

## Checklist hoàn thành Phase 0.2

**Mô hình phân tầng** *(nền tảng — nắm cái này trước tiên)*
- [ ] Kể được 4 tầng và địa chỉ đặc trưng của mỗi tầng (MAC / IP / port / hostname)
- [ ] Nhìn một triệu chứng lỗi, chỉ ra được nó thuộc tầng nào và dùng lệnh gì để kiểm tra
- [ ] Giải thích được vì sao phải debug từ tầng thấp lên tầng cao
- [ ] Phân biệt L4 LB vs L7 LB, và vì sao L4 LB không ghi được `X-Forwarded-For`
- [ ] Giải thích được ARP làm gì, và vì sao gói đi ra internet lại hỏi MAC của gateway
- [ ] Phân biệt TCP / UDP / ICMP, biết DNS chạy trên UDP port 53

**IP và CIDR**
- [ ] Đọc được `10.0.1.0/24` gồm bao nhiêu địa chỉ, và `0.0.0.0/0` nghĩa là gì
- [ ] Kể được 3 dải private IP và giải thích vì sao cần NAT
- [ ] Giải thích được khác biệt giữa bind `127.0.0.1` và `0.0.0.0`
- [ ] Đọc được `ip route`, giải thích longest prefix match và default route
- [ ] Nói được điều gì làm cho một subnet là public hay private (gợi ý: chỉ một dòng route)
- [ ] Phân biệt "Network is unreachable" và "No route to host"

**DHCP**
- [ ] Kể được 4 bước DORA và những thứ DHCP cấp ngoài IP (gateway, DNS, search domain)
- [ ] Biết subnet `/24` trên AWS dùng được 251 IP chứ không phải 254, và 5 IP kia đi đâu
- [ ] Phân biệt được private IP (giữ nguyên) vs public IP tự động (đổi sau stop/start)
- [ ] Dùng `ip addr` xác định được IP đang dùng là do DHCP cấp hay đặt tĩnh

**TCP**
- [ ] Phân biệt được 4 lỗi: refused / timed out / connection reset / broken pipe
- [ ] Từ "refused hay timeout" suy ra được đang gặp vấn đề app hay firewall
- [ ] Giải thích được TIME_WAIT, ai là người vào TIME_WAIT, và vì sao keep-alive mới là cách fix gốc
- [ ] Nhận ra triệu chứng lỗi MTU ("nhỏ chạy, lớn treo") và dùng `ping -M do -s` để xác nhận

**Firewall**
- [ ] Giải thích được khác biệt DROP vs REJECT qua triệu chứng phía client
- [ ] Hiểu vì sao stateful firewall chỉ cần mở chiều vào
- [ ] Phân biệt Security Group (stateful) vs Network ACL (stateless)
- [ ] Bật được ufw mà không tự khoá mình ra ngoài

**SSH**
- [ ] Tạo SSH key pair, copy lên server, disable password login
- [ ] Luôn chạy `sshd -t` trước khi reload, hiểu vì sao nó quan trọng hơn reload/restart
- [ ] Viết được `~/.ssh/config` cho 3+ server
- [ ] Setup SSH tunnel để access database qua bastion

**Bastion Host**
- [ ] Giải thích được tại sao cần bastion host
- [ ] Setup được `ProxyJump` để SSH qua bastion bằng 1 lệnh
- [ ] Giải thích được vì sao ProxyJump an toàn hơn agent forwarding

**DNS**
- [ ] Debug được "tại sao đổi DNS mà chưa có hiệu lực"
- [ ] Biết quy trình đúng khi cần migrate DNS (giảm TTL trước)
- [ ] Biết vì sao app Java vẫn gọi IP cũ dù `dig` đã trả về IP mới

**HTTP & TLS**
- [ ] Dùng `curl -w` để tìm bottleneck (DNS, TCP, TLS, hay server processing)
- [ ] Nói được "app chưa start" thì nginx trả code nào, ALB trả code nào
- [ ] Cấu hình `log_format` có `upstream_response_time` trước khi cần tới nó
- [ ] Sắp xếp đúng thứ tự timeout client > LB > app > DB và giải thích hậu quả nếu sai
- [ ] Debug được lỗi SSL (expired, hostname mismatch, incomplete chain) và biết vì sao phải có `-servername`
- [ ] Giải thích được vì sao `curl` không bao giờ báo lỗi CORS còn browser thì có
- [ ] Biết khi nào browser gửi preflight OPTIONS và server phải trả những header gì
- [ ] Nói được HTTP/2 giải quyết gì so với HTTP/1.1, và vì sao HTTP/3 phải bỏ TCP

**Load Balancer**
- [ ] Cấu hình nginx upstream có keepalive đầy đủ 3 dòng
- [ ] Biết vì sao ba dòng đó lại làm chết WebSocket, và cách tách location riêng
- [ ] Cấu hình `limit_req` với `burst`/`nodelay`, hiểu vì sao phải có `set_real_ip_from` trước
- [ ] Lấy được IP client thật qua XFF và giải thích vì sao không được tin nó vô điều kiện
- [ ] Phân biệt rõ liveness vs readiness và hậu quả khi nhầm lẫn
- [ ] Thực hiện được zero-downtime deploy

**Container & Kubernetes**
- [ ] Giải thích được vì sao `localhost` trong container không phải host
- [ ] Ánh xạ được các khái niệm đã học sang Service / Ingress / NetworkPolicy / probe
- [ ] Dùng `kubectl get endpoints` để phát hiện Service không khớp pod nào

**Công cụ**
- [ ] Thực hiện được quy trình 5 bước debug network issue
- [ ] Dùng `tcpdump -nn` bắt được gói RST và SYN để xác định thủ phạm
- [ ] Dùng `ss -ti` và `nstat` đưa ra bằng chứng mạng có lỗi thật, thay vì phỏng đoán

**Lab — phần này mới là thứ khiến kiến thức dính lại**
- [ ] Lab 1: nhìn ra khác biệt giữa `ip route get` cùng subnet và khác subnet
- [ ] Lab 2: tự tạo ra "Connection refused" chỉ bằng cách đổi bind address
- [ ] Lab 3: tự tay biến "refused" thành "timeout" bằng REJECT vs DROP
- [ ] Lab 4: nhìn thấy SYN / SYN-ACK / ACK và gói RST thật trên tcpdump
- [ ] Lab 5: chứng minh `dig` không đọc `/etc/hosts` còn `curl` thì có
- [ ] Lab 6: dựng nginx LB, giết backend, xem `max_fails` tự loại nó ra
- [ ] Lab 7: tự tạo cả 3 lỗi certificate kinh điển
- [ ] Lab 8 *(nâng cao)*: tái hiện MTU blackhole
