# Bài 06 — Chuyển phát: TCP và UDP

> **Bộ tài liệu**: [Networking document](./README.md) · **Thời lượng**: ~90 phút (đọc 45 + lab 45)
> **Bài trước**: [Bài 05 — Số phòng: port, socket và bind address](./05-so-phong-port-va-bind.md) · **Bài tiếp**: [Bài 07 — Ngôn ngữ: HTTP](./07-ngon-ngu-http.md)
>
> **Lab**: 💻 chạy trọn trên máy bạn.

---

## Câu hỏi mở đầu

Bốn thông báo lỗi này bạn sẽ gặp **hằng ngày** trong đời làm ops:

```
Connection refused
Connection timed out
Connection reset by peer
Broken pipe
```

**Chúng khác nhau thế nào, và mỗi cái chỉ về hướng nào?**

Đọc xong bài này bạn phải phân biệt được chúng **chỉ bằng cách nhìn thông báo và đếm thời gian chờ** — trước cả khi mở log ra xem.

---

## Chỗ này nằm đâu trong hệ thống bưu chính

> Bài 01–05 lo chuyện **địa chỉ**: gửi cho ai, ở đâu, phòng nào. Bài này là chuyện **dịch vụ chuyển phát**: gửi thư bảo đảm có ký nhận (TCP), hay thả tờ rơi vào hòm rồi thôi (UDP)?
>
> → Bài này trả lời câu hỏi **THẾ NÀO?** — câu hỏi thứ ba trong [ba câu hỏi](./00-cau-hoi-mo-dau-va-ban-do.md#2-ba-câu-hỏi-mà-mọi-hệ-thống-mạng-phải-trả-lời).

---

## Học xong bài này bạn sẽ

- Phân biệt được 4 lỗi kết nối kinh điển và biết mỗi cái chỉ về đâu
- Từ "refused hay timeout" suy ra ngay đang gặp vấn đề **app** hay **firewall**
- Nhìn thấy 3-way handshake và gói RST **thật** trên màn hình
- Hiểu vì sao video call dùng UDP chứ không dùng TCP

---

## 1. Hai triết lý chuyển phát

| | TCP | UDP |
|---|---|---|
| Ẩn dụ | **Thư bảo đảm** — ký nhận, mất thì gửi lại | **Thả tờ rơi** — gửi xong là xong |
| Đảm bảo tới nơi | Có | Không |
| Đảm bảo đúng thứ tự | Có | Không |
| Thiết lập kết nối | Có (bắt tay 3 bước) | Không |
| Tốc độ | Chậm hơn | Nhanh hơn |
| Dùng cho | Web, email, file, database, SSH | Video call, game, DNS, streaming |

Và một giao thức thứ ba, không dùng để truyền dữ liệu:

```
TCP  — Có bắt tay, đảm bảo tới nơi, đúng thứ tự, tự gửi lại khi mất
       Dùng cho: HTTP, SSH, database — mọi thứ cần chính xác
       Giá phải trả: chậm hơn, tốn 1 vòng bắt tay trước khi gửi dữ liệu

UDP  — Gửi và quên. Không bắt tay, không đảm bảo, không thứ tự
       Dùng cho: DNS, NTP, video call, game, QUIC/HTTP3
       Được lợi: không có độ trễ bắt tay, mất gói thì bỏ qua luôn

ICMP — KHÔNG phải để truyền dữ liệu, mà để BÁO LỖI và chẩn đoán
       ping chạy bằng ICMP echo request/reply
       traceroute trên Linux thì KHÔNG — mặc định gửi UDP (xem hệ quả 3 bên dưới)
       Cũng là cách mạng báo "gói quá lớn" (xem MTU ở Bài 14)
```

> **Ba hệ quả rất thực tế**:
> 1. **DNS chạy trên UDP port 53**, chỉ chuyển sang TCP khi response quá lớn (> 512 byte). Firewall chỉ mở TCP/53 mà quên UDP/53 → DNS hỏng theo kiểu rất khó hiểu: truy vấn nhỏ thì được, truy vấn lớn thì không.
> 2. **Nhiều nơi chặn sạch ICMP** vì nghĩ là bảo mật. Hậu quả: `ping` fail dù dịch vụ vẫn chạy tốt (nên **ping fail không kết luận được gì**), và tệ hơn là làm hỏng cơ chế dò MTU — xem Bài 14.
> 3. **`traceroute` mặc định KHÔNG dùng ICMP.** Trên Linux nó gửi **UDP tới dải port cao (33434+)** rồi chờ ICMP "time exceeded" đi ngược về; chỉ `mtr` và `tracert` của Windows mới dùng ICMP echo. Hệ quả: mở ICMP đầy đủ rồi mà `traceroute` vẫn im lặng là chuyện bình thường — thứ đang bị chặn là UDP. Muốn dò đúng đường mà dịch vụ thật đi thì dùng `traceroute -I` (ICMP) hoặc `traceroute -T -p 443` (TCP).

### Vì sao video call dùng UDP

Nếu một khung hình bị mất:

- **TCP** sẽ dừng lại, yêu cầu gửi lại khung hình đó, đợi nó tới → **video bị giật, độ trễ tăng dồn**
- **UDP** kệ nó, chạy tiếp khung hình mới → **hình hơi xấu một giây rồi bình thường**

Với dữ liệu thời gian thực, **trễ còn tệ hơn mất mát**. Đó là lý do UDP tồn tại.

---

## 2. TCP 3-way Handshake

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

**Hệ quả thực tế**: mỗi kết nối TCP tốn **một vòng đi–về (RTT)** trước khi gửi được byte dữ liệu đầu tiên. Server ở Mỹ (RTT ~200ms) thì bạn mất 200ms chỉ để chào hỏi. Đây là lý do người ta phát minh ra connection pooling, keep-alive, HTTP/2 — và là chủ đề của Bài 14.

---

## 3. Bốn lỗi kết nối kinh điển

Đây là phần trả lời câu hỏi mở đầu.

### "Connection refused" — server chủ động nói "không có ai ở đây"

```
Nguyên nhân:
  1. App chưa start (port chưa được listen)
  2. App bind sai địa chỉ (bind 127.0.0.1 thay vì 0.0.0.0) ← xem Bài 05
  3. Firewall REJECT packet (có trả lời, không im lặng)
     Lưu ý: hai nguyên nhân này gửi HAI GÓI KHÁC NHAU, cùng cho ra một
     thông báo "Connection refused" ở phía client:
       app chưa listen  → kernel trả TCP RST
       ufw/iptables REJECT → mặc định trả ICMP port-unreachable
     Bắt bằng tcpdump (Lab 2) thì sẽ thấy rõ khác biệt này.

Đặc điểm nhận dạng: lỗi trả về NGAY (< 1ms nếu cùng mạng), không phải chờ

Debug:
  ss -tlnp | grep <port>    # có ai đang listen port này không?
  # Nếu không có → app chưa chạy
  # Nếu có nhưng là 127.0.0.1 → bind sai địa chỉ
```

### "Connection timed out" — packet bị nuốt, không ai trả lời

```
Nguyên nhân:
  1. Firewall DROP packet (không reject, chỉ im lặng)
  2. Server quá tải, SYN queue đầy
  3. Sai IP/hostname — packet đi nhầm chỗ
  4. Network issue giữa 2 bên

Đặc điểm nhận dạng: treo rất lâu rồi mới báo lỗi
                    (client retry SYN nhiều lần trước khi bỏ cuộc)

Debug:
  ping <host>               # host có reachable không?
  traceroute <host>         # packet đi tới đâu bị mất?
  ss -s                     # phía server: SYN queue có đầy không?
```

> **Chờ bao lâu mới báo timeout?** Trên Linux mặc định `tcp_syn_retries = 6`: SYN được gửi lại sau 1s, 2s, 4s, 8s, 16s, 32s → tổng cộng **khoảng 127 giây** mới bỏ cuộc. Nếu bạn thấy lỗi sau 10–30 giây thì đó là timeout do **ứng dụng tự đặt**, không phải của kernel.

> **Refused hay Timeout — đây là manh mối firewall quan trọng nhất**:
> Firewall cấu hình `REJECT` → bạn nhận "refused".
> Firewall cấu hình `DROP` → bạn nhận "timeout".
> Đa số firewall production dùng DROP (không tiết lộ thông tin cho kẻ scan). Nên **timeout thường nghĩa là firewall**, refused thường nghĩa là app.

### "Connection reset by peer" (RST) — đang kết nối thì bị cắt phũ phàng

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

### "Broken pipe" — connection đang dùng thì bị đóng giữa chừng

```
Nguyên nhân:
  1. Server crash hoặc restart
  2. Timeout (idle connection bị kill bởi firewall/LB)
  3. Network interruption tạm thời

Giải pháp: implement reconnect logic, dùng connection pool với health check
```

### Bảng chốt — nhìn lỗi đoán hướng

| Lỗi | Thời gian | Nghĩa là | Đi tìm ở |
|---|---|---|---|
| `Connection refused` | Tức thì | Tới được máy, không ai giữ cổng đó | App (Bài 05) |
| `Connection timed out` | ~127 giây | Gói bị nuốt im lặng | Firewall (Bài 09) |
| `Connection reset` | Đang chạy thì đứt | Phía kia huỷ ngang | App crash, LB, backlog (Bài 14) |
| `Broken pipe` | Khi bạn ghi tiếp | Bạn ghi vào kết nối đã chết | Cùng nguyên nhân với RST |

> → Cả bốn lỗi này đều là câu trả lời **THẾ NÀO?** thất bại theo bốn kiểu khác nhau.

---

## 🔬 LAB 1 — TCP và UDP khác nhau ở đâu

💻 *Chạy trên máy bạn. Lab ngắn nhưng dạy được thứ khó nói bằng lời.*

### TCP

```bash
# Terminal 1
nc -l 9999
```
```bash
# Terminal 2
nc localhost 9999
```

Gõ ở Terminal 2 → chữ hiện ở Terminal 1. Bây giờ **đóng Terminal 1** (Ctrl+C), rồi gõ tiếp ở Terminal 2.

→ Terminal 2 **báo lỗi và thoát**. TCP biết bên kia đã chết.

### UDP

```bash
# Terminal 1
nc -u -l 9999
```
```bash
# Terminal 2
nc -u localhost 9999
```

Gõ ở Terminal 2 → chữ hiện ở Terminal 1. Bây giờ **đóng Terminal 1**, rồi gõ tiếp ở Terminal 2.

→ Terminal 2 **vẫn gõ được bình thường, không lỗi gì cả.**

**💡 UDP không biết bên kia đã chết.** Nó cứ gửi vào hư không. Đây chính là bản chất "connectionless" — và cũng là lý do mọi ứng dụng dùng UDP đều phải **tự** xử lý mất mát ở tầng trên.

---

## 🔬 LAB 2 — Nhìn thấy gói tin thật

💻 *Chạy trên máy bạn.*

### Bước 1 — Bắt cái bắt tay 3 bước

```bash
# Terminal 1 — bắt gói
sudo tcpdump -nn -i any 'host example.com and tcp' -c 10
```

```bash
# Terminal 2 — đợi tcpdump khởi động xong rồi mới tạo kết nối
sleep 1
curl -s http://example.com > /dev/null
```

Quan sát Terminal 1:

```
IP 192.168.1.10.52341 > 93.184.216.34.80: Flags [S]      ← SYN
IP 93.184.216.34.80 > 192.168.1.10.52341: Flags [S.]     ← SYN-ACK
IP 192.168.1.10.52341 > 93.184.216.34.80: Flags [.]      ← ACK   ← xong 3 bước
IP 192.168.1.10.52341 > 93.184.216.34.80: Flags [P.]     ← dữ liệu HTTP mới bắt đầu
```

**💡 Bạn vừa nhìn thấy sơ đồ ở mục 2 bằng mắt thật.**

**Bảng tra cờ TCP** — đáng nhớ, bạn sẽ đọc chúng suốt đời:

| Cờ | Nghĩa |
|---|---|
| `[S]` | SYN — xin mở kết nối |
| `[S.]` | SYN-ACK — đồng ý, kèm số thứ tự của tôi |
| `[.]` | ACK — xác nhận suông |
| `[P.]` | Push — có dữ liệu thật |
| `[F.]` | FIN — đóng kết nối lịch sự |
| `[R]` / `[R.]` | **RST — huỷ ngang, phũ phàng** |

### Bước 2 — Nhìn thấy "Connection refused" là một gói tin thật

```bash
# Terminal 1
sudo tcpdump -nn -i lo -c 6 'tcp port 9999'
```

```bash
# Terminal 2 — gọi vào một cổng KHÔNG có ai listen
sleep 1
curl --max-time 5 http://127.0.0.1:9999/
# → curl: (7) Failed to connect ... Connection refused
```

Terminal 1 hiện:

```
IP 127.0.0.1.51234 > 127.0.0.1.9999: Flags [S]      ← SYN đi
IP 127.0.0.1.9999 > 127.0.0.1.51234: Flags [R.]     ← RST về NGAY
```

**💡 "Connection refused" không phải một thông báo do phần mềm bịa ra** — nó là **một gói tin RST có thật** trên đường truyền. Kernel của máy đích trả lời *"không có ai ở cổng này"* chỉ trong vài micro giây.

Đối lập lại: khi firewall DROP, bạn sẽ thấy **chỉ có SYN gửi đi lặp đi lặp lại, không có gì đáp lại** — đó là hình ảnh trực quan của timeout. Bạn sẽ tự tạo ra cảnh đó ở Bài 09.

---

## Sai lầm kinh điển

> **1. Thấy `ping` fail là kết luận "máy chết".**
> Rất nhiều nơi chặn sạch ICMP vì tưởng làm vậy là an toàn. Máy vẫn phục vụ HTTP bình thường mà `ping` vẫn im lặng. **Ping fail không kết luận được gì** — phải test đúng cổng dịch vụ bằng `nc -zv` hoặc `curl`.

> **2. Nhầm timeout với "server chậm".**
> Server chậm thì bạn vẫn **kết nối được** rồi chờ response. Timeout ở giai đoạn bắt tay nghĩa là gói tin còn không tới nơi — hai chuyện hoàn toàn khác nhau, sửa ở hai chỗ khác nhau. `curl -w` ở Bài 07 sẽ tách bạch hai giai đoạn này cho bạn.

> **3. Mở firewall cho TCP/53 mà quên UDP/53.**
> DNS chạy trên UDP là chính. Hậu quả rất khó đoán: truy vấn nhỏ chạy tốt, truy vấn lớn (nhiều record, DNSSEC) thì hỏng — vì chỉ những cái lớn mới rơi sang TCP.

---

## Tự kiểm tra

> Tự trả lời **trước** khi mở đáp án. Cuối mỗi đáp án có ghi mục để bạn quay lại đọc nếu chưa chắc.

**1.** Nêu bốn khác biệt cốt lõi giữa TCP và UDP, kèm ẩn dụ cho mỗi loại.

<details>
<summary>Đáp án</summary>

| | TCP | UDP |
|---|---|---|
| Ẩn dụ | **Thư bảo đảm** — ký nhận, mất thì gửi lại | **Thả tờ rơi** — gửi xong là xong |
| Đảm bảo tới nơi | Có | Không |
| Đúng thứ tự | Có | Không |
| Thiết lập kết nối | Có (bắt tay 3 bước) | Không |

Hệ quả: TCP chậm hơn nhưng chính xác — dùng cho web, SSH, database. UDP nhanh hơn nhưng không hứa gì — dùng cho DNS, video call, game. *(Mục 1)*
</details>

**2.** Vì sao video call dùng UDP, dù UDP "kém tin cậy hơn"?

<details>
<summary>Đáp án</summary>

Vì với dữ liệu **thời gian thực**, **trễ còn tệ hơn mất mát**.

Nếu một khung hình bị mất:
- **TCP** dừng lại, yêu cầu gửi lại khung hình đó, đợi nó tới → **video giật, độ trễ tăng dồn** và không bao giờ đuổi kịp.
- **UDP** kệ nó, chạy tiếp khung hình mới → **hình hơi xấu một giây rồi bình thường**.

Người xem chấp nhận một giây hình xấu, nhưng không chấp nhận cuộc gọi trễ 3 giây. *(Mục 1)*
</details>

**3.** ICMP dùng để làm gì? Kể hai hệ quả thực tế khi ai đó chặn sạch ICMP.

<details>
<summary>Đáp án</summary>

ICMP **không phải để truyền dữ liệu**, mà để **báo lỗi và chẩn đoán**.

Hai hệ quả khi chặn sạch:
1. **`ping` fail dù dịch vụ vẫn chạy tốt** → nên **ping fail không kết luận được gì**. Phải test đúng cổng dịch vụ bằng `nc -zv` hoặc `curl`.
2. **Hỏng cơ chế dò MTU** (Path MTU Discovery). Router không báo được "gói quá lớn" → gói lớn biến mất im lặng → triệu chứng "nhỏ chạy, lớn treo". Đây là nội dung Bài 14.

Hệ quả thứ hai nghiêm trọng hơn nhiều, và gần như không ai nghĩ tới khi đặt rule chặn ICMP. *(Mục 1)*
</details>

**4.** DNS chạy trên giao thức gì và cổng nào? Khi nào nó chuyển sang TCP, và điều đó gây ra lỗi kiểu gì nếu firewall cấu hình thiếu?

<details>
<summary>Đáp án</summary>

**UDP port 53**, chỉ chuyển sang **TCP** khi response quá lớn (> 512 byte).

Nếu firewall chỉ mở **TCP/53** mà quên **UDP/53**, bạn gặp lỗi rất khó hiểu:
- Truy vấn **nhỏ** (một record A) → hỏng, vì nó đi UDP.

Còn nếu chỉ mở UDP mà quên TCP:
- Truy vấn nhỏ chạy tốt, truy vấn **lớn** (nhiều record, DNSSEC) → hỏng.

Kiểu lỗi "lúc được lúc không tuỳ vào tên miền" này rất tốn thời gian nếu không biết DNS dùng cả hai giao thức. *(Mục 1)*
</details>

**5.** `traceroute` mặc định trên Linux dùng giao thức gì? Vì sao mở ICMP rồi mà nó vẫn im lặng?

<details>
<summary>Đáp án</summary>

**UDP**, gửi tới dải port cao (33434+), rồi chờ ICMP "time exceeded" đi ngược về. Chỉ `mtr` và `tracert` của Windows mới dùng ICMP echo.

Nên mở ICMP đầy đủ mà `traceroute` vẫn im lặng là **chuyện bình thường** — thứ đang bị chặn là **UDP**.

Muốn dò đúng đường mà dịch vụ thật đi:
```bash
traceroute -I host          # ICMP
traceroute -T -p 443 host   # TCP, đúng cổng dịch vụ
``` *(Mục 1)*
</details>

**6.** Vì sao TCP cần đúng **ba** bước bắt tay, không phải hai?

<details>
<summary>Đáp án</summary>

Vì mỗi bên có một **số thứ tự khởi tạo (ISN)** riêng, và **cả hai** ISN đều phải được xác nhận thì mới đồng bộ được.

- **Bước 2** về tới client → chứng minh chiều **client→server** thông (server đã nhận SYN), đồng thời ack ISN của client.
- **Bước 3** về tới server → chứng minh chiều **server→client** thông, đồng thời ack ISN của server.

Thiếu bước 3 → server đã gửi ISN của mình đi nhưng **không biết client có nhận được không**, nên không thể bắt đầu truyền an toàn. *(Mục 2)*
</details>

**7.** Bắt tay TCP tốn bao nhiêu vòng đi–về trước khi gửi được byte dữ liệu đầu tiên? Điều đó dẫn tới phát minh nào?

<details>
<summary>Đáp án</summary>

**Một vòng đi–về (RTT)** trọn vẹn.

Với server ở Mỹ (RTT ~200ms), bạn mất 200ms chỉ để chào hỏi, chưa gửi được gì cả.

Đây chính là động lực sinh ra:
- **Connection pooling / keep-alive** — tái dùng kết nối, không bắt tay lại (Bài 14)
- **HTTP/2** — nhiều request trên một kết nối (Bài 07)
- **TLS 1.3 và QUIC** — gộp bớt vòng bắt tay (Bài 07, Bài 08) *(Mục 2)*
</details>

**8.** Bạn `curl` tới một service và nhận `Connection refused` sau **đúng 1 mili giây**. Firewall có phải thủ phạm không?

<details>
<summary>Đáp án</summary>

**Gần như chắc chắn không.**

Lỗi trả về tức thì nghĩa là **có ai đó đã trả lời** — kernel máy đích gửi RST về nói "không có ai ở cổng này". Gói tin của bạn đã đi tới nơi trọn vẹn.

Nghi ngờ đúng hướng: app chưa chạy, hoặc app bind vào `127.0.0.1` ([Bài 05](./05-so-phong-port-va-bind.md)).

Ngoại lệ duy nhất: firewall cấu hình `REJECT` thay vì `DROP` — nhưng production hiếm dùng REJECT vì nó tiết lộ thông tin cho kẻ dò quét. *(Mục 3)*
</details>

**9.** `Connection refused` có thể do **hai gói tin khác nhau** gây ra. Kể ra, và làm sao phân biệt?

<details>
<summary>Đáp án</summary>

```
app chưa listen      → kernel trả TCP RST
ufw/iptables REJECT  → mặc định trả ICMP port-unreachable
```

Phía client nhìn thấy **cùng một thông báo** `Connection refused` trong cả hai trường hợp.

Phân biệt bằng **tcpdump**:
```bash
sudo tcpdump -nn -i any 'port 8080'
# Thấy [R.]                   → RST, app chưa chạy
# Thấy ICMP unreachable       → firewall REJECT
```

Hoặc đơn giản hơn: lên chính server chạy `ss -tlnp | grep <port>` — có ai listen không. *(Mục 3 · Lab 2)*
</details>

**10.** Timeout của kernel Linux là bao lâu, và tính từ đâu ra? Nếu bạn thấy lỗi sau 10 giây thì nghĩa là gì?

<details>
<summary>Đáp án</summary>

**Khoảng 127 giây.**

Linux mặc định `tcp_syn_retries = 6`: SYN được gửi lại sau **1s, 2s, 4s, 8s, 16s, 32s** — cộng dồn ra ~127 giây rồi mới bỏ cuộc.

Nếu bạn thấy lỗi sau **10–30 giây**, đó là timeout do **ứng dụng tự đặt**, không phải của kernel. Ví dụ `curl --max-time`, hoặc timeout trong HTTP client của app.

Biết con số này giúp bạn phân biệt: chờ ~2 phút = kernel bỏ cuộc; chờ ngắn hơn = có ai đó đã đặt giới hạn. *(Mục 3)*
</details>

**11.** Từ "refused hay timeout", suy ra được gì về firewall?

<details>
<summary>Đáp án</summary>

```
Firewall cấu hình REJECT → bạn nhận "refused"   (có trả lời)
Firewall cấu hình DROP   → bạn nhận "timeout"   (im lặng)
```

Đa số firewall production dùng **DROP** vì nó không tiết lộ thông tin cho kẻ scan.

Nên quy tắc thực dụng: **timeout thường nghĩa là firewall**, **refused thường nghĩa là app**.

Bạn sẽ tự tay chuyển qua lại giữa hai chế độ này ở [Bài 09](./09-nguoi-gac-cong-firewall.md). *(Mục 3)*
</details>

**12.** Kể bốn nguyên nhân của `Connection reset by peer`.

<details>
<summary>Đáp án</summary>

```
1. App crash / bị OOM-killer giết giữa chừng
2. Load balancer hoặc firewall giết idle connection quá thời hạn
3. App chủ động close nhưng còn dữ liệu chưa đọc trong buffer
4. Vượt quá backlog / connection limit của server
```

Lệnh điều tra:
```bash
tcpdump -nn -i any 'tcp[tcpflags] & tcp-rst != 0'   # ai đang reset
dmesg | grep -i "killed process"                     # có bị OOM-kill không
```

Nguyên nhân 4 là chủ đề của Bài 14 — hàng đợi kết nối. *(Mục 3)*
</details>

**13.** Vì sao "connection reset" và "broken pipe" thực chất là **một câu chuyện ở hai thời điểm**?

<details>
<summary>Đáp án</summary>

Chúng là hai mặt của cùng một sự kiện:

1. Phía kia gửi **RST** → bạn nhận `connection reset by peer`. Bạn *biết* kết nối đã chết.
2. Nếu bạn **ghi tiếp** vào kết nối đó → hệ điều hành báo `broken pipe`. Lỗi này phát sinh ở **phía bạn**, vì bạn đang cố ghi vào ống đã đứt.

Nên khi thấy broken pipe trong log, đừng tìm nguyên nhân ở chỗ ghi — hãy đi tìm **cái gì đã reset kết nối trước đó**: app crash, OOM-kill, hay LB cắt idle connection. *(Mục 3)*
</details>

**14.** Đọc các cờ TCP sau trong output `tcpdump`: `[S]` `[S.]` `[.]` `[P.]` `[F.]` `[R.]`

<details>
<summary>Đáp án</summary>

| Cờ | Nghĩa |
|---|---|
| `[S]` | SYN — xin mở kết nối |
| `[S.]` | SYN-ACK — đồng ý, kèm số thứ tự của tôi |
| `[.]` | ACK — xác nhận suông |
| `[P.]` | Push — có dữ liệu thật |
| `[F.]` | FIN — đóng kết nối lịch sự |
| `[R.]` | **RST — huỷ ngang, phũ phàng** |

Nhìn `[S] [S.] [.]` liên tiếp là thấy đúng 3-way handshake. Nhìn `[S]` rồi `[R.]` ngay là "connection refused". Nhìn `[S]` lặp đi lặp lại không có hồi âm là firewall DROP. *(Mục 3 · Lab 2)*
</details>

**15.** Nếu TCP đảm bảo tin cậy hơn hẳn, vì sao HTTP/3 lại chuyển sang chạy trên UDP?

<details>
<summary>Đáp án</summary>

Vì TCP đảm bảo tin cậy **cho cả dòng dữ liệu như một khối**, và đó lại là nhược điểm khi chạy nhiều luồng song song trên một kết nối: mất **một** gói là **toàn bộ** các luồng phải dừng chờ gửi lại. Gọi là head-of-line blocking ở tầng TCP.

HTTP/3 dùng QUIC trên nền UDP để **tự cài đặt lại** cơ chế tin cậy ở tầng ứng dụng, nhưng **theo từng luồng riêng biệt**. Mất gói chỉ ảnh hưởng đúng luồng đó.

Nói cách khác: không phải "bỏ tin cậy", mà là "tự làm tin cậy theo cách linh hoạt hơn TCP vốn nằm cứng trong kernel". Chi tiết ở [Bài 07](./07-ngon-ngu-http.md). *(Mục 1 · nối sang Bài 07)*
</details>

## Checklist bài 06

- [ ] Phân biệt được 4 lỗi: refused / timed out / connection reset / broken pipe
- [ ] Từ "refused hay timeout" suy ra được đang gặp vấn đề app hay firewall
- [ ] Biết timeout của kernel là ~127 giây, và lỗi sau 10–30 giây là do app tự đặt
- [ ] Giải thích được vì sao 3-way handshake cần đúng 3 bước, không phải 2
- [ ] Phân biệt TCP / UDP / ICMP và biết DNS chạy trên UDP port 53
- [ ] Biết `ping` fail không kết luận được gì
- [ ] Đọc được cờ TCP trong output `tcpdump`: `[S]`, `[S.]`, `[.]`, `[P.]`, `[R.]`
- [ ] **Lab 1**: chứng minh UDP không biết bên kia đã chết
- [ ] **Lab 2**: nhìn thấy SYN / SYN-ACK / ACK và gói RST thật

---

⬅️ [Bài 05 — Số phòng: port, socket và bind address](./05-so-phong-port-va-bind.md) · [📚 Mục lục](./README.md) · [Bài 07 — Ngôn ngữ: HTTP](./07-ngon-ngu-http.md) ➡️
