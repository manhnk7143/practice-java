# Bài 11 — Cổng vào hạ tầng: bastion host

> **Bộ tài liệu**: [Networking document](./README.md) · **Thời lượng**: ~90 phút
> **Bài trước**: [Bài 10 — Vào server: SSH](./10-vao-server-ssh.md) · **Bài tiếp**: [Bài 12 — Chia tải: load balancer](./12-chia-tai-load-balancer.md)
>
> **Lab**: ⚙️ cần ít nhất một VM để thực hành đầy đủ.

---

## Câu hỏi mở đầu

Công ty bạn có 10 server. Cách đơn giản nhất là mở SSH ra internet cho cả 10 — ai cần thì vào.

**Vấn đề gì sẽ xảy ra, và tại sao 10 lại tệ hơn 1 rất nhiều lần?**

Câu hỏi thứ hai: bạn đã có bastion, và bạn dùng `ssh -A` để "mượn key" nhảy tiếp vào bên trong. Nghe rất tiện, key không phải copy lên bastion.

**Nhưng cách này có một lỗ hổng nghiêm trọng. Nó nằm ở đâu?**

---

## Chỗ này nằm đâu trong hệ thống bưu chính

> Bastion host là **cổng bảo vệ duy nhất** vào khu chung cư bảo mật. Tất cả khách muốn vào đều phải qua cổng này — bảo vệ kiểm tra, ghi danh sách. Các toà nhà bên trong không có cửa trực tiếp ra đường.
>
> Đây là ứng dụng trực tiếp của [Bài 10](./10-vao-server-ssh.md) vào một kiến trúc thật.

---

## Học xong bài này bạn sẽ

- Hiểu vì sao giảm từ 10 điểm expose xuống 1 lại quan trọng đến thế
- Setup `ProxyJump` để vào server nội bộ bằng **đúng một lệnh**
- Giải thích được vì sao `ProxyJump` an toàn hơn hẳn agent forwarding
- Biết hướng đi hiện đại: bỏ hẳn bastion, dùng Session Manager

---

## 1. Tại sao cần bastion host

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

> **Đây là câu trả lời cho câu hỏi mở đầu thứ nhất.** Vấn đề không phải là 10 server thì rủi ro gấp 10 lần — mà là bạn phải **hardening đúng 10 lần, giám sát 10 nơi, và vá lỗi 10 chỗ**. Sớm muộn sẽ có một cái bị bỏ sót, và chỉ cần một cái là đủ.
>
> Với bastion, bạn dồn toàn bộ công sức bảo vệ vào **một** máy, và máy đó **không chạy gì khác** ngoài SSH nên bề mặt tấn công cực nhỏ.

> → Bastion trả lời câu hỏi **THẾ NÀO?** — cụ thể là *"làm sao vào được bên trong mà không mở toang cửa"*.

---

## 2. Setup bastion cơ bản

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
AllowAgentForwarding no     # KHÔNG cần, và bật lên là tự tạo rủi ro (xem mục 3)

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

> **⚠️ Đọc kỹ trước khi chạy**: nếu bạn đang SSH thẳng vào App Server (không qua bastion), lệnh trên sẽ khoá bạn ra khỏi chính máy đó ngay khi đóng terminal. Đảm bảo đường vào qua bastion đã hoạt động **trước**, và giữ terminal cũ mở tới khi test xong. Nhớ lại mẹo "cầu chì" ở [Bài 10](./10-vao-server-ssh.md).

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

**💡 Để ý điều vừa xảy ra**: bạn gõ `ssh app-server` với một **private IP** mà máy bạn hoàn toàn không có đường tới. Nó vẫn chạy, vì SSH tự dựng đường hầm qua bastion trước khi kết nối.

---

## 3. Vì sao ProxyJump thay thế agent forwarding

Đây là câu trả lời cho **câu hỏi mở đầu thứ hai**.

Ngày xưa để SSH từ bastion vào server nội bộ mà không copy private key lên bastion, người ta dùng **agent forwarding** (`ssh -A`):

```bash
ssh -A bastion
# Từ trong bastion: ssh app-server  (mượn key từ máy local)
```

> **Vấn đề của cách này**: khi agent được forward, **bất kỳ ai có quyền root trên bastion** đều có thể dùng socket agent của bạn để SSH đi bất cứ đâu mà key của bạn mở được — **trong lúc bạn đang kết nối**. Bastion bị chiếm là toàn bộ hạ tầng bị chiếm theo.
>
> Nghiệt ngã ở chỗ: bạn không hề biết. Không có log nào phía bạn ghi lại việc key bị mượn.

`ProxyJump` giải quyết triệt để: bastion chỉ đóng vai trò **đường ống TCP**, quá trình xác thực diễn ra **đầu cuối giữa máy local và server đích**. Key của bạn không bao giờ hiện diện trên bastion dưới bất kỳ hình thức nào.

```
Agent forwarding:  Laptop --[key có thể bị mượn]--> Bastion --> App Server
ProxyJump:         Laptop ==[mã hoá đầu cuối, bastion chỉ chuyển tiếp]==> App Server
```

→ **Kết luận**: dùng `ProxyJump`, để `AllowAgentForwarding no` trên bastion. Chỉ dùng `-A` khi thật sự bắt buộc và với máy bạn hoàn toàn tin tưởng.

---

## 4. Cho developer truy cập database production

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

> **💡 Dòng `ExitOnForwardFailure yes` đáng giá hơn vẻ ngoài của nó.** Không có nó, khi cổng `15432` đã bị một tunnel cũ chiếm, SSH **im lặng bỏ qua** phần forward nhưng vẫn kết nối thành công. Bạn mở GUI, thấy kết nối được, và query nhầm vào database của môi trường khác mà không hề biết.

---

## 5. Audit log — ai vào lúc mấy giờ

Đây là lợi ích thứ hai của bastion, ngang tầm quan trọng với bảo mật: **mọi truy cập đều đi qua một chỗ nên đều ghi lại được một chỗ.**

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

---

## 6. `[Cloud]` Bastion kiểu mới — Session Manager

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

> **⚠️ Điều kiện tiên quyết**: SSM agent phải gọi được ra API của AWS. Nếu instance nằm trong private subnet **không có NAT Gateway**, bạn phải dựng đủ bộ VPC Endpoint — thiếu một cái là không vào được máy nữa. Chi tiết ở [Bài 13](./13-mang-tren-cloud.md).

---

## 🔬 LAB — Dựng đường ống qua một máy trung gian

⚙️ *Cần một VM. VM đóng vai bastion, laptop của bạn là client.*

Không có hai VM cũng làm được: dùng chính VM đó vừa làm bastion vừa làm đích, để thấy cơ chế hoạt động.

### Bước 1 — Kết nối bình thường, đo thời gian

```bash
# TRÊN MÁY BẠN
time ssh -o BatchMode=yes user@VM_IP "hostname; echo OK"
```

### Bước 2 — Dựng ProxyJump và so sánh

```bash
# Thêm vào ~/.ssh/config
cat >> ~/.ssh/config <<'EOF'

Host lab-bastion
    HostName VM_IP
    User user
    IdentityFile ~/.ssh/id_ed25519

Host lab-target
    HostName 127.0.0.1
    User user
    IdentityFile ~/.ssh/id_ed25519
    ProxyJump lab-bastion
EOF
```

```bash
ssh lab-target "hostname; echo 'Vào được qua đường hầm'"
```

**💡 Nhận ra điều gì chưa?** `lab-target` có HostName là `127.0.0.1` — tức là **localhost của bastion**, không phải của bạn. Máy bạn hoàn toàn không có đường tới nó theo nghĩa thông thường, nhưng SSH vẫn vào được vì bastion đứng ra làm đường ống.

Đây chính là cơ chế cho phép bạn `ssh app-server` với một private IP ở mục 2.

### Bước 3 — Nhìn thấy đường hầm bằng `-v`

```bash
ssh -v lab-target "echo test" 2>&1 | grep -iE "proxy|jump|Connecting to"
```

Bạn sẽ thấy SSH kết nối tới bastion **trước**, rồi mới mở kết nối thứ hai bên trong.

### Bước 4 — Chứng minh tunnel hoạt động

```bash
# Dựng tunnel tới một service trên VM (ví dụ chính sshd của nó)
ssh -fNL 12222:127.0.0.1:22 lab-bastion

ss -tlnp | grep 12222          # cổng local đã mở
ssh -p 12222 user@127.0.0.1 "hostname"   # đi qua tunnel

# Dọn
pgrep -af "ssh -fNL 12222" && kill $(pgrep -f "ssh -fNL 12222")
```

**💡 Bạn vừa gọi `127.0.0.1:12222` và tới được một máy khác.** Đó là toàn bộ ý tưởng của SSH tunnel — và cũng là cách developer truy cập database production ở mục 4.

**Dọn dẹp**: xoá hai khối `Host lab-*` vừa thêm vào `~/.ssh/config`.

---

## Sai lầm kinh điển

> **1. Bật `ufw default deny incoming` trên server nội bộ trước khi test đường qua bastion.**
> Bạn khoá chính mình ra khỏi máy ngay khi đóng terminal. Luôn theo thứ tự: dựng bastion → test `ssh app-server` thành công → **rồi mới** siết firewall, và giữ terminal cũ mở.

> **2. Dùng `ssh -A` cho tiện.**
> Root trên bastion mượn được key của bạn để đi bất cứ đâu, trong lúc bạn đang kết nối, và không để lại dấu vết phía bạn. `ProxyJump` cho cùng sự tiện lợi mà không có rủi ro đó.

> **3. Coi bastion là "máy nào cũng được".**
> Bastion là máy duy nhất phơi ra internet nên nó phải là máy **sạch nhất**: không chạy app, ít package, hardening kỹ, log đầy đủ. Cài thêm dịch vụ lên bastion là phá bỏ chính lý do nó tồn tại.

---

## Tự kiểm tra

> Tự trả lời **trước** khi mở đáp án. Cuối mỗi đáp án có ghi mục để bạn quay lại đọc nếu chưa chắc.

**1.** Vì sao gom 10 điểm SSH xuống 1 lại an toàn hơn, dù bastion vẫn phơi ra internet?

<details>
<summary>Đáp án</summary>

Vì công sức bảo vệ được **dồn lại** thay vì dàn mỏng.

Với 10 server public, bạn phải hardening 10 lần, vá lỗi 10 chỗ, giám sát 10 luồng log — và chỉ cần **một** chỗ bị bỏ sót là đủ để mất cả hệ thống, vì từ đó kẻ tấn công **di chuyển ngang** (lateral movement) sang các máy khác dễ dàng.

Với bastion: một máy duy nhất, **không chạy gì ngoài SSH** nên bề mặt tấn công cực nhỏ, một luồng log để giám sát, một chỗ để vá.

Đổi lại bạn có một điểm chết duy nhất — nên bastion cần được dựng dư thừa nếu hệ thống quan trọng. *(Mục 1)*
</details>

**2.** Ngoài bảo mật, bastion mang lại lợi ích lớn thứ hai nào?

<details>
<summary>Đáp án</summary>

**Audit** — mọi truy cập đều đi qua một chỗ nên đều **ghi lại được một chỗ**.

```bash
journalctl -u ssh --since "today"
grep "Accepted publickey" /var/log/auth.log
last | head -20
who ; w                          # ai đang online
ausearch -ua deploy --start today  # cần auditd: lệnh nào chạy bởi ai
```

Với 10 server public, muốn trả lời câu hỏi *"tuần trước ai vào server nào lúc mấy giờ"* thì phải gom log từ 10 nơi. Với bastion thì chỉ một nơi. Nhiều công ty bắt buộc phải có bastion chính vì yêu cầu audit này, chứ không chỉ vì bảo mật. *(Mục 1, 5)*
</details>

**3.** Trên bastion, hai dòng cấu hình `AllowTcpForwarding` và `AllowAgentForwarding` nên đặt thế nào? Vì sao?

<details>
<summary>Đáp án</summary>

```bash
AllowTcpForwarding yes      # BẮT BUỘC — ProxyJump cần cái này
AllowAgentForwarding no     # KHÔNG cần, và bật lên là tự tạo rủi ro
```

`ProxyJump` hoạt động bằng cách nhờ bastion mở một **đường ống TCP** — nên `AllowTcpForwarding` phải bật.

`AllowAgentForwarding` thì ngược lại: nó cho phép `ssh -A`, mà `ssh -A` có lỗ hổng nghiêm trọng (câu tiếp theo). Tắt đi để không ai vô tình dùng. *(Mục 2)*
</details>

**4.** `ssh -A` (agent forwarding) có lỗ hổng gì? Vì sao nó đặc biệt nguy hiểm?

<details>
<summary>Đáp án</summary>

Khi agent được forward, **bất kỳ ai có quyền root trên bastion** đều có thể dùng socket agent của bạn để SSH đi **bất cứ đâu mà key của bạn mở được** — trong lúc bạn đang kết nối.

**Đặc biệt nguy hiểm** ở hai điểm:
1. Bastion bị chiếm là **toàn bộ hạ tầng bị chiếm theo**.
2. **Bạn không hề biết** — không có log nào phía bạn ghi lại việc key bị mượn.

Nên: dùng `ProxyJump`, để `AllowAgentForwarding no`. Chỉ dùng `-A` khi thật sự bắt buộc và với máy bạn hoàn toàn tin tưởng. *(Mục 3)*
</details>

**5.** Với `ProxyJump`, private key của bạn có bao giờ nằm trên bastion không? Giải thích cơ chế.

<details>
<summary>Đáp án</summary>

**Không, dưới bất kỳ hình thức nào.**

```
Agent forwarding:  Laptop --[key có thể bị mượn]--> Bastion --> App Server
ProxyJump:         Laptop ==[mã hoá đầu cuối, bastion chỉ chuyển tiếp]==> App Server
```

Bastion chỉ mở một **đường ống TCP** tới server đích. Toàn bộ quá trình xác thực SSH diễn ra **đầu cuối** giữa máy bạn và server đích, đi *bên trong* đường ống đó — bastion chỉ thấy dữ liệu đã mã hoá mà nó không giải được.

Khác hẳn `ssh -A`: agent forwarding đặt một **socket trên bastion**, và root ở đó dùng được socket ấy để ký thay bạn. *(Mục 3)*
</details>

**6.** Bạn gõ `ssh app-server` với HostName là một private IP mà máy bạn không có đường tới. Vì sao nó vẫn chạy?

<details>
<summary>Đáp án</summary>

Vì `ProxyJump bastion` khiến SSH **tự dựng đường hầm qua bastion trước**, rồi mới mở kết nối tới đích **bên trong** đường hầm đó.

Máy bạn không cần route tới `10.0.1.10` — **bastion** mới là bên cần route đó, và nó có, vì nó nằm trong cùng VPC.

Xem cơ chế bằng mắt:
```bash
ssh -v app-server "echo test" 2>&1 | grep -iE "proxy|jump|Connecting to"
```
Bạn sẽ thấy SSH kết nối tới bastion **trước**, rồi mới mở kết nối thứ hai. *(Mục 2 · Lab bước 2–3)*
</details>

**7.** Thứ tự **an toàn** khi siết firewall trên server nội bộ là gì? Làm sai thì hậu quả gì?

<details>
<summary>Đáp án</summary>

Thứ tự đúng:
```
1. Dựng bastion, cấu hình xong
2. TEST `ssh app-server` qua bastion THÀNH CÔNG
3. RỒI MỚI siết firewall trên app-server
4. Giữ terminal cũ mở tới khi test lại xong
```

Làm sai — tức là chạy `ufw default deny incoming && ufw enable` trên app-server khi **chưa** test đường qua bastion — thì bạn **khoá chính mình ra khỏi máy** ngay khi đóng terminal.

Nguy hiểm ở chỗ: phiên SSH hiện tại **vẫn sống** nhờ stateful firewall, nên bạn tưởng không sao. Nhớ mẹo "cầu chì" với `at` ở [Bài 10](./10-vao-server-ssh.md). *(Mục 2)*
</details>

**8.** Bạn dựng tunnel `ssh -fNL 15432:db:5432 bastion` nhưng GUI kết nối vào lại thấy dữ liệu của môi trường khác. Chuyện gì xảy ra?

<details>
<summary>Đáp án</summary>

**Cổng `15432` đã bị một tunnel cũ chiếm**, và SSH **im lặng bỏ qua** phần forward mới thay vì báo lỗi.

Bạn thấy lệnh chạy thành công, GUI kết nối được — nhưng nó đang đi qua **đường hầm cũ**, tới database cũ.

Cách chặn: luôn thêm `ExitOnForwardFailure yes` vào config (hoặc `-o ExitOnForwardFailure=yes`). Khi đó SSH báo lỗi ngay thay vì âm thầm cho bạn kết nối nhầm chỗ.

Kiểm tra nhanh trước khi dùng: `ss -tlnp | grep 15432` *(Mục 4)*
</details>

**9.** Viết khối `~/.ssh/config` để developer mở tunnel tới database production bằng một lệnh, an toàn.

<details>
<summary>Đáp án</summary>

```
Host db-tunnel
    HostName 10.0.2.10
    User ubuntu
    ProxyJump bastion
    LocalForward 15432 localhost:5432
    ExitOnForwardFailure yes    # ← BẮT BUỘC, xem câu 8
```

Rồi chỉ cần `ssh db-tunnel`, và trỏ GUI vào `localhost:15432`.

Gọn hơn hẳn so với gõ tay `ssh -fNL 15432:10.0.2.10:5432 bastion` mỗi lần, và **không quên được** dòng `ExitOnForwardFailure`. *(Mục 4)*
</details>

**10.** Session Manager khác bastion truyền thống ở ba điểm nào?

<details>
<summary>Đáp án</summary>

| | Bastion truyền thống | Session Manager |
|---|---|---|
| Port 22 | Phải mở ra internet | **Không mở gì cả** |
| Quản lý key | Bạn tự quản lý SSH key | **Không có key** — phân quyền bằng IAM |
| Audit | Tự dựng log trên bastion | Mọi phiên **tự ghi vào CloudTrail** |

Đây là xu hướng hiện tại: bỏ hẳn bastion truyền thống.

```bash
aws ssm start-session --target i-1234567890abcdef0
``` *(Mục 6)*
</details>

**11.** Hai document port-forwarding của SSM khác nhau thế nào? Nhầm thì gặp lỗi gì?

<details>
<summary>Đáp án</summary>

```
AWS-StartPortForwardingSession
  → chỉ forward tới port TRÊN CHÍNH instance đó
  → tham số: portNumber, localPortNumber

AWS-StartPortForwardingSessionToRemoteHost
  → forward tới host KHÁC (RDS, ElastiCache...)
  → tham số: host, portNumber, localPortNumber
```

Nhầm là lỗi rất hay gặp: muốn chọc tới RDS — trường hợp phổ biến hơn hẳn — mà dùng document đầu thì nó cố mở cổng 5432 **trên chính EC2 instance**, nơi không có database nào. Kết quả là connection refused và bạn đi tìm nguyên nhân ở security group. *(Mục 6)*
</details>

**12.** `[Cloud]` Bạn bỏ NAT Gateway để tiết kiệm. Sau đó `aws ssm start-session` không vào được nữa. Vì sao?

<details>
<summary>Đáp án</summary>

Vì **SSM agent cần gọi ra API công khai của AWS** để đăng ký và nhận lệnh. Không có NAT Gateway thì instance trong private subnet không ra internet được.

Giải pháp: dựng **VPC Endpoint** cho nhóm `ssm` + `ssmmessages` + `ec2messages`. Thiếu **bất kỳ cái nào** trong ba cái đó là không vào được máy nữa.

Và đây là kiểu lock-out nguy hiểm nhất: bạn đã **bỏ port 22 từ đầu**, nên không có SSH để mà cứu. Luôn theo thứ tự: dựng endpoint → **test `start-session` thành công** → rồi mới xoá NAT Gateway.

Chi tiết ở [Bài 13](./13-mang-tren-cloud.md). *(Mục 6)*
</details>

**13.** Vì sao **không** nên cài thêm dịch vụ gì lên bastion?

<details>
<summary>Đáp án</summary>

Vì bastion là **máy duy nhất phơi ra internet** — nó phải là máy **sạch nhất**: không chạy app, ít package, hardening kỹ, log đầy đủ.

Mỗi dịch vụ cài thêm là một bề mặt tấn công mới, một CVE mới phải theo dõi, một cổng mới có thể hở. Cài thêm lên bastion là **phá bỏ chính lý do nó tồn tại** — bạn quay lại tình huống "một máy public với nhiều thứ chạy trên đó", đúng cái mà bastion sinh ra để tránh.

Nguyên tắc: bastion chỉ làm **một việc** — cho người đi qua. *(Mục 2)*
</details>

## Checklist bài 11

- [ ] Giải thích được vì sao cần bastion host, và lợi ích không chỉ nằm ở bảo mật
- [ ] Setup được `ProxyJump` để SSH qua bastion bằng 1 lệnh
- [ ] Giải thích được vì sao ProxyJump an toàn hơn agent forwarding
- [ ] Biết `AllowTcpForwarding yes` là bắt buộc và `AllowAgentForwarding no` là nên
- [ ] Mở được tunnel tới database qua bastion cho GUI tool
- [ ] Biết vì sao cần `ExitOnForwardFailure yes`
- [ ] Biết thứ tự an toàn: dựng bastion → test → rồi mới siết firewall
- [ ] Biết hướng hiện đại: Session Manager, không mở port 22
- [ ] **Lab**: dựng ProxyJump và chứng minh key không đi qua máy trung gian

---

⬅️ [Bài 10 — Vào server: SSH](./10-vao-server-ssh.md) · [📚 Mục lục](./README.md) · [Bài 12 — Chia tải: load balancer](./12-chia-tai-load-balancer.md) ➡️
