# Bài 14 — Quy trình debug và bộ công cụ

> **Bộ tài liệu**: Phase 0 → [Networking](./README.md) · **Thời lượng**: ~90 phút
> **Bài trước**: [Bài 13](./13-container-va-kubernetes.md) · **Bài tiếp**: — (bài cuối)

Bài cuối. Đây là bài **quay lại tra cứu nhiều nhất** sau khi học xong — không cần thuộc, chỉ cần biết trong này có gì.

Quy trình 5 bước dưới đây chính là bảng tra ở [Bài 00](./00-tong-quan-mo-hinh-phan-tang.md) viết lại thành các bước làm.

## Học xong bài này bạn sẽ

- Thực hiện được quy trình 5 bước, đi từ tầng thấp lên tầng cao
- Đưa ra bằng chứng mạng có lỗi thật, thay vì nói "mạng có vẻ chậm"
- Bắt được đúng gói tin cần bắt bằng tcpdump

---

## Quy trình debug 5 bước khi network có vấn đề

Luôn đi **từ tầng thấp lên tầng cao**. Tìm được bước đầu tiên fail là khoanh vùng xong vấn đề.
Đây chính là bảng "tầng nào hỏng → lệnh nào" ở [Bài 00](./00-tong-quan-mo-hinh-phan-tang.md), viết lại thành quy trình.

```
Bước 1: Tầng 3 (IP) — Host có reachable không?
  ping <host>
  (ICMP có thể bị chặn dù TCP vẫn thông → ping fail chưa kết luận được gì)

Bước 2: Tầng 4 (TCP) — Port có mở không?
  nc -zv <host> <port>
  → refused = có host, không có app     (xem Bài 03)
  → timeout = firewall                  (xem Bài 05)

Bước 3: Tầng 7 (App) — Service có respond không?
  curl -v http://<host>:<port>/health

Bước 4: DNS — Tên miền có resolve đúng không?
  dig <hostname>
  (Nếu bước 1-3 dùng IP thì OK mà dùng tên thì fail → chắc chắn DNS)

Bước 5: Route — Packet đi qua đâu?
  traceroute <host>
  mtr <host>
```

## Các lệnh hay dùng nhất

```bash
# === ss — xem connections ===
ss -tlnp                    # TCP listening ports + process
ss -tnp                     # TCP established connections
ss -s                       # tổng quan (số connection theo state)
ss -tnp dst 10.0.1.10       # connections tới IP cụ thể
ss -tn state time-wait | wc -l    # đếm TIME_WAIT (xem Bài 04)

# === Mạng có THẬT SỰ tệ không? — bằng chứng thay vì cảm giác ===
ss -ti                      # chi tiết từng connection: rtt, cwnd, retrans
# rtt:12.5/3.2  → độ trễ trung bình 12.5ms, dao động 3.2ms
# retrans:0/15  → đang gửi lại 0, tổng cộng đã phải gửi lại 15 gói

nstat -az | grep -i retrans        # tổng số segment phải gửi lại
netstat -s | grep -i retrans       # cách cũ, cùng thông tin
# Tỷ lệ retransmit > 1% tổng số gói gửi đi = mạng có vấn đề THẬT
# Dưới 0.1% = mạng bình thường, đi tìm nguyên nhân ở chỗ khác

ip -s link show eth0        # đếm lỗi ở tầng 2
# RX: errors dropped / TX: errors dropped
# Các số này > 0 và tăng dần → lỗi phần cứng, driver, hoặc quá tải interface

# === tcpdump — capture packet ===
# LUÔN dùng -nn: không resolve IP và port thành tên
# (nếu không, tcpdump tự gọi DNS và làm nhiễu chính cái bạn đang bắt)
tcpdump -nn -i eth0 port 80                 # capture HTTP
tcpdump -nn -i eth0 host 10.0.1.10          # capture theo IP
tcpdump -nn -i any -c 100 port 8080         # -c 100: dừng sau 100 gói
tcpdump -nn -i eth0 -w /tmp/capture.pcap    # save để mở bằng Wireshark

# Chỉ bắt gói RST — ai đang reset connection của bạn? (xem Bài 03)
tcpdump -nn -i any 'tcp[tcpflags] & tcp-rst != 0'

# Chỉ bắt SYN — xem client có thật sự gửi request tới không
tcpdump -nn -i any 'tcp[tcpflags] & tcp-syn != 0 and port 8080'

# === netcat — Swiss Army Knife ===
nc -zv 10.0.1.10 5432       # test port 5432 có mở không
nc -l 8888                  # listen trên port 8888 (debug)
nc 10.0.1.10 8888           # connect tới server vừa listen

# === mtr — traceroute realtime ===
mtr -n api.example.com
# Xem: Loss%, Avg latency từng hop
# Hop nào bắt đầu có loss VÀ giữ nguyên tới cuối → network issue thật ở đó
# Loss chỉ ở 1 hop giữa rồi hết → router đó hạ ưu tiên ICMP, KHÔNG phải lỗi

# === nmap — scan port ===
nmap -p 80,443,8080 10.0.1.10        # scan port cụ thể
nmap -p 1-1000 10.0.1.10             # scan range
# Chỉ scan hạ tầng của chính bạn — trên cloud việc này có thể kích hoạt cảnh báo bảo mật

# === iftop — bandwidth realtime ===
iftop -i eth0 -n     # bandwidth theo connection, -n: không resolve hostname
```

## Tình huống tổng hợp: "Microservice A không gọi được Service B"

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

# Bước 3: Nếu TIMEOUT, kiểm tra firewall (xem Bài 05)
# Trên server B:
iptables -L -n -v | grep 8080     # cột pkts có tăng không?
ufw status | grep 8080
# Trên cloud: kiểm tra cả Security Group VÀ Network ACL

# Bước 4: Nếu REFUSED, kiểm tra service B
ssh B "ss -tlnp | grep 8080"
# Không có dòng nào → service chưa start
ssh B "systemctl status service-b"

# Bước 5: Service đã chạy mà vẫn refused?
ssh B "ss -tlnp | grep 8080"
# Local Address: 127.0.0.1:8080 → chỉ bind localhost, không nhận external!
# Fix: đổi bind address thành 0.0.0.0 trong config service B

# Bước 6: Port thông nhưng app vẫn báo lỗi?
curl -v http://10.0.2.10:8080/health
# Kết nối được nhưng trả 502/503/504 → vấn đề ở tầng app (xem Bài 10)
# Treo rồi timeout → app nhận request nhưng không xử lý xong (thread pool cạn?)
```

---

## Sau khi làm hết lab

Bạn đã tự tay tạo ra **mọi lỗi mạng phổ biến nhất** thay vì chỉ đọc về chúng:
refused, timeout, RST, hostname mismatch, backend chết, MTU blackhole.
Lần sau gặp chúng trên production, bạn sẽ nhận ra ngay — vì đã từng tự làm ra chúng.

---

## Checklist bài 14

- [ ] Thực hiện được quy trình 5 bước debug network issue
- [ ] Dùng `tcpdump -nn` bắt được gói RST và SYN để xác định thủ phạm
- [ ] Dùng `ss -ti` và `nstat` đưa ra bằng chứng mạng có lỗi thật, thay vì phỏng đoán
- [ ] Đọc được `mtr` và phân biệt loss thật với router hạ ưu tiên ICMP

---

⬅️ [Bài 13 — Container và Kubernetes — bước chuyển sang DevOps](./13-container-va-kubernetes.md) · [📚 Mục lục](./README.md)
