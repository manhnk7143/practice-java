# Bài 05 — Firewall và bảng conntrack

> **Bộ tài liệu**: Phase 0 → [Networking](./README.md) · **Thời lượng**: ~90 phút (đọc 45 + lab 45)
> **Bài trước**: [Bài 04](./04-tcp-khi-scale.md) · **Bài tiếp**: [Bài 06](./06-ssh.md)

Bài này nối thẳng với [Bài 03](./03-tcp-va-4-loi-ket-noi.md): *timeout thường nghĩa là firewall, refused thường nghĩa là app*. Lab 3 ở cuối bài sẽ cho bạn **tự tay** biến lỗi này thành lỗi kia.

## Học xong bài này bạn sẽ

- Giải thích được DROP vs REJECT qua đúng triệu chứng phía client
- Bật firewall mà không tự khoá mình ra khỏi server
- Biết bảng conntrack là gì và vì sao nó đầy thì mất gói rải rác
- Phân biệt Security Group (stateful) và Network ACL (stateless)

---

**Vấn đề bạn sẽ gặp**: Service chạy tốt trên máy local, deploy lên server thì timeout. Hoặc bạn vừa bật firewall và mất luôn SSH vào server.

> **Hình dung**: Firewall như **bảo vệ đứng cửa với một danh sách quy tắc, đọc từ trên xuống**. Quy tắc nào khớp trước thì áp dụng ngay, không đọc tiếp. Cuối danh sách là chính sách mặc định — thường là "không có tên trong danh sách thì không cho vào".

## Stateful — vì sao chỉ cần mở chiều vào

Firewall hiện đại **ghi nhớ connection** (stateful). Bạn chỉ cần cho phép chiều đi vào, chiều trả lời tự động được cho qua:

```
Rule: allow inbound port 443

Client → Server:443       ✓ khớp rule, cho qua
Server:443 → Client:51234 ✓ tự động cho qua (thuộc connection đã thiết lập)
                            KHÔNG cần viết rule riêng cho chiều ra
```

Điều này đúng với `ufw`, `iptables` (module conntrack) và **AWS Security Group**. Nhưng **KHÔNG đúng với AWS Network ACL** — xem phần dưới.

## Bảng conntrack — cái giá phải trả cho "stateful"

**Vấn đề bạn sẽ gặp**: Server đang chạy tốt thì bắt đầu rớt kết nối **rải rác**, không theo quy luật nào. `dmesg` hiện `nf_conntrack: table full, dropping packet`. Nhìn từ phía client thì giống hệt firewall chặn hoặc mạng chập chờn — nhưng thủ phạm chính là **cơ chế stateful vừa nói ở trên**.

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
> 3. **Máy có traffic ngắn-nhiều**: health check, scrape metrics mỗi 15 giây, microservice không dùng keep-alive. Đúng kịch bản TIME_WAIT ở [Bài 04](./04-tcp-khi-scale.md#time_wait--vấn-đề-khi-scale) — và **keep-alive cứu được cả hai vấn đề cùng lúc**.

> **Cách phân biệt với firewall thật**, thuộc lòng đi: conntrack đầy thì mất gói **rải rác và ngẫu nhiên**, tỉ lệ lỗi tăng đúng lúc traffic tăng, `nf_conntrack_count` bám sát `nf_conntrack_max`. Firewall chặn thì **nhất quán** — đã chặn là chặn hết, không có chuyện lúc được lúc không.

> **`[Cloud]`** Security Group cũng có giới hạn connection tracking tương tự ở tầng hạ tầng, chỉ khác là bạn không nhìn thấy và không chỉnh được. Trên EC2, hết hạn mức tracking biểu hiện y hệt: packet bị drop im lặng. Xem metric `conntrack_allowance_exceeded` của ENA driver (`ethtool -S eth0 | grep exceeded`) — con số này khác 0 là instance đang bị bóp, và cách xử lý là đổi instance type to hơn chứ không phải sửa OS.

## ufw — dùng trên server đơn lẻ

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

> **CẢNH BÁO — cách mất server nhanh nhất**:
> Chạy `ufw default deny incoming && ufw enable` khi chưa có rule cho phép SSH → phiên SSH hiện tại có thể vẫn sống (nhờ stateful), nhưng **không kết nối mới nào vào được nữa**. Đóng terminal là mất server.
>
> Quy trình an toàn: `ufw allow 22/tcp` → `ufw status` xác nhận rule đã có → `ufw enable` → **mở một terminal MỚI test SSH** → xác nhận vào được rồi mới đóng terminal cũ.

## iptables — đọc để chẩn đoán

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

## `[Cloud]` Security Group vs Network ACL

Đây là chỗ nhiều người mới lên cloud vấp:

```
                Security Group              Network ACL
Gắn vào         Instance/ENI                Subnet
Stateful?       CÓ                          KHÔNG
Rule            Chỉ có allow                Có cả allow và deny
Thứ tự          Không (gộp tất cả allow)    Có, xét theo số thứ tự tăng dần
Mặc định        Chặn hết inbound            Cho phép hết
```

> **Bẫy kinh điển của NACL**: vì **stateless**, nó không nhớ connection. Bạn mở inbound 443 nhưng quên mở **outbound cho dải ephemeral port (1024-65535)** → request đi vào được, response đi ra bị chặn → client thấy **timeout** dù server xử lý xong xuôi và log ghi 200 OK.
>
> Triệu chứng nhận dạng: log server bảo thành công, client bảo timeout. Gần như luôn là NACL hoặc firewall một chiều.

## Thứ tự kiểm tra khi nghi firewall

```
1. Trên chính server đích:  ss -tlnp | grep <port>    → app có listen không?
2. Từ chính server đích:    curl localhost:<port>     → app tự gọi mình được không?
3. Từ máy khác cùng subnet: nc -zv <ip> <port>        → firewall của OS?
4. Từ máy khác subnet khác: nc -zv <ip> <port>        → SG / NACL / route table?

Bước nào đầu tiên fail → tầng đó là thủ phạm.
```

---

## Lab 3 — Biến "refused" thành "timeout" (quan trọng nhất)

**Mục tiêu**: tự tay chứng minh quy tắc *REJECT → refused, DROP → timeout* ở [Bài 03](./03-tcp-va-4-loi-ket-noi.md) và ở phần trên.

```bash
# Trên VM-B — LUÔN mở SSH TRƯỚC, nếu không sẽ tự khoá mình
sudo ufw allow 22/tcp
sudo ufw --force enable
sudo ufw status verbose

# Giữ python3 -m http.server 8080 --bind 0.0.0.0 đang chạy
```

```bash
# Trên VM-A — đo thời gian, đây mới là điều cần thấy
time nc -zv 10.0.2.20 8080
```

Bây giờ thử lần lượt hai kiểu chặn trên VM-B:

```bash
# ── Kiểu 1: REJECT — chặn nhưng có trả lời ──
sudo ufw reject 8080/tcp
```
```bash
# Trên VM-A:
time nc -zv 10.0.2.20 8080
# → "Connection refused", real ~0.00s     ← trả lời NGAY
```

```bash
# ── Kiểu 2: DROP — chặn và im lặng ──
# Trên VM-B:
sudo ufw delete reject 8080/tcp
sudo ufw deny 8080/tcp            # trong ufw, "deny" chính là DROP
```
```bash
# Trên VM-A:
time nc -zv 10.0.2.20 8080
# → treo rất lâu rồi mới báo timeout, real ~2 phút
```

**Quan sát được gì**: **cùng một firewall, cùng một port, cùng một app đang chạy** — chỉ khác kiểu chặn mà thông báo lỗi hoàn toàn khác nhau. Từ giờ khi thấy timeout, phản xạ đầu tiên phải là *nghi firewall*, không phải nghi app.

**Dọn dẹp**: `sudo ufw delete deny 8080/tcp`

---

## Checklist bài 05

- [ ] Giải thích được khác biệt DROP vs REJECT qua triệu chứng phía client
- [ ] Hiểu vì sao stateful firewall chỉ cần mở chiều vào
- [ ] Phân biệt Security Group (stateful) vs Network ACL (stateless)
- [ ] Bật được ufw mà không tự khoá mình ra ngoài
- [ ] Biết bảng conntrack là gì, kiểm tra được `nf_conntrack_count` vs `max` và `NfConntrackDrop`
- [ ] Phân biệt được "mất gói rải rác vì conntrack đầy" và "firewall chặn nhất quán"
- [ ] **Lab 3**: tự tay biến "refused" thành "timeout" bằng REJECT vs DROP

---

⬅️ [Bài 04 — TCP khi scale — hàng đợi, TIME_WAIT, MTU](./04-tcp-khi-scale.md) · [📚 Mục lục](./README.md) · [Bài 06 — SSH — kết nối server an toàn](./06-ssh.md) ➡️
