# Bài 15 — HTTP khi vận hành: 5xx, log và timeout xếp tầng

> **Bộ tài liệu**: [Networking document](./README.md) · **Thời lượng**: ~90 phút
> **Bài trước**: [Bài 14 — TCP khi scale](./14-tcp-khi-scale.md) · **Bài tiếp**: [Bài 16 — Container và Kubernetes](./16-container-va-kubernetes.md)
>
> **Lab**: 💻 chạy trọn trên máy bạn.

---

## Câu hỏi mở đầu

Bạn chuyển hệ thống từ nginx sang AWS ALB. App chưa kịp start thì có request tới.

**Trên nginx bạn quen thấy `502`. Trên ALB lại là `503`. Cùng một nguyên nhân, hai mã lỗi khác nhau — vì sao?**

Câu hỏi thứ hai, khó chịu hơn nhiều: log của app ghi **"xử lý thành công"**, log của load balancer ghi **`504 Gateway Timeout`**, cùng một request, cùng một thời điểm.

**Cả hai đều ghi đúng. Chuyện gì đã xảy ra?**

---

## Chỗ này nằm đâu trong hệ thống bưu chính

> [Bài 07](./07-ngon-ngu-http.md) dạy bạn **ngôn ngữ** HTTP. Bài này là lúc bạn **trực production lúc 2 giờ sáng**: đọc mã lỗi để biết đi tìm ở đâu, và chuẩn bị log **trước khi** sự cố xảy ra.
>
> Đây là bài bạn sẽ dùng nhiều nhất trong công việc thật.

---

## Học xong bài này bạn sẽ

- Dùng `curl -w` tìm ra bottleneck nằm ở DNS, TCP, TLS hay ở app
- Đọc 502/503/504 và biết ngay nên đi tìm ở đâu — trên cả nginx lẫn ALB
- Chuẩn bị log nginx **trước khi** cần tới nó
- Sắp xếp đúng thứ tự timeout giữa các tầng — nguyên tắc đáng thuộc lòng nhất bài

---

## 1. Debug một request bằng `curl -w`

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

# Test nhiều lần, lấy average
for i in {1..10}; do
  curl -s -w "%{time_total}\n" -o /dev/null https://api.example.com/health
done | awk '{sum+=$1} END {print "avg:", sum/NR "s"}'
```

**Bảng chẩn đoán từ bốn con số**:

| Con số nào cao | Đi tìm ở |
|---|---|
| `time_namelookup` | DNS — [Bài 04](./04-danh-ba-dns.md) |
| `time_connect` trừ đi DNS | Mạng, routing, firewall — [Bài 03](./03-ra-khoi-nha-routing-nat.md), [Bài 09](./09-nguoi-gac-cong-firewall.md) |
| `time_appconnect` trừ `time_connect` | TLS handshake — [Bài 08](./08-niem-phong-tls-https.md) |
| `time_starttransfer` trừ `time_appconnect` | **App xử lý chậm** — phần còn lại của bài này |

---

## 2. Đọc HTTP status code — chẩn đoán nhanh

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

### Phân biệt 502 vs 503 vs 504 — và cẩn thận vì mỗi LB khác nhau

Đây là câu trả lời cho **câu hỏi mở đầu thứ nhất**.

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

**💡 Vì sao lại khác nhau?** Vì hai LB có mô hình khác nhau. Nginx nhận request rồi mới thử kết nối backend → không kết nối được là lỗi *gateway* (502). ALB duy trì danh sách target **healthy** sẵn (active health check — [Bài 12](./12-chia-tai-load-balancer.md)) → app chết là nó bị loại khỏi danh sách trước, nên khi request tới thì **không còn target nào** (503).

---

## 3. Chuẩn bị log nginx TRƯỚC khi có sự cố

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

> **Đây là việc 5 phút cứu bạn hàng giờ.** Không có `urt` thì khi có sự cố bạn chỉ biết *"chậm"* mà không biết chậm ở nginx hay ở app — và log thì không thể lấy lại từ quá khứ.

---

## 4. Điều tra 504 Gateway Timeout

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

---

## 5. Timeout xếp tầng — nguyên tắc phải thuộc

Đây là câu trả lời cho **câu hỏi mở đầu thứ hai**, và là nguyên tắc đáng thuộc lòng nhất của cả bộ tài liệu.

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

**💡 Đọc kỹ dòng "log app ghi thành công, log LB ghi 504"** — đó chính xác là câu hỏi mở đầu. Cả hai bên đều ghi đúng sự thật của mình: LB đã bỏ cuộc ở giây 25, app hoàn thành ở giây 60 và không hề biết không còn ai đợi.

> Khi thêm retry vào hệ thống, nhớ nhân lên: client retry 3 lần × timeout 30s = 90 giây tổng, và tải lên backend gấp 3 đúng lúc backend đang yếu. Retry phải đi kèm **exponential backoff** và chỉ áp dụng cho request **idempotent** (nhớ lại bảng method ở [Bài 07](./07-ngon-ngu-http.md)).

---

## 🔬 LAB — Tự tạo ra 502, 504 và timeout xếp tầng sai

💻 *Chạy trọn trên máy bạn.*

### Bước 1 — Dựng nginx proxy tới một backend chưa tồn tại

```bash
sudo apt install -y nginx
sudo tee /etc/nginx/sites-available/lab15 > /dev/null <<'EOF'
log_format lab15 '$status rt=$request_time urt=$upstream_response_time '
                 'us=$upstream_status ua=$upstream_addr "$request"';
server {
    listen 8090;
    access_log /var/log/nginx/lab15.log lab15;
    location / {
        proxy_pass http://127.0.0.1:9090;
        proxy_connect_timeout 2s;
        proxy_read_timeout 5s;      # cố tình để ngắn, dễ quan sát
    }
}
EOF
sudo ln -sf /etc/nginx/sites-available/lab15 /etc/nginx/sites-enabled/lab15
sudo nginx -t && sudo systemctl reload nginx
```

### Bước 2 — Backend chưa chạy → 502

```bash
curl -s -o /dev/null -w "%{http_code}\n" http://localhost:8090/
# → 502

sudo tail -1 /var/log/nginx/lab15.log
# → 502 rt=0.000 urt=- us=- ua=127.0.0.1:9090
#                    ↑ us và urt đều rỗng = chưa từng kết nối được backend
```

**💡 `us=-` và `urt=-` là chữ ký của "backend không kết nối được".** Nếu backend có trả lời nhưng trả rác thì `us` sẽ có giá trị. Đây là lý do cấu hình log ở mục 3 đáng giá.

### Bước 3 — Backend chậm hơn timeout → 504

```bash
# Backend giả trả lời sau 10 giây, trong khi proxy_read_timeout = 5s
python3 - <<'EOF' &
import http.server, time
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        time.sleep(10)                       # cố tình chậm
        self.send_response(200); self.end_headers()
        self.wfile.write(b"xong roi\n")
    def log_message(self, *a): pass
http.server.HTTPServer(("127.0.0.1", 9090), H).serve_forever()
EOF
sleep 1

time curl -s -o /dev/null -w "%{http_code}\n" http://localhost:8090/
# → 504 sau khoảng 5 giây

sudo tail -1 /var/log/nginx/lab15.log
# → 504 rt=5.00x urt=5.00x us=- ua=127.0.0.1:9090
```

**💡 Nhận ra điều gì chưa?** `rt` và `urt` **bằng đúng `proxy_read_timeout`** — đó là chữ ký của "nginx bỏ cuộc, không phải app trả lỗi".

Và quan trọng hơn: **backend vẫn chạy tiếp tới giây thứ 10** rồi mới ghi "xong rồi", trong khi nginx đã trả 504 từ giây thứ 5 và client đã bỏ đi. Bạn vừa tái hiện đúng câu hỏi mở đầu thứ hai.

### Bước 4 — Sửa bằng cách xếp tầng đúng

```bash
sudo sed -i 's/proxy_read_timeout 5s;/proxy_read_timeout 15s;/' \
  /etc/nginx/sites-available/lab15
sudo nginx -t && sudo systemctl reload nginx

time curl -s -o /dev/null -w "%{http_code}\n" http://localhost:8090/
# → 200 sau ~10 giây
```

**💡 Tầng ngoài (15s) giờ lớn hơn tầng trong (10s)** → app kịp trả lời, không ai phải đoán mò.

**Dọn dẹp**:
```bash
kill $(lsof -ti :9090) 2>/dev/null
sudo rm -f /etc/nginx/sites-enabled/lab15 /etc/nginx/sites-available/lab15 /var/log/nginx/lab15.log
sudo nginx -t && sudo systemctl reload nginx
```

---

## Sai lầm kinh điển

> **1. Đặt timeout của LB nhỏ hơn timeout của app.**
> Sinh ra đúng tình huống "log app thành công, log LB 504". Tệ hơn: app vẫn tiêu tài nguyên cho một request không còn ai đợi, và nếu client retry thì backend gánh gấp đôi.

> **2. Chỉ cấu hình log nginx sau khi đã có sự cố.**
> Log không lấy lại được từ quá khứ. Thêm `urt` / `us` / `ua` vào `log_format` **ngay hôm nay**, trước khi cần tới nó.

> **3. Thêm retry mà không thêm backoff.**
> Retry 3 lần không backoff, ở 1000 client cùng lúc, là 3000 request đổ vào backend đúng lúc nó đang yếu. Đây là cách biến một sự cố nhỏ thành sập toàn hệ thống — gọi là *retry storm*.

---

## Tự kiểm tra

> Tự trả lời **trước** khi mở đáp án. Cuối mỗi đáp án có ghi mục để bạn quay lại đọc nếu chưa chắc.

**1.** Bốn con số của `curl -w` là gì? Mỗi con số cao thì đi tìm ở đâu?

<details>
<summary>Đáp án</summary>

| Con số | Nghĩa | Đi tìm ở |
|---|---|---|
| `time_namelookup` | DNS resolve | [Bài 04](./04-danh-ba-dns.md) |
| `time_connect` − DNS | Bắt tay TCP, mạng, routing | [Bài 03](./03-ra-khoi-nha-routing-nat.md), [Bài 09](./09-nguoi-gac-cong-firewall.md) |
| `time_appconnect` − `time_connect` | Bắt tay TLS | [Bài 08](./08-niem-phong-tls-https.md) |
| `time_starttransfer` − `time_appconnect` | **App xử lý** | Bài này |

Một lệnh, bốn con số, khoanh vùng xong — không còn phải đoán. *(Mục 1)*
</details>

**2.** Vì sao các mốc `curl -w` là **cộng dồn**, và điều đó ảnh hưởng thế nào tới cách đọc?

<details>
<summary>Đáp án</summary>

Vì mỗi mốc đo **từ lúc bắt đầu request** tới thời điểm đó, chứ không phải thời lượng riêng của giai đoạn.

Nên `time_appconnect = 0.087s` **không** có nghĩa là TLS tốn 87ms — nó bao gồm cả DNS và TCP trước đó.

Muốn biết thời lượng thật của từng bước thì phải **trừ**:
```bash
curl -o /dev/null -s -w "%{time_namelookup} %{time_connect} %{time_appconnect} %{time_starttransfer} %{time_total}" https://google.com | \
awk '{printf "DNS %.3fs | TCP %.3fs | TLS %.3fs | Server %.3fs | Tải %.3fs\n", $1, $2-$1, $3-$2, $4-$3, $5-$4}'
```

Đọc nhầm chỗ này là kết luận sai hoàn toàn về bottleneck. *(Mục 1)*
</details>

**3.** Phân biệt 401 và 403. Phân biệt 409 và 422.

<details>
<summary>Đáp án</summary>

| Mã | Nghĩa |
|---|---|
| **401** Unauthorized | *"Bạn là ai? Chưa đăng nhập / token hết hạn"* |
| **403** Forbidden | *"Biết bạn là ai rồi, nhưng bạn không có quyền"* |
| **409** Conflict | Duplicate — tạo user với email đã tồn tại |
| **422** Unprocessable | Validate fail — email sai format |

Nhớ: 401 là **chưa biết bạn là ai**, 403 là **biết rồi nhưng không cho**. Nhầm hai cái này khiến client không biết nên đăng nhập lại hay bỏ cuộc. *(Mục 2)*
</details>

**4.** App chưa start. Nginx trả mã gì, ALB trả mã gì? Vì sao khác nhau?

<details>
<summary>Đáp án</summary>

**nginx → 502**, **ALB → 503**.

**Vì hai LB có mô hình khác nhau**:
- **Nginx** nhận request rồi **mới thử kết nối** backend. `connect()` fail nghĩa là nó không lấy được response hợp lệ từ upstream → lỗi *gateway* → **502**.
- **ALB** có **active health check** nên đã loại target chết khỏi danh sách **từ trước**. Request tới thì **không còn target healthy nào** → **503**.

Câu ngắn để nhớ: **"app chưa start" thì nginx trả 502, còn ALB trả 503.** Đây là chỗ dễ chẩn đoán nhầm nhất khi chuyển giữa hai môi trường. *(Mục 2)*
</details>

**5.** Với **nginx**, 502 bao gồm những nguyên nhân nào? Còn 503 thì thường do đâu?

<details>
<summary>Đáp án</summary>

```
502 — nginx không lấy được response hợp lệ từ upstream:
      - connect() failed (Connection refused) → app CHƯA START
      - upstream reset connection            → app crash giữa chừng
      - upstream sent invalid header         → app trả về rác
      - no live upstreams                    → tất cả backend đã bị mark down

503 — KHÔNG phải do app chết. Thường là:
      - module limit_req / limit_conn chặn (rate limit)
      - chính app trả về 503
      - bạn cấu hình return 503 khi maintenance
```

Điểm mấu chốt: với nginx, **503 hiếm khi là do backend chết** — ngược hẳn với ALB. *(Mục 2)*
</details>

**6.** Log mặc định của nginx thiếu thông tin gì? Vì sao phải cấu hình **trước** khi có sự cố?

<details>
<summary>Đáp án</summary>

Log mặc định (`combined`) **không có thông tin về upstream** — tức là không biết backend nào phục vụ, backend mất bao lâu, backend trả mã gì.

**Phải cấu hình trước** vì **log không lấy lại được từ quá khứ**. Khi sự cố xảy ra mà chưa cấu hình, bạn chỉ biết *"chậm"* mà không biết chậm ở nginx hay ở app — và phải đợi sự cố lặp lại mới điều tra được.

Việc 5 phút, cứu bạn hàng giờ. *(Mục 3)*
</details>

**7.** Viết `log_format` có đủ thông tin upstream. Giải thích ý nghĩa `rt`, `urt`, `us`, `ua`.

<details>
<summary>Đáp án</summary>

```nginx
log_format upstream_log '$remote_addr - $remote_user [$time_local] '
                        '"$request" $status $body_bytes_sent '
                        'rt=$request_time '            # tổng thời gian nginx xử lý
                        'uct=$upstream_connect_time '  # thời gian kết nối tới app
                        'urt=$upstream_response_time ' # thời gian APP xử lý
                        'us=$upstream_status '         # status code APP trả về
                        'ua=$upstream_addr';           # backend nào đã phục vụ

access_log /var/log/nginx/access.log upstream_log;
```

Cách đọc:
```
rt cao + urt cao        → app chậm, điều tra phía app
rt cao + urt thấp       → nginx hoặc network chậm, KHÔNG phải app
us=502, ua có địa chỉ   → đã chọn được backend nhưng backend hỏng
us=-                    → không kết nối được backend nào
``` *(Mục 3)*
</details>

**8.** Log ghi `504 rt=25.001 urt=25.000`. Chậm ở nginx hay ở app? App lúc này đang làm gì?

<details>
<summary>Đáp án</summary>

**Ở app** — và app **vẫn đang chạy tiếp** ngay lúc bạn đọc dòng log này.

`urt` bằng **đúng** `proxy_read_timeout` là chữ ký của *"nginx đã bỏ cuộc"*, không phải *"app trả về lỗi"*. Nginx chỉ ngồi chờ, hết giờ thì ngắt và ghi log — nhưng nó **không gửi tín hiệu gì** cho app.

Bước tiếp theo: xem app log cùng thời điểm, kiểm tra slow query, và lấy thread dump nếu nghi app treo.

Nếu ngược lại — `rt` cao mà `urt` thấp — thì app trả lời nhanh, chậm nằm ở nginx hoặc mạng. *(Mục 3, 4)*
</details>

**9.** Viết quy trình 4 bước điều tra 504. Bước 4 dùng lệnh gì cho Java và Go?

<details>
<summary>Đáp án</summary>

```
Bước 1: Xem nginx log       → rt / urt / ua
Bước 2: Xem app log tại thời điểm đó
        journalctl -u myapp --since "5 minutes ago"
Bước 3: Xem database có query nào chạy lâu
        psql -c "SELECT pid, now()-query_start AS duration, query
                 FROM pg_stat_activity WHERE state='active'
                 ORDER BY duration DESC;"
        mysql -e "SHOW PROCESSLIST;"
Bước 4: Kiểm tra app có bị stuck không
```

**Bước 4**:
```bash
# Java — in ra stdout của lệnh, KHÔNG đụng tới process
jcmd <pid> Thread.print
jstack <pid>

# Go
curl http://localhost:6060/debug/pprof/goroutine?debug=2
```

⚠️ `kill -3` (Java) đẩy dump vào log của JVM, khó lấy hơn. `kill -SIGABRT` (Go) **làm crash luôn process** — chỉ dùng khi chấp nhận mất service để lấy bằng chứng. *(Mục 4)*
</details>

**10.** Viết nguyên tắc timeout xếp tầng. Tầng nào phải có timeout lớn hơn?

<details>
<summary>Đáp án</summary>

```
Client (30s)  >  LB/nginx (25s)  >  App (20s)  >  Database (15s)
```

**Quy tắc: tầng NGOÀI phải có timeout LỚN HƠN tầng trong.**

Lý do: khi tầng trong cùng hết giờ trước, nó **ném lỗi lên** cho tầng ngoài — và tầng ngoài **bắt được**, ghi log đúng nguyên nhân, trả về message rõ ràng. *(Mục 5)*
</details>

**11.** Log app ghi "thành công", log LB ghi `504`, cùng một request. Cả hai đều đúng — giải thích.

<details>
<summary>Đáp án</summary>

Vì **timeout xếp tầng bị đặt ngược**: LB (25s) nhỏ hơn app (60s).

Diễn biến:
```
LB ngắt ở giây 25, trả 504 cho client, ghi log 504
App KHÔNG HỀ BIẾT — không nhận tín hiệu nào
App vẫn xử lý tiếp tới giây 60, hoàn thành, ghi log "thành công"
```

Cả hai bên đều ghi **đúng sự thật của mình**. Chúng chỉ mâu thuẫn khi bạn đặt cạnh nhau — và đó là lúc mất hàng giờ để lần ra.

Tệ hơn: nếu client **retry**, app đang gánh cả request cũ lẫn mới cùng lúc. *(Mục 5)*
</details>

**12.** Đặt đúng thứ tự timeout thì kịch bản debug diễn ra thế nào?

<details>
<summary>Đáp án</summary>

```
DB timeout trước (15s) → app BẮT ĐƯỢC lỗi
                       → trả 500 kèm message rõ ràng
                       → log ghi ĐÚNG nguyên nhân ("query timeout on table X")
                       → debug 5 phút xong
```

So với đặt sai: hai log mâu thuẫn nhau, không ai biết nguyên nhân thật, mất hàng giờ.

Điểm mấu chốt: **lỗi phải được bắt ở nơi phát sinh ra nó**, không phải ở tầng ngoài cùng. *(Mục 5)*
</details>

**13.** Bạn thêm retry vào hệ thống. Cần nhân lên những gì, và hai điều kiện bắt buộc là gì?

<details>
<summary>Đáp án</summary>

**Nhân lên**:
- Thời gian: client retry 3 lần × timeout 30s = **90 giây tổng**
- Tải: **gấp 3** lên backend — đúng lúc backend đang yếu

**Hai điều kiện bắt buộc**:
1. **Exponential backoff** — không retry dồn dập. Không có backoff thì 1000 client × 3 lần = 3000 request đổ vào cùng lúc, gọi là **retry storm**, biến sự cố nhỏ thành sập toàn hệ thống.
2. **Chỉ áp dụng cho request idempotent** — nhớ lại bảng method ở [Bài 07](./07-ngon-ngu-http.md) và cảnh báo `non_idempotent` ở [Bài 12](./12-chia-tai-load-balancer.md).

*(Mục 5)*
</details>

**14.** Trong log lab, `us=-` và `urt=-` là chữ ký của tình huống nào?

<details>
<summary>Đáp án</summary>

**"Backend không kết nối được"** — nginx chưa từng nhận được gì từ upstream.

```
502 rt=0.000 urt=- us=- ua=127.0.0.1:9090
                  ↑ cả hai đều rỗng
```

Đối lập: nếu backend **có** trả lời nhưng trả rác hoặc trả 502, thì `us` sẽ **có giá trị**.

Phân biệt được hai trường hợp này là phân biệt được *"app chưa chạy"* với *"app chạy nhưng hỏng"* — hai hướng điều tra hoàn toàn khác nhau. *(Mục 3 · Lab bước 2)*
</details>

**15.** Kể ba mã 4xx thường gặp mà **không** phải lỗi của bạn, và client nên phản ứng thế nào với mỗi cái.

<details>
<summary>Đáp án</summary>

| Mã | Nghĩa | Client nên làm |
|---|---|---|
| **401** | Token hết hạn | **Refresh token** rồi thử lại |
| **429** | Bị rate limit | **Đọc header `Retry-After`**, đợi đúng số giây đó |
| **409** | Conflict — resource đã tồn tại | **Không retry** — coi như đã thành công, hoặc báo user |

Mã **429** đặc biệt quan trọng với DevOps: server tử tế luôn trả kèm `Retry-After`, và client tử tế phải **tuân theo** thay vì retry dồn dập làm mọi thứ tệ hơn — xem [Bài 12](./12-chia-tai-load-balancer.md). *(Mục 2)*
</details>

## Checklist bài 15

- [ ] Dùng `curl -w` để tìm bottleneck (DNS, TCP, TLS, hay server processing)
- [ ] Biết các mốc `curl -w` là cộng dồn, và cách tính thời lượng từng bước
- [ ] Nói được "app chưa start" thì nginx trả code nào, ALB trả code nào — và vì sao khác nhau
- [ ] Phân biệt 502 / 503 / 504 trên cả nginx lẫn ALB
- [ ] Cấu hình `log_format` có `upstream_response_time` trước khi cần tới nó
- [ ] Đọc được `rt` / `urt` / `us` / `ua` để biết chậm là do app hay do nginx
- [ ] Biết quy trình 4 bước điều tra 504
- [ ] Sắp xếp đúng thứ tự timeout client > LB > app > DB và giải thích hậu quả nếu sai
- [ ] Biết retry phải đi kèm exponential backoff và chỉ dùng cho request idempotent
- [ ] **Lab**: tự tạo ra 502 và 504, đọc chữ ký của chúng trong log

---

⬅️ [Bài 14 — TCP khi scale](./14-tcp-khi-scale.md) · [📚 Mục lục](./README.md) · [Bài 16 — Container và Kubernetes](./16-container-va-kubernetes.md) ➡️
