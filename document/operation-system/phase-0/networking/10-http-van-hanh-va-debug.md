# Bài 10 — HTTP — vận hành và debug

> **Bộ tài liệu**: Phase 0 → [Networking](./README.md) · **Thời lượng**: ~90 phút
> **Bài trước**: [Bài 09](./09-http-giao-thuc.md) · **Bài tiếp**: [Bài 11](./11-tls-ssl.md)

Đây là bài **dùng nhiều nhất khi trực production**. Phần "Timeout xếp tầng" ở cuối bài là một trong vài nguyên tắc đáng thuộc lòng nhất của cả bộ tài liệu.

## Học xong bài này bạn sẽ

- Dùng `curl -w` tìm ra bottleneck nằm ở DNS, TCP, TLS hay ở app
- Đọc status code 5xx và biết ngay nên đi tìm ở đâu
- Chuẩn bị log nginx TRƯỚC khi có sự cố
- Sắp xếp đúng thứ tự timeout giữa các tầng

---

## Tình huống 1: Debug HTTP request bằng curl

```bash
# Xem tất cả — headers, body, timing
curl -v https://api.example.com/users

# Đo timing chi tiết (rất hữu ích khi tìm bottleneck)
curl -w "
    DNS Lookup:    %{time_namelookup}s
    TCP Connect:   %{time_connect}s
    TLS Handshake: %{time_appconnect}s
    First Byte:    %{time_starttransfer}s
    Total:         %{time_total}s
    Response Code: %{http_code}
" -o /dev/null -s https://api.example.com/users

# Output ví dụ:
#   DNS Lookup:    0.003s   ← DNS resolve
#   TCP Connect:   0.023s   ← Network latency
#   TLS Handshake: 0.087s   ← TLS overhead
#   First Byte:    1.234s   ← Server processing time ← vấn đề ở đây nếu cao
#   Total:         1.267s

# Các mốc này là CỘNG DỒN, không phải thời lượng từng bước.
# Muốn biết TLS thật sự tốn bao lâu: time_appconnect - time_connect

# Gửi POST request
curl -X POST https://api.example.com/users \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer <token>" \
  -d '{"name": "Alice", "email": "alice@example.com"}' \
  -v

# Test nhiều lần, lấy average
for i in {1..10}; do
  curl -s -w "%{time_total}\n" -o /dev/null https://api.example.com/health
done | awk '{sum+=$1} END {print "avg:", sum/NR "s"}'
```

## Tình huống 2: Đọc HTTP status code — chẩn đoán nhanh

```
2xx — Thành công
  200 OK             → bình thường
  201 Created        → tạo resource thành công (response của POST)
  204 No Content     → thành công nhưng không có body (DELETE)

3xx — Redirect
  301 Moved Permanently → SEO redirect, browser cache rất lâu (cẩn thận khi dùng)
  302 Found             → redirect tạm thời
  304 Not Modified      → "dùng cache đi, không có gì mới"

4xx — Lỗi từ phía Client
  400 Bad Request    → input sai format
  401 Unauthorized   → chưa đăng nhập / token hết hạn
  403 Forbidden      → đã đăng nhập nhưng không có quyền
  404 Not Found      → resource không tồn tại
  409 Conflict       → duplicate (tạo user với email đã tồn tại)
  422 Unprocessable  → validate fail (email sai format)
  429 Too Many Req   → bị rate limit (đọc header Retry-After)

5xx — Lỗi từ phía Server
  500 Internal Error → bug trong server, xem log ngay
  502 Bad Gateway    → proxy KHÔNG lấy được response hợp lệ từ upstream
  503 Unavailable    → không có backend nào phục vụ được / rate limit / maintenance
  504 Gateway Timeout → upstream nhận request nhưng không response kịp timeout
```

**Phân biệt 502 vs 503 vs 504 — và cẩn thận vì mỗi LB khác nhau**:

```
Với NGINX:
  502 = nginx không lấy được response hợp lệ từ upstream. Bao gồm:
        - connect() failed (Connection refused) → app CHƯA START
        - upstream reset connection            → app crash giữa chừng
        - upstream sent invalid header         → app trả về rác
        - no live upstreams                    → tất cả backend đã bị mark down
  503 = KHÔNG phải do app chết. Thường là:
        - module limit_req / limit_conn chặn (rate limit)
        - chính app trả về 503
        - bạn cấu hình return 503 khi maintenance
  504 = kết nối được, gửi request được, nhưng app không trả lời
        trong proxy_read_timeout → slow query, external API treo, deadlock

Với AWS ALB:
  502 = target trả về response không hợp lệ / đóng connection đột ngột
  503 = KHÔNG CÓ TARGET NÀO HEALTHY  ← khác nginx ở đúng chỗ này
  504 = target không trả lời trong thời hạn
```

> Nhớ một câu cho gọn: **"app chưa start" thì nginx trả 502, còn ALB trả 503.** Đây là chỗ dễ chẩn đoán nhầm nhất khi chuyển giữa hai môi trường.

## Tình huống 3: Chuẩn bị log nginx TRƯỚC khi có sự cố

Log mặc định của nginx (`combined`) **không có thông tin về upstream**. Khi sự cố xảy ra mà chưa cấu hình, bạn sẽ không có dữ liệu để điều tra. Làm việc này ngay từ đầu:

```nginx
# /etc/nginx/nginx.conf — trong block http { }
log_format upstream_log '$remote_addr - $remote_user [$time_local] '
                        '"$request" $status $body_bytes_sent '
                        'rt=$request_time '            # tổng thời gian nginx xử lý
                        'uct=$upstream_connect_time '  # thời gian kết nối tới app
                        'urt=$upstream_response_time ' # thời gian app xử lý
                        'us=$upstream_status '         # status code app trả về
                        'ua=$upstream_addr';           # backend nào đã phục vụ

access_log /var/log/nginx/access.log upstream_log;
```

```
Cách đọc:
  rt cao + urt cao        → app chậm, điều tra phía app
  rt cao + urt thấp       → nginx hoặc network chậm, không phải app
  us=502, ua có địa chỉ   → đã chọn được backend nhưng backend hỏng
  us=-                    → không kết nối được backend nào
```

## Tình huống 4: Điều tra 504 Gateway Timeout

```bash
# Bước 1: Xem nginx log (đã cấu hình log_format ở trên)
tail -f /var/log/nginx/access.log
# "GET /api/orders" 504 rt=60.001 urt=60.000 ua=10.0.1.10:8080
#                            ↑ chạm đúng proxy_read_timeout → app treo, không phải nginx

# Bước 2: Xem app log tại thời điểm đó
journalctl -u myapp --since "5 minutes ago"

# Bước 3: Xem database có query nào đang chạy lâu
# PostgreSQL:
psql -c "SELECT pid, now() - query_start AS duration, query
         FROM pg_stat_activity
         WHERE state = 'active'
         ORDER BY duration DESC;"

# MySQL:
mysql -e "SHOW PROCESSLIST;"

# Bước 4: Kiểm tra app có bị stuck không
# Java — cách nên dùng, in ra stdout của lệnh, không đụng tới process:
jcmd <pid> Thread.print
jstack <pid>
# (kill -3 <pid> cũng in thread dump nhưng đẩy vào log của JVM, khó lấy hơn)

# Go:
curl http://localhost:6060/debug/pprof/goroutine?debug=2
# kill -SIGABRT <pid> cũng in goroutine dump NHƯNG làm crash luôn process
# → chỉ dùng khi chấp nhận mất service để lấy bằng chứng
```

## Timeout xếp tầng — nguyên tắc phải thuộc

Mỗi request đi qua nhiều tầng, **mỗi tầng có timeout riêng**. Đặt sai thứ tự là nguồn gốc của những sự cố khó hiểu nhất:

```
Client (30s)  >  LB/nginx (25s)  >  App (20s)  >  Database (15s)

Quy tắc: tầng NGOÀI phải có timeout LỚN HƠN tầng trong.
```

Vì sao quan trọng:

```
Đặt đúng:  DB timeout trước (15s) → app bắt được lỗi → trả 500 kèm message rõ ràng
                                  → log ghi đúng nguyên nhân → debug 5 phút xong

Đặt sai:   LB timeout trước (app 60s, LB 25s)
           → LB ngắt ở giây 25, trả 504 cho client
           → app VẪN CHẠY TIẾP tới giây 60, không biết client đã bỏ đi
           → log app ghi "thành công", log LB ghi 504
           → hai bên mâu thuẫn, mất hàng giờ mới lần ra
           → tệ hơn: nếu client retry, app đang gánh cả request cũ lẫn mới
```

> Khi thêm retry vào hệ thống, nhớ nhân lên: client retry 3 lần × timeout 30s = 90 giây tổng, và tải lên backend gấp 3 đúng lúc backend đang yếu. Retry phải đi kèm **exponential backoff** và chỉ áp dụng cho request **idempotent**.

---

## Checklist bài 10

- [ ] Dùng `curl -w` để tìm bottleneck (DNS, TCP, TLS, hay server processing)
- [ ] Nói được "app chưa start" thì nginx trả code nào, ALB trả code nào
- [ ] Phân biệt 502 / 503 / 504 trên nginx và trên ALB
- [ ] Cấu hình `log_format` có `upstream_response_time` trước khi cần tới nó
- [ ] Đọc được `rt` / `urt` để biết chậm là do app hay do nginx
- [ ] Sắp xếp đúng thứ tự timeout client > LB > app > DB và giải thích hậu quả nếu sai

---

⬅️ [Bài 09 — HTTP — giao thức](./09-http-giao-thuc.md) · [📚 Mục lục](./README.md) · [Bài 11 — TLS/SSL — bảo mật kết nối](./11-tls-ssl.md) ➡️
