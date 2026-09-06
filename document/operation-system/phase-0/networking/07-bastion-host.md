# Bài 07 — Bastion host — cổng vào hạ tầng

> **Bộ tài liệu**: Phase 0 → [Networking](./README.md) · **Thời lượng**: ~90 phút
> **Bài trước**: [Bài 06](./06-ssh.md) · **Bài tiếp**: [Bài 08](./08-dns.md)

Bài này là ứng dụng trực tiếp của [Bài 06](./06-ssh.md) vào một kiến trúc thật. Làm xong bài này bạn có mô hình truy cập hạ tầng dùng được cho công ty thật, không phải mô hình đồ chơi.

## Học xong bài này bạn sẽ

- Hiểu vì sao không nên cho server nào expose SSH ra internet
- Setup `ProxyJump` để vào server nội bộ bằng đúng một lệnh
- Giải thích được vì sao ProxyJump an toàn hơn agent forwarding
- Biết hướng đi hiện đại: bỏ hẳn bastion, dùng Session Manager

---

**Vấn đề bạn sẽ gặp**: Có 10 server trong mạng nội bộ, tất cả đều expose SSH ra internet → bề mặt tấn công lớn. Hoặc công ty yêu cầu audit tất cả access vào hạ tầng.

> **Hình dung**: Bastion host giống **cổng bảo vệ duy nhất** vào khu chung cư bảo mật. Tất cả khách muốn vào đều phải qua cổng này — bảo vệ kiểm tra, ghi danh sách. Các toà nhà bên trong (server nội bộ) không có cửa trực tiếp ra ngoài đường.

## Tại sao cần Bastion Host?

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

## Tình huống 1: Setup Bastion Host cơ bản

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

## Tình huống 2: Vì sao ProxyJump thay thế Agent Forwarding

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

## Tình huống 3: Database access qua SSH Tunnel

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

## Tình huống 4: Audit log — ai vào lúc mấy giờ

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

## `[Cloud]` Bastion kiểu mới — AWS Session Manager (không cần mở port SSH)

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

## Checklist bài 07

- [ ] Giải thích được tại sao cần bastion host
- [ ] Setup được `ProxyJump` để SSH qua bastion bằng 1 lệnh
- [ ] Giải thích được vì sao ProxyJump an toàn hơn agent forwarding
- [ ] Mở được tunnel tới database production qua bastion và biết vì sao cần `ExitOnForwardFailure`

---

⬅️ [Bài 06 — SSH — kết nối server an toàn](./06-ssh.md) · [📚 Mục lục](./README.md) · [Bài 08 — DNS — phân giải tên miền](./08-dns.md) ➡️
