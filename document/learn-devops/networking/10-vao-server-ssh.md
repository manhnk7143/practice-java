# Bài 10 — Vào server: SSH

> **Bộ tài liệu**: [Networking document](./README.md) · **Thời lượng**: ~2 tiếng
> **Bài trước**: [Bài 09 — Người gác cổng: firewall và conntrack](./09-nguoi-gac-cong-firewall.md) · **Bài tiếp**: [Bài 11 — Cổng vào hạ tầng: bastion host](./11-cong-vao-ha-tang-bastion.md)
>
> **Lab**: 💻 phần lớn chạy trên máy bạn. Có một VM để thực hành đầy đủ thì tốt nhất.

---

## Câu hỏi mở đầu

Bạn tạo SSH key đúng chuẩn, copy lên server đúng chỗ. Nhưng khi kết nối, server vẫn **hỏi password**.

**Key đúng, đường dẫn đúng. Vậy tại sao nó không dùng key?**

Câu hỏi thứ hai đáng sợ hơn: bạn sửa `sshd_config` để tắt đăng nhập bằng password, chạy `systemctl reload ssh`, phiên hiện tại vẫn chạy ngon. Bạn đóng terminal.

**Sáng hôm sau không ai vào được server nữa. Chuyện gì đã xảy ra, và làm sao để nó không bao giờ xảy ra?**

---

## Chỗ này nằm đâu trong hệ thống bưu chính

> Tới đây bạn đã biết cách **gửi thư** tới một toà nhà. Bài này là lúc bạn có **chìa khoá riêng để bước vào phòng máy chủ** — và học cách không tự khoá mình bên ngoài.
>
> **Ẩn dụ két sắt hai chìa**: chìa khoá riêng (private key) bạn giữ, chìa khoá công khai (public key) để lại trên server. Khi kết nối, server thử mã hoá một câu đố bằng public key — bạn giải được bằng private key thì chứng minh được mình là chủ, **mà không cần gửi mật khẩu qua mạng**.

---

## Học xong bài này bạn sẽ

- Tạo key pair, đẩy lên server, tắt hẳn đăng nhập bằng password
- Quản lý nhiều server bằng `~/.ssh/config` thay vì gõ tay mỗi lần
- Dùng SSH tunnel để chọc vào service trong mạng nội bộ
- **Không bao giờ tự khoá mình ra khỏi server** — kỹ năng đáng giá nhất của bài

---

## 1. Cơ chế hoạt động của SSH key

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

> → SSH trả lời câu hỏi **AI?** ở mức con người: *ai là người đang gõ lệnh trên máy này?*

---

## 2. Setup SSH key lần đầu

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

> **💡 Đây là câu trả lời cho câu hỏi mở đầu thứ nhất.** Quyền `700`/`600` không phải làm cho đẹp: sshd bật `StrictModes` mặc định sẽ **từ chối key** nếu thư mục hay file có quyền rộng hơn. Key đúng mà vẫn bị hỏi password thì kiểm tra chỗ này đầu tiên (`/var/log/auth.log` sẽ ghi rõ "bad ownership or modes").

**Bước 3** — Test kết nối:
```bash
ssh user@server_ip
# Lần đầu hỏi "Are you sure you want to continue connecting?"
# → Yes → lưu fingerprint vào ~/.ssh/known_hosts

# Khi cần xem chi tiết vì sao không vào được
ssh -v user@server_ip     # -vvv để chi tiết hơn nữa
```

**Bước 4** — Tắt đăng nhập bằng password:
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

> **💡 Đây là câu trả lời cho câu hỏi mở đầu thứ hai — và là điều quan trọng nhất của cả bài.**
>
> Nhiều tài liệu khuyên *"dùng reload thay vì restart để không mất connection"*. Thực tế phiên SSH đang mở do **process con** phục vụ, nên restart cũng không cắt phiên hiện tại. Thứ giết bạn là **config sai cú pháp**: daemon không load được, phiên cũ vẫn sống nhưng **mọi kết nối mới đều hỏng**. Bạn đóng terminal là mất server.
>
> `sshd -t` chặn đúng rủi ro đó. Đừng bao giờ reload mà không chạy nó trước.

---

## 3. Quản lý nhiều server với SSH config

Khi có 5+ server, gõ `ssh user@192.168.1.100` mãi rất tốn thời gian.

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
    ProxyJump bastion          # đi qua bastion host (xem Bài 11)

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

> **⚠️ Bẫy về thứ tự**: trong SSH config, **giá trị đầu tiên khớp sẽ thắng** — khác với đa số file config khác. Vì vậy `Host *` phải đặt **cuối file**; đặt đầu file thì nó ghi đè mọi thứ bên dưới và bạn sẽ debug rất lâu.

---

## 4. SSH Agent — không phải nhập passphrase mỗi lần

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

---

## 5. Copy file: SCP và rsync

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

---

## 6. SSH Tunnel — chọc vào mạng nội bộ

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

> **Bẫy phân giải tên**: trong `-L 5433:db-server:5432`, tên `db-server` được **phía bastion phân giải**, không phải máy bạn. Nên dùng tên/IP mà **bastion** nhìn thấy được — đây là chỗ [Bài 04](./04-danh-ba-dns.md) quay lại: hai máy khác nhau có thể phân giải cùng một tên ra hai kết quả khác nhau.

---

## 7. Bị lock out — phòng tránh và xử lý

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

> **💡 Mẹo "cầu chì" ở bước 5 đáng để thuộc lòng.** Nó biến một thay đổi không thể hoàn tác thành một thay đổi tự động hoàn tác nếu bạn không xác nhận. Dùng được cho cả `sshd_config` lẫn `ufw` ở [Bài 09](./09-nguoi-gac-cong-firewall.md).

**Xử lý khi đã bị lock out**:
```bash
# Option 1: Cloud provider console (AWS EC2 Instance Connect, GCP Serial Console)
# → Không qua SSH, vào thẳng console

# Option 2: AWS Systems Manager Session Manager (xem Bài 11)
# → Hoạt động qua SSM agent, không cần port 22

# Option 3: Rescue mode / Recovery mode
# → Reboot server vào recovery mode, mount disk, sửa /etc/ssh/sshd_config

# Option 4: Nếu có user khác với key khác còn vào được
ssh other_user@server
sudo nano /etc/ssh/sshd_config
```

---

## 8. Hardening — làm trên mọi server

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

## 🔬 LAB — Tự tạo key và hiểu vì sao nó hoạt động

💻 *Phần 1 chạy trên máy bạn. Phần 2 cần một VM.*

### Phần 1 — Nhìn vào cặp khoá

```bash
# Tạo một cặp key riêng cho lab, không đụng key thật của bạn
ssh-keygen -t ed25519 -f ~/.ssh/lab_key -C "lab" -N ""

ls -l ~/.ssh/lab_key*
# -rw------- lab_key       ← private, quyền 600
# -rw-r--r-- lab_key.pub   ← public, ai đọc cũng được

cat ~/.ssh/lab_key.pub     # ngắn, một dòng — đây là thứ copy lên server
wc -c ~/.ssh/lab_key ~/.ssh/lab_key.pub
```

**💡 Nhận ra điều gì chưa?** Public key **cố tình để ai cũng đọc được** — nó không phải bí mật. Bí mật duy nhất là file kia, và nó **không bao giờ rời máy bạn**, kể cả lúc đăng nhập.

```bash
# Xem fingerprint — thứ server dùng để nhận diện key
ssh-keygen -lf ~/.ssh/lab_key.pub
```

### Phần 2 — Tự tay tái hiện lỗi "key đúng mà vẫn hỏi password"

⚙️ *Cần một VM.*

```bash
# TRÊN VM — cài key rồi cố tình đặt sai quyền
mkdir -p ~/.ssh && chmod 700 ~/.ssh
# (dán public key vào ~/.ssh/authorized_keys)
chmod 666 ~/.ssh/authorized_keys      # ← CỐ TÌNH SAI: quá rộng
```

```bash
# TRÊN MÁY BẠN
ssh -i ~/.ssh/lab_key -o PreferredAuthentications=publickey user@VM_IP
# → Permission denied (publickey)
```

```bash
# TRÊN VM — xem sshd nói gì
sudo tail -20 /var/log/auth.log | grep -i "bad ownership\|Authentication refused"
# → "Authentication refused: bad ownership or modes for file ..."

# Sửa lại
chmod 600 ~/.ssh/authorized_keys
```

**💡 sshd đã nói thẳng nguyên nhân trong log** — nhưng phía client chỉ thấy `Permission denied` chung chung. Bài học lớn hơn cả SSH: **khi client báo lỗi mơ hồ, sự thật nằm trong log của server.**

### Phần 3 — Luyện phản xạ `sshd -t`

```bash
# TRÊN VM — cố tình viết sai cú pháp
sudo cp /etc/ssh/sshd_config /etc/ssh/sshd_config.bak
echo "PasswordAuthentication maybe" | sudo tee -a /etc/ssh/sshd_config

sudo sshd -t
# → /etc/ssh/sshd_config: line NN: Bad yes/no argument: maybe

# Khôi phục
sudo cp /etc/ssh/sshd_config.bak /etc/ssh/sshd_config
sudo sshd -t && echo "config hợp lệ"
```

**💡 Hai giây chạy `sshd -t` vừa cứu bạn khỏi một server không ai vào được.** Nếu bạn reload với config đó, phiên hiện tại vẫn sống — bạn sẽ không hề biết mình vừa làm gì, cho tới khi đóng terminal.

---

## Sai lầm kinh điển

> **1. Reload sshd mà không chạy `sshd -t` trước.**
> Đây là cách mất server phổ biến nhất sau `ufw enable`. Phiên hiện tại vẫn sống nên bạn không nhận ra gì bất thường. Tạo thói quen viết liền một dòng: `sshd -t && systemctl reload ssh`.

> **2. Đặt `Host *` ở đầu `~/.ssh/config`.**
> SSH lấy **giá trị đầu tiên khớp**, nên `Host *` ở đầu sẽ ghi đè toàn bộ cấu hình bên dưới. Triệu chứng: bạn sửa `Host prod` mãi mà không thấy thay đổi gì.

> **3. Copy private key lên server để "tiện nhảy tiếp".**
> Private key phải **không bao giờ** rời máy bạn. Server bị chiếm là toàn bộ hạ tầng bị chiếm theo. Cách đúng là `ProxyJump` — [Bài 11](./11-cong-vao-ha-tang-bastion.md) nói kỹ.

---

## Tự kiểm tra

> Tự trả lời **trước** khi mở đáp án. Cuối mỗi đáp án có ghi mục để bạn quay lại đọc nếu chưa chắc.

**1.** Giải thích cơ chế SSH key. Vì sao private key **không bao giờ cần rời khỏi máy bạn**?

<details>
<summary>Đáp án</summary>

```
Client →  "Tôi muốn vào với key này" (gửi public key fingerprint)
Server →  Kiểm tra ~/.ssh/authorized_keys
Server →  Mã hoá một challenge bằng public key, gửi cho client
Client →  Giải mã bằng private key, gửi lại
Server →  "Đúng rồi, vào đi"
```

Server chỉ cần **đặt ra một câu đố** mà chỉ người giữ private key mới giải được. Bạn chứng minh mình là chủ **bằng cách giải câu đố**, chứ không phải bằng cách đưa chìa khoá ra.

Hệ quả: không cần gửi password qua mạng → **không thể bị sniff**. *(Mục 1)*
</details>

**2.** Vì sao dùng `ed25519` thay vì RSA? Có nên đặt passphrase không?

<details>
<summary>Đáp án</summary>

```bash
ssh-keygen -t ed25519 -C "your_email@example.com"
```

**`ed25519`** là thuật toán hiện đại, **mạnh hơn RSA 2048** trong khi key ngắn hơn nhiều — nhanh hơn và gọn hơn.

**Nên đặt passphrase**: nếu laptop bị lấy, kẻ lấy được file private key vẫn không dùng được. Phiền phức khi phải gõ mỗi lần được giải quyết bằng **ssh-agent** (mục 4) — nhập một lần cho cả phiên. *(Mục 2)*
</details>

**3.** Key đã cài đúng, nhưng SSH vẫn hỏi password. Kiểm tra gì đầu tiên, và bằng chứng nằm ở đâu?

<details>
<summary>Đáp án</summary>

**Quyền của `~/.ssh` và `~/.ssh/authorized_keys` trên server.**

```bash
chmod 700 ~/.ssh
chmod 600 ~/.ssh/authorized_keys
```

sshd bật `StrictModes` mặc định: nếu thư mục rộng hơn `700` hoặc file rộng hơn `600`, nó **im lặng bỏ qua key** và rơi về password. Lý do: file mà người khác ghi được thì không đáng tin.

**Bằng chứng nằm ở `/var/log/auth.log` trên server**:
```
Authentication refused: bad ownership or modes for file ...
```

Phía client dùng `ssh -v` chỉ thấy nó gửi key rồi bị từ chối — **không nói lý do**. Bài học lớn hơn cả SSH: **khi client báo lỗi mơ hồ, sự thật nằm trong log của server.** *(Mục 2 · Lab phần 2)*
</details>

**4.** Vì sao `sshd -t` bảo vệ bạn tốt hơn lời khuyên "dùng reload thay vì restart"?

<details>
<summary>Đáp án</summary>

Vì **restart không hề cắt phiên SSH hiện tại** — phiên đó do một process con phục vụ, độc lập với daemon chính. Nên lời khuyên "reload an toàn hơn restart" gần như vô nghĩa.

Thứ thật sự giết bạn là **config sai cú pháp**: daemon không load được, phiên cũ vẫn sống bình thường nên bạn không nghi ngờ gì, nhưng **mọi kết nối mới đều hỏng**. Bạn chỉ phát hiện khi đã đóng terminal.

`sshd -t` kiểm tra cú pháp **trước khi** áp dụng — đúng vào rủi ro thật.

Tạo thói quen viết liền một dòng: `sshd -t && systemctl reload ssh` *(Mục 2 · Lab phần 3)*
</details>

**5.** Trong `~/.ssh/config`, vì sao `Host *` phải đặt **cuối file**?

<details>
<summary>Đáp án</summary>

Vì SSH lấy **giá trị đầu tiên khớp** — khác với đa số file config khác (thường lấy giá trị cuối cùng).

`Host *` khớp với **mọi** host. Đặt nó ở đầu file thì nó ghi đè toàn bộ cấu hình bên dưới.

**Triệu chứng khi làm sai**: bạn sửa `Host prod` mãi mà không thấy thay đổi gì, và không hiểu tại sao. *(Mục 3)*
</details>

**6.** Viết một khối `~/.ssh/config` cho server nội bộ chỉ vào được qua bastion. Lợi ích so với gõ tay?

<details>
<summary>Đáp án</summary>

```
Host bastion
    HostName 203.0.113.10
    User ubuntu
    IdentityFile ~/.ssh/id_ed25519
    ServerAliveInterval 60

Host db-prod
    HostName 10.0.3.100          # private IP
    User ubuntu
    IdentityFile ~/.ssh/id_ed25519
    ProxyJump bastion            # ← đi qua bastion tự động
```

Giờ chỉ cần `ssh db-prod`, thay vì nhớ IP bastion, nhớ IP đích, và SSH hai lần.

`ServerAliveInterval 60` giữ kết nối không bị firewall/NAT cắt vì idle. *(Mục 3)*
</details>

**7.** `ssh-agent` giải quyết vấn đề gì? Trên macOS làm sao để không phải nhập lại sau khi khởi động máy?

<details>
<summary>Đáp án</summary>

Giải quyết vấn đề: đặt passphrase cho an toàn thì phải gõ **mỗi lần** SSH — rất phiền.

```bash
eval $(ssh-agent)
ssh-add ~/.ssh/id_ed25519    # nhập passphrase 1 lần duy nhất
ssh-add -l                   # kiểm tra key đã load
```

**Trên macOS**, lưu vĩnh viễn vào Keychain:
```bash
ssh-add --apple-use-keychain ~/.ssh/id_ed25519
```
Kèm trong `~/.ssh/config`:
```
Host *
    UseKeychain yes
    AddKeysToAgent yes
``` *(Mục 4)*
</details>

**8.** Trong rsync, `./src/` và `./src` khác nhau thế nào? Nhầm thì ra kết quả gì?

<details>
<summary>Đáp án</summary>

- **`./src/`** (có dấu `/`) → copy **nội dung bên trong** thư mục src
- **`./src`** (không có `/`) → copy **cả thư mục src** vào đích

Nhầm chỗ này là ra `/opt/myapp/src/src/` — thư mục lồng thư mục.

Nhớ nghĩa các cờ hay dùng:
```bash
rsync -avz --progress ./src/ prod:/opt/myapp/src/
# -a archive (giữ permissions, timestamps)  -v verbose
# -z compress khi transfer                  --progress hiện tiến độ
```

rsync tốt hơn scp cho thư mục lớn vì nó **chỉ sync phần thay đổi**. *(Mục 5)*
</details>

**9.** Trong `ssh -L 5433:db-server:5432 bastion`, tên `db-server` do máy nào phân giải?

<details>
<summary>Đáp án</summary>

**Bastion phân giải**, không phải máy bạn.

Đường hầm hoạt động thế này: máy bạn mở cổng `5433` local, mọi thứ gửi vào đó được chuyển qua kết nối SSH tới bastion, và **bastion** mới là bên thực sự mở kết nối tới `db-server:5432`.

Hệ quả thực tế: phải dùng tên hoặc IP mà **bastion** nhìn thấy được. Tên trong `/etc/hosts` của máy bạn hoàn toàn vô nghĩa ở đây — và đây là lỗi rất hay gặp khi tunnel "không hiểu sao không chạy".

Đây cũng là [Bài 04](./04-danh-ba-dns.md) quay lại: hai máy khác nhau có thể phân giải cùng một tên ra hai kết quả khác nhau. *(Mục 6)*
</details>

**10.** Phân biệt ba loại port forwarding: `-L`, `-R`, `-D`. Mỗi cái dùng khi nào?

<details>
<summary>Đáp án</summary>

| Cờ | Tên | Làm gì | Dùng khi |
|---|---|---|---|
| `-L` | Local forwarding | Mở cổng **trên máy bạn**, chuyển tới đích qua bastion | Truy cập DB nội bộ từ laptop |
| `-R` | Remote forwarding | Ngược lại — mở cổng **trên server**, chuyển về máy bạn | Ít dùng; cho server gọi về máy dev |
| `-D` | Dynamic (SOCKS proxy) | Mở SOCKS proxy, **mọi** traffic browser đi qua bastion | Duyệt web như đang ở trong mạng nội bộ |

Kèm hai cờ tiện dụng: `-f` (chạy background) và `-N` (không chạy command, chỉ tunnel). *(Mục 6)*
</details>

**11.** Kể mẹo "cầu chì" khi sửa cấu hình rủi ro. Vì sao nó đáng thuộc lòng?

<details>
<summary>Đáp án</summary>

```bash
echo "cp /etc/ssh/sshd_config.bak /etc/ssh/sshd_config && systemctl reload ssh" \
  | at now + 10 minutes
# Vào được bình thường → atrm <job_id> để huỷ cầu chì
```

Nó **biến một thay đổi không thể hoàn tác thành một thay đổi tự động hoàn tác** nếu bạn không xác nhận trong 10 phút.

Đáng thuộc vì dùng được cho **cả `sshd_config` lẫn `ufw`** ([Bài 09](./09-nguoi-gac-cong-firewall.md)) — hai thứ có khả năng khoá bạn ra khỏi server cao nhất. *(Mục 7)*
</details>

**12.** Kể **bốn** cách vào lại server khi đã bị lock out.

<details>
<summary>Đáp án</summary>

1. **Console của nhà cung cấp** — AWS EC2 Instance Connect, GCP Serial Console. Không qua SSH, vào thẳng.
2. **AWS Systems Manager Session Manager** — hoạt động qua SSM agent, không cần port 22 ([Bài 11](./11-cong-vao-ha-tang-bastion.md)).
3. **Rescue / Recovery mode** — reboot vào recovery, mount disk, sửa `/etc/ssh/sshd_config`.
4. **User khác với key khác** còn vào được.

Cách 1 và 2 là nhanh nhất — nên **thiết lập chúng TRƯỚC khi cần**, không phải lúc đang hoảng. *(Mục 7)*
</details>

**13.** Kể 5 mục hardening nên làm trên mọi server. Mục nào có cảnh báo kèm theo?

<details>
<summary>Đáp án</summary>

```bash
PasswordAuthentication no      # 1. Tắt login bằng password
PermitRootLogin no             # 2. Tắt login root trực tiếp
AllowUsers deploy ubuntu       # 3. Chỉ cho phép user cụ thể
Port 2222                      # 4. Đổi port mặc định  ← CÓ CẢNH BÁO
MaxAuthTries 3                 # 5. Giới hạn thử đăng nhập
ClientAliveInterval 300        # 6. Idle timeout
ClientAliveCountMax 2
```

**Cảnh báo ở mục 4**: đổi port **không bảo mật thêm nhiều** (kẻ tấn công quét cổng vẫn tìm ra), chỉ giảm log noise. Và quan trọng: phải **mở port mới trên firewall TRƯỚC khi reload**, không thì tự khoá mình.

Luôn kết thúc bằng: `sshd -t && systemctl reload ssh` *(Mục 8)*
</details>

**14.** Vì sao **không** được copy private key lên server để "tiện nhảy tiếp"?

<details>
<summary>Đáp án</summary>

Vì private key phải **không bao giờ** rời máy bạn. Server đó bị chiếm là **toàn bộ hạ tầng bị chiếm theo** — kẻ tấn công có key của bạn thì vào được mọi nơi key đó mở được.

Cách đúng là **`ProxyJump`**: bastion chỉ làm đường ống TCP, xác thực diễn ra đầu cuối giữa máy bạn và server đích. Key không hiện diện trên máy trung gian dưới bất kỳ hình thức nào.

[Bài 11](./11-cong-vao-ha-tang-bastion.md) nói kỹ, kèm so sánh với agent forwarding (`ssh -A`) — thứ cũng có rủi ro tương tự dù không copy key. *(Mục 3, 6)*
</details>

## Checklist bài 10

- [ ] Giải thích được vì sao private key không bao giờ cần rời khỏi máy bạn
- [ ] Tạo SSH key pair, copy lên server, disable password login
- [ ] Biết `StrictModes` và quyền `700`/`600` gây ra lỗi "vẫn hỏi password" thế nào
- [ ] Luôn chạy `sshd -t` trước khi reload, và giải thích được vì sao nó quan trọng hơn reload/restart
- [ ] Viết được `~/.ssh/config` cho 3+ server, và biết `Host *` phải đặt cuối file
- [ ] Setup được SSH tunnel để access database từ máy local
- [ ] Biết tên trong `-L` do phía bastion phân giải
- [ ] Biết ít nhất 2 cách vào lại server khi đã bị lock out
- [ ] Biết dùng mẹo "cầu chì" với `at` trước khi làm thay đổi rủi ro
- [ ] **Lab**: tự tái hiện lỗi sai quyền và tìm nguyên nhân trong `/var/log/auth.log`

---

⬅️ [Bài 09 — Người gác cổng: firewall và conntrack](./09-nguoi-gac-cong-firewall.md) · [📚 Mục lục](./README.md) · [Bài 11 — Cổng vào hạ tầng: bastion host](./11-cong-vao-ha-tang-bastion.md) ➡️
