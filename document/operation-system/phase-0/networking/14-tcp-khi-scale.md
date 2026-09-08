# Bài 14 — TCP khi scale: hàng đợi, TIME_WAIT, MTU

> **Bộ tài liệu**: [Networking document](./README.md) · **Thời lượng**: ~2 tiếng
> **Bài trước**: [Bài 13 — Mạng trên cloud](./13-mang-tren-cloud.md) · **Bài tiếp**: [Bài 15 — HTTP khi vận hành](./15-http-khi-van-hanh.md)
>
> **Lab**: ⚙️ phần MTU cần máy thứ hai. Phần hàng đợi và TIME_WAIT chạy được trên máy bạn.
>
> **Bài này nặng hơn các bài khác.** Nếu chỉ có 1 tiếng, học hết phần hàng đợi + TIME_WAIT hôm nay, để MTU sang hôm sau.

---

## Câu hỏi mở đầu

Ba tình huống, ba loại lỗi mà bạn **chỉ gặp khi hệ thống chạy thật**:

1. App không crash, CPU thấp, log sạch — nhưng lúc tải cao client báo timeout. **Không lệnh nào bạn hay dùng cho thấy nguyên nhân.**
2. Microservice chạy vài phút rồi báo `Cannot assign requested address`. **Máy còn thừa RAM, thừa CPU, mà "hết địa chỉ".**
3. SSH vào server bình thường, nhưng `scp` file lớn thì đơ giữa chừng. API trả JSON ngắn OK, JSON dài thì timeout. **Ping vẫn chạy, port vẫn mở.**

**Ba lỗi này có điểm chung: chúng vô hình với mọi công cụ debug thông thường.**

---

## Chỗ này nằm đâu trong hệ thống bưu chính

> [Bài 06](./06-chuyen-phat-tcp-udp.md) là những lỗi khi **một** lá thư hỏng. Bài này là những lỗi chỉ xuất hiện khi có **hàng nghìn** lá thư mỗi giây:
>
> - **Hàng người xếp chờ trước quầy** đã dài quá sức chứa → accept queue
> - **Đợi một lúc sau khi cúp máy** → TIME_WAIT
> - **Chiều cao tối đa xe chui qua hầm** → MTU

---

## Học xong bài này bạn sẽ

- Đọc được hàng đợi kết nối và **chứng minh** nó đang tràn, thay vì đoán
- Hiểu TIME_WAIT và vì sao keep-alive mới là cách fix gốc
- Nhận ra lỗi MTU — loại sự cố gần như không thể đoán nếu không biết nó tồn tại

---

## 1. Hàng đợi kết nối và giới hạn file descriptor

Đây là câu trả lời cho **tình huống 1**.

> **Ẩn dụ**: Quán ăn có hai hàng đợi. Hàng thứ nhất là khách vừa bước vào cửa, chưa ai chào hỏi (SYN queue — bắt tay chưa xong). Hàng thứ hai là khách đã được xác nhận có chỗ, đang chờ nhân viên ra dẫn bàn (accept queue — bắt tay xong rồi, chờ app gọi `accept()`). Bếp nấu nhanh cỡ nào cũng vô nghĩa nếu không có ai ra dẫn bàn.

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

> **Nhưng nới queue chỉ mua thêm thời gian.** Queue đầy nghĩa là app tiêu thụ chậm hơn tốc độ request tới. Nới lên chỉ đổi "lỗi ngay" thành "chờ lâu rồi mới lỗi", đôi khi còn tệ hơn vì client đã bỏ đi mà app vẫn cắm cúi xử lý — đúng kịch bản timeout xếp tầng ở [Bài 15](./15-http-khi-van-hanh.md). Nguyên nhân gốc luôn nằm ở: thread pool quá nhỏ, hoặc handler bị chặn vì chờ DB / API ngoài.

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

---

## 2. TIME_WAIT — vì sao "hết địa chỉ" khi RAM còn thừa

Đây là câu trả lời cho **tình huống 2**.

> **Ẩn dụ**: Sau khi cuộc gọi kết thúc, bạn không bỏ máy ngay mà đợi thêm một lúc phòng người kia gọi lại vì chưa nghe rõ câu cuối. TIME_WAIT là khoảng "đợi an toàn" đó — trên Linux là **60 giây**.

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

**Case thực tế**: Microservice gọi downstream 1000 req/s, mỗi request tạo connection mới → sau 60s tích lũy 60.000 TIME_WAIT → hết port → `Cannot assign requested address`.

**💡 Nhớ lại [Bài 05](./05-so-phong-port-va-bind.md)**: một kết nối được định danh bằng bộ 4 giá trị, và port nguồn do OS bốc từ dải ephemeral. Dải đó chỉ có ~28.000 chỗ. Giữ mỗi chỗ 60 giây thì bạn chỉ chịu được **khoảng 470 kết nối mới mỗi giây** — nghe nhiều nhưng một microservice bận rộn vượt qua trong nháy mắt.

---

## 3. Keep-Alive và Connection Pool — cách fix gốc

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
Nginx — khi làm reverse proxy phải khai báo thêm, xem [Bài 12](./12-chia-tai-load-balancer.md).
```

> **💡 Keep-alive cứu ba vấn đề cùng lúc**: TIME_WAIT (bài này), bảng conntrack đầy ([Bài 09](./09-nguoi-gac-cong-firewall.md)), và một RTT thừa mỗi request ([Bài 06](./06-chuyen-phat-tcp-udp.md)). Đây là một trong những thay đổi có tỉ lệ lợi ích trên công sức cao nhất trong toàn bộ vận hành.

---

## 4. MTU — vì sao request nhỏ chạy tốt, request lớn treo cứng

Đây là câu trả lời cho **tình huống 3** — và nếu không biết khái niệm này tồn tại thì gần như không thể đoán ra.

> **Ẩn dụ**: MTU là **chiều cao tối đa của xe được chui qua hầm**. Xe cao hơn thì hoặc phải chia hàng sang xe thấp hơn (fragmentation), hoặc bị chặn lại và người ta báo về "hầm chỉ cao 1450 thôi" (ICMP). Nếu tín hiệu báo đó bị chặn mất, xe cứ chạy tới hầm rồi biến mất, không ai biết vì sao — hàng nhỏ đi lọt, hàng lớn mất tích.

```
MTU = kích thước tối đa của một gói tin đi qua interface

Ethernet chuẩn        1500 byte   ← mặc định gần như mọi nơi
K8s overlay (VXLAN)   1450 byte   ← bị trừ 50 byte cho lớp bọc thêm
WireGuard VPN         1420 byte
IPSec VPN             ~1400 byte

TCP tự thoả thuận MSS = MTU - 40 (trừ header IP và TCP)
```

**💡 Đây là [Bài 00](./00-cau-hoi-mo-dau-va-ban-do.md) quay lại**: mỗi lớp phong bì tốn chỗ. Overlay network của Kubernetes bọc thêm một lớp nữa, nên phần dữ liệu thật phải nhỏ đi tương ứng.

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

## 🔬 LAB 1 — Nhìn thấy hàng đợi và TIME_WAIT

💻 *Chạy trên máy bạn.*

```bash
# Xem backlog thực tế của các service đang chạy
ss -lnt
# Cột Send-Q của dòng LISTEN chính là backlog đang có hiệu lực

# Kiểm tra kernel đã từng vứt connection vì queue đầy chưa
nstat -az | grep -iE "ListenOverflows|ListenDrops"
```

**Tự tạo ra TIME_WAIT** — bắn nhiều kết nối ngắn và đếm:

```bash
# Đếm trước
ss -tn state time-wait | wc -l

# Bắn 300 kết nối ngắn, mỗi cái đóng ngay
for i in $(seq 300); do
  curl -s -o /dev/null --no-keepalive http://example.com/ 2>/dev/null
done

# Đếm lại
ss -tn state time-wait | wc -l
```

**💡 Số TIME_WAIT tăng vọt.** Mỗi kết nối đóng xong vẫn giữ chỗ thêm 60 giây. Chờ một phút rồi đếm lại — chúng tự biến mất.

```bash
# Xem dải ephemeral port — trần cứng của bạn
cat /proc/sys/net/ipv4/ip_local_port_range
python3 -c "
lo, hi = open('/proc/sys/net/ipv4/ip_local_port_range').read().split()
n = int(hi) - int(lo)
print(f'Có {n} port, giữ 60 giây mỗi cái → tối đa ~{n//60} kết nối mới/giây')"
```

**💡 Con số cuối cùng đó là trần lý thuyết của máy bạn** khi không dùng keep-alive. Vượt qua nó là `Cannot assign requested address`.

---

## 🔬 LAB 2 — MTU blackhole

⚙️ *Cần hai máy. Thay `SERVER_IP` bằng IP thật.*

> **Đọc kỹ phạm vi của lab này trước khi làm.** Hai máy cùng một mạng LAN thì **không có router ở giữa**, mà PMTUD chỉ được kích hoạt bởi router đang forward gói. Nên lab này **không** tái hiện đúng cơ chế PMTUD blackhole ở mục 4. Thứ nó tái hiện là **hệ quả nhìn từ ngoài**: MTU hai đầu lệch nhau → gói lớn bị vứt, gói nhỏ đi lọt, không có thông báo lỗi nào.
>
> Muốn dựng đúng PMTUD blackhole thì cần **máy thứ ba làm router** ở giữa. Nếu chỉ có 2 máy, lab dưới đây vẫn đáng làm — vì thứ bạn cần nhớ là **triệu chứng**, không phải cách dựng lại sự cố.

**Bước 1** — chuẩn bị file đủ lớn trên server:

```bash
# TRÊN SERVER
mkdir -p /tmp/mtu && cd /tmp/mtu
dd if=/dev/zero of=bigfile bs=1M count=50      # 50MB
python3 -m http.server 8080 --bind 0.0.0.0
```

**Bước 2** — xác nhận mọi thứ bình thường:

```bash
# TRÊN CLIENT
ip link show                                   # MTU hiện tại, thường 1500
ping -M do -s 1472 -c 2 SERVER_IP              # 1472+28 = 1500 → phải THÀNH CÔNG
curl -s -o /dev/null -w "%{size_download} byte\n" http://SERVER_IP:8080/bigfile
# → 52428800 byte, tải xong bình thường
```

**Bước 3** — tạo lệch MTU:

```bash
# TRÊN SERVER
ip -br link                                    # tìm đúng tên interface
sudo ip link set dev enp0s8 mtu 1400
```

**Bước 4** — quan sát:

```bash
# TRÊN CLIENT (vẫn để MTU 1500)
ping -c 2 SERVER_IP                            # gói nhỏ: OK
ping -M do -s 1472 -c 2 SERVER_IP              # gói 1500: im lặng, 100% packet loss
curl -s -o /dev/null http://SERVER_IP:8080/    # listing thư mục, vài trăm byte: OK
curl -m 20 -o /dev/null http://SERVER_IP:8080/bigfile   # 50MB: treo tới timeout
```

**💡 `ping` chạy, port mở, app sống, `ss` báo ESTABLISHED — mọi kiểm tra thông thường đều xanh**, nhưng dữ liệu lớn thì biến mất không dấu vết. Đây đúng là kiểu sự cố khiến người ta đi đọc code ứng dụng suốt buổi.

Mở `sudo tcpdump -nn -i any host CLIENT_IP` trên server trong lúc chạy bước 4 để thấy tận mắt: gói lớn **không hề tới nơi**, client cứ gửi lại mãi.

**Bước 5** — sửa:

```bash
# Cách 1: cho hai đầu khớp nhau
# TRÊN CLIENT:
sudo ip link set dev enp0s8 mtu 1400
curl -m 20 -o /dev/null http://SERVER_IP:8080/bigfile   # → chạy lại được

# Cách 2 (giống thực tế hơn): MSS clamping trên server
sudo iptables -t mangle -A POSTROUTING -p tcp --tcp-flags SYN,RST SYN \
  -j TCPMSS --clamp-mss-to-pmtu
```

**Dọn dẹp**:
```bash
# Trên cả hai máy
sudo ip link set dev enp0s8 mtu 1500
# Trên server
sudo iptables -t mangle -D POSTROUTING -p tcp --tcp-flags SYN,RST SYN \
  -j TCPMSS --clamp-mss-to-pmtu 2>/dev/null
rm -rf /tmp/mtu
```

---

## Sai lầm kinh điển

> **1. Chỉnh `somaxconn` rồi tưởng đã xong.**
> Backlog thực tế là **min(app xin, somaxconn)**. Chỉnh một bên là vô tác dụng. Luôn kiểm chứng bằng `ss -lnt`: cột `Send-Q` phải đổi sang giá trị mới.

> **2. Bật `tcp_tw_recycle` theo hướng dẫn trên mạng.**
> Nó làm hỏng kết nối từ client sau NAT — tức là gần như mọi client thật — và đã bị **xoá khỏi kernel từ 4.12**. Thấy nó trong bài blog nào thì biết bài đó đã cũ.

> **3. Gặp lỗi "file lớn thì treo" là đi đọc code ứng dụng.**
> Nếu gói nhỏ chạy mà gói lớn mất tích, hãy **thử MTU trước tiên** bằng `ping -M do -s 1472`. Kiểm tra mất 10 giây và loại trừ được cả một hướng điều tra sai.

---

## Tự kiểm tra

> Tự trả lời **trước** khi mở đáp án. Cuối mỗi đáp án có ghi mục để bạn quay lại đọc nếu chưa chắc.

**1.** Kernel giữ **hai** hàng đợi cho mỗi socket LISTEN. Kể tên, và cho biết cái nào đầy thì client thấy gì.

<details>
<summary>Đáp án</summary>

```
┌──────────────────┐  3WHS xong   ┌──────────────────┐  app gọi accept()
│   SYN queue      │ ───────────► │  ACCEPT queue    │ ────────────────► xử lý
│ (bắt tay dở dang)│              │ (chờ app nhận)   │
└──────────────────┘              └──────────────────┘
  đầy → drop SYN                     đầy → drop (hoặc RST)
  client thấy TIMEOUT                client thấy TIMEOUT / RESET
```

Ẩn dụ: **hàng 1** là khách vừa vào cửa chưa ai chào hỏi; **hàng 2** là khách đã được xác nhận có chỗ, đang chờ nhân viên ra dẫn bàn.

Bếp nấu nhanh cỡ nào cũng vô nghĩa nếu **không ai ra dẫn bàn** — tức là app không gọi `accept()` kịp. *(Mục 1)*
</details>

**2.** Kích thước của accept queue được tính thế nào? Vì sao chỉnh sysctl một mình là vô ích?

<details>
<summary>Đáp án</summary>

```
ACCEPT queue = min( backlog mà APP xin trong listen() , net.core.somaxconn )
```

Là **min của hai bên** — nên chỉnh một bên là vô tác dụng.

App cũng phải xin đủ:
```
Nginx        listen 80 backlog=4096;      (mặc định 511)
Spring Boot  server.tomcat.accept-count=4096
Node.js      server.listen(8080, '0.0.0.0', 4096)
Go           net/http KHÔNG cấu hình được — luôn dùng đúng somaxconn
```

**Kiểm chứng bằng `ss -lnt`**: cột `Send-Q` phải đổi sang giá trị mới. Không đổi = app chưa xin đủ. *(Mục 1)*
</details>

**3.** Với socket LISTEN, cột `Recv-Q` và `Send-Q` của `ss` nghĩa là gì? (Khác hẳn socket thường.)

<details>
<summary>Đáp án</summary>

```
State   Recv-Q  Send-Q  Local Address:Port
LISTEN  0       511         0.0.0.0:8080
        ↑       ↑
        │       └─ độ dài TỐI ĐA của accept queue (backlog đang có hiệu lực)
        └───────── số connection ĐANG nằm chờ trong accept queue
```

`Recv-Q` bò lên **sát** `Send-Q` và ở lỳ đó → app **không `accept()` kịp**.

Đây là bằng chứng cứng, không phải phỏng đoán. *(Mục 1)*
</details>

**4.** `ss -lnt` cho thấy `Recv-Q 511, Send-Q 511`. Nghĩa là gì, và nguyên nhân gốc thường nằm ở đâu?

<details>
<summary>Đáp án</summary>

**Accept queue đã đầy hoàn toàn** — 511 kết nối đã bắt tay xong đang xếp hàng, và sức chứa tối đa cũng là 511. Mọi kết nối mới sẽ bị drop → client thấy timeout hoặc reset.

Xác nhận bằng `nstat -az | grep ListenOverflows` — nếu số đó đang tăng thì chắc chắn.

**Nguyên nhân gốc gần như luôn là**: thread pool quá nhỏ, hoặc handler bị **chặn vì chờ DB / API ngoài**. Nới backlog chỉ hoãn vấn đề lại. *(Mục 1)*
</details>

**5.** Viết lệnh chứng minh kernel đã phải vứt connection vì queue đầy. Số đó **đứng yên** thì kết luận gì?

<details>
<summary>Đáp án</summary>

```bash
nstat -az | grep -iE "ListenOverflows|ListenDrops"
# TcpExtListenOverflows   1832    ← accept queue tràn
# TcpExtListenDrops       1832
```

- Số này **TĂNG** trong lúc đang có sự cố → đã tìm đúng thủ phạm.
- Số này **đứng yên** → vấn đề nằm chỗ khác. **Đừng chỉnh sysctl vô ích.**

Đây là ví dụ điển hình của nguyên tắc "đo trước, sửa sau" — một lệnh 2 giây loại trừ được cả một hướng điều tra. *(Mục 1)*
</details>

**6.** Vì sao nới queue chỉ là "mua thêm thời gian", đôi khi còn **tệ hơn**?

<details>
<summary>Đáp án</summary>

Queue đầy nghĩa là app **tiêu thụ chậm hơn tốc độ request tới**. Nới lên chỉ đổi *"lỗi ngay"* thành *"chờ lâu rồi mới lỗi"*.

**Đôi khi tệ hơn** vì: client đã timeout và bỏ đi, nhưng request vẫn nằm trong queue và app vẫn cắm cúi xử lý nó — tiêu tài nguyên cho một việc không còn ai đợi. Đúng kịch bản timeout xếp tầng ở [Bài 15](./15-http-khi-van-hanh.md).

Nguyên nhân gốc luôn phải sửa ở app: tăng thread pool, hoặc bỏ chỗ đang bị chặn. *(Mục 1)*
</details>

**7.** Bạn sửa `/etc/security/limits.conf`, `ulimit -n` báo 65535, nhưng service vẫn chết vì `Too many open files`. Vì sao?

<details>
<summary>Đáp án</summary>

Vì **`limits.conf` chỉ áp cho phiên đăng nhập đi qua PAM**, còn systemd khởi động service thì **không đi qua PAM**.

Phải khai trong unit file:
```ini
# /etc/systemd/system/myapp.service.d/override.conf
[Service]
LimitNOFILE=65535
```
```bash
systemctl daemon-reload && systemctl restart myapp
```

**Luôn xác minh bằng `/proc/<pid>/limits` của đúng process đó**, đừng tin `ulimit -n` của shell:
```bash
cat /proc/$(pgrep -f myapp)/limits | grep "open files"
ls /proc/$(pgrep -f myapp)/fd | wc -l     # đang dùng bao nhiêu
``` *(Mục 1)*
</details>

**8.** TIME_WAIT là gì? Ai vào TIME_WAIT — bên gọi hay bên nhận?

<details>
<summary>Đáp án</summary>

**Ẩn dụ**: sau khi cúp máy, bạn không bỏ máy ngay mà đợi thêm một lúc phòng người kia gọi lại vì chưa nghe rõ câu cuối. Trên Linux là **60 giây**.

**Chỉ bên chủ động đóng connection (active closer) mới vào TIME_WAIT** — bất kể đó là client hay server.

Trong mô hình request-response thông thường, khi microservice của bạn gọi downstream xong và đóng trước, thì **nó** là active closer → port bị giữ ở **phía nó**, không phải phía server. *(Mục 2)*
</details>

**9.** 60 giây của TIME_WAIT chỉnh bằng sysctl nào?

<details>
<summary>Đáp án</summary>

**Không có sysctl nào cả.** Con số đó **hard-code trong kernel Linux** (`TCP_TIMEWAIT_LEN`).

Đừng mất công đi tìm — rất nhiều bài blog hứa hẹn chỉnh được, nhưng phải sửa source kernel và biên dịch lại.

Cách xử lý đúng là **giảm số kết nối mới** (keep-alive), chứ không phải giảm thời gian giữ. *(Mục 2)*
</details>

**10.** Máy bạn có dải ephemeral `32768–60999`. Tính trần lý thuyết số kết nối mới mỗi giây khi không dùng keep-alive.

<details>
<summary>Đáp án</summary>

```
60999 − 32768 = 28.231 port
Mỗi port bị giữ 60 giây sau khi đóng
→ 28231 / 60 ≈ 470 kết nối mới / giây
```

Nghe nhiều, nhưng một microservice bận rộn vượt qua trong nháy mắt. Vượt trần là `Cannot assign requested address`.

Tự tính trên máy bạn:
```bash
python3 -c "
lo, hi = open('/proc/sys/net/ipv4/ip_local_port_range').read().split()
n = int(hi) - int(lo)
print(f'{n} port, giữ 60s → tối đa ~{n//60} kết nối mới/giây')"
``` *(Mục 2 · Lab 1)*
</details>

**11.** `tcp_tw_reuse` giúp trường hợp nào, và **không** giúp trường hợp nào?

<details>
<summary>Đáp án</summary>

**Giúp**: tái dùng port cho **outgoing/active connections** — khi máy bạn là **client** gọi ra downstream.

**Không giúp**: khi server đang listen bị tích TIME_WAIT do phía client đóng kết nối liên tục. Trường hợp đó phải xử lý **ở phía client**.

Nói cách khác: `tcp_tw_reuse` trên server downstream chẳng giúp gì cho vấn đề của client. Phải sửa đúng bên đang là active closer. *(Mục 2)*
</details>

**12.** Vì sao **không** nên mở `ip_local_port_range` xuống tận `1024`?

<details>
<summary>Đáp án</summary>

Vì dải đó chứa nhiều **cổng dịch vụ quen thuộc**: 5432 Postgres, 6379 Redis, 8080 app.

Kernel có thể cấp một cổng trong đó làm **ephemeral port** đúng lúc app của bạn cần bind vào nó → lỗi `Address already in use` **ngẫu nhiên, rất khó tìm** vì nó chỉ xảy ra khi đúng thời điểm.

Bắt đầu từ `10000` là an toàn:
```
net.ipv4.ip_local_port_range = 10000 65535
``` *(Mục 2)*
</details>

**13.** Ai đó khuyên bạn bật `tcp_tw_recycle`. Bạn làm gì?

<details>
<summary>Đáp án</summary>

**Không bật.** Hai lý do:

1. Nó **làm hỏng kết nối từ client sau NAT** — tức là gần như mọi client thật, vì phần lớn người dùng đều ở sau NAT.
2. Nó đã bị **xoá khỏi kernel từ phiên bản 4.12**.

Thấy tham số này trong bài blog nào thì biết bài đó đã cũ, và nên nghi ngờ cả các lời khuyên khác trong đó. *(Mục 2)*
</details>

**14.** Vì sao keep-alive là cách fix **gốc**, còn chỉnh sysctl chỉ là băng dán? Nó cứu được mấy vấn đề?

<details>
<summary>Đáp án</summary>

Vì nguyên nhân gốc là **mỗi request tạo một TCP connection mới**:

```
Không keep-alive:                   Có keep-alive:
handshake → request → close         handshake → request → request → ...
handshake → request → close                    (tái dùng cùng 1 connection)

→ mỗi request tốn 1 RTT thừa        → chỉ tốn handshake 1 lần
→ tích luỹ TIME_WAIT                → gần như không sinh TIME_WAIT
```

**Cứu ba vấn đề cùng lúc**:
1. TIME_WAIT (bài này)
2. Bảng conntrack đầy ([Bài 09](./09-nguoi-gac-cong-firewall.md))
3. Một RTT thừa mỗi request ([Bài 06](./06-chuyen-phat-tcp-udp.md))

Một trong những thay đổi có tỉ lệ lợi ích trên công sức cao nhất trong toàn bộ vận hành. *(Mục 3)*
</details>

**15.** Java và Go đều có connection pool mặc định. Mỗi ngôn ngữ có một cái bẫy riêng — kể ra.

<details>
<summary>Đáp án</summary>

```
Java — HttpClient/OkHttp/Apache HttpClient mặc định CÓ pool, nhưng phải
       DÙNG LẠI CÙNG MỘT INSTANCE.
       Tạo client mới mỗi request = mất hết tác dụng.

Go   — http.Client mặc định CÓ pool. Nhưng PHẢI đọc hết và Close()
       response body, không thì connection KHÔNG được trả về pool.
```

Cả hai bẫy đều khiến bạn *nghĩ* là đang dùng pool trong khi thực tế mỗi request vẫn mở kết nối mới. Triệu chứng: TIME_WAIT tăng đều dù code "đã dùng pool". *(Mục 3)*
</details>

**16.** MTU là gì? Kể giá trị MTU của Ethernet chuẩn, K8s overlay, và WireGuard.

<details>
<summary>Đáp án</summary>

MTU = **kích thước tối đa của một gói tin đi qua interface**.

```
Ethernet chuẩn        1500 byte   ← mặc định gần như mọi nơi
K8s overlay (VXLAN)   1450 byte   ← bị trừ 50 byte cho lớp bọc thêm
WireGuard VPN         1420 byte
IPSec VPN             ~1400 byte

TCP tự thoả thuận MSS = MTU - 40 (trừ header IP và TCP)
```

**Ẩn dụ**: MTU là chiều cao tối đa của xe được chui qua hầm.

Đây là [Bài 00](./00-cau-hoi-mo-dau-va-ban-do.md) quay lại: mỗi lớp phong bì tốn chỗ. Overlay của K8s bọc thêm một lớp nữa nên phần dữ liệu thật phải nhỏ đi tương ứng. *(Mục 4)*
</details>

**17.** Giải thích **PMTUD blackhole**: vì sao lỗi MTU lại "im lặng"?

<details>
<summary>Đáp án</summary>

Khi gói quá lớn gặp chặng có MTU nhỏ hơn, router phải gửi lại một gói **ICMP "fragmentation needed"** để báo bên gửi giảm kích thước. Cơ chế này gọi là **Path MTU Discovery**.

Nhưng rất nhiều firewall **chặn sạch ICMP** vì tưởng làm vậy là an toàn → **thông báo không bao giờ về tới nơi** → bên gửi cứ gửi gói lớn, gói cứ bị vứt, **không ai báo lỗi**.

```
Gói nhỏ  (SYN, header HTTP, JSON ngắn)  → lọt qua → mọi thứ "có vẻ ổn"
Gói lớn  (body, file, JSON dài)         → biến mất → treo tới khi timeout
```

Đây cũng là **hệ quả nghiêm trọng nhất** của việc chặn ICMP mà [Bài 06](./06-chuyen-phat-tcp-udp.md) đã cảnh báo. *(Mục 4)*
</details>

**18.** Ping chạy tốt, port mở, nhưng tải file lớn thì treo. Lệnh đầu tiên bạn gõ là gì, và đọc kết quả thế nào?

<details>
<summary>Đáp án</summary>

```bash
ping -M do -s 1472 <host>
```

`-M do` đặt cờ "không được phép chia nhỏ", `-s 1472` cộng 28 byte header thành đúng 1500.

Đọc kết quả:
- **Thành công** → đường đi chịu được MTU 1500, vấn đề nằm chỗ khác.
- **Báo `Frag needed and DF set (mtu = 1450)`** → tìm ra MTU thật ngay.
- **Im lặng rồi timeout, trong khi `ping` thường vẫn chạy** → đúng **PMTUD blackhole**.

Mười giây gõ lệnh này loại trừ được cả một hướng điều tra sai lầm kéo dài hàng giờ. *(Mục 4)*
</details>

**19.** Kể ba cách xử lý lỗi MTU. Cách nào tốt nhất khi bạn làm gateway/VPN và không sửa được đầu kia?

<details>
<summary>Đáp án</summary>

```bash
# Cách 1: hạ MTU của interface cho khớp đường đi
ip link set dev eth0 mtu 1450

# Cách 2: MSS clamping  ← TỐT NHẤT khi làm gateway/VPN
iptables -t mangle -A FORWARD -p tcp --tcp-flags SYN,RST SYN \
  -j TCPMSS --clamp-mss-to-pmtu

# Cách 3: đừng chặn ICMP type 3 code 4 ("fragmentation needed")
```

**Cách 2 tốt nhất** vì nó bảo TCP **tự thoả thuận kích thước nhỏ hơn ngay từ lúc bắt tay** — không phụ thuộc vào việc ICMP có tới được hay không, và không cần đầu kia làm gì cả. *(Mục 4)*
</details>

**20.** Vì sao MTU đặc biệt quan trọng khi lên Kubernetes?

<details>
<summary>Đáp án</summary>

Vì hầu hết **CNI plugin dùng overlay network** và tự hạ MTU xuống 1450 để chừa chỗ cho lớp bọc VXLAN.

Nếu MTU của **node** bị cấu hình sai, bạn gặp đúng triệu chứng "nhỏ chạy, lớn treo" — nhưng **giữa các pod với nhau**.

Và đây là loại sự cố tệ nhất để chẩn đoán: pod khoẻ mạnh, service resolve đúng, port mở, health check xanh — nhưng request có body lớn thì treo. Đi tìm nguyên nhân trong code ứng dụng thì **không bao giờ ra**. *(Mục 4 · nối sang Bài 16)*
</details>

## Checklist bài 14

- [ ] Phân biệt SYN queue và accept queue, đọc được `Recv-Q`/`Send-Q` của socket LISTEN
- [ ] Dùng `nstat` tìm `ListenOverflows` để chứng minh queue đang tràn, thay vì đoán
- [ ] Biết backlog thực tế = min(app xin, somaxconn) — và chỉnh sysctl một mình là vô ích
- [ ] Biết vì sao `limits.conf` không áp cho service systemd, và kiểm tra bằng `/proc/<pid>/limits`
- [ ] Giải thích được TIME_WAIT, ai là người vào TIME_WAIT, và vì sao 60 giây không chỉnh được
- [ ] Tính được trần kết nối mới mỗi giây từ dải ephemeral port
- [ ] Biết vì sao keep-alive mới là cách fix gốc, và nó cứu được ba vấn đề cùng lúc
- [ ] Biết `tcp_tw_recycle` đã bị xoá khỏi kernel và không được dùng
- [ ] Nhận ra triệu chứng lỗi MTU ("nhỏ chạy, lớn treo") và dùng `ping -M do -s` để xác nhận
- [ ] **Lab 1**: tự tạo ra TIME_WAIT và tính được trần của máy mình
- [ ] **Lab 2** *(nâng cao)*: tái hiện triệu chứng MTU blackhole

---

⬅️ [Bài 13 — Mạng trên cloud](./13-mang-tren-cloud.md) · [📚 Mục lục](./README.md) · [Bài 15 — HTTP khi vận hành](./15-http-khi-van-hanh.md) ➡️
