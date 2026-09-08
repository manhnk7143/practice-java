# Bài 17 — Ráp lại: chuyện gì xảy ra khi bạn gõ google.com

> **Bộ tài liệu**: [Networking document](./README.md) · **Thời lượng**: ~60 phút
> **Bài trước**: [Bài 16 — Container và Kubernetes](./16-container-va-kubernetes.md) · **Bài tiếp**: [Bài 18 — Quy trình debug và bộ công cụ](./18-quy-trinh-debug-va-cong-cu.md)
>
> **Lab**: 💻 một lệnh duy nhất, nhưng là lệnh tổng kết cả bộ tài liệu.

---

## Quay lại câu hỏi mở đầu

Ở [Bài 00](./00-cau-hoi-mo-dau-va-ban-do.md), chúng ta để một câu hỏi treo lơ lửng:

> Bạn mở trình duyệt, gõ `google.com`, nhấn Enter. Nửa giây sau trang web hiện ra.
> **Trong nửa giây đó, có khoảng 15 sự kiện khác nhau đã xảy ra, liên quan tới ít nhất 5 máy tính ở 3 quốc gia.**

Bây giờ bạn đã có đủ kiến thức để kể lại đầy đủ. **Trước khi đọc tiếp, hãy tự thử kể ra giấy.** Kể được bao nhiêu bước, ở mức chi tiết nào — đó chính là thước đo chính xác nhất cho 16 bài vừa qua.

---

## Toàn bộ 15 bước

### Giai đoạn 1 — Tìm địa chỉ *(trả lời câu hỏi AI?)*

**1. Trình duyệt kiểm tra cache của chính nó** — đã truy cập gần đây chưa? Có thì dừng luôn ở đây.

**2. Kiểm tra `/etc/hosts`** — có ai ghi đè thủ công không? File này được đọc **trước cả DNS**, và là nguyên nhân kinh điển của *"`dig` bảo IP này mà app đi vào IP khác"*.
→ [Bài 04](./04-danh-ba-dns.md)

**3. Hỏi DNS resolver**: *"google.com là IP nào?"* Địa chỉ resolver này do **DHCP cấp** cho máy bạn.
→ [Bài 02](./02-hang-xom-mac-arp-dhcp.md), [Bài 04](./04-danh-ba-dns.md)

**4. Resolver đi hỏi hộ qua ba chặng**: Root server → TLD `.com` → Authoritative của Google → trả về `142.250.190.78` kèm **TTL**. Cái TTL đó là lý do đổi DNS không có hiệu lực ngay.
→ [Bài 04](./04-danh-ba-dns.md)

### Giai đoạn 2 — Tìm đường *(trả lời câu hỏi ĐI ĐÂU?)*

**5. Máy bạn tra bảng định tuyến**: `142.250.190.78` có cùng subnet với tôi không? → Không → gửi cho **default gateway**. Mất dòng `default via` này là mất internet, dù IP vẫn nguyên.
→ [Bài 03](./03-ra-khoi-nha-routing-nat.md)

**6. Cần MAC của gateway** → gửi **ARP request** ra LAN → router trả lời. Chú ý: máy bạn hỏi MAC của **router**, không phải của Google.
→ [Bài 02](./02-hang-xom-mac-arp-dhcp.md)

**7. Đóng gói nhiều lớp**: `[Ethernet][IP][TCP][TLS][HTTP][dữ liệu]`. Mỗi lớp tốn vài chục byte — đây là gốc rễ của giới hạn MTU.
→ [Bài 00](./00-cau-hoi-mo-dau-va-ban-do.md), [Bài 14](./14-tcp-khi-scale.md)

**8. Gói tin ra khỏi nhà, tới router** → router làm **NAT**: đổi `192.168.1.10:52341` thành `1.2.3.4:60001`, ghi vào sổ để biết trả lời về cho ai.
→ [Bài 03](./03-ra-khoi-nha-routing-nat.md)

**9. Nhảy qua 10–15 hop**: ISP → mạng backbone → cáp quang biển → datacenter Google. **Mỗi router chỉ biết chặng kế tiếp**, không ai biết toàn bộ hành trình.
→ [Bài 03](./03-ra-khoi-nha-routing-nat.md)

### Giai đoạn 3 — Bắt tay và nói chuyện *(trả lời câu hỏi THẾ NÀO?)*

**10. Bắt tay TCP** với `142.250.190.78:443`: SYN → SYN-ACK → ACK. Tốn trọn một vòng đi–về trước khi gửi được byte dữ liệu nào.
→ [Bài 06](./06-chuyen-phat-tcp-udp.md)

**11. Bắt tay TLS**: gửi **SNI** `"google.com"` (chưa mã hoá — nên ISP vẫn biết bạn vào đâu) → nhận certificate → kiểm tra hạn, hostname, chuỗi CA → thống nhất khoá mã hoá.
→ [Bài 08](./08-niem-phong-tls-https.md)

**12. Gửi HTTP request** (đã mã hoá): `GET / HTTP/2` kèm header `Host: google.com` — thứ cho phép một IP phục vụ nhiều domain.
→ [Bài 07](./07-ngon-ngu-http.md)

**13. Load balancer của Google** nhận request, chọn một trong hàng nghìn server **đang healthy**, chuyển tiếp. Nó cũng ghi `X-Forwarded-For` để backend biết IP thật của bạn.
→ [Bài 12](./12-chia-tai-load-balancer.md)

**14. Server trả về** `200 OK` + HTML. Nếu backend chậm quá timeout của LB, bạn sẽ nhận `504` thay vì `200`.
→ [Bài 15](./15-http-khi-van-hanh.md)

**15. Trình duyệt đọc HTML**, thấy cần thêm CSS/JS/ảnh → **lặp lại toàn bộ quá trình trên** cho từng tài nguyên — nhưng **nhanh hơn nhiều** nhờ DNS đã cache và kết nối được tái dùng (keep-alive).
→ [Bài 14](./14-tcp-khi-scale.md)

**Tất cả trong khoảng 200–500 mili giây.**

---

## Cùng một hành trình, nhìn theo ba câu hỏi

| Câu hỏi | Bước | Cơ chế | Hỏng thì triệu chứng gì |
|---|---|---|---|
| **AI?** | 1–4 | DNS, cache, `/etc/hosts` | `Could not resolve host` |
| **AI?** | 5–6 | Routing table, ARP | `Network is unreachable` |
| **ĐI ĐÂU?** | 7–9 | Đóng gói, NAT, hop-by-hop | Timeout, gói lớn mất tích |
| **THẾ NÀO?** | 10 | TCP handshake | `Connection refused` / `timed out` |
| **THẾ NÀO?** | 11 | TLS, certificate | `certificate has expired` |
| **THẾ NÀO?** | 12–14 | HTTP, load balancer | `502` / `503` / `504` |
| **THẾ NÀO?** | 15 | Cache, keep-alive | Chậm bất thường ở request đầu |

---

## 🔬 LAB — Nhìn thấy cả 15 bước trong một lệnh

💻 *Chạy trên máy bạn.*

```bash
curl -o /dev/null -s -w "\
=== THỜI GIAN TỪNG GIAI ĐOẠN ===
DNS lookup:      %{time_namelookup}s   ← bước 3–4
TCP connect:     %{time_connect}s      ← bước 5–10
TLS handshake:   %{time_appconnect}s   ← bước 11
Byte đầu tiên:   %{time_starttransfer}s ← bước 12–14
TỔNG:            %{time_total}s

HTTP version:    %{http_version}
Mã trả về:       %{http_code}
IP đã kết nối:   %{remote_ip}
" https://google.com
```

**Nhớ rằng các mốc này là cộng dồn**, nên thời lượng thật của từng giai đoạn là:

```bash
curl -o /dev/null -s -w "%{time_namelookup} %{time_connect} %{time_appconnect} %{time_starttransfer} %{time_total}" https://google.com | \
awk '{printf "DNS      : %.3fs\nTCP      : %.3fs\nTLS      : %.3fs\nServer   : %.3fs\nTải về   : %.3fs\n", $1, $2-$1, $3-$2, $4-$3, $5-$4}'
```

**💡 Nếu bạn đọc hiểu được output này và giải thích được từng con số, bạn đã nắm được toàn bộ bộ tài liệu.**

### Chạy lại lần hai

```bash
# Chạy lại ngay lập tức
curl -o /dev/null -s -w "DNS: %{time_namelookup}s | TỔNG: %{time_total}s\n" https://google.com
```

**💡 DNS gần như bằng 0.** Đó là bước 1–2 của hành trình: cache đã có, không ai phải đi hỏi root server nữa. Chính xác là điều đã nói ở bước 15.

---

## Tự kiểm tra — bài tổng kết

> Đây là bài kiểm tra **toàn bộ 17 bài trước**. Tự trả lời trước khi mở đáp án. Câu nào bí thì quay lại đúng bài được ghi ở cuối đáp án.

**1.** Kể lại 15 bước mà không nhìn tài liệu. Nếu chỉ nhớ được 7 bước thì nên ưu tiên nhớ những bước nào?

<details>
<summary>Đáp án</summary>

Bảy bước xương sống, đủ để giải thích phần lớn sự cố:

1. **DNS** — tên → IP *(Bài 04)*
2. **Routing** — cùng subnet hay giao gateway? *(Bài 03)*
3. **ARP** — hỏi MAC của chặng kế tiếp *(Bài 02)*
4. **NAT** — đổi IP nguồn, ghi sổ *(Bài 03)*
5. **TCP handshake** — SYN / SYN-ACK / ACK *(Bài 06)*
6. **TLS handshake** — SNI, cert, khoá phiên *(Bài 08)*
7. **HTTP request/response** qua load balancer *(Bài 07, 12)*

Tám bước còn lại là chi tiết bổ sung: cache trình duyệt, `/etc/hosts`, ba chặng phân giải, đóng gói, hop-by-hop, LB chọn server, server trả HTML, lặp lại cho từng tài nguyên.
</details>

**2.** Gán mỗi giai đoạn của hành trình vào một trong **ba câu hỏi** AI? / ĐI ĐÂU? / THẾ NÀO?

<details>
<summary>Đáp án</summary>

| Câu hỏi | Bước | Cơ chế |
|---|---|---|
| **AI?** | 1–4 | DNS, cache, `/etc/hosts` |
| **AI?** | 5–6 | Routing table, ARP |
| **ĐI ĐÂU?** | 7–9 | Đóng gói, NAT, hop-by-hop |
| **THẾ NÀO?** | 10 | TCP handshake |
| **THẾ NÀO?** | 11 | TLS, certificate |
| **THẾ NÀO?** | 12–14 | HTTP, load balancer |
| **THẾ NÀO?** | 15 | Cache, keep-alive |

Ba câu hỏi này là **công cụ định vị** — khi gặp khái niệm mạng mới ở bất kỳ đâu, hỏi *"cái này trả lời câu hỏi nào?"* là cách nhanh nhất để đặt nó vào đúng chỗ. *(Bài 00)*
</details>

**3.** Trong 15 bước, bước nào **có thể bỏ qua hoàn toàn** nếu bạn vừa truy cập trang đó một phút trước?

<details>
<summary>Đáp án</summary>

**Bước 3–4 (hỏi resolver và ba chặng phân giải)** — kết quả đã nằm trong cache, còn hạn TTL.

Và tuỳ tình huống, **bước 10–11 (bắt tay TCP và TLS)** cũng bỏ qua được nếu kết nối cũ vẫn đang được giữ nhờ **keep-alive**.

Đó là lý do request thứ hai tới cùng một site nhanh hơn hẳn — và cũng là lý do connection pool quan trọng đến thế trong hệ thống nhiều microservice. *(Bài 04, Bài 14)*
</details>

**4.** Bạn dùng HTTPS. ISP **biết được** những gì trong 15 bước?

<details>
<summary>Đáp án</summary>

ISP biết:
- **Bước 3–4**: truy vấn DNS (trừ khi dùng DoH/DoT) → biết bạn hỏi tên miền nào.
- **Bước 8–9**: IP đích → biết bạn nói chuyện với máy chủ nào.
- **Bước 11**: **SNI trong Client Hello** — gửi **chưa mã hoá** → biết chính xác tên miền.

ISP **không** biết: đường dẫn cụ thể, nội dung request, dữ liệu trả về, cookie.

Tóm lại: **TLS giấu được *bạn xem gì*, không giấu được *bạn tới đâu*.** ECH sinh ra để bịt lỗ SNI nhưng chưa phổ cập. *(Bài 08)*
</details>

**5.** Trang web load rất chậm. Dựa vào 15 bước, bạn kiểm tra theo thứ tự nào?

<details>
<summary>Đáp án</summary>

Chạy đúng một lệnh `curl -w`, rồi đọc bốn con số theo thứ tự hành trình:

1. `time_namelookup` cao → **bước 3–4**, DNS *(Bài 04)*
2. `time_connect` trừ DNS cao → **bước 5–10**, mạng/routing *(Bài 03)*
3. `time_appconnect` trừ `time_connect` cao → **bước 11**, TLS *(Bài 08)*
4. `time_starttransfer` trừ `time_appconnect` cao → **bước 12–14**, app xử lý chậm *(Bài 15)*

**Một lệnh, bốn con số, khoanh vùng xong.** Đó là toàn bộ giá trị của việc hiểu 15 bước — bạn không còn phải đoán.
</details>

**6.** Ở bước 5, máy bạn quyết định gửi thẳng hay giao gateway dựa vào cái gì? Nếu thiếu dòng route đó thì lỗi gì?

<details>
<summary>Đáp án</summary>

Dựa vào **subnet mask**: đích có cùng phần mạng với tôi không?
- Cùng → gửi thẳng cho hàng xóm (dùng ARP).
- Khác → giao cho **default gateway**.

Thiếu dòng `default via ...` trong `ip route` → **`Network is unreachable`**, báo lỗi **ngay lập tức** vì máy còn không thèm gửi gói đi.

Khác hẳn `Connection timed out` (gói đã đi rồi mới bị nuốt) và `No route to host` (có route nhưng gateway không trả lời). *(Bài 01, Bài 03)*
</details>

**7.** Ở bước 8, NAT đổi cái gì và ghi gì vào sổ? Cuốn sổ đó đầy thì triệu chứng gì?

<details>
<summary>Đáp án</summary>

NAT đổi **IP nguồn + port nguồn**: `192.168.1.10:52341` → `1.2.3.4:60001`, rồi ghi cặp ánh xạ đó vào sổ để biết trả response về cho ai.

Cuốn sổ đó chính là **bảng conntrack**. Đầy sổ → kernel **vứt gói mới, im lặng**.

Triệu chứng: mất gói **rải rác, ngẫu nhiên**, tỉ lệ lỗi **tăng theo tải**, không lặp lại được khi test thủ công. Khác hẳn firewall chặn (nhất quán 100%). *(Bài 03, Bài 09)*
</details>

**8.** Ở bước 11, client kiểm tra **ba** thứ trên certificate. Kể ra, và cho biết thứ nào browser che giấu lỗi giúp bạn.

<details>
<summary>Đáp án</summary>

```
1. Còn hạn không?          (notBefore < now < notAfter)
2. Hostname khớp không?    (theo SAN, KHÔNG phải CN)
3. Chain hợp lệ không?     (ký bởi CA tin tưởng)
```

**Thứ 3 là thứ browser che giấu lỗi giúp bạn** — nó tự đi tải intermediate certificate còn thiếu (AIA fetching), nên hiện xanh lè kể cả khi server cấu hình sai.

`curl`, Java, Go thì **không** vá giúp → báo `unable to get local issuer certificate`.

Đó là lý do **browser là công cụ tệ nhất** để kiểm tra chuỗi certificate. *(Bài 08)*
</details>

**9.** Ở bước 13, load balancer làm hai việc. Kể ra, và mỗi việc có một cái bẫy gì?

<details>
<summary>Đáp án</summary>

**Việc 1 — chọn một server đang healthy**
Bẫy: nếu là **nginx OSS** thì chỉ có **passive** health check — nó phải ném request thật vào rồi bị lỗi đủ `max_fails` lần mới biết backend chết. Vài user thật đã ăn 502 trước đó.

**Việc 2 — ghi `X-Forwarded-For`**
Bẫy: XFF chỉ là header HTTP thường, **client tự bịa ra được**. Phải có `set_real_ip_from` để chỉ tin XFF từ dải proxy bạn kiểm soát. Và **L4 LB không ghi được XFF** vì nó không đọc HTTP — phải dùng PROXY protocol.

*(Bài 12)*
</details>

**10.** Ở bước 14, server trả `504` thay vì `200`. Đọc log thế nào để biết chậm ở app hay ở LB?

<details>
<summary>Đáp án</summary>

Đọc `rt` và `urt` trong log nginx (đã cấu hình `log_format` từ trước):

```
rt cao + urt cao   → app chậm, điều tra phía app
rt cao + urt thấp  → nginx hoặc network chậm, KHÔNG phải app
```

Nếu `urt` bằng **đúng** `proxy_read_timeout` → chữ ký của *"nginx bỏ cuộc"*, và **app vẫn đang chạy tiếp** ngay lúc đó.

Lưu ý: log không lấy lại được từ quá khứ — phải cấu hình `log_format` có `urt`/`us`/`ua` **trước khi** cần tới nó. *(Bài 15)*
</details>

**11.** Ở bước 15, vì sao request thứ hai nhanh hơn hẳn? Kể **ba** thứ được tái dùng.

<details>
<summary>Đáp án</summary>

1. **DNS đã cache** — không phải đi ba chặng root → TLD → authoritative nữa.
2. **Kết nối TCP đã mở và được giữ lại** (keep-alive) — không tốn RTT bắt tay.
3. **Phiên TLS tái dùng được** (session resumption) — không phải bắt tay TLS đầy đủ.

Cộng lại có thể tiết kiệm 2–3 RTT. Với server ở xa (RTT 200ms), đó là hơn nửa giây.

Đây cũng là lý do mọi hệ thống nghiêm túc đều dùng **connection pool** thay vì mở kết nối mới cho từng request. *(Bài 04, Bài 08, Bài 14)*
</details>

**12.** Trong toàn bộ 15 bước, kể **ba** chỗ mà một cấu hình sai gây ra triệu chứng "timeout" — và cách phân biệt chúng.

<details>
<summary>Đáp án</summary>

| Chỗ | Nguyên nhân | Phân biệt bằng |
|---|---|---|
| **Bước 5** | Sai route, gateway chết | Lỗi khác: `Network is unreachable` (tức thì) hoặc `No route to host` |
| **Bước 9–10** | Firewall DROP | Chờ ~127 giây; `nc -zv` cũng timeout; kiểm `iptables -L -n -v` cột `pkts` |
| **Bước 14** | App chậm hơn timeout của LB | Kết nối **được**, nhận `504`; log có `urt` cao |

Phép phân biệt then chốt: **kết nối được hay không**. Chưa kết nối được là tầng 3/4; kết nối được rồi mới timeout là tầng 7.

*(Bài 03, Bài 09, Bài 15)*
</details>

**13.** Nếu toàn bộ hành trình này diễn ra **bên trong một cluster Kubernetes**, những bước nào đổi tên thành gì?

<details>
<summary>Đáp án</summary>

```
Bước 3-4  DNS               →  CoreDNS + tên Service
Bước 5    routing           →  vẫn là routing, nhưng qua CNI plugin
Bước 8    NAT               →  kube-proxy (iptables/IPVS)
Bước 13   load balancer     →  Service + Endpoints, hoặc Ingress Controller
Bước 14   health check      →  readinessProbe / livenessProbe
```

Và một thứ **đổi giá trị chứ không đổi tên**: **MTU** từ 1500 xuống **1450**, vì overlay network bọc thêm một lớp.

Điểm mấu chốt: **các khái niệm mạng không đổi, chỉ có cách khai báo là đổi.** *(Bài 16)*
</details>

**14.** Bạn được gọi lúc 3 giờ sáng: *"service không gọi được"*. Dựa vào 15 bước, gõ lệnh gì đầu tiên và vì sao?

<details>
<summary>Đáp án</summary>

Đi **từ tầng thấp lên tầng cao**, và bước đầu tiên thường là:

```bash
nc -zv <host> <port>
```

Vì nó tách được ngay hai nhánh lớn:
- **`refused`** → tới được máy, không có app → nghi bind address hoặc app chưa chạy *(Bài 05, 06)*
- **`timeout`** → gói bị nuốt → nghi firewall *(Bài 09)*
- **Kết nối được** → vấn đề ở tầng 7 → dùng `curl -v` và đọc log *(Bài 15)*

`ping` thường được gõ trước nhưng **giá trị thấp hơn** — ICMP hay bị chặn nên `ping` fail không kết luận được gì.

Quy trình đầy đủ 5 bước ở [Bài 18](./18-quy-trinh-debug-va-cong-cu.md).
</details>

## Checklist bài 17

- [ ] Kể lại được 15 bước mà không nhìn tài liệu
- [ ] Gắn được mỗi bước vào một trong ba câu hỏi AI? / ĐI ĐÂU? / THẾ NÀO?
- [ ] Nói được bước nào bỏ qua được nhờ cache và keep-alive
- [ ] Giải thích được ISP biết gì và không biết gì khi bạn dùng HTTPS
- [ ] Đọc được output `curl -w` và chỉ ra nghẽn nằm ở bước nào
- [ ] **Lab**: chạy lệnh tổng kết và giải thích được từng con số

---

⬅️ [Bài 16 — Container và Kubernetes](./16-container-va-kubernetes.md) · [📚 Mục lục](./README.md) · [Bài 18 — Quy trình debug và bộ công cụ](./18-quy-trinh-debug-va-cong-cu.md) ➡️
