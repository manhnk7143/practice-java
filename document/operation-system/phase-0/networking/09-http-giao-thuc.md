# Bài 09 — HTTP — giao thức

> **Bộ tài liệu**: Phase 0 → [Networking](./README.md) · **Thời lượng**: ~60 phút
> **Bài trước**: [Bài 08](./08-dns.md) · **Bài tiếp**: [Bài 10](./10-http-van-hanh-va-debug.md)

Bài nhẹ, chủ yếu là khái niệm. Phần "tay chân" — debug, status code, timeout — nằm ở [Bài 10](./10-http-van-hanh-va-debug.md) ngay sau.

## Học xong bài này bạn sẽ

- Đọc được từng dòng trong output `curl -v`
- Giải thích được vì sao `curl` không bao giờ báo lỗi CORS còn browser thì có
- Nói được HTTP/2 giải quyết gì, và vì sao HTTP/3 phải bỏ TCP

---

**Vấn đề bạn sẽ gặp**: API trả về 502, 503, 504 không biết do đâu. Response chậm không biết bottleneck ở bước nào. Cần debug request/response mà không có source code.

> **Hình dung**: HTTP như **hệ thống đặt món ở nhà hàng**. Client (khách) gọi món (request), server (bếp) nấu xong bưng lên (response). HTTP/1.1 = 1 bồi bàn phục vụ 1 bàn, chờ món 1 xong mới gọi món 2. HTTP/2 = bồi bàn mang nhiều món cùng lúc. HTTP/3 = bồi bàn chạy trên làn đường riêng không bị tắc.

## Cấu trúc một request/response — thứ bạn nhìn thấy trong `curl -v`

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

Header `Host` là bắt buộc từ HTTP/1.1 — nhờ nó mà **một IP phục vụ được nhiều domain**. Đây cũng là thứ nginx dùng để chọn `server_name`, và là lý do phải có `proxy_set_header Host $host;` khi làm reverse proxy ([Bài 12](./12-load-balancer.md)): quên dòng đó thì backend nhận sai tên miền và trả về nhầm site.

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

## Cache — Cache-Control và ETag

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

## CORS — lỗi mà chỉ browser mới gặp

**Vấn đề bạn sẽ gặp**: `curl` gọi API ngon lành, Postman cũng ngon lành, nhưng mở web lên thì console đỏ lòm `blocked by CORS policy`. Backend dev bảo "API tôi chạy tốt mà", frontend dev bảo "API lỗi".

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

## HTTP/1.1, HTTP/2, HTTP/3 — khác nhau thật sự ở đâu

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

```bash
# Kiểm tra server đang dùng version nào
curl -sI --http2 https://example.com | head -1     # HTTP/2 200
curl -sI --http3 https://example.com | head -1     # HTTP/3 200 (curl phải build kèm HTTP/3)
```

> Với hạ tầng thông thường: **bật HTTP/2 ở lớp ngoài cùng** (CDN, ALB, nginx) là đủ, phần giao tiếp nội bộ giữa proxy và app cứ để HTTP/1.1 kèm keep-alive. HTTP/2 giúp nhiều nhất cho trang web nhiều tài nguyên nhỏ, gần như không giúp gì cho API nội bộ ít request lớn.

---

## Checklist bài 09

- [ ] Giải thích được vì sao header `Host` là bắt buộc, và liên hệ với `proxy_set_header Host`
- [ ] Phân biệt `no-store` / `no-cache` / `max-age` / `private`
- [ ] Giải thích được vì sao `curl` không bao giờ báo lỗi CORS còn browser thì có
- [ ] Biết khi nào browser gửi preflight OPTIONS và server phải trả những header gì
- [ ] Nói được HTTP/2 giải quyết gì so với HTTP/1.1, và vì sao HTTP/3 phải bỏ TCP

---

⬅️ [Bài 08 — DNS — phân giải tên miền](./08-dns.md) · [📚 Mục lục](./README.md) · [Bài 10 — HTTP — vận hành và debug](./10-http-van-hanh-va-debug.md) ➡️
