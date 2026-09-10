# Bài 00 — Câu hỏi mở đầu và bản đồ toàn cảnh

> **Bộ tài liệu**: [Networking document](./README.md) · **Thời lượng**: ~50 phút
> **Bài trước**: — (bài đầu tiên) · **Bài tiếp**: [Bài 01 — Địa chỉ: IP và CIDR](./01-dia-chi-ip-va-cidr.md)
>
> **Bài này không có một dòng lệnh nào.** Đây là bộ khung để treo mọi kiến thức của 18 bài sau. Nhảy cóc qua bài này thì mọi thứ phía sau chỉ là một mớ thuật ngữ rời rạc.

---

## Câu hỏi mở đầu

Bạn mở trình duyệt, gõ `google.com`, nhấn Enter. Nửa giây sau trang web hiện ra.

**Trong nửa giây đó, có khoảng 15 sự kiện khác nhau đã xảy ra, liên quan tới ít nhất 5 máy tính ở 3 quốc gia.**

Đừng vội tra Google. Hãy để câu hỏi treo lơ lửng — Bài 17 sẽ quay lại và kể đầy đủ 15 sự kiện đó, và lúc ấy bạn sẽ tự giải thích được từng bước.

---

## Học xong bài này bạn sẽ

- Nắm được ẩn dụ **hệ thống bưu chính** — thứ sẽ theo bạn suốt 19 bài
- Trả lời được: mọi hệ thống mạng phải giải quyết đúng **ba bài toán** nào
- Hiểu vì sao mạng phải **chia tầng**, và dữ liệu được **đóng gói** ra sao
- Nhìn một thông báo lỗi là đoán được **nó hỏng ở tầng nào**, và phải đọc bài nào

---

## 1. Mạng máy tính = Hệ thống bưu chính

Đây là phép ẩn dụ sẽ theo bạn suốt bộ tài liệu. Hãy đọc kỹ bảng này — mọi thứ phía sau chỉ là mở rộng của nó.

| Trong đời thật | Trong mạng máy tính | Học ở bài |
|---|---|---|
| Địa chỉ nhà (số 5, ngõ 3, Cầu Giấy) | **Địa chỉ IP** (`192.168.1.5`) | 01 |
| Quy hoạch số nhà cho cả thành phố | **Chia dải CIDR** cho VPC | 13 |
| Khuôn mặt người nhận (để trao tận tay) | **MAC address** | 02 |
| Hỏi lớn "ai là anh Minh?" trong phòng | **ARP** | 02 |
| Lễ tân khách sạn cấp số phòng khi check-in | **DHCP** | 02 |
| Bưu cục địa phương | **Switch** — chuyển thư trong khu phố | 02 |
| Trung tâm chia chọn liên tỉnh | **Router** — chuyển thư giữa các mạng | 03 |
| Cổng ra của toà nhà | **Default gateway** | 03 |
| Lễ tân nhận thư rồi chuyển vào trong | **NAT** | 03 |
| Danh bạ điện thoại / tổng đài 1080 | **DNS** — tra tên ra địa chỉ | 04 |
| Số phòng trong toà nhà (P.301 — Kế toán) | **Port** (`:8080`, `:443`) | 05 |
| Thư bảo đảm (có ký nhận, mất thì gửi lại) | **TCP** | 06 |
| Thư thường (thả vào hòm, không đảm bảo) | **UDP** | 06 |
| Lá thư (nội dung bên trong) | **Payload** — dữ liệu thật | 07 |
| Phong bì (ghi người gửi, người nhận) | **Header** — thông tin điều khiển | 07 |
| Niêm phong thư, chỉ người nhận mở được | **TLS / HTTPS** | 08 |
| Bảo vệ toà nhà (ai được vào, ai không) | **Firewall** | 09 |
| Sổ ghi khách đang ở trong toà nhà | **Bảng conntrack** | 09 |
| Chìa khoá riêng vào phòng máy chủ | **SSH key** | 10 |
| Cổng bảo vệ duy nhất của cả khu | **Bastion host** | 11 |
| Nhân viên phân thư đều cho 5 phòng ban | **Load balancer** | 12 |
| Hỏi thăm "phòng này còn ai làm việc không?" | **Health check** | 12 |
| Cửa riêng đi thẳng tới đối tác, không ra đường | **VPC Endpoint** | 13 |
| Hàng người xếp chờ trước quầy | **Accept queue / backlog** | 14 |
| Đợi một lúc sau khi cúp máy | **TIME_WAIT** | 14 |
| Chiều cao tối đa xe chui qua hầm | **MTU** | 14 |

> Khi gặp một khái niệm mạng mới ở bất kỳ đâu, hãy tự hỏi: *"cái này tương ứng với cái gì trong bưu điện?"* Gần như luôn có câu trả lời.

---

## 2. Ba câu hỏi mà mọi hệ thống mạng phải trả lời

Bất kể công nghệ gì, mạng luôn phải giải quyết đúng 3 bài toán:

```
┌─────────────────────────────────────────────────────┐
│  1. AI?      → Làm sao xác định được người nhận?    │
│                (IP, MAC, tên miền)                   │
├─────────────────────────────────────────────────────┤
│  2. ĐI ĐÂU?  → Làm sao tìm đường tới đó?            │
│                (Routing, gateway, DNS)               │
├─────────────────────────────────────────────────────┤
│  3. THẾ NÀO? → Làm sao đảm bảo đến nơi, đúng thứ    │
│                tự, không bị đọc trộm?                │
│                (TCP/UDP, TLS)                        │
└─────────────────────────────────────────────────────┘
```

**Đây là công cụ định vị của bạn.** Mỗi khái niệm trong 18 bài sau đều được đóng lại bằng một dòng *"→ Trả lời câu hỏi nào?"*. Khi nào bạn thấy lạc, quay về ba câu này.

---

## 3. Tại sao phải chia tầng?

### Câu chuyện

Hãy tưởng tượng bạn gửi một hợp đồng từ Hà Nội sang Tokyo.

- **Bạn** chỉ quan tâm: nội dung hợp đồng, gửi cho ai.
- **Nhân viên bưu điện** không đọc hợp đồng. Họ chỉ quan tâm: địa chỉ đúng chưa, cân nặng bao nhiêu, cước phí thế nào.
- **Người lái xe tải** không quan tâm địa chỉ cuối cùng. Anh ta chỉ cần chở kiện hàng này tới sân bay Nội Bài.
- **Phi công** không quan tâm gì ngoài việc bay từ Nội Bài tới Narita.

**Không ai cần biết toàn bộ hệ thống.** Mỗi người chỉ làm đúng việc của mình, và tin rằng tầng dưới sẽ lo phần còn lại.

Đây chính xác là ý tưởng **phân tầng (layering)**. Lợi ích khổng lồ:

- Đổi từ xe tải sang tàu hoả? Bạn không cần viết lại hợp đồng.
- Đổi từ WiFi sang 4G? App của bạn không cần sửa một dòng code.

### Bốn tầng cần thuộc

Bạn sẽ nghe nói về "mô hình OSI 7 tầng" — hay gặp khi phỏng vấn. Nhưng khi làm việc thật chỉ dùng **4 tầng TCP/IP** này:

```
┌──────────────────────────────────────────────────────────────────┐
│ Tầng 7 — APPLICATION                                             │
│   HTTP, HTTPS, DNS, SSH, SMTP                                    │
│   Đơn vị: request / response                                     │
│   Địa chỉ: URL, hostname                                         │
├──────────────────────────────────────────────────────────────────┤
│ Tầng 4 — TRANSPORT                                               │
│   TCP (đảm bảo, có thứ tự) / UDP (nhanh, không đảm bảo)          │
│   Đơn vị: segment                                                │
│   Địa chỉ: PORT (22, 80, 443, 8080...)                           │
├──────────────────────────────────────────────────────────────────┤
│ Tầng 3 — NETWORK                                                 │
│   IP, ICMP — định tuyến giữa các mạng khác nhau, toàn cầu        │
│   Đơn vị: packet                                                 │
│   Địa chỉ: IP (10.0.1.50)                                        │
├──────────────────────────────────────────────────────────────────┤
│ Tầng 2 — DATA LINK                                               │
│   Ethernet, WiFi, ARP — chỉ đi được TRONG một mạng cục bộ        │
│   Đơn vị: frame                                                  │
│   Địa chỉ: MAC (aa:bb:cc:dd:ee:ff)                               │
└──────────────────────────────────────────────────────────────────┘
```

> **Vì sao nhảy từ 4 lên 7, không có 5 và 6?**
> Cách đánh số này mượn từ mô hình OSI (7 tầng). TCP/IP gộp tầng 5, 6, 7 của OSI thành một tầng ứng dụng duy nhất, nhưng **cả ngành vẫn quen gọi nó là "tầng 7"** — bạn sẽ nghe "L7 load balancer", "firewall tầng 7" hằng ngày. Nhớ đơn giản: **L7 = tầng ứng dụng**, không có tầng 5 và 6 nào để bận tâm.

### Đóng gói — phong bì trong phong bì

Khi dữ liệu đi **xuống** các tầng, mỗi tầng bọc thêm một lớp phong bì (header) của mình. Đây là lý do `tcpdump` in ra nhiều lớp thông tin cho cùng một gói:

```
Khi bạn gửi:                          Bên nhận bóc ngược lại:

    [ GET /users ]                    ← tầng 7 đọc nội dung
   [TCP| GET /users ]                 ← tầng 4 xem port, ghép thứ tự
  [IP|TCP| GET /users ]               ← tầng 3 xem IP, định tuyến
 [ETH|IP|TCP| GET /users ]            ← tầng 2 xem MAC, giao chặng cuối
```

**Một hình ảnh dễ nhớ**: búp bê Nga Matryoshka. Mỗi tầng chỉ mở đúng lớp của mình, không quan tâm bên trong là gì.

**Ba hệ quả bạn sẽ gặp lại nhiều lần**:

**1. Mỗi lớp phong bì đều tốn chỗ.** Header của mỗi tầng ngốn vài chục byte — gọi là **overhead**. Vì mỗi đường truyền có giới hạn kích thước gói tối đa (**MTU**, thường là 1500 byte), phần dữ liệu thật của bạn phải nhỏ hơn con số đó sau khi trừ hết header đi. Gói nào vượt quá sẽ bị chia nhỏ, hoặc tệ hơn — bị vứt lặng lẽ giữa đường mà không ai báo. *(Bài 14)*

**2. Mỗi thiết bị chỉ bóc tới lớp nó cần.** Router chỉ đọc tới **tầng 3** để biết đẩy gói đi hướng nào; nó không mở lớp bên trong, nên hoàn toàn không biết bạn đang gửi HTTP, SSH hay gì khác. Đây là lý do một router đời cũ vẫn chuyển được các giao thức mới phát minh sau nó hàng chục năm. *(Bài 03)*

**3. Bóc càng sâu thì làm được càng nhiều, nhưng càng tốn.** Thiết bị chỉ đọc tới tầng 4 (IP + port) gọi là **L4** — nhanh, nhẹ, nhưng chỉ biết *"gói này đi tới cổng 443"*. Thiết bị bóc tới tầng 7 gọi là **L7** — đọc được cả đường dẫn `/api` để định tuyến, chèn thêm header, giải mã TLS, nhưng tốn CPU hơn hẳn và chỉ hiểu đúng giao thức nó biết. *(Bài 12)*

> → Chia tầng trả lời câu hỏi **THẾ NÀO?** — làm sao một hệ thống khổng lồ vận hành được mà không ai phải hiểu toàn bộ nó.

---

## 4. Hành trình một lá thư

Đi chậm qua một ví dụ. **Bối cảnh**: Bạn (ở Hà Nội) muốn gửi thư cho Phòng Kế Toán của Công ty ABC (ở Sài Gòn).

Mỗi bước gồm hai phần: **ẩn dụ** để hình dung, và **thực tế** để biết máy tính làm gì. Đọc hết mục này là đủ nắm bức tranh — link cuối mỗi bước chỉ dành cho lúc bạn cần đào sâu.

Toàn cảnh trước khi đi vào từng bước:

```
  BẠN                                                        CÔNG TY ABC
   │                                                              ▲
   │ ① Hỏi tên → ra địa chỉ                    DNS                │
   │ ② Đóng gói: địa chỉ + số phòng            IP + Port          │
   │ ③ Đưa cho cổng ra của khu phố             Default gateway    │
   ▼                                                              │
 ┌─────────────────────────────────────────────────────────────┐  │
 │ ④ Nhảy qua 10–15 chặng                     Routing          │  │
 │    mỗi chặng chỉ biết chặng kế tiếp                          │  │
 └─────────────────────────────────────────────────────────────┘  │
   │                                                              │
   │ ⑤ Bảo vệ kiểm tra được vào không          Firewall           │
   │ ⑥ Lễ tân phân vào đúng phòng              NAT / Reverse proxy│
   └──────────────────────────────────────────────────────────────┘
                  ⑦ Thư trả lời đi ngược lại y hệt
```

---

### Bước 1 — Bạn không biết địa chỉ, chỉ biết tên công ty

**Ẩn dụ**: Bạn gọi tổng đài 1080 hỏi *"Công ty ABC ở đâu?"* → tổng đài đáp *"Số 10, đường Nguyễn Huệ, Q1, TP.HCM"*.

**Thực tế**: Máy bạn gửi một câu hỏi rất nhỏ tới **DNS resolver** — thường là router nhà bạn, hoặc một dịch vụ công cộng như `8.8.8.8`. Resolver đi hỏi hộ bạn qua ba chặng: máy chủ gốc (root), máy chủ quản lý đuôi `.com`, rồi máy chủ của chính Google. Nó trả về một địa chỉ IP kèm **thời hạn được phép nhớ** (TTL). Những lần hỏi sau lấy thẳng từ cache nên gần như tức thì.

> Chưa xong bước này thì **không có bước nào sau cả**. Đó là lý do khi "không vào được web", DNS luôn là thứ đáng nghi đầu tiên — và cũng là lý do đổi DNS record xong phải đợi TTL hết hạn mới thấy hiệu lực.
>
> → Trả lời câu hỏi **AI?** · Chi tiết: [Bài 04 — Danh bạ: DNS](./04-danh-ba-dns.md)

### Bước 2 — Bạn viết thư, cho vào phong bì

**Ẩn dụ**: Ghi người nhận (địa chỉ + Phòng Kế Toán) và người gửi (địa chỉ nhà bạn) lên phong bì.

**Thực tế**: Hệ điều hành tạo gói tin ghi **bốn** thông tin: IP nguồn, port nguồn, IP đích, port đích. Bộ bốn giá trị này định danh **duy nhất** một kết nối. Port đích bạn biết trước (443 cho HTTPS), còn port nguồn thì máy bạn tự bốc một số ngẫu nhiên trong dải cao — trên Linux là `32768–60999`.

> Đây chính là lý do một server chỉ mở **một** cổng 443 mà phục vụ được hàng vạn người cùng lúc: mỗi client dùng một port nguồn khác nhau nên bộ bốn giá trị không bao giờ trùng. Mở 3 tab cùng vào Google là 3 kết nối riêng biệt, khác nhau đúng ở port nguồn.
>
> → Trả lời câu hỏi **AI?** · Chi tiết: [Bài 01 — Địa chỉ: IP và CIDR](./01-dia-chi-ip-va-cidr.md) và [Bài 05 — Số phòng: port và bind](./05-so-phong-port-va-bind.md)

### Bước 3 — Bạn ra bưu điện phường

**Ẩn dụ**: Bưu điện phường nhìn địa chỉ, thấy không phải trong phường mình → chuyển lên trung tâm chia chọn Hà Nội.

**Thực tế**: Trước khi gửi bất cứ thứ gì, kernel tra **bảng định tuyến** để trả lời đúng một câu hỏi: *đích này có cùng khu phố (subnet) với tôi không?*

- **Cùng subnet** → gửi thẳng cho hàng xóm, không qua ai cả.
- **Khác subnet** → giao cho **default gateway** (chính là router), rồi phủi tay.

Với `google.com` thì luôn là trường hợp thứ hai.

> Đây là lý do dòng `default via 192.168.1.1` trong `ip route` quan trọng đến thế: **mất dòng đó là mất internet**, dù IP của máy vẫn còn nguyên và mạng LAN vẫn chạy tốt. Triệu chứng đặc trưng là `Network is unreachable`.
>
> → Trả lời câu hỏi **ĐI ĐÂU?** · Chi tiết: [Bài 03 — Ra khỏi nhà: routing, gateway, NAT](./03-ra-khoi-nha-routing-nat.md)

### Bước 4 — Trung tâm Hà Nội → Trung tâm TP.HCM

**Ẩn dụ**: Thư đi qua nhiều chặng — xe tải, kho trung chuyển, máy bay. Mỗi chặng chỉ biết chặng tiếp theo.

**Thực tế**: **Không có bất kỳ ai — không máy nào, không tổ chức nào — biết toàn bộ đường đi từ máy bạn tới Google.** Mỗi router chỉ biết đúng một việc: *"gói tin đi tới đích X thì tôi đẩy sang router kế bên nào"*. Cứ thế gói tin nhảy từ router này sang router khác, mỗi lần nhảy gọi là một **hop**, thường 10–15 hop là tới.

> Đây là ý tưởng đẹp nhất của Internet: vì không có điều phối trung tâm nên nó **cực kỳ bền**. Một tuyến cáp đứt, các router tự học đường khác trong vài giây, không ai phải can thiệp. Lệnh `traceroute` cho bạn xem từng chặng đó bằng mắt — và nhìn chỗ thời gian nhảy vọt là biết gói tin vừa ra khỏi Việt Nam.
>
> → Trả lời câu hỏi **ĐI ĐÂU?** · Chi tiết: [Bài 03 — Ra khỏi nhà: routing, gateway, NAT](./03-ra-khoi-nha-routing-nat.md)

### Bước 5 — Bưu điện Q1 → Toà nhà ABC

**Ẩn dụ**: Bảo vệ toà nhà kiểm tra danh sách: thư này có được phép vào không?

**Thực tế**: **Firewall** đọc IP và port ghi trên phong bì rồi đối chiếu danh sách luật từ trên xuống — khớp dòng nào trước thì áp dụng ngay, không đọc tiếp. Có ba lựa chọn: cho qua, **chặn im lặng (DROP)**, hoặc **chặn có trả lời (REJECT)**.

> Khác biệt tưởng nhỏ giữa DROP và REJECT lại quyết định **thông báo lỗi bạn nhận được**:
> DROP → không ai trả lời gì, bạn treo hơn hai phút rồi mới nhận `Connection timed out`.
> REJECT → bị từ chối thẳng, nhận `Connection refused` gần như tức thì.
>
> Đây là manh mối debug đáng giá nhất trong cả bộ tài liệu, và bạn sẽ tự tay tạo ra cả hai ở Bài 09.
>
> → Trả lời câu hỏi **THẾ NÀO?** · Chi tiết: Bài 09 — Người gác cổng: firewall

### Bước 6 — Lễ tân nhận thư, nhìn "Phòng Kế Toán", chuyển lên tầng 3

**Ẩn dụ**: Bên ngoài chỉ thấy một địa chỉ toà nhà, bên trong có hàng chục phòng.

**Thực tế**: Hai cơ chế khác nhau, cùng một ý tưởng *"một địa chỉ ngoài, nhiều máy trong"*:

| | Làm gì | Chiều nào |
|---|---|---|
| **NAT** | Router đổi IP private của bạn thành IP public duy nhất của cả nhà, ghi vào một cuốn sổ để biết trả lời về cho ai | Từ trong **ra** |
| **Reverse proxy** | Một máy đứng trước nhận hết request rồi phân phối cho các server thật phía sau; client không biết có bao nhiêu server | Từ ngoài **vào** |

> NAT là câu trả lời cho thắc mắc ở [Bài 01](./01-dia-chi-ip-va-cidr.md): vì sao cả nhà bạn — laptop, điện thoại, TV — dùng chung một IP public. Nó cũng giải thích vì sao bạn **không** host được web tại nhà nếu không cấu hình thêm: router không biết gói từ ngoài vào thì đưa cho thiết bị nào.
>
> → Chi tiết: [Bài 03 — NAT](./03-ra-khoi-nha-routing-nat.md) và Bài 12 — Load balancer

### Bước 7 — Kế toán mở thư, đọc, viết thư trả lời

**Ẩn dụ**: Toàn bộ quá trình lặp lại theo chiều ngược.

**Thực tế**: Response đi ngược lại y hệt, nhưng **nhanh hơn nhiều** vì phần lớn công việc chuẩn bị đã xong: DNS đã nằm trong cache, kết nối đã mở sẵn và được giữ lại để dùng tiếp (**keep-alive**), các router trên đường đã biết lối.

> Đây là lý do request **đầu tiên** tới một website luôn chậm hơn hẳn những request sau — và cũng là lý do mọi hệ thống nghiêm túc đều dùng connection pool thay vì mở kết nối mới cho từng request. Bài 14 cho thấy điều gì xảy ra khi bỏ qua nguyên tắc này ở quy mô lớn.

---

### Tóm tắt — 7 bước, 7 khái niệm

| Bước | Ẩn dụ | Khái niệm | Câu hỏi | Bài |
|---|---|---|---|---|
| 1 | Gọi tổng đài hỏi địa chỉ | DNS | AI? | 04 |
| 2 | Ghi phong bì: địa chỉ + số phòng | IP + Port | AI? | 01, 05 |
| 3 | Đưa cho bưu điện phường | Default gateway | ĐI ĐÂU? | 03 |
| 4 | Nhảy qua nhiều chặng | Routing | ĐI ĐÂU? | 03 |
| 5 | Bảo vệ toà nhà kiểm tra | Firewall | THẾ NÀO? | 09 |
| 6 | Lễ tân phân vào đúng phòng | NAT / Reverse proxy | THẾ NÀO? | 03, 12 |
| 7 | Viết thư trả lời | Keep-alive, cache | THẾ NÀO? | 14 |

**Nếu bạn hiểu được 7 bước này, bạn đã hiểu 70% networking.** Phần còn lại chỉ là chi tiết kỹ thuật của từng bước — và đó chính là 18 bài còn lại.

---

## 5. Toàn cảnh — các thành phần phối hợp thế nào

Mục 4 cho bro hành trình **theo thời gian** — chuyện gì xảy ra trước, chuyện gì sau. Mục này cho góc nhìn **theo không gian**: mỗi thành phần nằm ở đâu, thuộc tầng nào, và ai nói chuyện với ai.

Đây là sơ đồ đáng in ra dán bàn. Cột bên phải ghi **tầng** và **bài** để bro tra nhanh.

```
   MÁY BẠN
   ─────────────────────────────────────────────────────────
   curl https://api.example.com/orders
     │
     │  TÌM ĐỊA CHỈ                                  tầng  bài
     ├──▶ /etc/hosts       khớp? → dùng luôn           L7   04
     ├──▶ cache DNS        có?   → dùng luôn           L7   04
     └──▶ resolver ─▶ root ─▶ .com ─▶ authoritative    L7   04
            (địa chỉ resolver này do DHCP cấp)         L7   02
     │
     ▼  CHỌN ĐƯỜNG
     ├──  cùng subnet? ──▶ ARP hỏi MAC ──▶ gửi thẳng   L2   02
     └──  khác subnet? ──▶ default gateway             L3   03
     │
     ▼  BẮT TAY
     ├──  TCP:  SYN → SYN-ACK → ACK                    L4   06
     └──  TLS:  SNI → cert → khoá phiên                L7   08
     │
     ▼  GỬI
          HTTP request + Host header                   L7   07
     │
   ══╪═══════════════════════════════════════════════════════
     │  NAT ở router nhà: 192.168.x.x → IP public      L3   03
     │
     │  INTERNET: 10–15 hop. Mỗi router chỉ biết       L3   03
     │            chặng kế tiếp — không ai biết cả đường
   ══╪═══════════════════════════════════════════════════════
     │
   HẠ TẦNG SERVER
   ─────────────────────────────────────────────────────────
     ▼
   Firewall / Security Group                          L3-4  09
     ├─ ALLOW  → đi tiếp
     ├─ DROP   → client chờ ~127 s rồi timeout
     └─ REJECT → client nhận refused ngay
     │
     ▼
   Load balancer
     ├─ L4 (NLB):        chỉ thấy IP + port            L4   12
     └─ L7 (ALB/nginx):  đọc được /orders, ghi XFF     L7   12
     │
     ▼
   nginx reverse proxy                                 L7   12
     TLS terminate · proxy_set_header Host
     keepalive 32 + proxy_http_version 1.1
     │
     ├──────────┬──────────┐
     ▼          ▼          ▼
   app-1      app-2      app-3   ← readinessProbe      L7   12
     │
     │  bind 0.0.0.0 chưa?      chưa → refused         L4   05
     │  accept queue đầy chưa?  đầy  → timeout/reset    L4   14
     ▼
   Database
     conntrack ghi sổ mỗi kết nối — đầy sổ là mất gói  L3-4  09
```

### Ba điều sơ đồ này nói mà mục 4 không nói

**TLS kết thúc ở nginx, không ở app.** Nhìn cột tầng: `TLS terminate` nằm ở dòng nginx. Nghĩa là app nhận **HTTP thường**, không phải HTTPS. Đó là lý do app cần được **bảo cho biết** nó đang đứng sau proxy — nếu không nó sinh ra link `http://` trong khi người dùng đang ở `https://`.

**Cùng một triệu chứng có thể sinh ra ở nhiều chỗ khác nhau.** `Connection refused` xuất hiện hai lần trong sơ đồ: ở firewall (REJECT) và ở app (bind sai). Muốn phân biệt phải đứng **trên chính server đích** mà kiểm tra.

**Mỗi mũi tên là một chỗ có thể hỏng.** Đếm thì có hơn 12 điểm. Đó là lý do quy trình debug phải đi **từ tầng thấp lên** — mỗi bước loại trừ được một nhóm điểm, thay vì đoán.

### Lỗi nào sinh ra ở đâu

Cùng một sơ đồ, nhìn theo hướng **triệu chứng → nguồn gốc**:

```
   curl https://api.example.com/orders
     │
     ├─ Could not resolve host ─────────── DNS               04
     │
     ├─ Network is unreachable ─────────── thiếu route       03
     ├─ No route to host ───────────────── gateway im lặng   02
     │
     ├─ Connection refused  (tức thì) ──── app chưa chạy,    05
     │                                     hoặc bind sai,
     │                                     hoặc firewall REJECT
     │
     ├─ Connection timed out (~127 s) ──── firewall DROP     09
     │
     ├─ certificate has expired ────────── cert hết hạn      08
     ├─ unable to get local issuer ─────── thiếu chain       08
     │
     ├─ 502 Bad Gateway ────────────────── backend chết      15
     ├─ 503 Service Unavailable ────────── không target nào  12
     ├─ 504 Gateway Timeout ────────────── backend chậm      15
     │
     ├─ Connection reset by peer ───────── app crash / LB    06
     ├─ mất gói rải rác, tăng theo tải ─── conntrack đầy     09
     ├─ gói nhỏ chạy, gói lớn treo ─────── MTU blackhole     14
     │
     └─ 200 OK
```

> **Cách dùng hai sơ đồ này**: gặp sự cố thì tra sơ đồ thứ hai để biết **nghi ở đâu**, rồi quay lại sơ đồ thứ nhất để biết **thành phần đó nằm ở chỗ nào trong hệ thống** và kiểm tra từ tầng thấp lên. Bài 18 biến đúng cặp này thành một quy trình 5 bước gõ được.

---

## 6. Bảng tra: hỏng ở tầng nào → đọc bài nào

Đây là bảng quan trọng nhất của cả bộ tài liệu. Bây giờ chưa hiểu hết cũng không sao — **quay lại đây mỗi khi gặp lỗi thật**.

| Tầng | Hỏng ở đây thì triệu chứng là | Học ở bài |
|---|---|---|
| **2** | Máy cùng mạng LAN không thấy nhau; trùng IP; interface down | 02 |
| **3** | `Network is unreachable`, `No route to host`, ping không tới | 03 |
| **4** | `Connection refused` (app chưa chạy) · `Connection timed out` (firewall) · `Connection reset` | 05, 06, 09 |
| **7** | Kết nối được nhưng trả 4xx/5xx; chậm; lỗi TLS/cert | 07, 08, 15 |
| **DNS** | `Could not resolve host` — nằm ở tầng 7 nhưng phải kiểm tra **rất sớm** | 04 |

> **Nguyên tắc vàng khi debug**: luôn đi **từ tầng thấp lên tầng cao**. Tầng dưới hỏng thì tầng trên chắc chắn hỏng theo — sửa tầng 7 trong khi tầng 3 đang gãy là mất thời gian vô ích. Tìm ra **tầng thấp nhất đang hỏng**, đó chính là thủ phạm.
>
> Bài 18 biến bảng này thành một quy trình 5 bước gõ được.

---

## Tự kiểm tra

> Tự trả lời **trước** khi mở đáp án. Cuối mỗi đáp án có ghi mục để bạn quay lại đọc nếu chưa chắc.

**1.** Trong ẩn dụ bưu chính, "sổ ghi khách đang ở trong toà nhà" tương ứng với khái niệm nào trong mạng? Vì sao cuốn sổ đó lại có thể gây ra sự cố?

<details>
<summary>Đáp án</summary>

**Bảng conntrack.** Bảo vệ ghi vào sổ ai đã vào, để lúc họ đi ra thì không phải hỏi giấy lại — đó chính là cơ chế **stateful** của firewall.

Cuốn sổ có kích thước hữu hạn. Đầy sổ thì bảo vệ không ghi thêm được nữa → khách mới bị chặn, dù họ hoàn toàn hợp lệ. Trong mạng, đó là `nf_conntrack: table full, dropping packet` — mất gói **rải rác**, tăng theo tải, cực khó chẩn đoán nếu không biết chỗ mà nhìn. *(Mục 1 · học kỹ ở Bài 09)*
</details>

**2.** Gán mỗi thứ sau vào đúng một trong **ba câu hỏi** AI? / ĐI ĐÂU? / THẾ NÀO?: DNS · routing table · TLS · ARP · TCP handshake.

<details>
<summary>Đáp án</summary>

| Khái niệm | Câu hỏi | Vì sao |
|---|---|---|
| DNS | **AI?** | Dịch tên ra địa chỉ — xác định người nhận |
| ARP | **AI?** | Dịch IP ra MAC — xác định người nhận ở mức vật lý |
| Routing table | **ĐI ĐÂU?** | Quyết định đẩy gói ra hướng nào |
| TCP handshake | **THẾ NÀO?** | Đảm bảo tới nơi, đúng thứ tự |
| TLS | **THẾ NÀO?** | Đảm bảo không bị đọc trộm, đúng người |

Khi gặp khái niệm mạng mới ở bất kỳ đâu, hỏi *"cái này trả lời câu hỏi nào?"* là cách nhanh nhất để định vị nó. *(Mục 2)*
</details>

**3.** Vì sao cách đánh số tầng nhảy từ 4 lên thẳng 7, không có tầng 5 và 6?

<details>
<summary>Đáp án</summary>

Vì cách đánh số này **mượn từ mô hình OSI 7 tầng**, trong khi mô hình thực dụng TCP/IP chỉ có 4 tầng.

OSI tách tầng ứng dụng thành ba (5-Session, 6-Presentation, 7-Application). TCP/IP gộp cả ba lại thành **một** tầng ứng dụng duy nhất — nhưng cả ngành vẫn quen gọi nó bằng số cũ là "tầng 7".

Nhớ đơn giản: **L7 = tầng ứng dụng**, không có tầng 5 và 6 nào để bận tâm. Bạn sẽ nghe "L7 load balancer", "firewall tầng 7" hằng ngày. *(Mục 3)*
</details>

**4.** Kể tên **địa chỉ đặc trưng** của từng tầng 2, 3, 4, 7. Và cho biết địa chỉ nào chỉ có ý nghĩa trong phạm vi mạng cục bộ?

<details>
<summary>Đáp án</summary>

| Tầng | Địa chỉ | Ví dụ |
|---|---|---|
| 7 | URL / hostname | `api.example.com` |
| 4 | **Port** | `443` |
| 3 | **IP** | `10.0.1.50` |
| 2 | **MAC** | `aa:bb:cc:dd:ee:ff` |

**MAC chỉ có ý nghĩa trong cùng một mạng LAN.** Ra khỏi LAN là vô nghĩa — đó là lý do máy bạn hỏi MAC của router chứ không bao giờ hỏi MAC của Google. *(Mục 3)*
</details>

**5.** Một router sản xuất năm 2005 vẫn chuyển được traffic của giao thức mới phát minh năm 2022. Vì sao?

<details>
<summary>Đáp án</summary>

Vì **router chỉ bóc tới tầng 3**. Nó đọc IP đích, tra bảng, đẩy gói đi hướng đó — rồi thôi. Nó **không mở** các lớp bên trong, nên hoàn toàn không cần biết bên trong là HTTP, gRPC, QUIC hay gì khác.

Đây chính là giá trị lớn nhất của việc **chia tầng**: mỗi tầng chỉ làm việc của mình và tin tầng dưới lo phần còn lại. Đổi giao thức tầng 7 không đòi hỏi thay đổi gì ở tầng 3.

Cùng lý do đó: đổi từ WiFi sang 4G thì app của bạn không cần sửa một dòng code. *(Mục 3)*
</details>

**6.** Một load balancer muốn định tuyến `/api` sang server A và `/images` sang server B. Nó phải đọc tới tầng mấy? Vì sao?

<details>
<summary>Đáp án</summary>

**Tầng 7.** Đường dẫn `/api` nằm trong nội dung HTTP — muốn đọc được thì phải bóc hết các lớp phong bì bên ngoài.

Một LB tầng 4 chỉ nhìn thấy IP và port, tức là chỉ biết *"gói này đi tới cổng 443"*, hoàn toàn không biết bên trong hỏi cái gì.

Đánh đổi: L7 làm được nhiều hơn nhưng **tốn CPU hơn hẳn** và chỉ hiểu đúng giao thức nó biết. L4 nhanh, nhẹ, chuyển tiếp được mọi giao thức. *(Mục 3 · học kỹ ở Bài 12)*
</details>

**7.** Trong 7 bước hành trình lá thư, bước nào **bắt buộc phải xong trước tất cả**, và điều đó có ý nghĩa gì khi debug?

<details>
<summary>Đáp án</summary>

**Bước 1 — DNS.** Chưa dịch được tên ra địa chỉ thì không có gì để đóng gói, không biết gửi đi đâu, không có bước nào sau cả.

Ý nghĩa khi debug: khi "không vào được web", **DNS luôn là thứ đáng nghi đầu tiên** — dù nó nằm ở tầng 7. Đây là lý do bảng tra ở mục 5 tách DNS ra thành một dòng riêng thay vì gộp vào tầng 7.

Phép thử nhanh nhất: **dùng IP thay tên**. Chạy được → chắc chắn lỗi DNS. *(Mục 4, 6)*
</details>

**8.** Máy bạn gửi gói tới `8.8.8.8`. Ở bước 6 của hành trình, nó gửi ARP request hỏi MAC của ai?

<details>
<summary>Đáp án</summary>

Hỏi MAC của **default gateway** (router), **không phải** của `8.8.8.8`.

`8.8.8.8` nằm ở tận đâu đó ngoài internet, không nằm trong mạng LAN của bạn — mà MAC chỉ có ý nghĩa **trong cùng một LAN**. Hỏi MAC của nó là vô nghĩa vì không ai trong khu phố bạn giữ địa chỉ đó.

Máy bạn chỉ cần trao gói cho router ngay cạnh mình; phần còn lại là việc của router. Giống bạn đưa thư cho bưu tá chứ không tự lái xe vào Sài Gòn. *(Mục 4 · học kỹ ở Bài 02)*
</details>

**9.** Trong sơ đồ toàn cảnh, TLS được kết thúc ở thành phần nào? Hệ quả với app là gì?

<details>
<summary>Đáp án</summary>

Ở **nginx reverse proxy**, không ở app.

Hệ quả: app nhận **HTTP thường**, không phải HTTPS. Nó không hề biết người dùng đang truy cập bằng `https://`.

Nếu không được bảo cho biết, app sẽ sinh ra redirect và link dạng `http://localhost:8080/...` trong khi trình duyệt đang ở `https://domain.com` — gây lỗi mixed content bị trình duyệt chặn.

Cách sửa là cho app tin các header `X-Forwarded-*` mà proxy ghi vào — nhưng **chỉ tin khi request đến từ proxy bạn kiểm soát**. *(Mục 5)*
</details>

**10.** Client nhận `Connection refused` **tức thì**. Dựa vào sơ đồ, loại trừ được những thành phần nào?

<details>
<summary>Đáp án</summary>

Loại trừ được **mọi thứ từ DNS tới internet**: DNS đã phân giải xong, route đã có, gói tin đã tới được máy đích và **có ai đó trả lời**.

Còn lại đúng ba nghi phạm, đều nằm ở cuối sơ đồ:

1. **Firewall cấu hình REJECT** — trả về ngay thay vì im lặng
2. **App chưa chạy** — kernel trả RST
3. **App bind `127.0.0.1`** — kernel từ chối kết nối từ ngoài

Phân biệt ba cái này thì phải đứng **trên chính server đích**: `ss -tlnp` xem có ai listen không, và địa chỉ bind là gì. *(Mục 5)*
</details>

**11.** Bạn `ping 8.8.8.8` được, nhưng `ping google.com` báo `Could not resolve host`. Hỏng ở tầng nào?

<details>
<summary>Đáp án</summary>

**DNS.** Tầng 3 rõ ràng đang tốt — bạn đi ra internet được bằng IP. Chỉ khâu *dịch tên ra địa chỉ* hỏng.

Đây cũng là phép thử kinh điển: **dùng IP thay tên mà chạy được → chắc chắn lỗi DNS.** *(Mục 6)*
</details>

**12.** Vì sao "sửa tầng 7 trong khi tầng 3 đang gãy" là vô ích?

<details>
<summary>Đáp án</summary>

Vì mỗi tầng **dựa hoàn toàn vào tầng dưới nó**. Tầng 3 gãy nghĩa là gói tin còn không tới được máy đích — thì dù cấu hình nginx có hoàn hảo tới đâu cũng không có request nào đến để mà xử lý.

Triệu chứng bạn thấy ở tầng 7 chỉ là **hệ quả**, không phải nguyên nhân.

Quy tắc rút ra: luôn tìm **tầng thấp nhất đang hỏng** — đó chính là thủ phạm. *(Mục 6)*
</details>

## Sai lầm kinh điển

> **Bỏ qua bài này để nhảy vào lệnh cho nhanh.**
>
> Đây là cách học phổ biến nhất và cũng thất bại nhiều nhất. Không có bộ khung, bạn sẽ nhớ được `ss -tlnp` trong hai tuần rồi quên, vì nó không gắn vào đâu cả. Có khung rồi thì mỗi lệnh mới đều có chỗ để treo vào — và bạn nhớ được vĩnh viễn.

---

## Checklist bài 00

- [ ] Giải thích được ẩn dụ bưu chính: IP, DNS, port, router, TCP, TLS tương ứng với gì
- [ ] Nêu được 3 câu hỏi mà mọi hệ thống mạng phải trả lời
- [ ] Kể được 4 tầng và địa chỉ đặc trưng của mỗi tầng (MAC / IP / port / hostname)
- [ ] Giải thích được vì sao gọi là "tầng 7" dù mô hình TCP/IP chỉ có 4 tầng
- [ ] Giải thích được đóng gói (encapsulation) bằng ngôn ngữ của mình
- [ ] Kể lại được 7 bước hành trình lá thư mà không nhìn tài liệu
- [ ] Vẽ lại được sơ đồ toàn cảnh: thành phần nào nằm đâu, thuộc tầng nào
- [ ] Nhìn một thông báo lỗi, chỉ ra được nó sinh ra ở thành phần nào
- [ ] Nhìn một triệu chứng lỗi, chỉ ra được nó thuộc tầng nào
- [ ] Giải thích được vì sao phải debug từ tầng thấp lên tầng cao

---

[📚 Mục lục](./README.md) · [Bài 01 — Địa chỉ: IP và CIDR](./01-dia-chi-ip-va-cidr.md) ➡️
