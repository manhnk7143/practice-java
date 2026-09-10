# Bài 18 — Quy trình debug và bộ công cụ

> **Bộ tài liệu**: [Networking document](./README.md) · **Thời lượng**: ~90 phút
> **Bài trước**: [Bài 17 — Ráp lại: 15 bước](./17-rap-lai-15-buoc.md) · **Bài tiếp**: — (bài cuối)
>
> **Đây là bài tra cứu.** Không cần thuộc — chỉ cần biết trong này có gì và quay lại khi cần.

---

## Câu hỏi mở đầu

3 giờ sáng. Alert nổ: *"Service không gọi được."*

Bạn có 17 bài kiến thức trong đầu và một terminal trống.

**Gõ lệnh gì đầu tiên?**

Bài này biến toàn bộ những gì đã học thành **một quy trình gõ được**, để bạn không phải nghĩ lúc đang hoảng.

---

## Học xong bài này bạn sẽ

- Thực hiện được quy trình 5 bước, đi từ tầng thấp lên tầng cao
- Đưa ra **bằng chứng** mạng có lỗi thật, thay vì nói "mạng có vẻ chậm"
- Bắt được đúng gói tin cần bắt bằng `tcpdump`

---

## 1. Bảng tra: lỗi này → hỏng ở tầng nào → đọc bài nào

Bảng đáng in ra dán bàn. Đây là [bảng tra ở Bài 00](./00-cau-hoi-mo-dau-va-ban-do.md#6-bảng-tra-hỏng-ở-tầng-nào--đọc-bài-nào) mở rộng thành từng thông báo lỗi cụ thể.

| Thông báo lỗi | Chết ở tầng | Nguyên nhân thường gặp | Bài |
|---|---|---|---|
| `Name or service not known` | **DNS** | Sai tên miền, DNS server chết, thiếu record | 04 |
| `Could not resolve host` | **DNS** | `/etc/resolv.conf` sai, DHCP phát sai DNS | 04, 02 |
| `Network is unreachable` | **Routing** | Thiếu default route | 03 |
| `No route to host` | **Tầng 2/3** | Gateway chết, ARP không giải được | 02, 03 |
| `Connection refused` | **TCP** | App chưa chạy, bind `127.0.0.1`, firewall REJECT | 05, 06 |
| `Connection timed out` | **Firewall** | DROP, security group, NACL | 09 |
| `Connection reset by peer` | **App/LB** | App crash, OOM-kill, LB cắt idle, backlog tràn | 06, 14 |
| `Broken pipe` | **App/LB** | Cùng nguyên nhân với reset, ở thời điểm sau | 06 |
| `Cannot assign requested address` | **TCP** | Hết ephemeral port vì TIME_WAIT | 14 |
| `Too many open files` | **OS** | Hết file descriptor | 14 |
| Gói nhỏ chạy, gói lớn treo | **MTU** | PMTUD blackhole | 14 |
| Mất gói rải rác, tăng theo tải | **conntrack** | Bảng conntrack đầy | 09 |
| Log server 200, client timeout | **NACL / timeout** | NACL stateless, timeout xếp tầng sai | 09, 15 |
| `SSL certificate problem` | **TLS** | Hết hạn, self-signed, sai SAN, thiếu chain | 08 |
| `502 Bad Gateway` | **HTTP** | Backend chết hoặc trả rác (nginx) | 15 |
| `503 Service Unavailable` | **HTTP** | Rate limit, hoặc không target nào healthy (ALB) | 12, 15 |
| `504 Gateway Timeout` | **HTTP** | Backend quá chậm | 15 |
| `429 Too Many Requests` | **HTTP** | Bị rate limit | 12 |
| `blocked by CORS policy` | **Browser** | Thiếu header `Access-Control-Allow-*` | 07 |
| `ENDPOINTS <none>` (K8s) | **K8s** | Label selector sai, pod chưa READY | 16 |

---

## 2. Quy trình debug 5 bước

Luôn đi **từ tầng thấp lên tầng cao**. Tìm được bước đầu tiên fail là khoanh vùng xong vấn đề.

```
Bước 1: Tầng 3 (IP) — Host có reachable không?
  ping <host>
  (ICMP có thể bị chặn dù TCP vẫn thông → ping fail chưa kết luận được gì)

Bước 2: Tầng 4 (TCP) — Port có mở không?
  nc -zv <host> <port>
  → refused = có host, không có app     (xem Bài 06)
  → timeout = firewall                  (xem Bài 09)

Bước 3: Tầng 7 (App) — Service có respond không?
  curl -v http://<host>:<port>/health

Bước 4: DNS — Tên miền có resolve đúng không?
  dig <hostname>
  (Nếu bước 1-3 dùng IP thì OK mà dùng tên thì fail → chắc chắn DNS)

Bước 5: Route — Packet đi qua đâu?
  traceroute <host>
  mtr <host>
```

> **Nguyên tắc vàng**: đừng ngồi sửa cấu hình nginx trong khi vấn đề thật là DNS. Tầng dưới hỏng thì tầng trên chắc chắn hỏng theo — tìm **tầng thấp nhất đang hỏng**, đó chính là thủ phạm.

---

## 3. Các lệnh hay dùng nhất

```bash
# === ss — xem connections ===
ss -tlnp                    # TCP listening ports + process
ss -tnp                     # TCP established connections
ss -s                       # tổng quan (số connection theo state)
ss -tnp dst 10.0.1.10       # connections tới IP cụ thể
ss -tn state time-wait | wc -l    # đếm TIME_WAIT (xem Bài 14)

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

# Chỉ bắt gói RST — ai đang reset connection của bạn? (xem Bài 06)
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

### Bảng công cụ — dùng khi nào

| Công cụ | Dùng khi | Lệnh mẫu | Bài |
|---|---|---|---|
| `ip addr` | Xem IP của mình | `ip -br addr` | 01 |
| `ip route` | Xem/kiểm tra đường đi | `ip route get 8.8.8.8` | 03 |
| `ip neigh` | Bảng ARP | `ip neigh` | 02 |
| `ping` | Máy đích còn sống không | `ping -c4 google.com` | 06 |
| `traceroute` / `mtr` | Đường đi tắc ở đâu | `mtr -n google.com` | 03 |
| `dig` | Mọi thứ về DNS | `dig +trace google.com` | 04 |
| `ss` | Port nào mở, ai giữ | `sudo ss -tulpn` | 05 |
| `lsof` | Tiến trình nào giữ port | `sudo lsof -i :8080` | 05 |
| `nc` | Test port, tạo server tạm | `nc -zv host 443` | 05, 06 |
| `curl` | Test HTTP/HTTPS chi tiết | `curl -v -w ...` | 07, 15 |
| `tcpdump` | Nhìn gói tin thật | `sudo tcpdump -nn -i any port 80` | 06, 08 |
| `openssl s_client` | Kiểm tra certificate | `openssl s_client -connect x:443 -servername x` | 08 |
| `iptables -L -n -v` | Rule nào đang khớp | cột `pkts` | 09 |
| `conntrack -S` | Bảng conntrack đầy chưa | `nstat -az \| grep conntrack` | 09 |
| `nstat` | Bằng chứng lỗi tầng TCP | `nstat -az \| grep -i retrans` | 14, 18 |
| `ipcalc` | Tính subnet | `ipcalc 10.0.0.5/16` | 01, 13 |

**Cài một lần cho đủ bộ**:

```bash
sudo apt install -y iproute2 dnsutils netcat-openbsd curl \
     tcpdump mtr-tiny traceroute ipcalc net-tools lsof openssl conntrack
```

---

## 4. Tình huống tổng hợp: "Microservice A không gọi được Service B"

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

# Bước 3: Nếu TIMEOUT, kiểm tra firewall (xem Bài 09)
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
# Kết nối được nhưng trả 502/503/504 → vấn đề ở tầng app (xem Bài 15)
# Treo rồi timeout → app nhận request nhưng không xử lý xong (thread pool cạn?)
```

---

## 5. Nói "mạng chậm" cho có bằng chứng

Câu *"hình như mạng có vấn đề"* không giúp được ai. Ba lệnh dưới đây biến cảm giác thành số liệu:

```bash
# 1. Tỷ lệ gửi lại gói — thước đo trực tiếp nhất
nstat -az | grep -iE "RetransSegs|OutSegs"
# Tính tỷ lệ: RetransSegs / OutSegs
#   > 1%   = mạng có vấn đề THẬT
#   < 0.1% = mạng bình thường, đi tìm chỗ khác

# 2. Độ trễ và biến thiên của từng kết nối đang chạy
ss -ti | grep -A1 ESTAB | head -20
# rtt:12.5/3.2 → trung bình 12.5ms, dao động 3.2ms
# Dao động lớn hơn trung bình = đường truyền không ổn định

# 3. Lỗi ở tầng 2 — cáp, driver, interface quá tải
ip -s link show
# RX errors / TX errors / dropped > 0 và TĂNG DẦN = lỗi phần cứng
```

**💡 Đây là thứ phân biệt người mới với người có kinh nghiệm.** Người mới nói *"mạng chậm"*; người có kinh nghiệm nói *"retransmit 3.2%, rtt dao động 40ms, hop thứ 4 mất 8% gói"* — và câu sau thì hành động được.

---

## Tự kiểm tra

> Tự trả lời **trước** khi mở đáp án. Cuối mỗi đáp án có ghi mục để bạn quay lại đọc nếu chưa chắc.

**1.** Tra nhanh: mỗi lỗi sau chết ở tầng nào? `Name or service not known` · `No route to host` · `Cannot assign requested address` · `Too many open files`

<details>
<summary>Đáp án</summary>

| Lỗi | Tầng | Nguyên nhân | Bài |
|---|---|---|---|
| `Name or service not known` | **DNS** | Sai tên, DNS server chết, thiếu record | 04 |
| `No route to host` | **Tầng 2/3** | Gateway chết, ARP không giải được | 02, 03 |
| `Cannot assign requested address` | **TCP** | Hết ephemeral port vì TIME_WAIT | 14 |
| `Too many open files` | **OS** | Hết file descriptor | 14 |

Hai lỗi cuối đặc biệt đánh lừa: chúng nghe như lỗi tài nguyên máy, nhưng gốc rễ là **thiếu keep-alive**. *(Mục 1)*
</details>

**2.** Ba triệu chứng sau chỉ về đâu? "Gói nhỏ chạy, gói lớn treo" · "Mất gói rải rác, tăng theo tải" · "Log server 200, client timeout"

<details>
<summary>Đáp án</summary>

| Triệu chứng | Nguyên nhân | Bài |
|---|---|---|
| Gói nhỏ chạy, gói lớn treo | **MTU / PMTUD blackhole** | 14 |
| Mất gói rải rác, tăng theo tải | **Bảng conntrack đầy** | 09 |
| Log server 200, client timeout | **NACL stateless**, hoặc **timeout xếp tầng sai** | 09, 15 |

Cả ba đều là loại sự cố **vô hình với công cụ debug thông thường** — ping chạy, port mở, log sạch. Biết chúng tồn tại là nửa phần thắng. *(Mục 1)*
</details>

**3.** Viết quy trình debug 5 bước. Vì sao thứ tự đó không được đảo?

<details>
<summary>Đáp án</summary>

```
Bước 1: ping <host>              → tầng 3, host có reachable không
Bước 2: nc -zv <host> <port>     → tầng 4, port có mở không
Bước 3: curl -v http://<host>:<port>/health   → tầng 7, service có respond
Bước 4: dig <hostname>           → DNS
Bước 5: traceroute / mtr <host>  → đường đi tắc ở đâu
```

**Không đảo được** vì mỗi tầng **dựa hoàn toàn vào tầng dưới**. Tầng 3 gãy thì tầng 7 chắc chắn gãy theo — sửa nginx trong khi routing hỏng là mất thời gian vô ích.

Tìm **tầng thấp nhất đang hỏng** — đó chính là thủ phạm. *(Mục 2)*
</details>

**4.** Bước 2 cho ra `refused` và `timeout` — mỗi kết quả dẫn bạn đi đâu?

<details>
<summary>Đáp án</summary>

```
refused → có host, KHÔNG có app
          → nghi: app chưa chạy, hoặc bind 127.0.0.1   (Bài 05, 06)
          → kiểm tra: ss -tlnp | grep <port> TRÊN CHÍNH SERVER

timeout → gói bị nuốt im lặng
          → nghi: firewall DROP, security group, NACL  (Bài 09)
          → kiểm tra: iptables -L -n -v cột pkts
```

Đây là **nhánh rẽ quan trọng nhất** của cả quy trình — nó chia đôi không gian tìm kiếm ngay từ bước hai. *(Mục 2)*
</details>

**5.** `ping` fail nhưng `curl` tới cổng 443 lại chạy. Máy đích có vấn đề không?

<details>
<summary>Đáp án</summary>

**Không.** Máy hoàn toàn khoẻ mạnh.

Rất nhiều nơi chặn sạch ICMP vì tưởng làm vậy là an toàn. Ping dùng ICMP, còn dịch vụ thật dùng TCP — hai đường hoàn toàn khác nhau.

**`ping` fail không kết luận được gì.** Nó chỉ hữu ích khi *thành công* (chứng minh tầng 2 và 3 đều thông). Khi thất bại, bỏ qua và đi thẳng sang bước 2. *(Mục 2)*
</details>

**6.** Vì sao **luôn** phải dùng `-nn` với `tcpdump`?

<details>
<summary>Đáp án</summary>

Vì không có nó, tcpdump **tự gọi DNS** để resolve IP và port thành tên — và những truy vấn DNS đó **làm nhiễu chính cái bạn đang bắt**.

Tệ hơn: nếu bạn đang debug **chính vấn đề DNS**, tcpdump sẽ tự tạo ra thêm traffic khiến output không đọc nổi, và có khi treo luôn vì DNS đang hỏng.

`-n` bỏ resolve IP, `-nn` bỏ cả resolve port. Luôn dùng `-nn`. *(Mục 3)*
</details>

**7.** Viết filter tcpdump để bắt **chỉ** gói RST, và **chỉ** gói SYN tới cổng 8080. Mỗi cái trả lời câu hỏi gì?

<details>
<summary>Đáp án</summary>

```bash
# Chỉ RST — ai đang reset connection của bạn?
tcpdump -nn -i any 'tcp[tcpflags] & tcp-rst != 0'

# Chỉ SYN — client có THẬT SỰ gửi request tới không?
tcpdump -nn -i any 'tcp[tcpflags] & tcp-syn != 0 and port 8080'
```

Filter SYN đặc biệt hữu ích: nếu bạn **không thấy SYN nào** tới, thì vấn đề nằm **trước** máy này — DNS sai, routing sai, hoặc firewall ở giữa. Không cần điều tra app nữa. *(Mục 3 · Bài 06)*
</details>

**8.** Sếp hỏi *"mạng có vấn đề không?"*. Chạy lệnh gì để trả lời có bằng chứng?

<details>
<summary>Đáp án</summary>

```bash
nstat -az | grep -iE "RetransSegs|OutSegs"
```

Tính tỷ lệ `RetransSegs / OutSegs`:
- **> 1%** → mạng có vấn đề **thật**, đi tiếp với `mtr` để tìm hop nào
- **< 0.1%** → mạng bình thường, vấn đề nằm chỗ khác (app, DB, thread pool)

Bổ sung:
```bash
ss -ti              # rtt và độ dao động của các kết nối đang chạy
ip -s link show     # lỗi tầng 2: RX/TX errors, dropped
```

Trả lời *"retransmit 0.02%, rtt ổn định 12ms — mạng không phải thủ phạm"* tốt hơn hẳn *"em thấy hình như mạng chậm"*. *(Mục 5)*
</details>

**9.** Trong `ss -ti`, `rtt:12.5/3.2` và `retrans:0/15` nghĩa là gì?

<details>
<summary>Đáp án</summary>

```
rtt:12.5/3.2   → độ trễ trung bình 12.5ms, dao động (mean deviation) 3.2ms
retrans:0/15   → đang gửi lại 0 gói, tổng cộng đã phải gửi lại 15 gói
```

**Dao động lớn hơn trung bình** là dấu hiệu đường truyền không ổn định — thường tệ hơn là latency cao nhưng đều, vì ứng dụng không dự đoán được.

`retrans` tổng cao trên một kết nối cụ thể cho biết chính kết nối đó đang có vấn đề, chứ không phải toàn hệ thống. *(Mục 5)*
</details>

**10.** `ip -s link show` cho thấy `RX errors` và `dropped` đang tăng dần. Kết luận gì?

<details>
<summary>Đáp án</summary>

**Lỗi ở tầng 2** — phần cứng, driver, hoặc interface quá tải.

```
RX: errors dropped / TX: errors dropped
Các số này > 0 và TĂNG DẦN → lỗi phần cứng, driver, hoặc quá tải interface
```

Điểm quan trọng: **> 0 chưa đủ**, phải **tăng dần**. Một vài lỗi tích luỹ từ lúc boot là bình thường; tăng liên tục mới là vấn đề.

Đây là tầng thấp nhất trong bảng tra — nếu nó hỏng thì mọi thứ trên nó đều hỏng theo, và chỉnh sysctl hay sửa app đều vô ích. *(Mục 5)*
</details>

**11.** `mtr` cho thấy hop 4 mất 30% gói, nhưng các hop sau và đích cuối đều 0%. Có phải lỗi mạng không?

<details>
<summary>Đáp án</summary>

**Không phải lỗi.** Router ở hop 4 chỉ **hạ ưu tiên trả lời ICMP** — nó bận forward gói thật nên không thèm đáp lễ các gói thăm dò.

**Bằng chứng**: nếu hop 4 thật sự mất gói, thì **mọi hop sau nó cũng phải mất** — vì gói tin phải đi qua nó mới tới được. Loss "biến mất" ở các hop sau nghĩa là đường truyền hoàn toàn tốt.

**Quy tắc đọc `mtr`**: chỉ quan tâm loss khi nó **bắt đầu từ một hop và giữ nguyên tới cuối**. *(Mục 3)*
</details>

**12.** Trong tình huống "Microservice A không gọi được Service B", bước 5 phát hiện `Local Address: 127.0.0.1:8080`. Kết luận và cách sửa?

<details>
<summary>Đáp án</summary>

**Service B bind vào loopback** — chỉ chính máy đó gọi được, máy khác gọi vào nhận `Connection refused`.

Sửa: đổi bind address thành `0.0.0.0` trong config của service B.
- Spring Boot: `server.address=0.0.0.0`
- Node: `server.listen(8080, '0.0.0.0')`
- Python: `--bind 0.0.0.0`

Đây là **nguyên nhân số một** của "Connection refused" trong đời làm ops, và là lý do bước 5 tồn tại trong quy trình — nó phân biệt *"app chưa chạy"* với *"app chạy nhưng bind sai"*. *(Mục 4 · Bài 05)*
</details>

**13.** Kể 5 lệnh `ss` hay dùng nhất và mỗi lệnh trả lời câu hỏi gì.

<details>
<summary>Đáp án</summary>

```bash
ss -tlnp                        # port nào đang LISTEN + process nào giữ
ss -tnp                         # các kết nối ESTABLISHED
ss -s                           # tổng quan số connection theo state
ss -tn state time-wait | wc -l  # đếm TIME_WAIT              (Bài 14)
ss -ti                          # chi tiết: rtt, cwnd, retrans (Bài 18)
```

Thêm một biến thể rất hữu ích:
```bash
ss -tnp dst 10.0.1.10           # chỉ kết nối tới IP cụ thể
```

`ss -tlnp` là lệnh bạn sẽ gõ nhiều nhất trong cả bộ tài liệu. *(Mục 3)*
</details>

**14.** Vì sao `nmap` cần thận trọng khi dùng trên cloud?

<details>
<summary>Đáp án</summary>

Vì việc dò quét cổng có thể **kích hoạt cảnh báo bảo mật** của nhà cung cấp — và trong nhiều trường hợp vi phạm điều khoản sử dụng, dẫn tới bị khoá tài khoản.

**Chỉ scan hạ tầng của chính bạn**, và tốt nhất là báo trước cho team bảo mật nếu công ty có.

Với nhu cầu thông thường "kiểm tra một cổng có mở không" thì `nc -zv host port` là đủ và không gây ồn ào. *(Mục 3)*
</details>

**15.** Viết một dòng lệnh cài đủ bộ công cụ debug mạng trên Ubuntu.

<details>
<summary>Đáp án</summary>

```bash
sudo apt install -y iproute2 dnsutils netcat-openbsd curl \
     tcpdump mtr-tiny traceroute ipcalc net-tools lsof openssl conntrack
```

Ánh xạ nhanh gói → lệnh:
- `iproute2` → `ip`, `ss`
- `dnsutils` → `dig`, `nslookup`
- `netcat-openbsd` → `nc`
- `net-tools` → `netstat`, `ifconfig`
- `conntrack` → `conntrack -L`, `conntrack -S`

Cài một lần, dùng cho toàn bộ 19 bài. *(Mục 3)*
</details>

## Checklist bài 18

- [ ] Thực hiện được quy trình 5 bước debug mà không cần nhìn tài liệu
- [ ] Nhìn một thông báo lỗi bất kỳ, tra được ngay nó thuộc tầng nào
- [ ] Dùng `tcpdump -nn` bắt được gói RST và SYN để xác định thủ phạm
- [ ] Biết vì sao luôn phải có `-nn` khi chạy `tcpdump`
- [ ] Dùng `ss -ti` và `nstat` đưa ra bằng chứng mạng có lỗi thật, thay vì phỏng đoán
- [ ] Đọc được `mtr` và phân biệt loss thật với router hạ ưu tiên ICMP
- [ ] Biết `ping` fail không kết luận được gì

---

## Hết bộ tài liệu — bạn đã đi tới đâu

Bạn bắt đầu từ một câu hỏi: *chuyện gì xảy ra khi gõ `google.com`?*

Giờ bạn không chỉ trả lời được, mà còn **tự tay tạo ra được mọi lỗi mạng phổ biến nhất**: refused, timeout, RST, network unreachable, hostname mismatch, cert thiếu chain, backend chết, TIME_WAIT tích tụ, MTU blackhole, 502 và 504.

Lần sau gặp chúng trên production, bạn sẽ nhận ra ngay — vì đã từng tự làm ra chúng.

### Đi tiếp từ đây

Bộ này cố ý dừng ở mức **đủ để vận hành hạ tầng thật**. Những chủ đề sau là tầng tiếp theo:

| Nhánh | Chủ đề |
|---|---|
| **Kubernetes sâu** | `ndots:5` và độ trễ DNS, `externalTrafficPolicy`, NetworkPolicy, kube-proxy iptables vs IPVS, gRPC sau L4 LB |
| **Hệ thống** | TCP congestion control (BBR), window scaling, netfilter, network namespace, eBPF |
| **Hạ tầng** | VPC peering, Transit Gateway, VPN site-to-site, BGP, CDN & anycast, IPv6 |
| **Bảo mật** | mTLS, chứng chỉ nội bộ, service mesh, các dạng tấn công mạng |
| **Vận hành** | Giám sát mạng bằng Prometheus, blackbox exporter, phân tích sâu bằng Wireshark |

---

⬅️ [Bài 17 — Ráp lại: 15 bước](./17-rap-lai-15-buoc.md) · [📚 Mục lục](./README.md)
