# Bài 09 — Người gác cổng: firewall và conntrack

> **Bộ tài liệu**: [Networking document](./README.md) · **Thời lượng**: ~90 phút (đọc 50 + lab 40)
> **Bài trước**: [Bài 08 — Niêm phong: TLS/HTTPS](./08-niem-phong-tls-https.md) · **Bài tiếp**: [Bài 10 — Vào server: SSH](./10-vao-server-ssh.md)
>
> **Lab**: ⚙️ **cần một máy thứ hai.** Một VM Ubuntu là đủ — laptop của bạn đóng vai client.

---

## Câu hỏi mở đầu

Service chạy hoàn hảo trên máy local. Deploy lên server thì client báo **timeout**. Bạn kiểm tra log server: **`200 OK`, xử lý xong xuôi, không có lỗi gì.**

**Server bảo thành công, client bảo timeout. Ai nói dối?**

Câu hỏi thứ hai: server chạy êm nhiều tháng, rồi bắt đầu **rớt kết nối rải rác** — lúc được lúc không, không theo quy luật nào. CPU thấp, RAM thừa, log sạch.

**Firewall chặn thì phải chặn hết chứ, sao lại lúc được lúc không?**

---

## Chỗ này nằm đâu trong hệ thống bưu chính

> Firewall là **bảo vệ đứng cửa với một danh sách quy tắc, đọc từ trên xuống**. Quy tắc nào khớp trước thì áp dụng ngay, không đọc tiếp. Cuối danh sách là chính sách mặc định — thường là *"không có tên trong danh sách thì không cho vào"*.
>
> Và bảo vệ còn có một **cuốn sổ ghi khách đang ở trong toà nhà** — đó là conntrack, thứ gây ra câu hỏi mở đầu thứ hai.
>
> → Bài này trả lời câu hỏi **THẾ NÀO?** — vế *"ai được đi qua"*. Đây cũng là **bước 5** trong [hành trình lá thư](./00-cau-hoi-mo-dau-va-ban-do.md#4-hành-trình-một-lá-thư).

---

## Học xong bài này bạn sẽ

- Giải thích được DROP vs REJECT qua đúng triệu chứng phía client — và tự tay tạo ra cả hai
- Bật được firewall mà **không tự khoá mình ra khỏi server**
- Biết bảng conntrack là gì và vì sao nó đầy thì mất gói **rải rác**
- Phân biệt Security Group (stateful) và Network ACL (stateless) trên cloud

---

## 1. Stateful — vì sao chỉ cần mở chiều vào

Firewall hiện đại **ghi nhớ connection** (stateful). Bạn chỉ cần cho phép chiều đi vào, chiều trả lời tự động được cho qua:

```
Rule: allow inbound port 443

Client → Server:443       ✓ khớp rule, cho qua
Server:443 → Client:51234 ✓ tự động cho qua (thuộc connection đã thiết lập)
                            KHÔNG cần viết rule riêng cho chiều ra
```

Điều này đúng với `ufw`, `iptables` (module conntrack) và **AWS Security Group**. Nhưng **KHÔNG đúng với AWS Network ACL** — xem mục 5.

> **Ẩn dụ**: bảo vệ ghi vào sổ *"anh A vào lúc 9:00"*. Lúc anh A đi ra, bảo vệ không hỏi giấy nữa — tra sổ thấy có tên là cho qua. Cuốn sổ đó chính là **conntrack**.

---

## 2. Bảng conntrack — cái giá phải trả cho "stateful"

Đây là câu trả lời cho **câu hỏi mở đầu thứ hai**.

Firewall nhớ được connection là nhờ một **bảng trong kernel**, mỗi connection chiếm một dòng. Bảng có kích thước hữu hạn. Đầy bảng → kernel **vứt gói mới, im lặng, không báo ai cả**.

```bash
# Đang dùng bao nhiêu / trần là bao nhiêu
cat /proc/sys/net/netfilter/nf_conntrack_count
cat /proc/sys/net/netfilter/nf_conntrack_max

# Đã từng mất gói vì bảng đầy chưa — con số quyết định
nstat -az | grep -i conntrack
# NfConntrackDrop  0        ← 0 là lành; khác 0 là đã mất gói THẬT
conntrack -S                # thống kê theo CPU: insert_failed, drop, early_drop
dmesg -T | grep -i conntrack

# Đang giữ những gì (cần: apt install conntrack)
conntrack -L | wc -l
conntrack -L | awk '{print $1}' | sort | uniq -c
```

```bash
# Nới bảng — nhớ nới CẢ hash bucket, không thì tra bảng chậm dần theo kích thước
# /etc/sysctl.conf
net.netfilter.nf_conntrack_max = 524288
net.netfilter.nf_conntrack_buckets = 131072    # thường đặt = max/4
sysctl -p
# Kernel cũ không cho ghi nf_conntrack_buckets qua sysctl:
#   echo 131072 > /sys/module/nf_conntrack/parameters/hashsize

# Mỗi entry tốn ~300 byte → 524288 entry ≈ 150MB RAM. Đừng đặt bừa trên máy nhỏ.
```

```bash
# Nguyên nhân phổ biến hơn "bảng nhỏ": entry sống quá dai
sysctl net.netfilter.nf_conntrack_tcp_timeout_established
# 432000  ← 5 NGÀY cho một connection có khi đã đóng từ đời nào

# Hạ xuống mức hợp lý (1 giờ) nếu bảng đầy vì rác chứ không vì tải thật:
net.netfilter.nf_conntrack_tcp_timeout_established = 3600
net.netfilter.nf_conntrack_tcp_timeout_time_wait = 30
```

> **Ba nơi bảng này đầy nhanh nhất** — và đúng là ba nơi DevOps hay đứng:
> 1. **NAT instance / gateway tự dựng**: nó gánh conntrack cho **toàn bộ** subnet phía sau, không chỉ traffic của chính nó.
> 2. **Node Kubernetes**: kube-proxy chế độ iptables tạo entry cho mọi kết nối pod-to-pod và mọi Service. Node đông pod là bảng phình rất nhanh — đây là lý do rất nhiều cluster gặp "network flaky" mà không tìm ra.
> 3. **Máy có traffic ngắn-nhiều**: health check, scrape metrics mỗi 15 giây, microservice không dùng keep-alive. Đúng kịch bản TIME_WAIT ở Bài 14 — và **keep-alive cứu được cả hai vấn đề cùng lúc**.

> **Cách phân biệt với firewall thật**, thuộc lòng đi: conntrack đầy thì mất gói **rải rác và ngẫu nhiên**, tỉ lệ lỗi tăng đúng lúc traffic tăng, `nf_conntrack_count` bám sát `nf_conntrack_max`. Firewall chặn thì **nhất quán** — đã chặn là chặn hết, không có chuyện lúc được lúc không.

> **`[Cloud]`** Security Group cũng có giới hạn connection tracking tương tự ở tầng hạ tầng, chỉ khác là bạn không nhìn thấy và không chỉnh được. Trên EC2, hết hạn mức tracking biểu hiện y hệt: packet bị drop im lặng. Xem metric `conntrack_allowance_exceeded` của ENA driver (`ethtool -S eth0 | grep exceeded`) — con số này khác 0 là instance đang bị bóp, và cách xử lý là đổi instance type to hơn chứ không phải sửa OS.

---

## 3. Ba yếu tố của mỗi luật firewall

| Yếu tố | Lựa chọn |
|---|---|
| **Hướng** | vào (inbound) hay ra (outbound) |
| **Điều kiện** | IP nguồn/đích, port, giao thức |
| **Hành động** | ALLOW (cho qua) · **DROP** (chặn im lặng) · **REJECT** (chặn có báo) |

> **DROP vs REJECT — thuộc lòng cái này**:
> **DROP** = không trả lời gì. Kẻ quét cổng phải chờ timeout, không biết máy có tồn tại không. → Client nhận **`Connection timed out`** sau ~127 giây.
> **REJECT** = trả lời "cấm". Nhanh hơn nhưng lộ sự tồn tại của máy. → Client nhận **`Connection refused`** gần như tức thì.
>
> Server public gần như luôn dùng **DROP**. Nên khi bạn gặp timeout, phản xạ đầu tiên phải là *nghi firewall* — như đã học ở [Bài 06](./06-chuyen-phat-tcp-udp.md). Lab 1 dưới đây sẽ cho bạn tự tay chuyển qua lại giữa hai chế độ.

**Nguyên tắc vàng**: **Default DENY**. Chặn tất cả, chỉ mở đúng cái cần. Đừng bao giờ làm ngược lại.

---

## 4. ufw — dùng trên server đơn lẻ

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

> **⚠️ CẢNH BÁO — cách mất server nhanh nhất**:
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

---

## 5. `[Cloud]` Security Group vs Network ACL

Đây là chỗ nhiều người mới lên cloud vấp:

```
                Security Group              Network ACL
Gắn vào         Instance/ENI                Subnet
Stateful?       CÓ                          KHÔNG
Rule            Chỉ có allow                Có cả allow và deny
Thứ tự          Không (gộp tất cả allow)    Có, xét theo số thứ tự tăng dần
Mặc định        Chặn hết inbound            Cho phép hết
```

> **Bẫy kinh điển của NACL** — và là **câu trả lời cho câu hỏi mở đầu thứ nhất**: vì **stateless**, nó không nhớ connection. Bạn mở inbound 443 nhưng quên mở **outbound cho dải ephemeral port (1024-65535)** → request đi vào được, response đi ra bị chặn → client thấy **timeout** dù server xử lý xong xuôi và log ghi 200 OK.
>
> Triệu chứng nhận dạng: **log server bảo thành công, client bảo timeout.** Gần như luôn là NACL hoặc firewall một chiều.

---

## 6. Thứ tự kiểm tra khi nghi firewall

```
1. Trên chính server đích:  ss -tlnp | grep <port>    → app có listen không?
2. Từ chính server đích:    curl localhost:<port>     → app tự gọi mình được không?
3. Từ máy khác cùng subnet: nc -zv <ip> <port>        → firewall của OS?
4. Từ máy khác subnet khác: nc -zv <ip> <port>        → SG / NACL / route table?

Bước nào đầu tiên fail → tầng đó là thủ phạm.
```

---

## 🔬 LAB — Biến "refused" thành "timeout"

⚙️ *Cần hai máy: một VM Ubuntu làm **server**, laptop của bạn làm **client**. Đây là lab quan trọng nhất của cả bộ tài liệu.*

Trong lab này, `SERVER_IP` là IP của VM. Thay bằng IP thật của bạn.

### Bước 1 — Chuẩn bị trên server

```bash
# TRÊN SERVER — LUÔN mở SSH TRƯỚC, nếu không sẽ tự khoá mình
sudo ufw allow 22/tcp
sudo ufw status | grep 22          # XÁC NHẬN rule đã có rồi mới enable
sudo ufw --force enable
sudo ufw status verbose

# Chạy một service để test
python3 -m http.server 8080 --bind 0.0.0.0
```

### Bước 2 — Đo thời gian từ client

```bash
# TRÊN CLIENT
time nc -zv SERVER_IP 8080
```

Chưa có rule cho 8080, mà `ufw` mặc định `deny incoming` → bạn sẽ thấy **treo rất lâu**.

### Bước 3 — Kiểu REJECT: chặn nhưng có trả lời

```bash
# TRÊN SERVER
sudo ufw reject 8080/tcp
```
```bash
# TRÊN CLIENT
time nc -zv SERVER_IP 8080
# → "Connection refused", real ~0.0Xs     ← trả lời NGAY
```

### Bước 4 — Kiểu DROP: chặn và im lặng

```bash
# TRÊN SERVER
sudo ufw delete reject 8080/tcp
sudo ufw deny 8080/tcp            # trong ufw, "deny" chính là DROP
```
```bash
# TRÊN CLIENT
time nc -zv SERVER_IP 8080
# → treo rất lâu rồi mới báo timeout, real ~2 phút
```

**💡 Nhận ra điều gì chưa?** **Cùng một firewall, cùng một port, cùng một app đang chạy** — chỉ khác kiểu chặn mà thông báo lỗi hoàn toàn khác nhau.

Con số ~127 giây ở bước 4 chính là `tcp_syn_retries = 6` của kernel mà [Bài 06](./06-chuyen-phat-tcp-udp.md) đã nói: SYN gửi lại sau 1, 2, 4, 8, 16, 32 giây rồi mới bỏ cuộc.

**Từ giờ khi thấy timeout, phản xạ đầu tiên phải là *nghi firewall*, không phải nghi app.**

### Bước 5 — Nhìn thấy sự khác biệt bằng tcpdump

```bash
# TRÊN SERVER, terminal thứ hai
sudo tcpdump -nn -i any 'port 8080' -c 10
```
```bash
# TRÊN CLIENT, trong khi rule DROP còn hiệu lực
nc -zv SERVER_IP 8080
```

Bạn sẽ thấy **chỉ có SYN đi vào, lặp đi lặp lại, không có gì đáp lại**. Đó là hình ảnh trực quan của timeout — đối lập hoàn toàn với gói `[R.]` mà bạn đã bắt được ở [Bài 06](./06-chuyen-phat-tcp-udp.md).

### Bước 6 — Mở ra và xác nhận

```bash
# TRÊN SERVER
sudo ufw delete deny 8080/tcp
sudo ufw allow 8080/tcp
sudo iptables -L -n -v | grep 8080     # cột pkts có tăng không?
```
```bash
# TRÊN CLIENT
time nc -zv SERVER_IP 8080             # → succeeded, tức thì
```

**Dọn dẹp**: `sudo ufw delete allow 8080/tcp`

---

## Sai lầm kinh điển

> **1. `ufw enable` trước khi `ufw allow 22/tcp`.**
> Phiên SSH đang mở vẫn sống nhờ stateful, nên bạn tưởng không sao. Đóng terminal là mất server vĩnh viễn — trừ khi có console của nhà cung cấp. Đây là cách phổ biến nhất để mất một server production.

> **2. Thấy mất gói rải rác là đổ cho "mạng chập chờn".**
> Firewall chặn thì **nhất quán**. Mất gói **ngẫu nhiên, tăng theo tải** là dấu hiệu của conntrack đầy — và bạn có thể chứng minh trong 5 giây bằng `nstat -az | grep -i conntrack`. Đừng đoán khi có số liệu.

> **3. Trên cloud chỉ kiểm tra Security Group rồi kết luận.**
> Còn NACL ở tầng subnet, và nó **stateless**. Triệu chứng "log server 200 OK, client timeout" gần như luôn là NACL quên mở outbound cho dải ephemeral port.

---

## Tự kiểm tra

> Tự trả lời **trước** khi mở đáp án. Cuối mỗi đáp án có ghi mục để bạn quay lại đọc nếu chưa chắc.

**1.** Vì sao firewall stateful chỉ cần mở **chiều vào** mà không cần viết rule cho chiều ra?

<details>
<summary>Đáp án</summary>

Vì nó **ghi nhớ connection**:

```
Rule: allow inbound port 443

Client → Server:443       ✓ khớp rule, cho qua
Server:443 → Client:51234 ✓ TỰ ĐỘNG cho qua (thuộc connection đã thiết lập)
```

Ẩn dụ: bảo vệ ghi vào sổ *"anh A vào lúc 9:00"*. Lúc anh A đi ra, bảo vệ không hỏi giấy nữa — tra sổ thấy có tên là cho qua.

Đúng với `ufw`, `iptables` (module conntrack), **AWS Security Group**. **KHÔNG đúng với AWS Network ACL** — xem câu 11. *(Mục 1)*
</details>

**2.** "Cuốn sổ" đó tên thật là gì, và chuyện gì xảy ra khi nó đầy?

<details>
<summary>Đáp án</summary>

**Bảng conntrack** — một bảng trong kernel, mỗi connection chiếm một dòng.

Bảng có kích thước hữu hạn. Đầy bảng → kernel **vứt gói mới, im lặng, không báo ai cả**.

Đó là cái giá phải trả cho tính năng "stateful": muốn nhớ thì phải có chỗ để nhớ. *(Mục 2)*
</details>

**3.** Viết ba lệnh để trả lời: bảng conntrack đang dùng bao nhiêu, trần bao nhiêu, và đã từng mất gói chưa?

<details>
<summary>Đáp án</summary>

```bash
cat /proc/sys/net/netfilter/nf_conntrack_count   # đang dùng
cat /proc/sys/net/netfilter/nf_conntrack_max     # trần

nstat -az | grep -i conntrack
# NfConntrackDrop  0   ← 0 là lành; khác 0 là ĐÃ MẤT GÓI THẬT
```

Bổ sung:
```bash
conntrack -S            # thống kê theo CPU: insert_failed, drop, early_drop
dmesg -T | grep -i conntrack
```

`NfConntrackDrop` khác 0 là bằng chứng cứng — không còn phải đoán. *(Mục 2)*
</details>

**4.** Vì sao conntrack đầy lại gây mất gói **rải rác** chứ không phải chặn hết?

<details>
<summary>Đáp án</summary>

Vì bảng chỉ từ chối **kết nối mới** khi đang đầy, còn các kết nối **đã có entry** vẫn chạy bình thường.

Số entry lên xuống liên tục — cái cũ hết hạn, cái mới thêm vào. Nên bảng lúc đầy lúc vơi, và một kết nối mới có "may mắn" hay không phụ thuộc vào đúng thời điểm nó tới.

Kết quả nhìn từ ngoài: tỉ lệ lỗi vài phần trăm, **tăng khi traffic tăng**, và **không lặp lại được** khi test thủ công. Đây là loại sự cố tốn nhiều thời gian nhất nếu không biết chỗ mà nhìn. *(Mục 2)*
</details>

**5.** Làm sao **phân biệt** "conntrack đầy" với "firewall chặn"?

<details>
<summary>Đáp án</summary>

| | conntrack đầy | firewall chặn |
|---|---|---|
| Kiểu mất gói | **Rải rác, ngẫu nhiên** | **Nhất quán** |
| Theo tải | Tỉ lệ lỗi **tăng khi traffic tăng** | Không liên quan tới tải |
| Test thủ công | Khó lặp lại | Lặp lại 100% |
| Bằng chứng | `nf_conntrack_count` bám sát `max` | Rule trong `iptables -L -n -v` |

Câu chốt: **firewall đã chặn là chặn hết, không có chuyện lúc được lúc không.** *(Mục 2)*
</details>

**6.** Kể ba nơi bảng conntrack đầy nhanh nhất. Một thay đổi nào cứu được cả ba?

<details>
<summary>Đáp án</summary>

1. **NAT instance / gateway tự dựng** — gánh conntrack cho **toàn bộ** subnet phía sau.
2. **Node Kubernetes** — kube-proxy chế độ iptables tạo entry cho mọi kết nối pod-to-pod và mọi Service. Node đông pod là bảng phình rất nhanh.
3. **Máy có traffic ngắn-nhiều** — health check, scrape metrics mỗi 15 giây, microservice không dùng keep-alive.

**Bật keep-alive / connection pool** cứu được trường hợp 3 triệt để, và giảm đáng kể trường hợp 2. Nó cũng cứu luôn vấn đề TIME_WAIT ở Bài 14 — một thay đổi, ba lợi ích. *(Mục 2)*
</details>

**7.** Ngoài "bảng nhỏ", nguyên nhân phổ biến hơn khiến conntrack đầy là gì?

<details>
<summary>Đáp án</summary>

**Entry sống quá dai.**

```bash
sysctl net.netfilter.nf_conntrack_tcp_timeout_established
# 432000  ← 5 NGÀY cho một connection có khi đã đóng từ đời nào
```

Bảng đầy vì **rác** chứ không phải vì tải thật. Hạ xuống mức hợp lý:
```
net.netfilter.nf_conntrack_tcp_timeout_established = 3600   # 1 giờ
net.netfilter.nf_conntrack_tcp_timeout_time_wait = 30
```

Nếu nới `nf_conntrack_max` thì nhớ nới **cả hash bucket** (`nf_conntrack_buckets ≈ max/4`), không thì tra bảng chậm dần theo kích thước. Và mỗi entry tốn ~300 byte — 524288 entry ≈ 150MB RAM. *(Mục 2)*
</details>

**8.** Ba yếu tố của một luật firewall là gì? Ba hành động có thể chọn?

<details>
<summary>Đáp án</summary>

| Yếu tố | Lựa chọn |
|---|---|
| **Hướng** | vào (inbound) hay ra (outbound) |
| **Điều kiện** | IP nguồn/đích, port, giao thức |
| **Hành động** | ALLOW · **DROP** (chặn im lặng) · **REJECT** (chặn có báo) |

Và **nguyên tắc vàng**: **Default DENY** — chặn tất cả, chỉ mở đúng cái cần. Đừng bao giờ làm ngược lại. *(Mục 3)*
</details>

**9.** Bạn `nc -zv` tới một cổng và nhận `Connection refused` **tức thì**. Firewall dùng DROP hay REJECT?

<details>
<summary>Đáp án</summary>

**REJECT** — hoặc không có firewall nào cả.

Lỗi tức thì nghĩa là **có ai đó đã trả lời**. Với DROP thì không ai trả lời gì cả, bạn phải chờ ~127 giây.

Nhưng chú ý: `Connection refused` cũng có thể đơn giản là **app chưa chạy** (kernel trả RST). Muốn phân biệt thì phải lên chính server chạy `ss -tlnp` — bước 1 trong quy trình ở mục 6.

Server public gần như luôn dùng **DROP** vì nó không tiết lộ thông tin cho kẻ scan. Nên gặp timeout, phản xạ đầu tiên là **nghi firewall**. *(Mục 3)*
</details>

**10.** Kể **đúng thứ tự** các bước bật ufw an toàn trên server từ xa. Bỏ bước nào là mất server?

<details>
<summary>Đáp án</summary>

```bash
1. ufw status verbose        # xem hiện trạng TRƯỚC TIÊN
2. ufw allow 22/tcp          # ← BỎ BƯỚC NÀY LÀ MẤT SERVER
3. ufw status | grep 22      # XÁC NHẬN rule đã có
4. ufw enable
5. Mở một terminal MỚI, test SSH        # ← và bước này
6. Vào được rồi mới đóng terminal cũ
```

**Bỏ bước 2** là chết chắc. Nhưng nguy hiểm ở chỗ: phiên SSH hiện tại **vẫn sống** nhờ stateful, nên bạn tưởng không sao. Đóng terminal là mất server vĩnh viễn — trừ khi có console của nhà cung cấp.

**Bỏ bước 5** cũng nguy hiểm tương tự: bạn không phát hiện ra vấn đề cho tới khi đã quá muộn. *(Mục 4)*
</details>

**11.** Trong `iptables -L -n -v`, cột nào là công cụ chẩn đoán mạnh nhất? Nó nói gì?

<details>
<summary>Đáp án</summary>

Cột **`pkts`** — số packet đã khớp rule đó.

```
pkts bytes target prot opt source        destination
 142  8520 ACCEPT tcp  --  10.0.0.10/32  0.0.0.0/0  tcp dpt:22
   0     0 DROP   tcp  --  0.0.0.0/0     0.0.0.0/0  tcp dpt:8080
   ↑ rule này chưa từng khớp packet nào
```

Nếu rule bạn **nghĩ** đang chặn mà `pkts = 0`, thì packet đã bị chặn ở **rule khác**, hoặc **chưa từng tới máy này** — hai kết luận rất khác nhau và cả hai đều hữu ích.

Nhớ dùng `-n` để không resolve DNS (nhanh hơn nhiều). *(Mục 4)*
</details>

**12.** So sánh Security Group và Network ACL trên 5 tiêu chí.

<details>
<summary>Đáp án</summary>

```
                Security Group              Network ACL
Gắn vào         Instance/ENI                Subnet
Stateful?       CÓ                          KHÔNG
Rule            Chỉ có allow                Có cả allow và deny
Thứ tự          Không (gộp tất cả allow)    Có, xét theo số thứ tự tăng dần
Mặc định        Chặn hết inbound            Cho phép hết
```

Dòng **Stateful** là dòng gây ra nhiều sự cố nhất — xem câu tiếp theo. *(Mục 5)*
</details>

**13.** Log server ghi `200 OK`, client báo timeout. Nghi gì đầu tiên trên AWS?

<details>
<summary>Đáp án</summary>

**Network ACL quên mở outbound cho dải ephemeral port (1024–65535).**

NACL là **stateless** — nó không nhớ rằng request đi vào đã được cho phép. Response đi ra là một **gói tin mới**, phải khớp rule outbound riêng. Không có rule đó thì response bị chặn.

Server hoàn toàn không biết chuyện gì xảy ra: nó đã ghi log 200 và coi như xong việc. Client thì chờ mãi không thấy gì.

Đây là lý do Security Group (stateful) dễ dùng hơn hẳn, và vì sao đa số hạ tầng chỉ dùng SG, để NACL ở mặc định. *(Mục 5)*
</details>

**14.** Viết quy trình 4 bước kiểm tra khi nghi firewall. Vì sao thứ tự đó lại quan trọng?

<details>
<summary>Đáp án</summary>

```
1. Trên chính server đích:  ss -tlnp | grep <port>   → app có listen không?
2. Từ chính server đích:    curl localhost:<port>    → app tự gọi mình được không?
3. Từ máy khác cùng subnet: nc -zv <ip> <port>       → firewall của OS?
4. Từ máy khác subnet khác: nc -zv <ip> <port>       → SG / NACL / route table?
```

**Thứ tự quan trọng vì mỗi bước loại trừ được một tầng.** Bước nào **đầu tiên fail** → tầng đó là thủ phạm, và bạn không cần kiểm tra các bước sau.

Nhảy thẳng vào bước 4 rồi đoán là cách tốn thời gian nhất — vì fail ở đó có thể do bất kỳ nguyên nhân nào trong bốn nguyên nhân. *(Mục 6)*
</details>

**15.** `[Cloud]` EC2 cũng có giới hạn connection tracking mà bạn không nhìn thấy. Kiểm tra bằng gì, và xử lý thế nào?

<details>
<summary>Đáp án</summary>

Kiểm tra bằng metric của ENA driver:
```bash
ethtool -S eth0 | grep exceeded
# conntrack_allowance_exceeded
```

Con số này **khác 0** là instance đang bị bóp — packet bị drop im lặng, biểu hiện y hệt conntrack đầy ở tầng OS.

**Cách xử lý khác hẳn**: đổi sang **instance type to hơn**, chứ không phải sửa sysctl. Đây là giới hạn ở tầng hạ tầng, bạn không nhìn thấy và không chỉnh được từ trong máy. *(Mục 2)*
</details>

## Checklist bài 09

- [ ] Giải thích được khác biệt DROP vs REJECT qua triệu chứng phía client
- [ ] Hiểu vì sao stateful firewall chỉ cần mở chiều vào
- [ ] Biết bảng conntrack là gì, kiểm tra được `nf_conntrack_count` vs `max` và `NfConntrackDrop`
- [ ] Phân biệt được "mất gói rải rác vì conntrack đầy" và "firewall chặn nhất quán"
- [ ] Bật được ufw mà không tự khoá mình ra ngoài
- [ ] Đọc được cột `pkts` của `iptables -L -n -v` để biết rule có khớp gói nào không
- [ ] Phân biệt Security Group (stateful) vs Network ACL (stateless)
- [ ] Nhớ quy trình 4 bước kiểm tra khi nghi firewall
- [ ] **Lab**: tự tay biến "refused" thành "timeout" bằng REJECT vs DROP
- [ ] **Lab**: nhìn thấy SYN lặp đi lặp lại không có hồi âm trên tcpdump

---

⬅️ [Bài 08 — Niêm phong: TLS/HTTPS](./08-niem-phong-tls-https.md) · [📚 Mục lục](./README.md) · [Bài 10 — Vào server: SSH](./10-vao-server-ssh.md) ➡️
