# Networking từ gốc — Zero to Production

> Cách đọc file này: mỗi phần bắt đầu bằng **tình huống thực tế** bạn sẽ gặp,
> sau đó là cách xử lý từng bước. Lý thuyết chỉ xuất hiện để giải thích tại sao.

---

## Mục lục

1. [TCP/IP — Nền tảng](#1-tcpip--nền-tảng)
2. [SSH — Kết nối server an toàn](#2-ssh--kết-nối-server-an-toàn)
3. [Bastion Host — Cổng vào hạ tầng](#3-bastion-host--cổng-vào-hạ-tầng)
4. [DNS — Phân giải tên miền](#4-dns--phân-giải-tên-miền)
5. [HTTP — Giao thức web](#5-http--giao-thức-web)
6. [TLS/SSL — Bảo mật kết nối](#6-tlsssl--bảo-mật-kết-nối)
7. [Load Balancer — Phân tải](#7-load-balancer--phân-tải)
8. [Công cụ debug network](#8-công-cụ-debug-network)

---

## 1. TCP/IP — Nền tảng

**Vấn đề bạn sẽ gặp**: "Connection refused", "Connection timed out", "Broken pipe" — ba lỗi này xuất hiện hàng ngày. Không hiểu TCP thì debug mò mẫm mãi không ra.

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
> Bước 2 (SYN-ACK) chỉ xác nhận server→client hoạt động.
> Bước 3 (ACK) mới xác nhận client→server cũng nhận được.
> Thiếu bước 3 → server không biết client có nghe thấy mình không.

### Phân biệt 3 lỗi connection phổ biến nhất

**"Connection refused"** → Server đang nói "không có ai ở đây":
```
Nguyên nhân:
  1. App chưa start (port chưa được listen)
  2. App bind sai địa chỉ (bind 127.0.0.1 thay vì 0.0.0.0)
  3. Firewall reject packet (trả về RST)

Debug:
  ss -tlnp | grep <port>    # có ai đang listen port này không?
  # Nếu không có → app chưa chạy hoặc bind sai port
```

**"Connection timed out"** → Packet bị nuốt, không ai trả lời:
```
Nguyên nhân:
  1. Firewall DROP packet (không reject, chỉ im lặng)
  2. Server quá tải, SYN queue đầy
  3. Sai IP/hostname — packet đi nhầm chỗ
  4. Network issue giữa 2 bên

Debug:
  ping <host>               # host có reachable không?
  traceroute <host>         # packet đi tới đâu bị mất?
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

> **Hình dung**: Sau khi cuộc gọi kết thúc, bạn không bỏ máy ngay mà đợi 30 giây phòng người kia gọi lại vì chưa nghe rõ câu cuối. TIME_WAIT là khoảng "đợi an toàn" đó — mỗi connection đóng đều tốn 1 port trong 60 giây.

```bash
# Kiểm tra có đang bị TIME_WAIT problem không
ss -s
# TIME-WAIT: 28000  ← nếu gần 28231 (max ephemeral ports) là có vấn đề

# Xem range ephemeral port
cat /proc/sys/net/ipv4/ip_local_port_range
# 32768   60999  → 28231 ports

# Fix khi bị hết port
# /etc/sysctl.conf
net.ipv4.tcp_tw_reuse = 1                    # tái dùng TIME_WAIT socket
net.ipv4.ip_local_port_range = 1024 65535    # mở rộng range

sysctl -p    # apply ngay
```

**Case thực tế**: Microservice gọi downstream 1000 req/s, mỗi request tạo connection mới → sau 30s tích lũy 30.000 TIME_WAIT → hết port → "Cannot assign requested address". Fix: bật `tcp_tw_reuse` + dùng connection pool.

---

## 2. SSH — Kết nối server an toàn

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
echo "paste_public_key_here" >> ~/.ssh/authorized_keys
chmod 700 ~/.ssh
chmod 600 ~/.ssh/authorized_keys
```

**Bước 3** — Test kết nối:
```bash
ssh user@server_ip
# Lần đầu hỏi "Are you sure you want to continue connecting?"
# → Yes → lưu fingerprint vào ~/.ssh/known_hosts
```

**Bước 4** — Tắt đăng nhập bằng password (bảo mật):
```bash
# Trên server, sửa /etc/ssh/sshd_config
PasswordAuthentication no
PubkeyAuthentication yes

# Reload SSH (ĐỪNG restart — mất connection)
systemctl reload sshd

# Test trên tab terminal MỚI trước khi đóng tab cũ
ssh user@server_ip   # nếu vào được bằng key → ok
```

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
    ProxyJump bastion          # đi qua bastion host (xem phần 3)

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
# → Tất cả traffic browser đi qua bastion (bypass firewall)

# Giữ tunnel chạy background
ssh -fNL 5433:db-server:5432 bastion
# -f: background
# -N: không chạy command (chỉ tunnel)
```

### Tình huống 6: Bị lock out khỏi server — phòng tránh và xử lý

**Phòng tránh** (làm trước khi cấu hình SSH):
```bash
# 1. Luôn giữ 1 terminal session đang mở khi sửa sshd_config
# 2. Test reload thay vì restart
systemctl reload sshd    # không ngắt connection hiện tại
# 3. Dùng tmux/screen để session không bị kill nếu disconnect
```

**Xử lý khi bị lock out**:
```bash
# Option 1: Cloud provider console (AWS EC2 Instance Connect, GCP Serial Console)
# → Không qua SSH, vào thẳng console

# Option 2: Rescue mode / Recovery mode
# → Reboot server vào recovery mode, mount disk, sửa /etc/ssh/sshd_config

# Option 3: Nếu có user khác với key khác còn vào được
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

# 5. Giới hạn thử đăng nhập
MaxAuthTries 3

# 6. Idle timeout
ClientAliveInterval 300    # gửi keepalive mỗi 5 phút
ClientAliveCountMax 2      # 2 lần không reply → disconnect (10 phút idle)

# Reload sau khi sửa
systemctl reload sshd
```

---

## 3. Bastion Host — Cổng vào hạ tầng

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

# Chỉ cho phép forward, không chạy gì thêm
AllowAgentForwarding yes    # cho phép forward SSH agent
AllowTcpForwarding yes      # cho phép port forwarding

# Không cần chạy app gì trên bastion
# Minimal packages installed
```

**Bước 2** — Cấu hình firewall trên các server nội bộ:
```bash
# Trên App Server: chỉ nhận SSH từ Bastion
ufw allow from 10.0.0.10 to any port 22
ufw deny 22
ufw enable
```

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

### Tình huống 2: SSH Agent Forwarding — dùng key local trên server

Vấn đề: Server A cần SSH vào Server B nhưng private key ở máy local, không muốn copy key lên server.

```bash
# Agent Forwarding: "mượn" key của máy local khi đang SSH vào server
ssh -A bastion
# Từ trong bastion: ssh app-server  (dùng key từ máy local)

# Cấu hình trong SSH config
Host bastion
    ForwardAgent yes

# CẢNH BÁO: Chỉ dùng ForwardAgent với server bạn tin tưởng
# Root trên server đó có thể dùng agent của bạn để SSH đi nơi khác
```

### Tình huống 3: Database access qua SSH Tunnel

Developer cần dùng GUI tool (TablePlus, DataGrip) để query database production.

```bash
# Bước 1: Tạo tunnel
ssh -fNL 15432:db-server:5432 bastion
# -f: chạy background
# -N: không execute command
# 15432: port local
# db-server:5432: đích (tính từ phía bastion)

# Bước 2: Kết nối bằng GUI tool
# Host: localhost
# Port: 15432
# → Traffic: Máy local → Bastion → DB Server

# Bước 3: Khi xong, kill tunnel
ps aux | grep "ssh -fNL"
kill <pid>

# Cách gọn hơn: dùng SSH config
Host db-tunnel
    HostName db-server
    User ubuntu
    ProxyJump bastion
    LocalForward 15432 localhost:5432
    ExitOnForwardFailure yes
```

### Tình huống 4: Audit log — ai vào lúc mấy giờ

```bash
# Trên Bastion server
# Xem log SSH login
journalctl -u sshd --since "today"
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

### AWS/Cloud Bastion — Session Manager (không cần SSH port mở)

```bash
# AWS Systems Manager Session Manager
# Không cần mở port 22 ra internet
# Audit tất cả sessions trong CloudTrail

# Cài AWS CLI + Session Manager plugin
aws ssm start-session --target i-1234567890abcdef0

# Port forwarding qua SSM
aws ssm start-session \
  --target i-1234567890abcdef0 \
  --document-name AWS-StartPortForwardingSession \
  --parameters '{"portNumber":["5432"],"localPortNumber":["15432"]}'
```

---

## 4. DNS — Phân giải tên miền

**Vấn đề bạn sẽ gặp**: Đổi DNS record nhưng mãi không có hiệu lực. Service không kết nối được dù server vẫn chạy. Deploy xong bị "Could not resolve host".

> **Hình dung**: DNS như **danh bạ điện thoại toàn cầu**. Bạn nhớ tên "google.com" (dễ nhớ), DNS tra ra số điện thoại "142.250.185.46" (IP) để gọi. TTL là "hạn sử dụng của tờ danh bạ đã photo" — dù số điện thoại thay đổi, bạn vẫn gọi số cũ cho đến khi tờ danh bạ hết hạn.

### DNS Resolution — Từng bước diễn ra gì

```
Bạn gõ "api.example.com" trên browser:

Bước 1: Kiểm tra cache local
  → Browser cache (vài giây)
  → OS cache (/etc/hosts, systemd-resolved)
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

### Tình huống 1: Đổi DNS record — tại sao chưa có hiệu lực?

```bash
# Kiểm tra TTL hiện tại của record
dig api.example.com +noall +answer
# api.example.com.  300  IN  A  10.0.1.100
#                   ↑
#                  TTL = 300 giây còn lại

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

### Tình huống 2: Debug DNS trong container / server

```bash
# Xem server đang dùng DNS nào
cat /etc/resolv.conf
# nameserver 127.0.0.53   → systemd-resolved
# nameserver 10.0.0.2     → VPC DNS (AWS/GCP)

# Flush DNS cache
systemd-resolve --flush-caches          # Ubuntu 20.04+
resolvectl flush-caches                 # Ubuntu 22.04+

# Trace đường đi DNS đầy đủ
dig api.example.com +trace

# Kiểm tra reverse DNS (IP → domain, quan trọng cho email)
dig -x 10.0.1.100

# Kiểm tra MX record (email)
dig example.com MX
```

### Tình huống 3: /etc/hosts — Override DNS cục bộ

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

---

## 5. HTTP — Giao thức web

**Vấn đề bạn sẽ gặp**: API trả về 502, 503, 504 không biết do đâu. Response chậm không biết bottleneck ở bước nào. Cần debug request/response mà không có source code.

> **Hình dung**: HTTP như **hệ thống đặt món ở nhà hàng**. Client (khách) gọi món (request), server (bếp) nấu xong bưng lên (response). HTTP/1.1 = 1 bồi bàn phục vụ 1 bàn, chờ món 1 xong mới gọi món 2. HTTP/2 = bồi bàn mang nhiều món cùng lúc. HTTP/3 = bồi bàn chạy trên làn đường riêng không bị tắc.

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
  301 Moved Permanently → SEO redirect, browser cache mãi mãi
  302 Found             → redirect tạm thời
  304 Not Modified      → "dùng cache đi, không có gì mới"

4xx — Lỗi từ phía Client
  400 Bad Request    → input sai format
  401 Unauthorized   → chưa đăng nhập / token hết hạn
  403 Forbidden      → đã đăng nhập nhưng không có quyền
  404 Not Found      → resource không tồn tại
  409 Conflict       → duplicate (tạo user với email đã tồn tại)
  422 Unprocessable  → validate fail (email sai format)
  429 Too Many Req   → bị rate limit

5xx — Lỗi từ phía Server
  500 Internal Error → bug trong server, xem log ngay
  502 Bad Gateway    → nginx nhận được request nhưng upstream (app) lỗi
  503 Unavailable    → server quá tải hoặc đang maintenance
  504 Gateway Timeout → upstream không response kịp timeout
```

**Phân biệt 502 vs 503 vs 504**:
```
502: nginx kết nối được tới app server nhưng app trả về response lỗi
     → App crash, app đang restart, app trả về garbage

503: nginx không kết nối được tới app server
     → App chưa start, health check fail, không có server healthy trong upstream

504: nginx kết nối được nhưng app xử lý quá lâu, vượt timeout
     → Slow query, external API timeout, deadlock trong app
```

### Tình huống 3: Điều tra 504 Gateway Timeout

```bash
# Bước 1: Xem nginx log
tail -f /var/log/nginx/access.log
# 10.0.1.1 - - [21/Apr] "GET /api/orders" 504 0 "-" "curl" upstream_response_time: 60.001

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
# Xem thread dump (Java)
kill -3 <pid>          # gửi SIGQUIT → in thread dump vào log

# Xem goroutine dump (Go)
kill -SIGABRT <pid>    # hoặc expose /debug/pprof endpoint
```

---

## 6. TLS/SSL — Bảo mật kết nối

**Vấn đề bạn sẽ gặp**: HTTPS bị lỗi "certificate expired", "SSL handshake failed", "certificate is not trusted". Cần hiểu để debug và không bị outage vì cert hết hạn.

> **Hình dung**: TLS giống **nói chuyện qua ống truyền âm thanh được mã hoá**. Trước hết cần xác minh đang nói đúng người — Certificate là CMND do cơ quan có thẩm quyền (CA) cấp. Sau khi verify, 2 bên thoả thuận "mật mã" mà không cần truyền qua mạng (chỉ truyền đủ thông tin để cả 2 tự tính ra mật mã giống nhau).

### TLS Handshake — Diễn ra gì trong 100ms đầu

```
1. Client Hello:
   "Tôi support TLS 1.3, cipher: AES-256-GCM"

2. Server Hello + Certificate:
   "Dùng TLS 1.3 + AES-256-GCM.
    Đây là certificate của tôi (ký bởi Let's Encrypt)"

3. Client kiểm tra certificate:
   - Còn hạn không? (notBefore < now < notAfter)
   - Hostname khớp không? (CN hoặc SAN)
   - Chain hợp lệ không? (ký bởi CA tin tưởng)

4. Key Exchange (ECDHE):
   Cả hai tính ra shared secret mà không cần truyền qua mạng

5. Finished:
   Gửi MAC để xác nhận, bắt đầu encrypt data
```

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

**Lỗi: "hostname mismatch"**
```bash
# Cert cấp cho www.example.com nhưng bạn đang dùng api.example.com
# Kiểm tra SAN
openssl x509 -noout -text -in cert.pem | grep -A1 "Subject Alternative Name"
# DNS:www.example.com  ← không có api.example.com → lỗi

# Fix: cấp cert mới bao gồm tất cả subdomains
certbot certonly -d example.com -d www.example.com -d api.example.com
```

**Lỗi: "incomplete certificate chain"**
```bash
# Server chỉ gửi leaf cert, thiếu intermediate cert
# Browser tự fetch intermediate (thường OK)
# Nhưng curl, API client thường không → lỗi

# Kiểm tra chain
openssl s_client -connect api.example.com:443 -showcerts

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

# Nginx config tốt nhất sau khi có cert:
server {
    listen 443 ssl http2;
    server_name example.com;

    ssl_certificate     /etc/letsencrypt/live/example.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/example.com/privkey.pem;

    # Chỉ TLS 1.2 và 1.3
    ssl_protocols TLSv1.2 TLSv1.3;

    # Redirect HTTP → HTTPS
}
server {
    listen 80;
    server_name example.com;
    return 301 https://$host$request_uri;
}
```

---

## 7. Load Balancer — Phân tải

**Vấn đề bạn sẽ gặp**: App chạy 1 server, deploy mới thì phải downtime. Scale không được vì 1 server không đủ. Cần HA (High Availability).

> **Hình dung**: Load balancer như **lễ tân bệnh viện đông bệnh nhân**. Thay vì tất cả xô vào 1 bác sĩ, lễ tân phân luồng vào các phòng. L4 LB = lễ tân nhìn số phòng (port) để phân. L7 LB = lễ tân đọc tờ khai bệnh (HTTP headers, URL path) để phân đúng chuyên khoa.

### Nginx làm Load Balancer — từng bước

**Bước 1** — Cấu hình upstream (backend servers):
```nginx
# /etc/nginx/sites-available/myapp

upstream backend {
    # Round robin (mặc định): lần lượt 1-2-3-1-2-3
    server 10.0.1.10:8080;
    server 10.0.1.11:8080;
    server 10.0.1.12:8080;

    # Health check thụ động: tự mark down nếu fail
    # max_fails=3: 3 lần fail liên tiếp → mark down
    # fail_timeout=30s: giữ mark down 30 giây, rồi thử lại
    server 10.0.1.10:8080 max_fails=3 fail_timeout=30s;
}

server {
    listen 80;
    server_name api.example.com;

    location / {
        proxy_pass http://backend;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;

        # Timeouts
        proxy_connect_timeout 5s;
        proxy_read_timeout 60s;
    }
}
```

**Bước 2** — Chọn algorithm phù hợp:
```nginx
upstream backend {
    # Least connections (tốt hơn round-robin khi request duration khác nhau)
    least_conn;
    server 10.0.1.10:8080;
    server 10.0.1.11:8080;
}

upstream backend {
    # IP Hash (sticky session: cùng IP luôn vào cùng server)
    ip_hash;
    server 10.0.1.10:8080;
    server 10.0.1.11:8080;
}
```

### Tình huống: Zero-downtime deploy

```bash
# Có 3 server: A, B, C. Deploy lần lượt từng server.

# Bước 1: Remove server A khỏi load balancer
# Nginx: mark down thủ công
# upstream backend {
#     server 10.0.1.10:8080 down;   ← thêm "down"
#     server 10.0.1.11:8080;
#     server 10.0.1.12:8080;
# }
nginx -s reload

# Bước 2: Chờ request đang xử lý trên A xong (drain)
# Xem active connections
ss -tnp | grep ':8080' | grep ESTABLISHED | wc -l

# Bước 3: Deploy lên A
ssh A "systemctl stop myapp && deploy.sh && systemctl start myapp"

# Bước 4: Health check A
curl http://10.0.1.10:8080/health

# Bước 5: Add A trở lại
# Bỏ "down", reload nginx

# Bước 6: Lặp lại cho B, C
```

### Health Check Endpoint — phải có trong mọi app

```
GET /health → 200 OK nếu app sẵn sàng nhận traffic

Nên kiểm tra:
- App process đang chạy ✓
- Kết nối được database ✓
- Kết nối được cache ✓
- Không ở trạng thái "draining" ✓

Không nên:
- Chạy query nặng (health check gọi rất thường xuyên)
- Kiểm tra external service không quan trọng
```

---

## 8. Công cụ debug network

### Quy trình debug 5 bước khi network có vấn đề

```
Bước 1: Tầng 3 (IP) — Host có reachable không?
  ping <host>

Bước 2: Tầng 4 (TCP) — Port có mở không?
  nc -zv <host> <port>
  telnet <host> <port>

Bước 3: Tầng 7 (App) — Service có respond không?
  curl -v http://<host>:<port>/health

Bước 4: DNS — Tên miền có resolve đúng không?
  dig <hostname>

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

# === tcpdump — capture packet ===
tcpdump -i eth0 port 80                    # capture HTTP
tcpdump -i eth0 host 10.0.1.10            # capture theo IP
tcpdump -i eth0 -w /tmp/capture.pcap      # save để mở bằng Wireshark
tcpdump -i eth0 'tcp[13] & 4 != 0'        # chỉ RST packets (connection bị reset)

# === netcat — Swiss Army Knife ===
nc -zv 10.0.1.10 5432       # test port 5432 có mở không
nc -l 8888                  # listen trên port 8888 (debug)
nc 10.0.1.10 8888           # connect tới server vừa listen

# === mtr — traceroute realtime ===
mtr api.example.com
# Xem: Loss%, Avg latency từng hop
# Hop nào bắt đầu có loss → network issue ở đó

# === nmap — scan port ===
nmap -p 80,443,8080 10.0.1.10        # scan port cụ thể
nmap -p 1-1000 10.0.1.10             # scan range

# === iptraf-ng / iftop — bandwidth realtime ===
iftop -i eth0       # bandwidth theo connection
iftop -n            # không resolve hostname (nhanh hơn)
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

# Bước 3: Nếu timeout, kiểm tra firewall
# Trên server B:
iptables -L -n | grep 8080
ufw status | grep 8080

# Bước 4: Nếu refused, kiểm tra service B
ssh B "ss -tlnp | grep 8080"
# Không có → service chưa start
ssh B "systemctl status service-b"

# Bước 5: Service start rồi nhưng vẫn refused?
ssh B "ss -tlnp | grep 8080"
# Local Address: 127.0.0.1:8080 → chỉ bind localhost, không nhận external!
# Fix: đổi bind address thành 0.0.0.0 trong config service B
```

---

## Checklist hoàn thành Phase 0.2

**TCP/IP**
- [ ] Phân biệt được "Connection refused" vs "Connection timed out" — đọc xong biết ngay debug ở đâu
- [ ] Giải thích được TIME_WAIT, khi nào thành vấn đề và cách fix

**SSH**
- [ ] Tạo SSH key pair, copy lên server, disable password login
- [ ] Viết được `~/.ssh/config` cho 3+ server
- [ ] Setup SSH tunnel để access database qua bastion
- [ ] Biết cách phòng tránh bị lock out khỏi server

**Bastion Host**
- [ ] Giải thích được tại sao cần bastion host
- [ ] Setup được `ProxyJump` để SSH qua bastion bằng 1 lệnh
- [ ] Access được database qua SSH tunnel

**DNS**
- [ ] Debug được "tại sao đổi DNS mà chưa có hiệu lực"
- [ ] Biết quy trình đúng khi cần migrate DNS (giảm TTL trước)

**HTTP & TLS**
- [ ] Dùng `curl -w` để tìm bottleneck (DNS, TCP, TLS, hay server processing)
- [ ] Đọc HTTP status code và biết ngay debug phía nào (client hay server)
- [ ] Debug được lỗi SSL certificate (expired, hostname mismatch, incomplete chain)

**Load Balancer**
- [ ] Cấu hình nginx upstream với health check
- [ ] Thực hiện được zero-downtime deploy

**Công cụ**
- [ ] Thực hiện được quy trình 5 bước debug network issue
- [ ] Dùng được `tcpdump` để capture và phân tích packet
