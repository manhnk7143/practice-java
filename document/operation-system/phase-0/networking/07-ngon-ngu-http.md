# Bài 07 — Ngôn ngữ: HTTP

> **Bộ tài liệu**: [Networking document](./README.md) · **Thời lượng**: ~80 phút (đọc 45 + lab 35)
> **Bài trước**: [Bài 06 — Chuyển phát: TCP và UDP](./06-chuyen-phat-tcp-udp.md) · **Bài tiếp**: [Bài 08 — Niêm phong: TLS/HTTPS](./08-niem-phong-tls-https.md)
>
> **Lab**: 💻 chạy trọn trên máy bạn.

---

## Câu hỏi mở đầu

Frontend dev báo API lỗi. Console đỏ lòm:

```
Access to fetch at 'https://api.example.com/users' from origin
'https://app.example.com' has been blocked by CORS policy
```

Backend dev chạy `curl` thử — **API trả về 200 hoàn hảo**. Postman cũng 200.

**Ai đúng? Và vì sao cùng một API mà `curl` thấy ổn còn browser thì không?**

---

## Chỗ này nằm đâu trong hệ thống bưu chính

> Tới giờ ta đã có: địa chỉ (IP), đường đi (routing), cửa (port), cách vận chuyển (TCP). Còn thiếu đúng một thứ: **hai bên nói chuyện bằng ngôn ngữ gì?**
>
> HTTP là **nội dung lá thư** — và may mắn thay, nó chỉ là văn bản thuần. Bạn sẽ tự gõ tay một request ở lab.
>
> → Bài này trả lời câu hỏi **THẾ NÀO?** ở tầng cao nhất — [tầng 7](./00-cau-hoi-mo-dau-va-ban-do.md#bốn-tầng-cần-thuộc).

---

## Học xong bài này bạn sẽ

- Đọc được từng dòng trong output `curl -v`
- Giải thích được vì sao `curl` không bao giờ báo lỗi CORS còn browser thì có
- Biết khi nào browser gửi preflight `OPTIONS` và server phải trả header gì
- Nói được HTTP/2 giải quyết gì, và vì sao HTTP/3 phải bỏ TCP

---

## 1. HTTP chỉ là văn bản

Nó cực kỳ đơn giản: **client hỏi, server trả lời.**

```
REQUEST                                RESPONSE
─────────────────────────────────      ─────────────────────────────────
GET /api/users?page=2 HTTP/1.1         HTTP/1.1 200 OK
Host: api.example.com          ←bắt    Content-Type: application/json
Content-Type: application/json  buộc   Content-Length: 1024
Authorization: Bearer eyJhbG...        Cache-Control: max-age=300
User-Agent: curl/8.0                   Set-Cookie: session=abc; HttpOnly
                                        ← DÒNG TRỐNG ngăn header với body
{"name": "Alice"}                      {"users": [...]}
```

Header `Host` là bắt buộc từ HTTP/1.1 — nhờ nó mà **một IP phục vụ được nhiều domain**. Đây cũng là thứ nginx dùng để chọn `server_name`, và là lý do phải có `proxy_set_header Host $host;` khi làm reverse proxy (Bài 12): quên dòng đó thì backend nhận sai tên miền và trả về nhầm site.

**Các header gặp hằng ngày**:

```
Content-Type      Body là kiểu gì — application/json, text/html, multipart/form-data
                  → Gửi JSON mà quên header này là nguyên nhân số 1 của lỗi 400/415
Authorization     Bearer <token> hoặc Basic <base64>
Accept            Client muốn nhận kiểu gì
Content-Length    Độ dài body — sai giá trị này thì kết nối treo
User-Agent        Client là ai (browser, curl, SDK)
Set-Cookie        Server yêu cầu browser lưu cookie
X-Request-ID      Không chuẩn nhưng nên có: truy vết 1 request qua nhiều service
Retry-After       Đi kèm 429/503 — server bảo "đợi N giây rồi thử lại"
```

### Method — làm gì với tài nguyên

| Method | Ý nghĩa | Idempotent? |
|---|---|---|
| `GET` | Lấy về | Có |
| `POST` | Tạo mới | **Không** |
| `PUT` | Thay thế toàn bộ | Có |
| `PATCH` | Sửa một phần | **Không** |
| `DELETE` | Xoá | Có |

> **Cột "idempotent" quan trọng hơn bạn tưởng.** Idempotent nghĩa là gọi 1 lần hay 10 lần đều cho cùng kết quả. Load balancer và HTTP client dựa vào đúng cột này để quyết định **có được retry hay không**. Gọi lại một `POST` bị timeout có thể tạo hai đơn hàng — Bài 12 sẽ nói kỹ chỗ này.

---

## 2. Stateless — và vì sao cần cookie

HTTP **không nhớ gì cả**. Mỗi request là một tờ giấy trắng, server không biết bạn là ai.

**Ẩn dụ**: nhân viên lễ tân bị mất trí nhớ sau mỗi câu hỏi. Bạn hỏi *"phòng kế toán ở đâu?"*, trả lời xong là quên bạn ngay.

**Giải pháp**: server phát cho bạn một **thẻ** (cookie/token), mỗi lần hỏi bạn giơ thẻ ra.

```
Lần 1:  Client → Server: "Đăng nhập, user=manh, pass=***"
        Server → Client: "OK. Set-Cookie: session=abc123"

Lần 2:  Client → Server: "Cho tôi xem đơn hàng. Cookie: session=abc123"
        Server:          "À, abc123 là Manh. Đây là đơn của bạn."
```

> **Hệ quả cho DevOps**: vì server phải nhớ `abc123` là ai, nên nếu bạn chạy 3 server sau load balancer mà session lưu trong RAM của từng máy, user sẽ bị đăng xuất ngẫu nhiên mỗi khi bị đẩy sang máy khác. Cách đúng là đẩy session ra Redis — và đó là **điều kiện bắt buộc** trước khi lên Kubernetes. Bài 12 nói kỹ.

---

## 3. Cache — Cache-Control và ETag

```
Server trả lần đầu:
  Cache-Control: max-age=300          ← "dùng lại trong 300 giây, đừng hỏi lại"
  ETag: "v3-abc123"                   ← "phiên bản" của nội dung này

Sau 300 giây, browser hỏi lại kèm:
  If-None-Match: "v3-abc123"

  → Nội dung chưa đổi: server trả 304 Not Modified, KHÔNG kèm body (tiết kiệm băng thông)
  → Nội dung đã đổi:   server trả 200 kèm body mới và ETag mới
```

```
Các giá trị Cache-Control cần phân biệt:
  no-store        → tuyệt đối không lưu ở đâu cả (dữ liệu nhạy cảm)
  no-cache        → ĐƯỢC lưu, nhưng phải hỏi lại server trước mỗi lần dùng
                    (tên gọi gây hiểu nhầm — nó KHÔNG có nghĩa là "cấm cache")
  max-age=3600    → dùng thoải mái trong 1 giờ
  private         → chỉ browser được cache, CDN/proxy thì không
```

---

## 4. CORS — lỗi mà chỉ browser mới gặp

**Đây là câu trả lời cho câu hỏi mở đầu.**

`curl` gọi API ngon lành, Postman cũng ngon lành, nhưng mở web lên thì console đỏ lòm. Backend dev bảo *"API tôi chạy tốt mà"*, frontend dev bảo *"API lỗi"*.

**Cả hai đều đúng.** CORS là cơ chế **do browser áp đặt**, không phải do server. `curl` không có khái niệm CORS nên không bao giờ báo lỗi này — đó chính là lý do hai bên cãi nhau.

```
Trang web ở https://app.example.com gọi API ở https://api.example.com
→ KHÁC ORIGIN (khác domain/port/scheme đều tính là khác)
→ Browser chặn lại trừ khi API cho phép rõ ràng
```

```
Request đơn giản (GET, POST form):
  Browser gửi luôn, kèm header  Origin: https://app.example.com
  Server phải đáp   Access-Control-Allow-Origin: https://app.example.com
  Thiếu header này → browser vứt response đi, JS không đọc được
  (Lưu ý: server VẪN ĐÃ XỬ LÝ request. CORS chặn ở chiều ĐỌC KẾT QUẢ,
   không chặn ở chiều gửi đi — nên đừng coi CORS là cơ chế bảo mật cho API.)

Request phức tạp (PUT/DELETE, có header Authorization, Content-Type: application/json):
  Browser gửi TRƯỚC một request OPTIONS để xin phép — gọi là PREFLIGHT
    OPTIONS /api/users
    Access-Control-Request-Method: PUT
    Access-Control-Request-Headers: authorization, content-type
  Server phải đáp:
    Access-Control-Allow-Origin: https://app.example.com
    Access-Control-Allow-Methods: GET, POST, PUT, DELETE
    Access-Control-Allow-Headers: authorization, content-type
    Access-Control-Max-Age: 86400        ← cache preflight, đỡ gọi 2 lần mỗi request
  Chỉ khi OPTIONS trả về OK, browser mới gửi request thật.
```

```bash
# Tự kiểm tra preflight bằng curl — mô phỏng đúng thứ browser làm
curl -X OPTIONS https://api.example.com/users \
  -H "Origin: https://app.example.com" \
  -H "Access-Control-Request-Method: PUT" \
  -i
# Xem response có đủ các header Access-Control-Allow-* không
```

> **Ba cái bẫy hay gặp**: (1) API cần cookie/credential thì `Access-Control-Allow-Origin: *` **không hợp lệ** — phải ghi origin cụ thể và thêm `Access-Control-Allow-Credentials: true`. (2) Nginx đứng trước app dễ nuốt mất request OPTIONS hoặc làm rơi header khi trả lỗi 4xx/5xx. (3) Thấy lỗi CORS trong khi thực chất API trả 500 — browser che mất lỗi thật, hãy mở tab Network xem response gốc.

---

## 5. HTTP/1.1, HTTP/2, HTTP/3 — khác nhau thật sự ở đâu

```
HTTP/1.1  Mỗi connection xử lý MỘT request tại một thời điểm
          → Request nặng chặn hết các request sau (head-of-line blocking)
          → Browser lách bằng cách mở 6 connection song song cho mỗi domain
          → Mỗi connection tốn một lần bắt tay TCP + TLS

HTTP/2    Nhiều request chạy song song TRÊN CÙNG một connection (multiplexing)
          → Chỉ cần 1 lần bắt tay, header được nén (HPACK)
          → Thực tế luôn đi kèm TLS
          → VẪN CÒN head-of-line blocking ở TẦNG TCP: mất 1 gói là
            toàn bộ các luồng trên connection đó phải chờ gửi lại

HTTP/3    Chạy trên QUIC, mà QUIC chạy trên UDP thay vì TCP
          → Mất gói chỉ ảnh hưởng đúng luồng đó, các luồng khác chạy tiếp
          → Bắt tay nhanh hơn (gộp cả TLS vào), hỗ trợ 0-RTT khi kết nối lại
          → Đổi mạng (wifi → 4G) không đứt kết nối
          → Vì là UDP nên một số firewall doanh nghiệp chặn mất
```

**💡 Đây là chỗ [Bài 06](./06-chuyen-phat-tcp-udp.md) quay lại**: HTTP/3 chạy trên UDP — cái giao thức "không đảm bảo". Không phải vì nó cần kém tin cậy hơn, mà vì QUIC **tự cài đặt lại** cơ chế tin cậy ở tầng ứng dụng, theo từng luồng riêng, linh hoạt hơn TCP vốn nằm cứng trong kernel.

```bash
# Kiểm tra server đang dùng version nào
curl -sI --http2 https://example.com | head -1     # HTTP/2 200
curl -sI --http3 https://example.com | head -1     # HTTP/3 200 (curl phải build kèm HTTP/3)
```

> Với hạ tầng thông thường: **bật HTTP/2 ở lớp ngoài cùng** (CDN, ALB, nginx) là đủ, phần giao tiếp nội bộ giữa proxy và app cứ để HTTP/1.1 kèm keep-alive. HTTP/2 giúp nhiều nhất cho trang web nhiều tài nguyên nhỏ, gần như không giúp gì cho API nội bộ ít request lớn.

---

## 🔬 LAB 1 — Nói chuyện HTTP bằng tay

💻 *Chạy trên máy bạn.*

```bash
nc example.com 80
```

Rồi gõ chính xác (nhớ nhấn **Enter hai lần** ở cuối):

```
GET / HTTP/1.1
Host: example.com

```

**💡 Bạn vừa duyệt web mà không cần trình duyệt.** HTTP chỉ là văn bản thuần. Trình duyệt chỉ là thứ tự động hoá việc gõ này và vẽ kết quả ra màn hình.

Thử bỏ dòng `Host:` đi rồi làm lại → server sẽ từ chối. Đó là ý nghĩa của chữ "bắt buộc" ở mục 1.

---

## 🔬 LAB 2 — Đọc `curl -v` từng dòng

💻 *Chạy trên máy bạn.*

```bash
curl -v http://example.com
```

**Giải mã ký hiệu đầu dòng**:

| Ký hiệu | Nghĩa |
|---|---|
| `*` | Ghi chú của curl (DNS, kết nối, TLS) — không phải HTTP |
| `>` | Bạn **gửi** đi |
| `<` | Server **trả** về |

```bash
curl -I https://google.com          # chỉ xem header
curl -IL http://google.com          # -L = tự đi theo redirect 3xx
```

**Gửi POST kèm JSON** — dạng request bạn sẽ gõ nhiều nhất khi test API:

```bash
curl -X POST https://api.example.com/users \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer <token>" \
  -d '{"name": "Alice", "email": "alice@example.com"}' \
  -v
```

> Quên `Content-Type: application/json` là nguyên nhân số 1 của lỗi `400`/`415` — server không biết body là kiểu gì nên từ chối parse.

**Đo thời gian từng giai đoạn** — lab đáng làm nhất của bài:

```bash
curl -o /dev/null -s -w "\
DNS:         %{time_namelookup}s
Kết nối TCP: %{time_connect}s
Bắt tay TLS: %{time_appconnect}s
Byte đầu:    %{time_starttransfer}s
TỔNG:        %{time_total}s
" https://google.com
```

**💡 Bạn vừa nhìn thấy toàn bộ bộ tài liệu này trong một lệnh**: DNS ([Bài 04](./04-danh-ba-dns.md)) → bắt tay TCP ([Bài 06](./06-chuyen-phat-tcp-udp.md)) → TLS ([Bài 08](./08-niem-phong-tls-https.md)) → HTTP (bài này). Bốn con số, bốn bài.

> **Quan trọng**: các mốc này là **cộng dồn**, không phải thời lượng từng bước. Muốn biết TLS thật sự tốn bao lâu thì lấy `time_appconnect − time_connect`. Bài 15 sẽ dùng chính lệnh này để tìm bottleneck trên production.

---

## 🔬 LAB 3 — Tự tạo và quan sát CORS

💻 *Chạy trên máy bạn.*

```bash
# Mô phỏng đúng cái browser làm trước một request PUT
curl -s -X OPTIONS https://httpbin.org/anything \
  -H "Origin: https://app.example.com" \
  -H "Access-Control-Request-Method: PUT" \
  -D - -o /dev/null | grep -i "access-control\|HTTP/"
```

So sánh với một server **không** cấu hình CORS:

```bash
curl -s -X OPTIONS https://example.com/ \
  -H "Origin: https://app.example.com" \
  -H "Access-Control-Request-Method: PUT" \
  -D - -o /dev/null | grep -i "access-control\|HTTP/"
# → không có dòng Access-Control-* nào
```

**💡 Nhận ra điều gì chưa?** Trong cả hai trường hợp, `curl` **không hề báo lỗi**. Nó nhận response và in ra bình thường. Chỉ browser mới nhìn vào các header `Access-Control-*` rồi quyết định có cho JavaScript đọc kết quả hay không.

Đó chính xác là câu trả lời cho câu hỏi mở đầu: **backend dev không sai, frontend dev cũng không sai** — họ đang dùng hai công cụ áp dụng hai bộ luật khác nhau.

---

## Sai lầm kinh điển

> **1. Coi CORS là cơ chế bảo mật cho API.**
> Không phải. Server **vẫn xử lý** request trước khi browser vứt response đi — nếu request đó xoá dữ liệu thì dữ liệu đã bị xoá rồi. CORS chỉ bảo vệ **người dùng browser** khỏi việc một trang web đọc trộm dữ liệu của trang khác. Bảo mật API vẫn phải là authentication và authorization.

> **2. Tưởng `no-cache` nghĩa là "cấm cache".**
> Nó nghĩa là *"được lưu, nhưng phải hỏi lại trước mỗi lần dùng"*. Muốn cấm hẳn thì dùng `no-store`. Nhầm hai cái này là để lộ dữ liệu nhạy cảm vào cache của proxy.

> **3. Bật HTTP/2 cho mọi tầng rồi nghĩ sẽ nhanh hơn.**
> HTTP/2 giúp nhiều nhất cho trang web tải hàng chục tài nguyên nhỏ. Với API nội bộ ít request lớn, nó gần như không giúp gì — mà lại kéo theo một cái bẫy: **L4 load balancer + HTTP/2 = mọi request dính vào một kết nối, tức là dính vào một pod**. Bật keep-alive cho HTTP/1.1 ở tầng nội bộ thường là lựa chọn đúng hơn.

---

## Tự kiểm tra

> Tự trả lời **trước** khi mở đáp án. Cuối mỗi đáp án có ghi mục để bạn quay lại đọc nếu chưa chắc.

**1.** Vẽ cấu trúc một HTTP request. Cái gì ngăn cách header với body?

<details>
<summary>Đáp án</summary>

```
GET /api/users?page=2 HTTP/1.1     ← dòng đầu: method, đường dẫn, version
Host: api.example.com              ← header (bắt buộc từ HTTP/1.1)
Content-Type: application/json
Authorization: Bearer eyJhbG...
                                   ← DÒNG TRỐNG ngăn header với body
{"name": "Alice"}                  ← body
```

**Một dòng trống** ngăn cách. Đó là lý do khi gõ HTTP bằng tay ở Lab 1, bạn phải nhấn **Enter hai lần**. *(Mục 1)*
</details>

**2.** Vì sao header `Host` là bắt buộc từ HTTP/1.1, còn HTTP/1.0 thì không?

<details>
<summary>Đáp án</summary>

Thời HTTP/1.0, mỗi website có một IP riêng — server chỉ phục vụ đúng một domain nên không cần hỏi.

Khi IPv4 bắt đầu cạn, người ta cần **nhiều domain chung một IP**. Lúc đó gói tin đến chỉ mang IP đích, server không thể biết khách muốn vào site nào. Header `Host` giải quyết đúng chỗ đó.

**Hệ quả trực tiếp khi làm DevOps**: khi nginx làm reverse proxy, quên `proxy_set_header Host $host;` thì backend nhận sai tên miền và trả về nhầm site (Bài 12).

Và ở [Bài 08](./08-niem-phong-tls-https.md) bạn sẽ gặp phiên bản HTTPS của cùng vấn đề này — tên là **SNI**. *(Mục 1)*
</details>

**3.** Kể ít nhất 5 header gặp hằng ngày và công dụng. Thiếu header nào là nguyên nhân số 1 của lỗi 400/415?

<details>
<summary>Đáp án</summary>

```
Content-Type      Body là kiểu gì — application/json, text/html...
Authorization     Bearer <token> hoặc Basic <base64>
Accept            Client muốn nhận kiểu gì
Content-Length    Độ dài body — sai giá trị này thì kết nối treo
User-Agent        Client là ai
Set-Cookie        Server yêu cầu browser lưu cookie
X-Request-ID      Không chuẩn nhưng nên có: truy vết 1 request qua nhiều service
Retry-After       Đi kèm 429/503 — server bảo "đợi N giây rồi thử lại"
```

**Thiếu `Content-Type: application/json`** là nguyên nhân số 1 của lỗi `400`/`415` — server không biết body là kiểu gì nên từ chối parse. *(Mục 1)*
</details>

**4.** Method nào **idempotent**, method nào không? Vì sao cột đó lại quan trọng với DevOps hơn là với dev?

<details>
<summary>Đáp án</summary>

| Idempotent | Không idempotent |
|---|---|
| `GET`, `PUT`, `DELETE` | `POST`, `PATCH` |

Idempotent nghĩa là gọi 1 lần hay 10 lần đều cho cùng kết quả.

**Quan trọng với DevOps** vì **load balancer và HTTP client dựa vào đúng cột này để quyết định có được retry hay không**. Gọi lại một `POST` bị timeout có thể tạo hai đơn hàng.

Nhưng nginx phân loại theo **method**, không biết app bạn làm gì bên trong — nên một `GET /api/report?trigger=true` có side effect vẫn bị retry vô tư. Chi tiết ở [Bài 12](./12-chia-tai-load-balancer.md). *(Mục 1)*
</details>

**5.** HTTP là stateless. Điều đó dẫn tới cơ chế nào, và gây ra vấn đề gì khi bạn chạy 3 server sau load balancer?

<details>
<summary>Đáp án</summary>

Stateless → server **không nhớ gì cả** giữa các request → sinh ra **cookie/token**: server phát cho bạn một "thẻ", mỗi lần hỏi bạn giơ thẻ ra.

**Vấn đề với 3 server sau LB**: nếu session lưu trong RAM của từng máy, user sẽ **bị đăng xuất ngẫu nhiên** mỗi khi LB đẩy họ sang máy khác — vì máy đó không biết thẻ `abc123` là ai.

Cách đúng: đẩy session ra **Redis** (hoặc dùng JWT không cần lưu state). Đây là **điều kiện bắt buộc** trước khi lên Kubernetes, vì pod bị tạo lại liên tục.

Giải pháp tình thế `ip_hash` ở Bài 12 chỉ là băng dán, không phải cách đúng. *(Mục 2)*
</details>

**6.** Phân biệt `no-store` · `no-cache` · `max-age=3600` · `private`. Cái nào có tên gây hiểu nhầm nhất?

<details>
<summary>Đáp án</summary>

```
no-store        → tuyệt đối KHÔNG lưu ở đâu cả (dữ liệu nhạy cảm)
no-cache        → ĐƯỢC lưu, nhưng phải hỏi lại server trước mỗi lần dùng
max-age=3600    → dùng thoải mái trong 1 giờ, không cần hỏi
private         → chỉ browser được cache, CDN/proxy thì KHÔNG
```

**`no-cache` có tên gây hiểu nhầm nhất** — nó **không** có nghĩa là "cấm cache". Muốn cấm hẳn phải dùng `no-store`.

Nhầm hai cái này là để lộ dữ liệu nhạy cảm vào cache của proxy. *(Mục 3)*
</details>

**7.** Giải thích cơ chế ETag: server và browser trao đổi gì, và tiết kiệm được gì?

<details>
<summary>Đáp án</summary>

```
Server trả lần đầu:  ETag: "v3-abc123"        ← "phiên bản" của nội dung
Browser hỏi lại:     If-None-Match: "v3-abc123"

→ Nội dung chưa đổi: server trả 304 Not Modified, KHÔNG kèm body
→ Nội dung đã đổi:   server trả 200 kèm body mới và ETag mới
```

**Tiết kiệm băng thông**: response `304` không có body. Với một file JS 500KB không đổi, bạn chỉ tốn vài trăm byte thay vì 500KB.

Lưu ý: vẫn tốn **một vòng đi–về** để hỏi. `max-age` thì không tốn gì cả — nên hai cơ chế bổ sung cho nhau. *(Mục 3)*
</details>

**8.** Vì sao `curl` **không bao giờ** báo lỗi CORS còn browser thì có? Ai đúng khi backend dev và frontend dev cãi nhau?

<details>
<summary>Đáp án</summary>

**Cả hai đều đúng.** CORS là cơ chế **do browser áp đặt**, không phải do server. `curl` không có khái niệm CORS nên không bao giờ báo lỗi này.

Backend dev chạy `curl` thấy 200 → API của họ đúng là chạy tốt.
Frontend dev mở web thấy đỏ lòm → browser đúng là đang chặn.

Vấn đề nằm ở chỗ **server thiếu header `Access-Control-Allow-*`**, chứ không phải API hỏng. *(Mục 4)*
</details>

**9.** Khi nào browser gửi **preflight** `OPTIONS`? Server phải trả những header gì?

<details>
<summary>Đáp án</summary>

Browser gửi preflight khi request là **"phức tạp"**: `PUT`/`DELETE`, hoặc có header `Authorization`, hoặc `Content-Type: application/json`.

Server phải đáp:
```
Access-Control-Allow-Origin:  https://app.example.com
Access-Control-Allow-Methods: GET, POST, PUT, DELETE
Access-Control-Allow-Headers: authorization, content-type
Access-Control-Max-Age:       86400    ← cache preflight, đỡ gọi 2 lần mỗi request
```

Chỉ khi `OPTIONS` trả về OK, browser mới gửi request thật.

Request **đơn giản** (GET, POST form) thì gửi luôn, không preflight — nhưng browser vẫn kiểm tra `Access-Control-Allow-Origin` ở response. *(Mục 4)*
</details>

**10.** Vì sao **không** được coi CORS là cơ chế bảo mật cho API?

<details>
<summary>Đáp án</summary>

Vì **server vẫn xử lý request** trước khi browser vứt response đi. CORS chặn ở chiều **ĐỌC KẾT QUẢ**, không chặn ở chiều **gửi đi**.

Nếu request đó xoá dữ liệu thì dữ liệu **đã bị xoá rồi** — browser chỉ không cho JavaScript đọc kết quả.

CORS bảo vệ **người dùng browser** khỏi việc một trang web đọc trộm dữ liệu của trang khác. Bảo mật API vẫn phải là **authentication và authorization**.

Và `curl`/Postman/script không hề bị CORS ràng buộc — kẻ tấn công không dùng browser. *(Mục 4)*
</details>

**11.** API trả `500`, nhưng browser lại hiện lỗi CORS. Chuyện gì đang xảy ra?

<details>
<summary>Đáp án</summary>

Server bị lỗi 500 và **trong nhánh xử lý lỗi đó nó quên gắn header `Access-Control-Allow-Origin`**.

Browser nhận response, không thấy header cho phép → báo lỗi CORS và **che mất lỗi 500 thật**. Frontend dev đi sửa CORS trong khi vấn đề thật là một exception phía backend.

Cách phát hiện: mở tab Network của DevTools xem **response gốc**, hoặc `curl` thẳng vào endpoint đó.

Bài học: **CORS luôn có thể đang che một lỗi khác.** *(Mục 4)*
</details>

**12.** HTTP/1.1 giải quyết head-of-line blocking bằng cách nào, và cách đó tốn kém ra sao?

<details>
<summary>Đáp án</summary>

HTTP/1.1 **không giải quyết được** ở tầng giao thức — mỗi connection chỉ xử lý **một** request tại một thời điểm.

Browser **lách** bằng cách mở **6 connection song song** cho mỗi domain.

Cái giá: mỗi connection tốn **một lần bắt tay TCP + TLS** riêng. Sáu connection là sáu vòng bắt tay, mỗi vòng một RTT — với server ở xa thì đó là hơn một giây chỉ để chào hỏi. *(Mục 5)*
</details>

**13.** HTTP/2 đã multiplexing rồi, vì sao vẫn còn head-of-line blocking?

<details>
<summary>Đáp án</summary>

Vì HTTP/2 giải quyết vấn đề ở **tầng 7**, còn nghẽn vẫn nằm ở **tầng 4**.

Nhiều luồng HTTP/2 chạy song song, nhưng tất cả cùng đi qua **một kết nối TCP duy nhất**. TCP đảm bảo *"giao đúng thứ tự"* cho toàn bộ dòng byte — nên mất một gói là TCP giữ lại **tất cả** dữ liệu đến sau, kể cả những luồng chẳng liên quan gì, cho tới khi gói mất được gửi lại.

Muốn thoát thì phải bỏ TCP. Đó chính xác là điều HTTP/3 làm với QUIC trên nền UDP. *(Mục 5)*
</details>

**14.** HTTP/3 mang lại ba lợi ích nào ngoài việc hết head-of-line blocking? Nhược điểm là gì?

<details>
<summary>Đáp án</summary>

**Lợi ích thêm**:
1. **Bắt tay nhanh hơn** — gộp cả TLS vào, hỗ trợ 0-RTT khi kết nối lại.
2. **Đổi mạng không đứt kết nối** — chuyển wifi → 4G vẫn giữ được phiên.
3. Mất gói chỉ ảnh hưởng đúng luồng đó.

**Nhược điểm**: vì chạy trên UDP nên **một số firewall doanh nghiệp chặn mất** — họ quen chặn UDP để giảm bề mặt tấn công. *(Mục 5)*
</details>

**15.** Với hạ tầng thông thường, nên bật HTTP/2 ở đâu, và vì sao **không** nên bật ở mọi tầng?

<details>
<summary>Đáp án</summary>

**Bật ở lớp ngoài cùng** (CDN, ALB, nginx) là đủ. Phần giao tiếp nội bộ giữa proxy và app cứ để HTTP/1.1 kèm **keep-alive**.

Lý do:
- HTTP/2 giúp nhiều nhất cho **trang web nhiều tài nguyên nhỏ**. Với API nội bộ ít request lớn, nó gần như không giúp gì.
- Và có một cái bẫy: **L4 load balancer + HTTP/2 = mọi request dính vào một kết nối, tức là dính vào một pod**. Bạn scale ra 10 pod mà 1 pod ăn hết tải.

*(Mục 5)*
</details>

**16.** Trong output `curl -v`, ba ký hiệu `*`, `>`, `<` nghĩa là gì?

<details>
<summary>Đáp án</summary>

| Ký hiệu | Nghĩa |
|---|---|
| `*` | Ghi chú của curl — DNS, kết nối, TLS. **Không phải HTTP** |
| `>` | Bạn **gửi** đi |
| `<` | Server **trả** về |

Biết đọc ba ký hiệu này là đọc được toàn bộ một phiên HTTP, kể cả phần bắt tay TLS mà bình thường không nhìn thấy. *(Lab 2)*
</details>

## Checklist bài 07

- [ ] Đọc được cấu trúc request/response và biết dòng trống ngăn header với body
- [ ] Giải thích được vì sao header `Host` là bắt buộc, và liên hệ với `proxy_set_header Host`
- [ ] Phân biệt `no-store` / `no-cache` / `max-age` / `private`
- [ ] Biết method nào idempotent, và vì sao điều đó quyết định có được retry không
- [ ] Giải thích được vì sao `curl` không bao giờ báo lỗi CORS còn browser thì có
- [ ] Biết khi nào browser gửi preflight OPTIONS và server phải trả những header gì
- [ ] Biết CORS **không** phải cơ chế bảo mật cho API
- [ ] Nói được HTTP/2 giải quyết gì so với HTTP/1.1, và vì sao HTTP/3 phải bỏ TCP
- [ ] **Lab 1**: gõ tay một HTTP request bằng `nc`
- [ ] **Lab 2**: dùng `curl -w` tách được thời gian DNS / TCP / TLS / server

---

⬅️ [Bài 06 — Chuyển phát: TCP và UDP](./06-chuyen-phat-tcp-udp.md) · [📚 Mục lục](./README.md) · [Bài 08 — Niêm phong: TLS/HTTPS](./08-niem-phong-tls-https.md) ➡️
