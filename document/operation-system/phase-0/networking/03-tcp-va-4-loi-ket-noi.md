# Bài 03 — TCP và bốn lỗi kết nối kinh điển

> **Bộ tài liệu**: Phase 0 → [Networking](./README.md) · **Thời lượng**: ~90 phút (đọc 45 + lab 45)
> **Bài trước**: [Bài 02](./02-dhcp-nat-va-mang-tren-cloud.md) · **Bài tiếp**: [Bài 04](./04-tcp-khi-scale.md)

Bốn lỗi trong bài này xuất hiện **hằng ngày** trong đời làm ops. Đọc xong thì phải phân biệt được chúng chỉ bằng cách nhìn thông báo lỗi và đo thời gian chờ — trước cả khi mở log.

## Học xong bài này bạn sẽ

- Phân biệt refused / timed out / connection reset / broken pipe
- Từ thông báo lỗi suy ra ngay đang gặp vấn đề app hay firewall
- Nhìn thấy 3-way handshake và gói RST thật bằng tcpdump

---

**Vấn đề bạn sẽ gặp**: "Connection refused", "Connection timed out", "Connection reset by peer", "Broken pipe" — bốn lỗi này xuất hiện hàng ngày. Không hiểu TCP thì debug mò mẫm mãi không ra.

> **Hình dung**: TCP giống **dịch vụ chuyển phát có đảm bảo**. Bạn gửi 1 thùng hàng lớn → dịch vụ chia thành nhiều kiện nhỏ (packets), đánh số từng kiện, gửi đi nhiều đường, bên nhận ghép lại đúng thứ tự. Kiện nào mất → gửi lại. UDP thì giống thả kiện hàng xuống từ máy bay — không đảm bảo, mất thì thôi (dùng cho video call, game online vì thà mất frame còn hơn chờ).

## TCP 3-way Handshake — tại sao cần biết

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
> Mỗi bên có một **số thứ tự khởi tạo (ISN)** riêng, và cả hai ISN đều phải được xác nhận thì mới đồng bộ được.
> - Bước 2 về tới client → chứng minh chiều **client→server** thông (server đã nhận SYN), đồng thời ack ISN của client.
> - Bước 3 về tới server → chứng minh chiều **server→client** thông, đồng thời ack ISN của server.
>
> Thiếu bước 3 → server đã gửi ISN của mình đi nhưng không biết client có nhận được không, không thể bắt đầu truyền an toàn.

## Phân biệt 4 lỗi connection phổ biến nhất

**"Connection refused"** → Server chủ động nói "không có ai ở đây" (trả về RST ngay lập tức):
```
Nguyên nhân:
  1. App chưa start (port chưa được listen)
  2. App bind sai địa chỉ (bind 127.0.0.1 thay vì 0.0.0.0) ← xem Bài 01
  3. Firewall REJECT packet (có trả lời, không im lặng)
     Lưu ý: hai nguyên nhân này gửi HAI GÓI KHÁC NHAU, cùng cho ra một
     thông báo "Connection refused" ở phía client:
       app chưa listen  → kernel trả TCP RST
       ufw/iptables REJECT → mặc định trả ICMP port-unreachable
     Bắt bằng tcpdump (Lab 4) thì sẽ thấy rõ khác biệt này.

Đặc điểm nhận dạng: lỗi trả về NGAY (< 1ms nếu cùng mạng), không phải chờ

Debug:
  ss -tlnp | grep <port>    # có ai đang listen port này không?
  # Nếu không có → app chưa chạy
  # Nếu có nhưng là 127.0.0.1 → bind sai địa chỉ
```

**"Connection timed out"** → Packet bị nuốt, không ai trả lời:
```
Nguyên nhân:
  1. Firewall DROP packet (không reject, chỉ im lặng)
  2. Server quá tải, SYN queue đầy
  3. Sai IP/hostname — packet đi nhầm chỗ
  4. Network issue giữa 2 bên

Đặc điểm nhận dạng: treo vài giây tới vài chục giây rồi mới báo lỗi
                    (client retry SYN nhiều lần trước khi bỏ cuộc)

Debug:
  ping <host>               # host có reachable không?
  traceroute <host>         # packet đi tới đâu bị mất?
  ss -s                     # phía server: SYN queue có đầy không?
```

> **Refused hay Timeout — đây là manh mối firewall quan trọng nhất**:
> Firewall cấu hình `REJECT` → bạn nhận "refused".
> Firewall cấu hình `DROP` → bạn nhận "timeout".
> Đa số firewall production dùng DROP (không tiết lộ thông tin cho kẻ scan). Nên **timeout thường nghĩa là firewall**, refused thường nghĩa là app.

**"Connection reset by peer" (RST)** → Đang kết nối thì bị cắt phũ phàng:
```
Nguyên nhân:
  1. App crash / bị OOM-killer giết giữa chừng
  2. Load balancer hoặc firewall giết idle connection quá thời hạn
  3. App chủ động close nhưng còn dữ liệu chưa đọc trong buffer
  4. Vượt quá backlog / connection limit của server

Khác broken pipe thế nào?
  RST   = phía kia gửi tín hiệu "huỷ ngay lập tức", bạn nhận được thông báo
  Broken pipe = bạn ghi vào connection đã đóng, lỗi phát sinh ở phía bạn
  (Thực tế: nhận RST → lần ghi tiếp theo sinh Broken pipe. Cùng một câu chuyện,
   hai thời điểm khác nhau.)

Debug:
  # Bắt đúng gói RST để biết ai là người reset
  tcpdump -nn -i any 'tcp[tcpflags] & tcp-rst != 0'
  dmesg | grep -i "killed process"     # có bị OOM-kill không?
```

**"Broken pipe"** → Connection đang dùng thì bị đóng giữa chừng:
```
Nguyên nhân:
  1. Server crash hoặc restart
  2. Timeout (idle connection bị kill bởi firewall/LB)
  3. Network interruption tạm thời

Giải pháp: implement reconnect logic, dùng connection pool với health check
```

## Lab 2 — Tự tạo ra "Connection refused"

**Mục tiêu**: hiểu bind address là gì, vì sao nó gây ra nhiều sự cố nhất.

```bash
# Trên VM-B — chạy web server chỉ bind localhost
python3 -m http.server 8080 --bind 127.0.0.1

# Trên VM-B, mở terminal thứ 2:
ss -tlnp | grep 8080             # thấy 127.0.0.1:8080
curl -s -o /dev/null -w "%{http_code}\n" http://127.0.0.1:8080   # 200 — tự gọi mình OK

# Trên VM-A:
curl http://10.0.2.20:8080       # ← Connection refused
```

Giờ đổi cách bind:

```bash
# Trên VM-B — Ctrl+C rồi chạy lại với 0.0.0.0
python3 -m http.server 8080 --bind 0.0.0.0
ss -tlnp | grep 8080             # giờ là 0.0.0.0:8080

# Trên VM-A:
curl http://10.0.2.20:8080       # ← chạy được
```

**Quan sát được gì**: app **không hề thay đổi**, port **không hề thay đổi**, `ss` vẫn báo đang listen — chỉ mỗi địa chỉ bind khác nhau mà từ chỗ hỏng thành chạy. Đây đúng là tình huống làm nhiều người mất hàng giờ.

**Câu hỏi tự kiểm tra**: lỗi trả về **ngay lập tức** hay phải chờ? Vì sao? *(Đáp án ở phần đầu bài — server chủ động gửi RST.)*

---

## Lab 4 — Nhìn thấy gói tin thật

**Mục tiêu**: biến 3-way handshake và RST từ hình vẽ thành thứ nhìn được.

```bash
# Trên VM-B — bắt gói, để chạy nền
sudo tcpdump -nn -i any port 8080
```

```bash
# Trên VM-A — kết nối bình thường (app đang chạy)
curl http://10.0.2.20:8080
```

Trên màn hình tcpdump sẽ hiện đúng thứ tự đã học ở đầu bài:

```
10.0.2.10.51234 > 10.0.2.20.8080: Flags [S]      ← SYN
10.0.2.20.8080 > 10.0.2.10.51234: Flags [S.]     ← SYN-ACK
10.0.2.10.51234 > 10.0.2.20.8080: Flags [.]      ← ACK   ← xong 3 bước
10.0.2.10.51234 > 10.0.2.20.8080: Flags [P.]     ← dữ liệu HTTP mới bắt đầu
```

Giờ tắt app trên VM-B (Ctrl+C) rồi gọi lại từ VM-A:

```
10.0.2.10.51234 > 10.0.2.20.8080: Flags [S]      ← SYN
10.0.2.20.8080 > 10.0.2.10.51234: Flags [R.]     ← RST! Đây chính là "refused"
```

**Quan sát được gì**: "Connection refused" **không phải** một thông báo lỗi do phần mềm bịa ra — nó là **một gói tin RST có thật** trên đường truyền. Còn khi firewall DROP (Lab 3 ở [Bài 05](./05-firewall-va-conntrack.md) — nhớ quay lại chạy nó trong lúc tcpdump đang mở), bạn sẽ thấy **chỉ có SYN gửi đi lặp đi lặp lại, không có gì đáp lại** — đó là hình ảnh trực quan của timeout.

---

## Checklist bài 03

- [ ] Phân biệt được 4 lỗi: refused / timed out / connection reset / broken pipe
- [ ] Từ "refused hay timeout" suy ra được đang gặp vấn đề app hay firewall
- [ ] Giải thích được vì sao 3-way handshake cần đúng 3 bước, không phải 2
- [ ] **Lab 2**: tự tạo ra "Connection refused" chỉ bằng cách đổi bind address
- [ ] **Lab 4**: nhìn thấy SYN / SYN-ACK / ACK và gói RST thật trên tcpdump

---

⬅️ [Bài 02 — DHCP, NAT và mạng trên cloud](./02-dhcp-nat-va-mang-tren-cloud.md) · [📚 Mục lục](./README.md) · [Bài 04 — TCP khi scale — hàng đợi, TIME_WAIT, MTU](./04-tcp-khi-scale.md) ➡️
