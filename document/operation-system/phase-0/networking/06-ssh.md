# Bài 06 — SSH — kết nối server an toàn

> **Bộ tài liệu**: Phase 0 → [Networking](./README.md) · **Thời lượng**: ~2 tiếng
> **Bài trước**: [Bài 05](./05-firewall-va-conntrack.md) · **Bài tiếp**: [Bài 07](./07-bastion-host.md)

Đây là thứ đầu tiên bạn dùng khi có server, và với production thường là **cách duy nhất** để vào. Bài này dài nhưng phần lớn là làm theo từng bước — mở terminal ra làm song song.

## Học xong bài này bạn sẽ

- Tạo key pair, đẩy lên server, tắt hẳn đăng nhập bằng password
- Quản lý nhiều server bằng `~/.ssh/config` thay vì gõ tay
- Dùng SSH tunnel để chọc vào service trong mạng nội bộ
- Không bao giờ tự khoá mình ra khỏi server

---

**Vấn đề bạn sẽ gặp**: Đây là thứ đầu tiên bạn dùng khi có server. SSH là cách duy nhất để vào server production. Cần hiểu để không bị lock out, bảo mật đúng cách, và setup automation.

> **Hình dung**: SSH giống **két sắt có 2 chìa khoá**. Chìa khoá riêng (private key) bạn giữ, chìa khoá công khai (public key) bạn để lại trên server. Khi kết nối, server thử mã hoá thứ gì đó bằng public key của bạn — nếu bạn giải mã được bằng private key → chứng minh bạn là người có cặp khoá đó mà không cần gửi password qua mạng.

## Cơ chế hoạt động của SSH key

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

## Tình huống 1: Setup SSH key lần đầu (từng bước)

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

## Tình huống 2: Quản lý nhiều server với SSH Config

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
    ProxyJump bastion          # đi qua bastion host (xem Bài 07)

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

## Tình huống 3: SSH Agent — không phải nhập passphrase mỗi lần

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

## Tình huống 4: SCP và SFTP — Copy file lên/xuống server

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

## Tình huống 5: SSH Tunnel — Port forwarding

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

## Tình huống 6: Bị lock out khỏi server — phòng tránh và xử lý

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

# Option 2: AWS Systems Manager Session Manager (xem Bài 07)
# → Hoạt động qua SSM agent, không cần port 22

# Option 3: Rescue mode / Recovery mode
# → Reboot server vào recovery mode, mount disk, sửa /etc/ssh/sshd_config

# Option 4: Nếu có user khác với key khác còn vào được
ssh other_user@server
sudo nano /etc/ssh/sshd_config
```

## SSH Security — Những thứ phải làm trên mọi server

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

## Checklist bài 06

- [ ] Tạo SSH key pair, copy lên server, disable password login
- [ ] Luôn chạy `sshd -t` trước khi reload, hiểu vì sao nó quan trọng hơn reload/restart
- [ ] Viết được `~/.ssh/config` cho 3+ server
- [ ] Setup được SSH tunnel để access database từ máy local
- [ ] Biết ít nhất 2 cách vào lại server khi đã bị lock out

---

⬅️ [Bài 05 — Firewall và bảng conntrack](./05-firewall-va-conntrack.md) · [📚 Mục lục](./README.md) · [Bài 07 — Bastion host — cổng vào hạ tầng](./07-bastion-host.md) ➡️
