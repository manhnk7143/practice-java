# Linux / Ubuntu — Thực chiến từ Zero

> Cách đọc file này: mỗi phần bắt đầu bằng **tình huống thực tế** bạn sẽ gặp,
> sau đó là cách xử lý từng bước. Lý thuyết chỉ xuất hiện khi cần thiết để giải thích tại sao.

---

## Mục lục

1. [File System](#1-file-system)
2. [Phân quyền](#2-phân-quyền)
3. [Process](#3-process)
4. [File Descriptor](#4-file-descriptor)
5. [Performance — Chẩn đoán server chậm](#5-performance--chẩn-đoán-server-chậm)
6. [systemd — Quản lý service](#6-systemd--quản-lý-service)

---

## 1. File System

**Vấn đề bạn sẽ gặp**: Server báo lỗi "No space left on device" nhưng bạn không biết tìm ở đâu. Hoặc bạn cần tìm file config của nginx nhưng không biết nó nằm ở đâu.

> **Hình dung**: Linux như một toà nhà văn phòng. `/` là sảnh chính. Mỗi phòng có mục đích riêng. Bạn cần biết phòng nào chứa gì để không mất thời gian tìm kiếm.

### Bản đồ các thư mục quan trọng

```
/etc          → Config của toàn bộ hệ thống (nginx, ssh, cron...)
/var/log      → Log files (nginx, app, system)
/var/lib      → Data của apps (database files, docker images)
/tmp          → File tạm, tự xóa khi reboot
/home/alice   → Thư mục cá nhân của user alice
/opt          → App cài thủ công (không qua apt)
/proc         → Thông tin về processes đang chạy (không phải disk thật)
/sys          → Thông tin về hardware (không phải disk thật)
```

### Tình huống 1: Disk báo đầy, tìm thủ phạm

**Bước 1** — Xác nhận disk có thực sự đầy không:
```bash
df -h
# Filesystem      Size  Used Avail Use% Mounted on
# /dev/sda1        50G   48G  2.0G  96% /   ← đây, Use% cao
```

**Bước 2** — Tìm thư mục nào chiếm nhiều nhất:
```bash
du -sh /* 2>/dev/null | sort -rh | head -10
# 32G  /var
# 8G   /home
# 4G   /opt
```

**Bước 3** — Đào sâu vào thư mục lớn nhất:
```bash
du -sh /var/* 2>/dev/null | sort -rh | head -10
# 28G  /var/lib
# 3G   /var/log      ← log có thể là thủ phạm
```

**Bước 4** — Tìm file lớn nhất:
```bash
find /var -type f -size +500M 2>/dev/null
# /var/lib/docker/overlay2/abc123/merged/app.log  ← 20GB log không được rotate
```

**Bước 5** — Xử lý (truncate, không xóa nếu process đang dùng):
```bash
# KHÔNG làm: rm /var/log/app.log  (nếu app đang ghi, disk không được giải phóng)
# LÀM: truncate để giữ file descriptor, xóa nội dung
> /var/log/app.log
# hoặc
truncate -s 0 /var/log/app.log
```

### Tình huống 2: Disk còn space nhưng vẫn không tạo được file

Đây là trường hợp **hết inode** — ít người biết.

> **Hình dung**: Inode như số hợp đồng thuê kho. Dù kho còn chỗ (disk space), nếu hết số hợp đồng (inode) thì không nhận thêm hàng được.

**Bước 1** — Kiểm tra inode:
```bash
df -i
# Filesystem     Inodes IUsed IFree IUse%
# /dev/sda1      3.2M   3.2M     0  100%  ← hết inode
```

**Bước 2** — Tìm thư mục chứa nhiều file nhỏ nhất:
```bash
find / -xdev -printf '%h\n' 2>/dev/null | sort | uniq -c | sort -rn | head -10
# Thường thủ phạm: /tmp, /var/spool/mail, cache của app
```

**Bước 3** — Xóa bớt file nhỏ không cần thiết:
```bash
find /tmp -type f -mtime +7 -delete    # xóa file trong /tmp cũ hơn 7 ngày
```

---

## 2. Phân quyền

**Vấn đề bạn sẽ gặp**: App báo "Permission denied" khi đọc config. Nginx không serve được file vừa upload. Script chạy được bằng tay nhưng không chạy được qua cron.

> **Hình dung**: Mỗi file/folder có 3 nhóm người được cấp quyền — **chủ sở hữu** (owner), **bộ phận** (group), **người ngoài** (others). Mỗi nhóm có tối đa 3 quyền: **đọc (r)**, **ghi (w)**, **chạy (x)**. `root` là giám đốc có master key, vào được mọi chỗ.

### Đọc permission string — không cần tra cứu

```
-  rw-  r--  r--
↑   ↑    ↑    ↑
|  owner group others
|
- = file, d = directory, l = symlink

r = read (4)
w = write (2)
x = execute (1)
- = không có quyền (0)
```

**Ví dụ đọc nhanh**:
```bash
ls -la /etc/nginx/nginx.conf
# -rw-r--r-- 1 root root 1234 Apr 21 nginx.conf
#  ↑ owner(root): đọc+ghi
#     ↑ group(root): chỉ đọc
#        ↑ others: chỉ đọc
```

### Tính số octal — bí quyết nhớ nhanh

```
rwx = 4+2+1 = 7   (full quyền)
rw- = 4+2+0 = 6   (đọc + ghi)
r-x = 4+0+1 = 5   (đọc + chạy)
r-- = 4+0+0 = 4   (chỉ đọc)
--- = 0            (không có gì)
```

**Các con số hay dùng nhất**:

| chmod | Ý nghĩa | Dùng khi nào |
|-------|---------|-------------|
| `600` | owner đọc+ghi, không ai khác | Private key SSL, file chứa password |
| `640` | owner đọc+ghi, group đọc | Config app, chỉ service đọc được |
| `644` | owner đọc+ghi, mọi người đọc | File HTML, CSS, JS trên web server |
| `700` | chỉ owner được làm mọi thứ | Script backup nhạy cảm |
| `755` | owner full, mọi người đọc+chạy | Script deploy, binary, thư mục web |
| `775` | owner+group full, others đọc+chạy | Thư mục shared trong team |

### Tình huống 1: App báo "Permission denied" khi đọc config

**Bước 1** — Xem permission của file:
```bash
ls -la /etc/myapp/config.yml
# -rw------- 1 root root  ← chỉ root đọc được
```

**Bước 2** — Xem app đang chạy bằng user nào:
```bash
ps aux | grep myapp
# appuser  1234  ... /opt/myapp/server
```

**Bước 3** — Fix: cho app user vào group, cấp quyền đọc cho group:
```bash
chown root:appuser /etc/myapp/config.yml
chmod 640 /etc/myapp/config.yml
# Kết quả: -rw-r----- root appuser  ← appuser đọc được, others không
```

### Tình huống 2: Upload file xong, nginx không serve được

**Bước 1** — Xem permission file vừa upload:
```bash
ls -la /var/www/uploads/photo.jpg
# -rw------- 1 deploy deploy  ← nginx (www-data) không đọc được
```

**Bước 2** — Xem nginx chạy bằng user nào:
```bash
ps aux | grep nginx
# www-data  5678  ... nginx: worker process
```

**Bước 3** — Fix: đổi group + setgid để file sau cũng tự đúng group:
```bash
# Fix file hiện tại
chown deploy:www-data /var/www/uploads/photo.jpg
chmod 640 /var/www/uploads/photo.jpg

# Fix cho file upload sau này (setgid trên thư mục)
chown deploy:www-data /var/www/uploads/
chmod 2775 /var/www/uploads/
# Số 2 ở đầu = setgid: file mới tạo trong này tự inherit group www-data
```

### Tình huống 3: Tạo service user đúng cách

Không bao giờ chạy app bằng `root`. Tạo user riêng:

```bash
# Tạo system user: không có home, không login được
useradd -r -s /bin/false -M appuser

# Set ownership cho thư mục app
chown -R appuser:appuser /opt/myapp
chown -R appuser:appuser /var/log/myapp

# Trong systemd service
[Service]
User=appuser
Group=appuser
```

### Tình huống 4: Cấp quyền sudo cho deploy script

**Bước 1** — Mở sudoers đúng cách (KHÔNG sửa trực tiếp `/etc/sudoers`):
```bash
visudo -f /etc/sudoers.d/deploy
```

**Bước 2** — Thêm dòng cho phép restart service không cần password:
```
deploy ALL=(ALL) NOPASSWD: /bin/systemctl restart myapp
deploy ALL=(ALL) NOPASSWD: /bin/systemctl start myapp
deploy ALL=(ALL) NOPASSWD: /bin/systemctl stop myapp
```

**Bước 3** — Test:
```bash
sudo -u deploy sudo systemctl restart myapp
# Không hỏi password → đúng
```

### Đặc biệt: Execute bit trên thư mục — hay nhầm nhất

```bash
# Execute bit trên FILE = có thể chạy như chương trình
# Execute bit trên FOLDER = có thể "bước vào" và truy cập nội dung bên trong

# Ví dụ gây nhầm:
chmod 644 /home/alice/    # alice KHÔNG cd vào home mình được!
# r-- = chỉ xem tên file (ls), nhưng không vào được

chmod 755 /home/alice/    # đúng: alice cd vào được
```

---

## 3. Process

**Vấn đề bạn sẽ gặp**: App không dừng khi bấm Ctrl+C. `kill PID` không có tác dụng. Server chạy chậm không biết process nào gây ra. App crash mà không ai biết.

> **Hình dung**: Process như nhân viên đang làm việc. OS là quản lý — phân chia thời gian CPU cho từng người, quyết định ai chạy tiếp. Mỗi nhân viên có bàn làm việc riêng (memory), hộp thư riêng (file descriptor), và trạng thái riêng.

### Tình huống 1: Tìm và dừng một process

**Bước 1** — Tìm process:
```bash
ps aux | grep nginx          # tìm theo tên
pgrep -la nginx              # gọn hơn, ra pid + tên
```

**Bước 2** — Dừng đúng cách:
```bash
# Thử graceful trước
kill -SIGTERM <pid>          # "xin hãy dừng lại, dọn dẹp rồi thoát"
# Chờ vài giây

# Nếu vẫn còn, mới force kill
kill -9 <pid>                # "chết ngay lập tức, không kịp dọn dẹp"
```

> **Tại sao không dùng `kill -9` ngay?**
> SIGTERM cho phép app finish request đang xử lý, đóng database connection, flush buffer. `kill -9` cắt ngang giữa chừng → có thể corrupt data, mất request của user.

**Bước 3** — Kiểm tra đã chết chưa:
```bash
ps aux | grep <pid>
# hoặc
kill -0 <pid> 2>/dev/null && echo "còn sống" || echo "đã chết"
```

### Tình huống 2: Process không kill được

```bash
# kill -9 vẫn không chết → process đang ở state D (disk sleep)
ps aux | grep <pid>
# Cột S = D → đang chờ I/O, kernel không thể interrupt

# Nguyên nhân thường gặp:
# - NFS mount bị hang
# - Disk đang có vấn đề
# - Buggy driver

# Không thể fix không cần reboot trong nhiều trường hợp
# Nếu là NFS: thử umount -l /mnt/nfs
# Nếu vẫn không được: reboot
```

### Tình huống 3: Tìm process ăn CPU/Memory nhiều nhất

```bash
# Top CPU
ps aux --sort=-%cpu | head -10

# Top Memory
ps aux --sort=-%mem | head -10

# Interactive (dễ hơn)
htop
# Trong htop: F6 để sort, F9 để kill, F5 để xem tree
```

### Tình huống 4: Zombie process tích lũy

> **Hình dung**: Zombie = nhân viên đã nghỉ việc nhưng vẫn còn tên trong bảng lương vì HR chưa xử lý. Không tốn công sức (CPU/RAM), nhưng chiếm slot. Quá nhiều zombie → hết PID → không tạo được process mới.

```bash
# Tìm zombie
ps aux | awk '$8 == "Z"'

# Zombie không kill được trực tiếp
# Cách fix: kill process CHA → cha chết → init (PID 1) dọn zombie
ps -o pid,ppid,stat,cmd | awk '$3 ~ /Z/'   # tìm zombie và PPID của nó
kill -SIGCHLD <ppid>    # yêu cầu cha đọc exit code của con
# Nếu vẫn không hết: kill cha
```

### Tình huống 5: Background process — không bị kill khi đóng terminal

```bash
# Chạy process không bị ảnh hưởng khi terminal đóng
nohup ./server &               # ignore SIGHUP, output vào nohup.out
nohup ./server > app.log 2>&1 &

# Hoặc dùng screen/tmux (tốt hơn)
screen -S myapp                # tạo session tên myapp
./server                       # chạy trong session
# Ctrl+A, D để detach
screen -r myapp                # attach lại

# Tốt nhất: dùng systemd (xem phần 6)
```

### Signals — bảng tóm tắt

| Signal | Số | Ý nghĩa | Có ignore được không? |
|--------|----|---------|-----------------------|
| SIGTERM | 15 | Dừng gracefully | Có |
| SIGKILL | 9 | Dừng ngay lập tức | **Không** |
| SIGINT | 2 | Ctrl+C từ terminal | Có |
| SIGHUP | 1 | Terminal đóng / reload config | Có |
| SIGSTOP | 19 | Pause process | **Không** |
| SIGCONT | 18 | Resume process đã pause | — |

---

## 4. File Descriptor

**Vấn đề bạn sẽ gặp**: Server log "too many open files". Disk trống ra sau khi xóa log nhưng df vẫn báo đầy. Cần debug process đang connect tới đâu.

> **Hình dung**: File descriptor như danh sách các "cửa sổ đang mở" của mỗi process. Số 0 là keyboard, 1 là màn hình, 2 là màn hình lỗi, từ 3 trở đi là file/socket bạn tự mở. Giới hạn `ulimit -n` = máy tính chỉ cho mở tối đa N cửa sổ — mở thêm thì báo lỗi.

### Tình huống 1: "Too many open files"

**Bước 1** — Xác nhận và xem limit hiện tại:
```bash
# Xem limit của process
cat /proc/$(pgrep nginx)/limits | grep "open files"
# Max open files  1024  → giới hạn quá thấp

# Xem đang dùng bao nhiêu
ls /proc/$(pgrep nginx)/fd | wc -l
```

**Bước 2** — Tăng limit cho service (cách đúng nhất):
```bash
# Sửa systemd service file
systemctl edit nginx
# Thêm vào:
[Service]
LimitNOFILE=65536

systemctl daemon-reload
systemctl restart nginx
```

**Bước 3** — Tăng system-wide limit nếu cần:
```bash
# /etc/sysctl.conf
fs.file-max = 2097152
sysctl -p    # apply ngay không cần reboot
```

### Tình huống 2: Xóa file log nhưng disk không giải phóng

```bash
# Bước 1: Tìm file đã xóa nhưng vẫn bị giữ
lsof | grep deleted
# nginx  1234  www-data  7w  REG  /var/log/nginx/access.log (deleted)
# → nginx đang giữ FD → kernel giữ inode → disk không giải phóng

# Bước 2: Không restart được? Truncate thay vì xóa
> /var/log/nginx/access.log        # truncate về 0 byte
# Disk giải phóng ngay, nginx tiếp tục ghi vào file

# Bước 3: Restart nginx để đóng FD cũ, mở file mới
systemctl reload nginx
```

### Tình huống 3: Debug process đang kết nối tới đâu

```bash
# Xem tất cả connections của 1 process
lsof -p <pid> | grep -E 'TCP|UDP'

# Process nào đang dùng port 5432 (postgres)?
lsof -i :5432
ss -tlnp | grep 5432

# Số connections từ app tới database
lsof -p <app_pid> | grep ':5432' | wc -l
# Nếu nhiều hơn pool size → connection leak
```

---

## 5. Performance — Chẩn đoán server chậm

**Vấn đề bạn sẽ gặp**: User phản ánh web chậm. CPU thấp nhưng server vẫn lag. Không biết bắt đầu từ đâu.

### Quy trình chẩn đoán 5 phút

Chạy tuần tự, dừng lại khi tìm được vấn đề:

**Bước 1 — Nhìn tổng quan (30 giây)**:
```bash
uptime
# load average: 0.5, 0.8, 1.2
#               1min 5min 15min
# Server 4 cores: load > 4.0 là có vấn đề
# Load cao + CPU thấp → bottleneck là I/O, không phải CPU
```

**Bước 2 — Kiểm tra Memory**:
```bash
free -h
#              total    used    free   available
# Mem:          15Gi    12Gi    500Mi      2Gi
# Xem cột 'available' — dưới 10% total là nguy hiểm

vmstat 1 5
# Xem cột 'si' và 'so' (swap in/out)
# si/so > 0 liên tục → server đang SWAP → memory không đủ → mọi thứ chậm
```

**Bước 3 — Kiểm tra CPU**:
```bash
htop
# Xem %CPU từng process
# Nếu 1 process ăn 90%+ CPU liên tục → đó là thủ phạm
```

**Bước 4 — Kiểm tra Disk I/O**:
```bash
iostat -x 1 5
# %util gần 100% → disk đang bão hoà
# await cao (>50ms) → I/O request phải chờ lâu

# Xem process nào đang I/O nhiều nhất
iotop -o    # -o = chỉ hiện process đang active I/O
```

**Bước 5 — Kiểm tra Network**:
```bash
ss -s
# Xem số connections, TIME_WAIT nhiều không?

sar -n DEV 1 5    # bandwidth usage theo interface
```

### Đọc kết quả `htop` — những thứ cần nhìn đầu tiên

```
  1  [|||||||||||||||||||||||          45.0%]
  2  [||                               8.0%]
  3  [||||||||||||||||||||||||||||||||100.0%]   ← core 3 đang 100%
  4  [|||                             12.0%]

  Mem[|||||||||||||||||||||||||  12.5G/16.0G]
  Swp[||                          1.2G/4.0G]  ← đang dùng swap!

Load average: 2.34 1.89 1.45

  PID USER    %CPU %MEM  COMMAND
12345 mysql   98.0  8.2  mysqld          ← thủ phạm
  234 www-data  2.0  1.1  nginx
```

### Bảng chẩn đoán nhanh

| Triệu chứng | Chỉ số | Nguyên nhân có thể |
|-------------|--------|--------------------|
| Load cao, CPU thấp | `vmstat`: wa > 20% | Disk I/O bottleneck |
| Load cao, CPU cao | `htop`: 1 process 100% | CPU-bound process |
| Server chậm dần | `free`: available giảm dần | Memory leak |
| Chậm + swap > 0 | `vmstat`: si/so > 0 | Không đủ RAM |
| Không nhận connection | `ss`: nhiều TIME_WAIT | Hết ephemeral port |

---

## 6. systemd — Quản lý service

**Vấn đề bạn sẽ gặp**: Cần deploy app tự start khi server reboot. App crash lúc 3 giờ sáng không ai biết. Cần xem log của service.

> **Hình dung**: systemd như trưởng ca nhà máy — người đầu tiên vào (PID 1 khi boot), gọi tất cả công nhân (services) vào làm theo đúng thứ tự, theo dõi ai ngã bệnh (crash) để gọi người thay (restart), ghi chép toàn bộ nhật ký ca làm (journal).

### Các lệnh dùng hàng ngày

```bash
# Trạng thái
systemctl status nginx              # xem service đang chạy không, log gần nhất

# Điều khiển
systemctl start nginx
systemctl stop nginx
systemctl restart nginx             # stop + start
systemctl reload nginx              # reload config, không restart process

# Tự start khi boot
systemctl enable nginx
systemctl disable nginx

# Xem log
journalctl -u nginx                 # toàn bộ log
journalctl -u nginx -f              # follow realtime (như tail -f)
journalctl -u nginx -n 50           # 50 dòng gần nhất
journalctl -u nginx --since "1h ago"
journalctl -u nginx -p err          # chỉ error trở lên
```

### Tình huống: Deploy app lên server lần đầu

**Bước 1** — Tạo service user:
```bash
useradd -r -s /bin/false -M appuser
```

**Bước 2** — Tạo service file:
```bash
# /etc/systemd/system/myapp.service
[Unit]
Description=My Application
After=network.target postgresql.service

[Service]
Type=simple
User=appuser
WorkingDirectory=/opt/myapp

# Lệnh khởi động
ExecStart=/opt/myapp/server --port 8080 --env production

# Tự restart nếu crash
Restart=on-failure
RestartSec=5s

# Giới hạn restart (tránh restart loop)
StartLimitIntervalSec=60
StartLimitBurst=3

# Resource limits
LimitNOFILE=65536

# Biến môi trường
EnvironmentFile=/opt/myapp/.env

[Install]
WantedBy=multi-user.target
```

**Bước 3** — Kích hoạt và start:
```bash
systemctl daemon-reload      # bắt buộc sau khi tạo/sửa service file
systemctl enable myapp       # tự start khi boot
systemctl start myapp
systemctl status myapp       # kiểm tra đã chạy chưa
```

**Bước 4** — Kiểm tra log xem có lỗi không:
```bash
journalctl -u myapp -f       # theo dõi realtime trong lúc start
```

### Tình huống: App crash lúc đêm, điều tra sáng hôm sau

```bash
# Xem lịch sử restart
systemctl status myapp
# Active: active (running) since Mon 2026-04-21 08:30 (restarted 3 times)

# Xem log tại thời điểm crash
journalctl -u myapp --since "2026-04-21 02:00" --until "2026-04-21 03:00"

# Xem tất cả lần crash trong 24h qua
journalctl -u myapp -p err --since "24h ago"
```

### Các `Type` trong service — chọn đúng quan trọng

```
Type=simple   → ExecStart là process chính, systemd track PID đó
               Dùng cho: hầu hết app (Node.js, Python, Go binary)

Type=forking  → App tự fork vào background (kiểu daemon cũ)
               Dùng cho: nginx, apache, mysql (legacy style)

Type=oneshot  → Chạy 1 lần rồi exit (như script)
               Dùng cho: migration script, cleanup task

Type=notify   → App gửi notification khi sẵn sàng nhận traffic
               Dùng cho: systemd-aware apps (tối ưu nhất)
```

---

## Checklist hoàn thành Phase 0.1

**File System**
- [ ] Tìm được file/folder ăn hết disk trong dưới 2 phút
- [ ] Hiểu sự khác nhau giữa "hết disk space" và "hết inode"

**Phân quyền**
- [ ] Đọc `-rwxr-x---` và giải thích ngay không cần tra cứu
- [ ] Biết khi nào dùng 600, 640, 644, 700, 755 và tại sao
- [ ] Debug được "Permission denied" — xác định đúng vấn đề là owner, group, hay bit
- [ ] Tạo được service user an toàn (không login, không shell)

**Process**
- [ ] Biết tại sao dùng SIGTERM trước, SIGKILL sau
- [ ] Phân biệt được zombie và orphan process
- [ ] Tìm được process đang ngốn CPU/memory nhất trong 30 giây

**File Descriptor**
- [ ] Fix được "too many open files" error
- [ ] Giải thích được tại sao xóa log file mà disk không giải phóng

**Performance**
- [ ] Thực hiện được quy trình chẩn đoán 5 bước khi server chậm
- [ ] Đọc được `htop`, `vmstat`, `iostat` và biết con số nào đáng lo

**systemd**
- [ ] Viết được service file từ đầu cho một app đơn giản
- [ ] Cấu hình được auto-restart khi app crash
- [ ] Tìm được log của service tại thời điểm cụ thể bằng `journalctl`
