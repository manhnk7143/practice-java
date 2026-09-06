# Bài 12 — Load Balancer — phân tải và health check

> **Bộ tài liệu**: Phase 0 → [Networking](./README.md) · **Thời lượng**: ~2 tiếng (đọc 75 + lab 45)
> **Bài trước**: [Bài 11](./11-tls-ssl.md) · **Bài tiếp**: [Bài 13](./13-container-va-kubernetes.md)

Bài này gom lại gần như mọi thứ đã học: TIME_WAIT ([Bài 04](./04-tcp-khi-scale.md)), timeout xếp tầng ([Bài 10](./10-http-van-hanh-va-debug.md)), status code 5xx, TLS. Nếu thấy nặng thì đó là dấu hiệu nên ôn lại mấy bài kia trước.

## Học xong bài này bạn sẽ

- Cấu hình nginx làm LB đúng cách, kể cả 3 dòng keepalive hay bị quên
- Lấy lại IP thật của client mà không bị giả mạo
- Phân biệt liveness và readiness — nền tảng trực tiếp cho Kubernetes
- Thực hiện được zero-downtime deploy

---

**Vấn đề bạn sẽ gặp**: App chạy 1 server, deploy mới thì phải downtime. Scale không được vì 1 server không đủ. Cần HA (High Availability).

> **Hình dung**: Load balancer như **lễ tân bệnh viện đông bệnh nhân**. Thay vì tất cả xô vào 1 bác sĩ, lễ tân phân luồng vào các phòng. L4 LB = lễ tân nhìn số phòng (port) để phân. L7 LB = lễ tân đọc tờ khai bệnh (HTTP headers, URL path) để phân đúng chuyên khoa.

## Nginx làm Load Balancer — từng bước

**Bước 1** — Cấu hình upstream (backend servers):
```nginx
# /etc/nginx/sites-available/myapp

upstream backend {
    # Round robin (mặc định): lần lượt 1-2-3-1-2-3
    # max_fails=3     : 3 lần fail liên tiếp → mark down
    # fail_timeout=30s: giữ mark down 30 giây, rồi thử lại
    server 10.0.1.10:8080 max_fails=3 fail_timeout=30s;
    server 10.0.1.11:8080 max_fails=3 fail_timeout=30s;
    server 10.0.1.12:8080 max_fails=3 fail_timeout=30s;

    # Giữ connection tới backend để tái dùng (xem Bài 04 — TIME_WAIT)
    keepalive 32;              # số idle connection giữ lại cho MỖI worker
    keepalive_timeout 60s;
}

server {
    listen 80;
    server_name api.example.com;

    location / {
        proxy_pass http://backend;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;

        # BẮT BUỘC để keepalive ở trên có tác dụng
        proxy_http_version 1.1;
        proxy_set_header Connection "";

        # Timeouts — nhớ nguyên tắc xếp tầng ở Bài 10
        proxy_connect_timeout 5s;
        proxy_read_timeout 25s;
    }
}
```

> **Ba dòng dễ quên nhất, và hậu quả**:
> Thiếu `keepalive 32;`, hoặc thiếu `proxy_http_version 1.1;`, hoặc thiếu `proxy_set_header Connection "";` — thì nginx mở **connection mới cho từng request** tới backend. Đây chính xác là kịch bản TIME_WAIT ở [Bài 04](./04-tcp-khi-scale.md), chỉ khác là nạn nhân bây giờ là server nginx của bạn. Cả ba phải có mặt cùng nhau.

> **NHƯNG — chính ba dòng đó làm chết WebSocket.** WebSocket cần giữ nguyên header `Upgrade` và cần `Connection: upgrade`, trong khi cấu hình keep-alive ở trên lại xoá trắng `Connection`. Hai nhu cầu xung đột trực tiếp, nên phải tách thành hai `location` riêng:
> ```nginx
> location /ws {
>     proxy_pass http://backend;
>     proxy_http_version 1.1;
>     proxy_set_header Upgrade    $http_upgrade;
>     proxy_set_header Connection "upgrade";     # KHÔNG phải "" như location thường
>     proxy_read_timeout 3600s;   # WS im lặng hàng giờ là bình thường,
> }                               # để 25s thì cứ vài phút lại rớt kết nối
> ```
> Triệu chứng khi làm sai: WebSocket bắt tay xong rồi rớt ngay, hoặc chạy được vài phút rồi đứt đều đặn.

**Bước 2** — Chọn algorithm phù hợp (chọn **một** trong các cách sau):
```nginx
# Cách 1 — Least connections: tốt hơn round-robin khi thời gian xử lý
#          mỗi request chênh lệch nhiều
upstream backend {
    least_conn;
    server 10.0.1.10:8080;
    server 10.0.1.11:8080;
}
```
```nginx
# Cách 2 — IP Hash: cùng client IP luôn vào cùng server (sticky session)
upstream backend {
    ip_hash;
    server 10.0.1.10:8080;
    server 10.0.1.11:8080;
}
```

> Trong cùng một file, **không được có hai block `upstream` trùng tên** — nginx sẽ báo lỗi khi load. Hai ví dụ trên là hai phương án thay thế nhau.
>
> Về `ip_hash`: nó chỉ là giải pháp tình thế. Sau NAT thì hàng nghìn user chung một IP nên tải phân bổ lệch, và thêm/bớt server làm xáo trộn ánh xạ. Hướng đúng là làm app **stateless**, đẩy session ra Redis — đây cũng là điều kiện bắt buộc trước khi lên Kubernetes.

## Passive vs Active health check — giới hạn của nginx bản miễn phí

**Vấn đề bạn sẽ gặp**: Backend chết. Bạn nghĩ nginx sẽ tự phát hiện và loại nó ra — nhưng vài phút sau vẫn có user báo lỗi 502 rải rác. Nguyên nhân nằm ở một điều rất ít tài liệu nói thẳng.

```
ACTIVE health check   nginx tự gọi /health mỗi N giây, backend chết là biết NGAY,
                      chưa từng ném request thật nào vào đó
                      → CHỈ CÓ trên NGINX Plus (bản trả tiền), directive health_check
                      → AWS ALB / GCP LB / HAProxy đều có sẵn, MIỄN PHÍ

PASSIVE health check  nginx chỉ biết backend chết SAU KHI đã ném request thật vào
                      và bị lỗi đủ max_fails lần
                      → đây là tất cả những gì nginx OSS có: max_fails + fail_timeout
```

Hệ quả phải chấp nhận khi dùng nginx OSS:

```
server 10.0.1.10:8080 max_fails=3 fail_timeout=30s;

→ Backend chết lúc 10:00:00
→ Request 1, 2, 3 của user THẬT bị lỗi        ← 3 user đã ăn 502
→ Đến request thứ 3 nginx mới mark down
→ Hết 30 giây fail_timeout, nginx lại thử ném một request thật vào backend đó
   → nếu vẫn chết, lại thêm một user ăn 502, cứ 30 giây một lần
```

`proxy_next_upstream` là thứ che bớt vết thương đó — nó bảo nginx **thử lại sang backend khác** thay vì trả lỗi thẳng về client:

```nginx
location / {
    proxy_pass http://backend;
    proxy_next_upstream error timeout http_502 http_503;
    proxy_next_upstream_tries 2;      # thử tối đa 2 backend rồi thôi
    proxy_next_upstream_timeout 10s;  # tổng thời gian retry, đừng để vô hạn
}
```

> **CẢNH BÁO — đây là chỗ retry biến thành sự cố dữ liệu.** Từ nginx 1.9.13, mặc định nginx **không** retry request non-idempotent (POST, LOCK, PATCH) — đó là hành vi đúng, và đừng phá nó:
> ```nginx
> proxy_next_upstream error timeout;                  # ✓ mặc định, an toàn
> proxy_next_upstream error timeout non_idempotent;   # ✗ BẬT retry cho cả POST
> ```
> Từ khoá `non_idempotent` **bật thêm** hành vi nguy hiểm: backend nhận POST, tạo đơn hàng trong DB, rồi chết trước khi kịp trả response → nginx coi đó là `error` → gửi lại nguyên request sang backend khác → **đơn hàng được tạo hai lần**. Thấy từ khoá này trong config của ai đó thì phải hỏi lại vì sao.
>
> **Nhưng mặc định an toàn không có nghĩa là bạn được yên tâm.** nginx phân loại idempotent theo **HTTP method**, không biết app bạn làm gì bên trong. Một `GET /api/report?trigger=true` hay `DELETE` có side effect vẫn bị retry vô tư. Nguyên tắc: **method nào nginx dám retry thì app phải thật sự idempotent với method đó** — đây cũng chính là điều kiện đã nói ở [Bài 10](./10-http-van-hanh-va-debug.md#timeout-xếp-tầng--nguyên-tắc-phải-thuộc).
>
> Và `http_502 http_503` mà Lab 6 dùng cũng cần cân nhắc trên production: nếu chính app trả 503 có chủ đích (maintenance, rate limit), nginx sẽ đi hỏi backend khác thay vì tôn trọng câu trả lời đó — nhân tải lên đúng lúc hệ thống đang muốn giảm tải.

> **Kết luận thực dụng**: nếu hệ thống cần phát hiện backend chết trong vài giây chứ không phải vài request, đừng cố ép nginx OSS làm việc đó. Dùng ALB/NLB, HAProxy, hoặc lên thẳng Kubernetes — nơi `readinessProbe` (mục dưới) chính là active health check được làm sẵn.

## X-Forwarded-For — lấy lại IP thật của client

Khi có LB ở giữa, app nhìn thấy IP của **LB**, không phải của client. Mọi thứ dựa trên IP đều sai theo: log truy vết, rate limit, chặn theo địa lý, audit.

```
Client (203.0.113.50) → Nginx (10.0.0.5) → App
App thấy $remote_addr = 10.0.0.5     ← IP của nginx, vô dụng
IP thật nằm trong header X-Forwarded-For do nginx thêm vào
```

```nginx
# Nếu nginx của bạn đứng SAU một LB khác (ALB, Cloudflare),
# khai báo để nginx tự thay $remote_addr bằng IP client thật:
set_real_ip_from 10.0.0.0/16;      # dải IP của LB phía trước — TIN CẬY dải này
real_ip_header X-Forwarded-For;
real_ip_recursive on;
```

> **Cảnh báo bảo mật**: `X-Forwarded-For` chỉ là một header HTTP thông thường — **client hoàn toàn có thể tự bịa ra**. Nếu app tin XFF một cách vô điều kiện, kẻ tấn công vượt qua rate limit và IP blocklist chỉ bằng một dòng header.
>
> Nguyên tắc: chỉ tin XFF khi request **đến từ dải IP proxy bạn kiểm soát** (đó chính là việc `set_real_ip_from` làm), và luôn lấy giá trị **do proxy của bạn ghi vào**, không phải giá trị đầu chuỗi do client gửi lên.

> **Với L4 LB (TCP mode)** không có header HTTP nào để ghi vào. Giải pháp là **PROXY protocol**: LB chèn một dòng metadata trước dữ liệu TCP. Phải bật ở **cả hai phía** (`proxy_protocol` trong `listen` của nginx) — bật một bên thôi thì bên kia coi dòng metadata đó là rác và connection hỏng ngay.

## Rate limiting — chặn lạm dụng ngay tại LB

Chặn ở LB tốt hơn chặn trong app: request bị loại **trước khi** tốn tài nguyên của backend.

```nginx
# Khai báo "vùng đếm" — trong block http { }
# $binary_remote_addr: đếm theo IP client (dạng nhị phân cho gọn bộ nhớ)
# zone=api:10m       : vùng nhớ 10MB, đủ cho khoảng 160.000 IP
# rate=10r/s         : cho phép 10 request mỗi giây trên mỗi IP
limit_req_zone $binary_remote_addr zone=api:10m rate=10r/s;

server {
    location /api/ {
        limit_req zone=api burst=20 nodelay;
        limit_req_status 429;      # mặc định nginx trả 503, nhưng 429 mới đúng nghĩa
        proxy_pass http://backend;
    }
}
```

```
Ý nghĩa của burst và nodelay:
  Không có burst      → vượt 10r/s là loại ngay, rất khắc nghiệt với traffic tự nhiên
  burst=20            → cho phép dồn tối đa 20 request, xử lý dần theo nhịp 10r/s
                        (request phải XẾP HÀNG chờ → client thấy chậm)
  burst=20 nodelay    → cho 20 request vượt mức chạy NGAY, không bắt chờ,
                        rồi mới siết lại → đây là lựa chọn hợp lý nhất cho API
```

> **Nhớ đặt `set_real_ip_from` trước** (xem mục ngay trên). Nếu không, nginx đếm theo IP của LB phía trước — toàn bộ người dùng bị gom vào một "IP" duy nhất, và bạn vừa tự chặn hết khách của mình.

> Đi kèm 429 nên trả header `Retry-After: 30` để client biết đường chờ. Client tử tế sẽ tuân theo thay vì retry dồn dập làm mọi thứ tệ hơn.

## Health Check — Liveness vs Readiness

Đây là khái niệm quan trọng nhất của phần này, và là nền tảng trực tiếp cho Kubernetes.

```
READINESS — "tôi có sẵn sàng NHẬN traffic không?"
  Fail → LB rút khỏi pool, NGỪNG gửi request tới
       → process VẪN CHẠY, có cơ hội tự hồi phục
  Nên kiểm tra: kết nối được DB? cache? đã warm-up xong? đang draining?

LIVENESS  — "tôi còn SỐNG không, hay đã treo hẳn?"
  Fail → RESTART process (Kubernetes giết pod)
  Nên kiểm tra: DUY NHẤT việc process còn phản hồi được
                KHÔNG kiểm tra dependency bên ngoài
```

> **Vì sao tách hai cái là sống còn**: giả sử bạn để liveness kiểm tra cả kết nối database. Database chậm 30 giây → **toàn bộ pod** trượt liveness → Kubernetes giết sạch → khởi động lại → cùng lúc mở connection mới đè lên database đang yếu → chết sâu hơn → vòng lặp crash không thoát ra được.
>
> Nếu đó là **readiness**, hệ thống chỉ đơn giản ngừng nhận traffic, đợi database hồi phục, rồi tự quay lại. Một sự cố nhỏ thay vì một outage toàn phần.

```
Endpoint nên có:
  GET /health/live   → chỉ trả 200, không kiểm tra gì bên ngoài
  GET /health/ready  → kiểm tra DB, cache, trạng thái draining

Không nên:
- Chạy query nặng (health check gọi rất thường xuyên)
- Kiểm tra external service không quan trọng
- Dùng chung một endpoint cho cả hai mục đích
```

## Tình huống: Zero-downtime deploy

```bash
# Có 3 server: A, B, C. Deploy lần lượt từng server (rolling deploy).

# Bước 1: Remove server A khỏi load balancer
# upstream backend {
#     server 10.0.1.10:8080 down;   ← thêm "down"
#     server 10.0.1.11:8080;
#     server 10.0.1.12:8080;
# }
nginx -t && nginx -s reload     # LUÔN validate trước khi reload

# Bước 2: Chờ request đang xử lý trên A xong (connection draining)
ss -tn state established '( dport = :8080 )' | wc -l
# Đợi về 0 hoặc hết thời gian chờ tối đa (thường 30s)

# Bước 3: Deploy lên A
ssh A "systemctl stop myapp && deploy.sh && systemctl start myapp"

# Bước 4: Health check A — đợi READY, không chỉ đợi process chạy
until curl -sf http://10.0.1.10:8080/health/ready; do sleep 2; done

# Bước 5: Add A trở lại (bỏ "down", nginx -t && nginx -s reload)

# Bước 6: Chỉ khi A đã khoẻ mới lặp lại cho B, rồi C
```

> Để bước 2 thật sự không mất request, **app phải xử lý SIGTERM đúng cách**: nhận SIGTERM → lập tức trả readiness fail → xử lý nốt request đang chạy → mới thoát. App thoát ngay khi nhận SIGTERM sẽ làm rơi mọi request đang dở, và đây cũng chính là cách Kubernetes chấm dứt pod.

**Ba chiến lược deploy — tên gọi cần biết**:
```
Rolling      → thay từng phần như trên. Rẻ, nhưng có lúc chạy song song 2 version
               → API phải tương thích ngược
Blue-Green   → dựng full môi trường mới, gạt toàn bộ traffic sang một lần
               → rollback tức thì, nhưng tốn gấp đôi tài nguyên
Canary       → cho 5% traffic sang version mới, quan sát, rồi tăng dần
               → an toàn nhất, cần hệ thống đo lường tốt
```

---

## Lab 6 — Load Balancer và health check

**Mục tiêu**: dựng LB thật, rồi giết backend để xem `max_fails` hoạt động.

```bash
# Trên VM-B — chạy 2 backend giả, mỗi cái một port
mkdir -p /tmp/b1 /tmp/b2
echo "BACKEND-1" > /tmp/b1/index.html
echo "BACKEND-2" > /tmp/b2/index.html
(cd /tmp/b1 && python3 -m http.server 9001 --bind 0.0.0.0) &
(cd /tmp/b2 && python3 -m http.server 9002 --bind 0.0.0.0) &
```

```bash
# Trên VM-A — nginx làm load balancer
sudo tee /etc/nginx/sites-available/lab > /dev/null <<'EOF'
upstream lab_backend {
    server 10.0.2.20:9001 max_fails=2 fail_timeout=10s;
    server 10.0.2.20:9002 max_fails=2 fail_timeout=10s;
    keepalive 16;
}
server {
    listen 8000;
    location / {
        proxy_pass http://lab_backend;
        proxy_http_version 1.1;
        proxy_set_header Connection "";
        proxy_set_header Host $host;
        proxy_next_upstream error timeout http_502 http_503;
    }
}
EOF
sudo ln -sf /etc/nginx/sites-available/lab /etc/nginx/sites-enabled/lab
sudo nginx -t && sudo systemctl reload nginx     # LUÔN nginx -t trước

# Gọi 6 lần, xem phân tải
for i in $(seq 6); do curl -s http://localhost:8000/; done
# BACKEND-1 / BACKEND-2 / BACKEND-1 / ... ← round robin
```

Giờ giết một backend:

```bash
# Trên VM-B — tắt backend 1
kill %1        # hoặc: pkill -f "http.server 9001"
```
```bash
# Trên VM-A — gọi lại
for i in $(seq 6); do curl -s http://localhost:8000/; done
# Vài request đầu có thể chậm/lỗi, sau đó chỉ còn BACKEND-2
```

**Quan sát được gì**: nginx **tự phát hiện** backend chết sau `max_fails` lần lỗi và ngừng gửi request tới đó trong `fail_timeout`. Bật backend 1 lên lại, đợi qua 10 giây → traffic tự quay về. Đây chính là cơ chế phía sau zero-downtime deploy ở phần trên, và cũng là ý tưởng của readinessProbe trong Kubernetes.

**Tự phá**: xoá dòng `proxy_set_header Connection "";` rồi reload, chạy `ss -tn state time-wait | wc -l` trên VM-A trong lúc bắn nhiều request — số TIME_WAIT tăng vọt. Thêm lại → gần như bằng 0. Đây là bài học ở [Bài 04](./04-tcp-khi-scale.md) hiện ra bằng con số.

---

## Checklist bài 12

- [ ] Cấu hình nginx upstream có keepalive đầy đủ 3 dòng
- [ ] Biết vì sao ba dòng đó lại làm chết WebSocket, và cách tách location riêng
- [ ] Biết nginx OSS chỉ có passive health check, và hệ quả là vài user vẫn ăn 502 trước khi backend bị mark down
- [ ] Giải thích được vì sao `proxy_next_upstream ... non_idempotent` có thể tạo đơn hàng hai lần
- [ ] Lấy được IP client thật qua XFF và giải thích vì sao không được tin nó vô điều kiện
- [ ] Cấu hình `limit_req` với `burst`/`nodelay`, hiểu vì sao phải có `set_real_ip_from` trước
- [ ] Phân biệt rõ liveness vs readiness và hậu quả khi nhầm lẫn
- [ ] Thực hiện được zero-downtime deploy
- [ ] **Lab 6**: dựng nginx LB, giết backend, xem `max_fails` tự loại nó ra

---

⬅️ [Bài 11 — TLS/SSL — bảo mật kết nối](./11-tls-ssl.md) · [📚 Mục lục](./README.md) · [Bài 13 — Container và Kubernetes — bước chuyển sang DevOps](./13-container-va-kubernetes.md) ➡️
