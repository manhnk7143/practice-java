# Bài 04 — TCP khi scale — hàng đợi, TIME_WAIT, MTU

> **Bộ tài liệu**: Phase 0 → [Networking](./README.md) · **Thời lượng**: ~2 tiếng (đọc 75 + lab 45)
> **Bài trước**: [Bài 03](./03-tcp-va-4-loi-ket-noi.md) · **Bài tiếp**: [Bài 05](./05-firewall-va-conntrack.md)

[Bài 03](./03-tcp-va-4-loi-ket-noi.md) là những lỗi gặp khi **một** kết nối hỏng. Bài này là những lỗi chỉ xuất hiện khi có **hàng nghìn** kết nối — tức là đúng lúc hệ thống đang chạy thật.

> Bài này nặng hơn các bài khác. Nếu chỉ có 1 tiếng, học hết phần hàng đợi + TIME_WAIT hôm nay, để MTU và Lab 8 sang hôm sau.

## Học xong bài này bạn sẽ

- Đọc được hàng đợi kết nối và chứng minh nó đang tràn, thay vì đoán
- Hiểu TIME_WAIT và vì sao keep-alive mới là cách fix gốc
- Nhận ra lỗi MTU — loại sự cố gần như không thể đoán nếu không biết nó tồn tại

---

## Hàng đợi kết nối và giới hạn file descriptor

**Vấn đề bạn sẽ gặp**: App không crash, CPU không cao, log app sạch bong — nhưng lúc tải cao thì client báo timeout hoặc connection reset. Không có lệnh nào bạn hay dùng cho thấy nguyên nhân, vì nó nằm **trước khi request tới được code của bạn**.

> **Hình dung**: Quán ăn có hai hàng đợi. Hàng thứ nhất là khách vừa bước vào cửa, chưa ai chào hỏi (SYN queue — bắt tay chưa xong). Hàng thứ hai là khách đã được xác nhận có chỗ, đang chờ nhân viên ra dẫn bàn (accept queue — bắt tay xong rồi, chờ app gọi `accept()`). Bếp nấu nhanh cỡ nào cũng vô nghĩa nếu không có ai ra dẫn bàn.

Kernel giữ **hai** hàng đợi riêng cho mỗi socket đang LISTEN:

```
Client gửi SYN
      │
      ▼
┌──────────────────┐  3WHS xong   ┌──────────────────┐  app gọi accept()
│   SYN queue      │ ───────────► │  ACCEPT queue    │ ─────────────────► xử lý
│ (bắt tay dở dang)│              │ (chờ app nhận)   │
└──────────────────┘              └──────────────────┘
  đầy → drop SYN                     đầy → drop (hoặc RST)
  client thấy TIMEOUT                client thấy TIMEOUT / RESET

SYN queue    = net.ipv4.tcp_max_syn_backlog
ACCEPT queue = min( backlog mà APP xin trong listen() , net.core.somaxconn )
                     ↑ đây là chỗ hay bị bỏ quên: app xin bao nhiêu cũng
                       bị kernel cắt xuống somaxconn, và ngược lại
```

**Nhìn thấy hàng đợi đang đầy** — với socket LISTEN, hai cột của `ss` mang ý nghĩa hoàn toàn khác socket thường:

```bash
ss -lnt
# State   Recv-Q  Send-Q  Local Address:Port
# LISTEN  0       511         0.0.0.0:8080
#         ↑       ↑
#         │       └─ độ dài TỐI ĐA của accept queue (backlog đang thực sự có hiệu lực)
#         └───────── số connection ĐANG nằm chờ trong accept queue

# Recv-Q bò lên sát Send-Q và ở lỳ đó → app không accept() kịp.
# Đây là bằng chứng cứng, không phải phỏng đoán.
```

```bash
# Kernel đã phải vứt bao nhiêu connection vì queue đầy — con số quyết định
nstat -az | grep -iE "ListenOverflows|ListenDrops"
# TcpExtListenOverflows   1832    ← accept queue tràn: app quá chậm / thiếu thread
# TcpExtListenDrops       1832
netstat -s | grep -iE "listen|SYNs to LISTEN"     # cách cũ, cùng thông tin

# Số này TĂNG trong lúc đang có sự cố = đã tìm đúng thủ phạm.
# Số này đứng yên = vấn đề nằm chỗ khác, đừng chỉnh sysctl vô ích.
```

**Chỉnh gì, và vì sao chỉnh một mình sysctl là không đủ**:

```bash
sysctl net.core.somaxconn net.ipv4.tcp_max_syn_backlog
# net.core.somaxconn = 4096          (Linux 5.4+ mặc định 4096; bản cũ chỉ 128)
# net.ipv4.tcp_max_syn_backlog = 1024

# /etc/sysctl.conf
net.core.somaxconn = 4096
net.ipv4.tcp_max_syn_backlog = 4096
sysctl -p
```

> Giá trị thực tế là **min của hai bên**, nên app cũng phải xin đủ:
> ```
> Nginx        listen 80 backlog=4096;      (mặc định 511)
> Spring Boot  server.tomcat.accept-count=4096
> Tomcat       <Connector acceptCount="4096" ... />
> Node.js      server.listen(8080, '0.0.0.0', 4096)
> Go           net/http KHÔNG cấu hình được — luôn dùng đúng somaxconn
> ```
> Kiểm chứng lại bằng `ss -lnt`: cột `Send-Q` phải đổi sang giá trị mới. Không đổi = app chưa xin đủ, sysctl vừa chỉnh là vô tác dụng.

> **Nhưng nới queue chỉ mua thêm thời gian.** Queue đầy nghĩa là app tiêu thụ chậm hơn tốc độ request tới. Nới lên chỉ đổi "lỗi ngay" thành "chờ lâu rồi mới lỗi", đôi khi còn tệ hơn vì client đã bỏ đi mà app vẫn cắm cúi xử lý — đúng kịch bản timeout xếp tầng ở [Bài 10](./10-http-van-hanh-va-debug.md#timeout-xếp-tầng--nguyên-tắc-phải-thuộc). Nguyên nhân gốc luôn nằm ở: thread pool quá nhỏ, hoặc handler bị chặn vì chờ DB / API ngoài.

**File descriptor — trần cứng thứ hai**: mỗi connection là một fd. Hết fd thì `accept()` fail, log app hiện `Too many open files`, client nhận reset — trong khi RAM và CPU vẫn còn thừa.

```bash
# Giới hạn của CHÍNH process đang chạy (không phải của shell bạn đang gõ)
cat /proc/$(pgrep -f myapp)/limits | grep "open files"
ls /proc/$(pgrep -f myapp)/fd | wc -l          # đang dùng bao nhiêu
```

```ini
# Với service chạy bằng systemd, /etc/security/limits.conf KHÔNG có tác dụng.
# Phải khai trong unit file:
# /etc/systemd/system/myapp.service.d/override.conf
[Service]
LimitNOFILE=65535
```

```bash
systemctl daemon-reload && systemctl restart myapp
cat /proc/$(pgrep -f myapp)/limits | grep "open files"   # xác minh lại
```

> **Bẫy hay gặp nhất**: sửa `/etc/security/limits.conf`, gõ `ulimit -n` thấy đã lên 65535, nhưng service vẫn chết vì `Too many open files`. Lý do: `limits.conf` chỉ áp cho phiên đăng nhập đi qua PAM, còn systemd khởi động service thì **không đi qua PAM**. Luôn xác minh bằng `/proc/<pid>/limits` của đúng process đó, đừng tin `ulimit -n` của shell.

## TIME_WAIT — vấn đề khi scale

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

## Keep-Alive và Connection Pool — cách fix đúng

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
Nginx — khi làm reverse proxy phải khai báo thêm, xem [Bài 12](./12-load-balancer.md).
```

## MTU — vì sao request nhỏ chạy tốt, request lớn treo cứng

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

## Lab 8 — MTU blackhole (nâng cao)

**Mục tiêu**: tái hiện **triệu chứng** "gói nhỏ đi lọt, gói lớn mất tích" ở phần trên.

> **Đọc kỹ phạm vi của lab này trước khi làm.** Hai VM host-only nằm **cùng một mạng LAN, không có router ở giữa**. Mà PMTUD chỉ được kích hoạt bởi **router đang forward gói** — nên lab này **không** tái hiện được đúng cơ chế PMTUD blackhole vừa học ở trên. Thứ nó tái hiện là **hệ quả nhìn từ ngoài**: MTU hai đầu lệch nhau → gói lớn bị bên nhận vứt, gói nhỏ vẫn đi lọt, và không có thông báo lỗi nào.
>
> Muốn dựng đúng PMTUD blackhole thì cần **VM thứ ba làm router** ở giữa, hạ MTU ở interface phía sau của nó, rồi chặn ICMP frag-needed **trên chính con router đó**. Nếu chỉ có 2 máy, lab dưới đây vẫn đáng làm — vì thứ bạn cần nhớ là **triệu chứng**, không phải cách dựng lại sự cố.

**Bước 1** — chuẩn bị một file đủ lớn để traffic thật sự vượt MTU:

```bash
# Trên VM-B
mkdir -p /tmp/mtu && cd /tmp/mtu
dd if=/dev/zero of=bigfile bs=1M count=50      # 50MB
python3 -m http.server 8080 --bind 0.0.0.0     # serve /tmp/mtu
```

**Bước 2** — xác nhận mọi thứ đang bình thường:

```bash
# Trên VM-A
ip link show                                   # MTU hiện tại, thường 1500
ping -M do -s 1472 -c 2 10.0.2.20              # 1472+28 = 1500 → phải THÀNH CÔNG
curl -s -o /dev/null -w "%{size_download} byte\n" http://10.0.2.20:8080/bigfile
# → 52428800 byte, tải xong bình thường
```

**Bước 3** — tạo lệch MTU giữa hai đầu:

```bash
# Trên VM-B — hạ MTU interface host-only xuống
ip -br link                                    # tìm đúng tên interface (enp0s8, eth1...)
sudo ip link set dev enp0s8 mtu 1400
```

**Bước 4** — quan sát:

```bash
# Trên VM-A — VM-A vẫn đang để MTU 1500
ping -c 2 10.0.2.20                            # gói nhỏ: OK
ping -M do -s 1472 -c 2 10.0.2.20              # gói 1500: im lặng, 100% packet loss
curl -s -o /dev/null http://10.0.2.20:8080/    # listing thư mục, vài trăm byte: OK
curl -m 20 -o /dev/null http://10.0.2.20:8080/bigfile   # 50MB: treo tới khi timeout
```

**Quan sát được gì**: `ping` chạy, port mở, app sống, `ss` báo connection ESTABLISHED — **mọi kiểm tra thông thường đều xanh**, nhưng dữ liệu lớn thì biến mất không dấu vết. Đây đúng là kiểu sự cố khiến người ta đi đọc code ứng dụng suốt buổi. Mở `sudo tcpdump -nn -i any host 10.0.2.10` trên VM-B trong lúc chạy bước 4 để thấy tận mắt: gói lớn **không hề tới nơi**, VM-A cứ gửi lại mãi.

**Bước 5** — sửa, để thấy đúng hai cách xử lý đã nêu ở phần trên:

```bash
# Cách 1: cho hai đầu khớp nhau
# Trên VM-A:
sudo ip link set dev enp0s8 mtu 1400
curl -m 20 -o /dev/null http://10.0.2.20:8080/bigfile   # → chạy lại được

# Cách 2 (giống thực tế hơn khi không sửa được đầu kia): MSS clamping
# Trên VM-B, để MTU 1400 và bảo TCP tự thoả thuận segment nhỏ hơn:
sudo iptables -t mangle -A POSTROUTING -p tcp --tcp-flags SYN,RST SYN \
  -j TCPMSS --clamp-mss-to-pmtu
```

**Dọn dẹp**:
```bash
# Trên cả hai VM
sudo ip link set dev enp0s8 mtu 1500
# Trên VM-B
sudo iptables -t mangle -D POSTROUTING -p tcp --tcp-flags SYN,RST SYN \
  -j TCPMSS --clamp-mss-to-pmtu 2>/dev/null
rm -rf /tmp/mtu
```

---

## Checklist bài 04

- [ ] Phân biệt SYN queue và accept queue, đọc được `Recv-Q`/`Send-Q` của socket LISTEN
- [ ] Dùng `nstat` tìm `ListenOverflows` để chứng minh queue đang tràn, thay vì đoán
- [ ] Biết backlog thực tế = min(app xin, somaxconn) — và chỉnh sysctl một mình là vô ích
- [ ] Biết vì sao `limits.conf` không áp cho service systemd, và kiểm tra bằng `/proc/<pid>/limits`
- [ ] Giải thích được TIME_WAIT, ai là người vào TIME_WAIT, và vì sao keep-alive mới là cách fix gốc
- [ ] Nhận ra triệu chứng lỗi MTU ("nhỏ chạy, lớn treo") và dùng `ping -M do -s` để xác nhận
- [ ] **Lab 8** *(nâng cao)*: tái hiện MTU blackhole

---

⬅️ [Bài 03 — TCP và bốn lỗi kết nối kinh điển](./03-tcp-va-4-loi-ket-noi.md) · [📚 Mục lục](./README.md) · [Bài 05 — Firewall và bảng conntrack](./05-firewall-va-conntrack.md) ➡️
