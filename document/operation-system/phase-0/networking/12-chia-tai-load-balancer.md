# Bài 12 — Chia tải: load balancer

> **Bộ tài liệu**: [Networking document](./README.md) · **Thời lượng**: ~2 tiếng (đọc 70 + lab 50)
> **Bài trước**: [Bài 11 — Cổng vào hạ tầng: bastion host](./11-cong-vao-ha-tang-bastion.md) · **Bài tiếp**: [Bài 13 — Mạng trên cloud](./13-mang-tren-cloud.md)
>
> **Lab**: 💻 chạy trọn trên máy bạn — nginx và 2 backend giả trên cùng một máy.

---

## Câu hỏi mở đầu

Bạn dựng nginx làm load balancer cho 3 backend. Một backend chết. Bạn yên tâm vì *"nginx có health check mà"*.

**Vài phút sau vẫn có user báo lỗi 502 rải rác. Vì sao?**

Câu hỏi thứ hai: bạn cấu hình rate limit `10 request/giây mỗi IP` để chặn lạm dụng. Bật lên xong, **toàn bộ người dùng bị chặn cùng lúc**.

**Rate limit theo IP mà tại sao lại chặn hết tất cả?**

---

## Chỗ này nằm đâu trong hệ thống bưu chính

> Load balancer là **nhân viên phân thư đều cho 5 phòng ban**. Bên ngoài chỉ thấy một địa chỉ; bên trong có bao nhiêu phòng thì khách không cần biết.
>
> Bài này gom lại gần như mọi thứ đã học: TIME_WAIT (Bài 14), status code 5xx (Bài 15), TLS ([Bài 08](./08-niem-phong-tls-https.md)), stateless và cookie ([Bài 07](./07-ngon-ngu-http.md)).

---

## Học xong bài này bạn sẽ

- Cấu hình nginx làm LB đúng cách, kể cả **ba dòng keepalive hay bị quên**
- Biết giới hạn thật của health check trong nginx bản miễn phí
- Lấy lại IP thật của client mà không bị giả mạo
- Phân biệt **liveness** và **readiness** — nền tảng trực tiếp cho Kubernetes

---

## 1. Forward proxy vs Reverse proxy — đừng nhầm

Đây là chỗ người mới hay lẫn lộn nhất.

| | Forward Proxy | Reverse Proxy |
|---|---|---|
| Sơ đồ | `Bạn → [Proxy] → Internet` | `Internet → [Proxy] → Server thật` |
| Che ai | **Che client** | **Che server** |
| Server/client thấy gì | Server chỉ thấy IP proxy | Client chỉ thấy proxy |
| Dùng cho | VPN, công ty kiểm soát nhân viên | nginx, load balancing, TLS termination, CDN |

**Mẹo nhớ**: Forward = **che client**. Reverse = **che server**. Load balancer luôn là **reverse** proxy.

---

## 2. L4 vs L7 — load balancer đọc tới tầng nào

Nhớ lại mô hình tầng ở [Bài 00](./00-cau-hoi-mo-dau-va-ban-do.md#bốn-tầng-cần-thuộc) — gốc rễ khác biệt nằm ở chỗ **LB bóc gói tới đâu**:

```
L4 LB (tầng 4) — chỉ nhìn IP và PORT, KHÔNG mở gói tin ra đọc
  → Nhanh, nhẹ, chuyển tiếp được mọi giao thức (kể cả không phải HTTP)
  → KHÔNG biết URL là gì, KHÔNG chèn được header
  → Ví dụ: AWS NLB, HAProxy chế độ tcp, nginx stream

L7 LB (tầng 7) — mở gói ra ĐỌC nội dung HTTP
  → Định tuyến theo path: /api → backend A, /images → backend B
  → Chèn được header (X-Forwarded-For), kết thúc TLS, nén, cache
  → Tốn CPU hơn, chỉ hiểu HTTP
  → Ví dụ: AWS ALB, nginx, Traefik, Kubernetes Ingress
```

> **Hệ quả trực tiếp bạn sẽ gặp ở mục 5**: **L4 LB không ghi được `X-Forwarded-For`** vì nó không hề đọc HTTP. Muốn biết IP client thật phía sau L4 LB thì phải dùng PROXY protocol.

---

## 3. Nginx làm load balancer

**Bước 1** — Cấu hình upstream:
```nginx
# /etc/nginx/sites-available/myapp

upstream backend {
    # Round robin (mặc định): lần lượt 1-2-3-1-2-3
    # max_fails=3     : 3 lần fail liên tiếp → mark down
    # fail_timeout=30s: giữ mark down 30 giây, rồi thử lại
    server 10.0.1.10:8080 max_fails=3 fail_timeout=30s;
    server 10.0.1.11:8080 max_fails=3 fail_timeout=30s;
    server 10.0.1.12:8080 max_fails=3 fail_timeout=30s;

    # Giữ connection tới backend để tái dùng (xem Bài 14 — TIME_WAIT)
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

        # Timeouts — nhớ nguyên tắc xếp tầng ở Bài 15
        proxy_connect_timeout 5s;
        proxy_read_timeout 25s;
    }
}
```

> **Ba dòng dễ quên nhất, và hậu quả**:
> Thiếu `keepalive 32;`, hoặc thiếu `proxy_http_version 1.1;`, hoặc thiếu `proxy_set_header Connection "";` — thì nginx mở **connection mới cho từng request** tới backend. Đây chính xác là kịch bản TIME_WAIT ở Bài 14, chỉ khác là nạn nhân bây giờ là server nginx của bạn. Cả ba phải có mặt cùng nhau.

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

**Bước 2** — Chọn thuật toán phân phối (chọn **một**):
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

---

## 4. Passive vs Active health check — giới hạn của nginx bản miễn phí

Đây là câu trả lời cho **câu hỏi mở đầu thứ nhất**, và là điều rất ít tài liệu nói thẳng.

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

> **⚠️ CẢNH BÁO — đây là chỗ retry biến thành sự cố dữ liệu.** Từ nginx 1.9.13, mặc định nginx **không** retry request non-idempotent (POST, LOCK, PATCH) — đó là hành vi đúng, và đừng phá nó:
> ```nginx
> proxy_next_upstream error timeout;                  # ✓ mặc định, an toàn
> proxy_next_upstream error timeout non_idempotent;   # ✗ BẬT retry cho cả POST
> ```
> Từ khoá `non_idempotent` **bật thêm** hành vi nguy hiểm: backend nhận POST, tạo đơn hàng trong DB, rồi chết trước khi kịp trả response → nginx coi đó là `error` → gửi lại nguyên request sang backend khác → **đơn hàng được tạo hai lần**. Thấy từ khoá này trong config của ai đó thì phải hỏi lại vì sao.
>
> **Nhưng mặc định an toàn không có nghĩa là bạn được yên tâm.** nginx phân loại idempotent theo **HTTP method**, không biết app bạn làm gì bên trong. Một `GET /api/report?trigger=true` hay `DELETE` có side effect vẫn bị retry vô tư. Nguyên tắc: **method nào nginx dám retry thì app phải thật sự idempotent với method đó** — nhớ lại bảng method ở [Bài 07](./07-ngon-ngu-http.md).

> **Kết luận thực dụng**: nếu hệ thống cần phát hiện backend chết trong vài giây chứ không phải vài request, đừng cố ép nginx OSS làm việc đó. Dùng ALB/NLB, HAProxy, hoặc lên thẳng Kubernetes — nơi `readinessProbe` (mục 7) chính là active health check được làm sẵn.

---

## 5. X-Forwarded-For — lấy lại IP thật của client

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

> **⚠️ Cảnh báo bảo mật**: `X-Forwarded-For` chỉ là một header HTTP thông thường — **client hoàn toàn có thể tự bịa ra**. Nếu app tin XFF một cách vô điều kiện, kẻ tấn công vượt qua rate limit và IP blocklist chỉ bằng một dòng header.
>
> Nguyên tắc: chỉ tin XFF khi request **đến từ dải IP proxy bạn kiểm soát** (đó chính là việc `set_real_ip_from` làm), và luôn lấy giá trị **do proxy của bạn ghi vào**, không phải giá trị đầu chuỗi do client gửi lên.

> **Với L4 LB (TCP mode)** không có header HTTP nào để ghi vào — đúng như mục 2 đã nói. Giải pháp là **PROXY protocol**: LB chèn một dòng metadata trước dữ liệu TCP. Phải bật ở **cả hai phía** (`proxy_protocol` trong `listen` của nginx) — bật một bên thôi thì bên kia coi dòng metadata đó là rác và connection hỏng ngay.

---

## 6. Rate limiting — chặn lạm dụng ngay tại LB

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

> **💡 Đây là câu trả lời cho câu hỏi mở đầu thứ hai.** Phải đặt `set_real_ip_from` **trước** (mục 5). Nếu không, nginx đếm theo IP của LB phía trước — **toàn bộ người dùng bị gom vào một "IP" duy nhất**, vượt ngưỡng ngay lập tức, và bạn vừa tự chặn hết khách của mình.

> Đi kèm 429 nên trả header `Retry-After: 30` để client biết đường chờ. Client tử tế sẽ tuân theo thay vì retry dồn dập làm mọi thứ tệ hơn.

---

## 7. Health Check — Liveness vs Readiness

Đây là khái niệm quan trọng nhất của bài, và là nền tảng trực tiếp cho Kubernetes.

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

---

## 8. Zero-downtime deploy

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

## 🔬 LAB — Dựng load balancer rồi giết backend

💻 *Chạy trọn trên máy bạn: nginx + 2 backend giả trên cùng một máy.*

### Bước 1 — Dựng 2 backend giả

```bash
mkdir -p /tmp/be1 /tmp/be2
echo "TOI LA BACKEND SO 1" > /tmp/be1/index.html
echo "TOI LA BACKEND SO 2" > /tmp/be2/index.html
(cd /tmp/be1 && nohup python3 -m http.server 8001 --bind 127.0.0.1 >/dev/null 2>&1 &)
(cd /tmp/be2 && nohup python3 -m http.server 8002 --bind 127.0.0.1 >/dev/null 2>&1 &)

sleep 1
curl -s localhost:8001; curl -s localhost:8002
```

### Bước 2 — Cấu hình nginx làm LB

```bash
sudo apt install -y nginx
sudo tee /etc/nginx/sites-available/lab > /dev/null <<'EOF'
upstream lab_backend {
    server 127.0.0.1:8001 max_fails=2 fail_timeout=10s;
    server 127.0.0.1:8002 max_fails=2 fail_timeout=10s;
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
```

### Bước 3 — Thấy round robin hoạt động

```bash
for i in $(seq 6); do curl -s http://localhost:8000/; done
```

```
TOI LA BACKEND SO 1
TOI LA BACKEND SO 2
TOI LA BACKEND SO 1
...
```

**💡 Bạn vừa tự dựng một load balancer.** Cùng một địa chỉ, request được chia đều. Client không hề biết có 2 server phía sau.

### Bước 4 — Giết một backend và quan sát

```bash
kill $(lsof -ti :8001)

for i in $(seq 8); do curl -s http://localhost:8000/; done
```

**💡 Quan sát kỹ**: vài request đầu có thể chậm hoặc lỗi, sau đó chỉ còn `BACKEND SO 2`. nginx **không biết trước** backend 1 đã chết — nó phải ném request thật vào rồi bị lỗi đủ `max_fails=2` lần mới mark down.

Đây chính xác là câu trả lời cho câu hỏi mở đầu: **đó là passive health check**, và những user xui xẻo trong 2 request đầu đã ăn lỗi thật.

Bật lại backend 1, đợi qua `fail_timeout=10s` → traffic tự quay về:

```bash
(cd /tmp/be1 && nohup python3 -m http.server 8001 --bind 127.0.0.1 >/dev/null 2>&1 &)
sleep 12
for i in $(seq 6); do curl -s http://localhost:8000/; done
```

### Bước 5 — Tự phá: bỏ ba dòng keepalive

```bash
# Đếm TIME_WAIT trước
ss -tn state time-wait | wc -l

# Bỏ dòng Connection "" đi
sudo sed -i 's/proxy_set_header Connection "";//' /etc/nginx/sites-available/lab
sudo nginx -t && sudo systemctl reload nginx

# Bắn nhiều request
for i in $(seq 200); do curl -s -o /dev/null http://localhost:8000/; done
ss -tn state time-wait | wc -l
```

**💡 Số TIME_WAIT tăng vọt.** Thêm lại dòng đó → gần như bằng 0. Đây là bài học của Bài 14 hiện ra bằng con số cụ thể, ngay trên máy bạn.

**Dọn dẹp**:
```bash
kill $(lsof -ti :8001) $(lsof -ti :8002) 2>/dev/null
sudo rm -f /etc/nginx/sites-enabled/lab /etc/nginx/sites-available/lab
sudo nginx -t && sudo systemctl reload nginx
rm -rf /tmp/be1 /tmp/be2
```

---

## Sai lầm kinh điển

> **1. Bật rate limit mà chưa cấu hình `set_real_ip_from`.**
> Nginx đếm theo IP của LB phía trước → mọi user chung một "IP" → chặn sạch. Luôn kiểm tra `$remote_addr` trong log **trước** khi bật `limit_req`.

> **2. Dùng chung một endpoint cho liveness và readiness.**
> Nếu endpoint đó kiểm tra database, thì DB chậm 30 giây sẽ khiến Kubernetes **giết toàn bộ pod** cùng lúc — biến một sự cố nhỏ thành outage toàn phần. Tách hai endpoint là việc 10 phút, cứu bạn khỏi một đêm không ngủ.

> **3. Thêm ba dòng keepalive cho mọi `location`, kể cả WebSocket.**
> `proxy_set_header Connection "";` xoá trắng header mà WebSocket cần để nâng cấp giao thức. Triệu chứng: WS bắt tay xong rớt ngay, hoặc vài phút lại đứt. Phải tách `location /ws` riêng.

---

## Tự kiểm tra

> Tự trả lời **trước** khi mở đáp án. Cuối mỗi đáp án có ghi mục để bạn quay lại đọc nếu chưa chắc.

**1.** Forward proxy và reverse proxy khác nhau ở đâu? Mẹo nhớ là gì?

<details>
<summary>Đáp án</summary>

| | Forward Proxy | Reverse Proxy |
|---|---|---|
| Sơ đồ | `Bạn → [Proxy] → Internet` | `Internet → [Proxy] → Server thật` |
| Che ai | **Che client** | **Che server** |
| Ai không biết gì | Server không thấy bạn | Client không biết có bao nhiêu server |
| Dùng cho | VPN, công ty kiểm soát nhân viên | nginx, LB, TLS termination, CDN |

**Mẹo nhớ**: Forward = **che client**. Reverse = **che server**.

Load balancer **luôn** là reverse proxy. *(Mục 1)*
</details>

**2.** L4 LB và L7 LB khác nhau ở đâu? Kể hai việc L7 làm được mà L4 không.

<details>
<summary>Đáp án</summary>

Gốc rễ khác biệt: **LB bóc gói tới tầng nào**.

```
L4 (tầng 4) — chỉ nhìn IP và PORT, KHÔNG mở gói ra đọc
  → Nhanh, nhẹ, chuyển tiếp được MỌI giao thức
  → Ví dụ: AWS NLB, HAProxy tcp mode, nginx stream

L7 (tầng 7) — mở gói ra ĐỌC nội dung HTTP
  → Ví dụ: AWS ALB, nginx, Traefik, Kubernetes Ingress
```

**Hai việc L7 làm được mà L4 không**:
1. **Định tuyến theo path** — `/api` sang backend A, `/images` sang backend B.
2. **Chèn header** — ví dụ `X-Forwarded-For`.

Đánh đổi: L7 tốn CPU hơn hẳn và chỉ hiểu đúng giao thức nó biết. *(Mục 2)*
</details>

**3.** Vì sao L4 LB **không thể** ghi `X-Forwarded-For`? Giải pháp thay thế là gì?

<details>
<summary>Đáp án</summary>

Vì `X-Forwarded-For` là một **header HTTP**, mà L4 LB **không hề đọc HTTP** — nó chỉ thấy IP và port.

Giải pháp: **PROXY protocol** — LB chèn một dòng metadata **trước** dữ liệu TCP, ghi IP client thật vào đó.

⚠️ Phải bật ở **cả hai phía** (`proxy_protocol` trong `listen` của nginx). Bật một bên thôi thì bên kia coi dòng metadata đó là **rác** và connection hỏng ngay. *(Mục 2, 5)*
</details>

**4.** Kể **ba dòng** bắt buộc phải có cùng nhau để keepalive tới backend hoạt động. Thiếu một dòng thì hậu quả gì?

<details>
<summary>Đáp án</summary>

```nginx
upstream backend {
    keepalive 32;                        # ← 1
}
location / {
    proxy_http_version 1.1;              # ← 2
    proxy_set_header Connection "";      # ← 3
}
```

Thiếu **bất kỳ** dòng nào thì nginx mở **connection mới cho từng request** tới backend.

Hậu quả: đúng kịch bản TIME_WAIT ở Bài 14, chỉ khác là **nạn nhân bây giờ là chính server nginx của bạn** — nó tích luỹ hàng vạn socket TIME_WAIT rồi hết ephemeral port.

Cả ba phải có mặt cùng nhau. *(Mục 3)*
</details>

**5.** Chính ba dòng đó lại **làm chết WebSocket**. Vì sao, và sửa thế nào?

<details>
<summary>Đáp án</summary>

WebSocket cần giữ nguyên header `Upgrade` và cần `Connection: upgrade` — trong khi cấu hình keep-alive lại **xoá trắng** `Connection`. Hai nhu cầu **xung đột trực tiếp**.

Sửa bằng cách tách `location` riêng:
```nginx
location /ws {
    proxy_pass http://backend;
    proxy_http_version 1.1;
    proxy_set_header Upgrade    $http_upgrade;
    proxy_set_header Connection "upgrade";   # KHÔNG phải "" như location thường
    proxy_read_timeout 3600s;   # WS im lặng hàng giờ là bình thường
}
```

**Triệu chứng khi làm sai**: WebSocket bắt tay xong rớt ngay, hoặc chạy được vài phút rồi đứt **đều đặn** (đúng bằng `proxy_read_timeout`). *(Mục 3)*
</details>

**6.** So sánh `round robin` · `least_conn` · `ip_hash`. Vì sao `ip_hash` chỉ là giải pháp tình thế?

<details>
<summary>Đáp án</summary>

- **Round robin** (mặc định): lần lượt 1-2-3-1-2-3.
- **`least_conn`**: gửi cho server đang ít việc nhất — tốt hơn khi thời gian xử lý mỗi request **chênh lệch nhiều**.
- **`ip_hash`**: cùng client IP luôn vào cùng server (sticky session).

**`ip_hash` chỉ là tình thế** vì hai lý do:
1. Sau NAT thì **hàng nghìn user chung một IP** → tải phân bổ lệch nặng.
2. Thêm/bớt server làm **xáo trộn toàn bộ ánh xạ** → user bị đá sang máy khác hàng loạt.

Hướng đúng: làm app **stateless**, đẩy session ra Redis — điều kiện bắt buộc trước khi lên Kubernetes. *(Mục 3)*
</details>

**7.** Phân biệt **active** và **passive** health check. nginx bản miễn phí có loại nào?

<details>
<summary>Đáp án</summary>

```
ACTIVE  — LB tự gọi /health mỗi N giây, backend chết là biết NGAY,
          chưa từng ném request thật nào vào đó
          → CHỈ CÓ trên NGINX Plus (trả tiền)
          → AWS ALB / GCP LB / HAProxy đều có sẵn, MIỄN PHÍ

PASSIVE — LB chỉ biết backend chết SAU KHI đã ném request thật vào
          và bị lỗi đủ max_fails lần
          → đây là TẤT CẢ những gì nginx OSS có
```

**nginx OSS chỉ có passive** — `max_fails` + `fail_timeout`. Đây là điều rất ít tài liệu nói thẳng. *(Mục 4)*
</details>

**8.** Backend chết lúc 10:00:00, `max_fails=3 fail_timeout=30s`. Bao nhiêu user ăn lỗi, và lỗi kéo dài bao lâu?

<details>
<summary>Đáp án</summary>

**Ít nhất 3 user ăn lỗi ngay** (để nginx đếm đủ `max_fails`), rồi **thêm khoảng 1 user mỗi 30 giây** cho tới khi backend sống lại.

```
→ Backend chết lúc 10:00:00
→ Request 1, 2, 3 của user THẬT bị lỗi     ← 3 user đã ăn 502
→ Đến request thứ 3 nginx mới mark down
→ Hết 30s fail_timeout, nginx lại ném một request thật vào để thử
   → vẫn chết → thêm một user ăn 502, cứ 30 giây một lần
```

Muốn phát hiện trong vài giây thì cần active health check: ALB, HAProxy, hoặc `readinessProbe` của Kubernetes. *(Mục 4)*
</details>

**9.** `proxy_next_upstream` làm gì? Vì sao từ khoá `non_idempotent` nguy hiểm?

<details>
<summary>Đáp án</summary>

Nó bảo nginx **thử lại sang backend khác** thay vì trả lỗi thẳng về client — che bớt vết thương của passive health check.

```nginx
proxy_next_upstream error timeout;                  # ✓ mặc định, an toàn
proxy_next_upstream error timeout non_idempotent;   # ✗ BẬT retry cho cả POST
```

Từ nginx 1.9.13, mặc định nginx **không** retry request non-idempotent (POST, LOCK, PATCH).

`non_idempotent` **bật thêm** hành vi nguy hiểm: backend nhận POST, tạo đơn hàng trong DB, rồi chết trước khi kịp trả response → nginx coi là `error` → gửi lại nguyên request sang backend khác → **đơn hàng được tạo hai lần**. *(Mục 4)*
</details>

**10.** Mặc định của nginx đã an toàn, vì sao vẫn chưa được yên tâm?

<details>
<summary>Đáp án</summary>

Vì nginx phân loại idempotent theo **HTTP method**, **không biết app bạn làm gì bên trong**.

Một `GET /api/report?trigger=true` hay một `DELETE` có side effect **vẫn bị retry vô tư** — vì theo chuẩn thì GET và DELETE là idempotent.

Nguyên tắc: **method nào nginx dám retry thì app phải thật sự idempotent với method đó.** Nhớ lại bảng method ở [Bài 07](./07-ngon-ngu-http.md).

Và cẩn thận với `http_502 http_503` trên production: nếu chính app trả 503 có chủ đích (maintenance, rate limit), nginx sẽ đi hỏi backend khác thay vì tôn trọng câu trả lời đó. *(Mục 4)*
</details>

**11.** Có LB ở giữa, app nhìn thấy IP nào? Những thứ gì sai theo?

<details>
<summary>Đáp án</summary>

App thấy **IP của LB**, không phải của client:

```
Client (203.0.113.50) → Nginx (10.0.0.5) → App
App thấy $remote_addr = 10.0.0.5     ← IP của nginx, vô dụng
```

Mọi thứ dựa trên IP đều sai theo: **log truy vết**, **rate limit**, **chặn theo địa lý**, **audit**.

IP thật nằm trong header `X-Forwarded-For` do nginx thêm vào. *(Mục 5)*
</details>

**12.** Vì sao **không** được tin `X-Forwarded-For` vô điều kiện? Nguyên tắc đúng là gì?

<details>
<summary>Đáp án</summary>

Vì nó chỉ là **một header HTTP thông thường** — client tự đặt được bằng một dòng:
```bash
curl -H "X-Forwarded-For: 1.2.3.4" https://api.example.com
```

Nếu app tin vô điều kiện, kẻ tấn công **vượt qua rate limit và IP blocklist** dễ dàng, đồng thời làm bẩn toàn bộ log audit.

**Nguyên tắc**: chỉ tin XFF khi request **đến từ dải IP proxy bạn kiểm soát** — đó chính là việc `set_real_ip_from` làm — và luôn lấy giá trị **do proxy của bạn ghi vào**, không phải giá trị đầu chuỗi do client gửi lên.

```nginx
set_real_ip_from 10.0.0.0/16;      # TIN CẬY dải này
real_ip_header X-Forwarded-For;
real_ip_recursive on;
``` *(Mục 5)*
</details>

**13.** Bạn bật rate limit `10r/s mỗi IP`, và **toàn bộ** người dùng bị chặn cùng lúc. Vì sao?

<details>
<summary>Đáp án</summary>

Vì bạn **chưa cấu hình `set_real_ip_from`**.

Nginx đếm theo `$binary_remote_addr` — mà nếu có LB đứng trước, giá trị đó là **IP của LB**, giống nhau cho mọi người. Toàn bộ người dùng bị gom vào **một "IP" duy nhất**, vượt ngưỡng 10r/s ngay lập tức.

Luôn kiểm tra `$remote_addr` trong log **trước** khi bật `limit_req`. *(Mục 5, 6)*
</details>

**14.** Giải thích `burst=20` và `nodelay`. Vì sao `burst + nodelay` là lựa chọn hợp lý nhất cho API?

<details>
<summary>Đáp án</summary>

```
Không có burst      → vượt 10r/s là loại ngay — rất khắc nghiệt với traffic tự nhiên
burst=20            → cho dồn tối đa 20 request, xử lý dần theo nhịp 10r/s
                      (request phải XẾP HÀNG chờ → client thấy CHẬM)
burst=20 nodelay    → cho 20 request vượt mức chạy NGAY, không bắt chờ,
                      rồi mới siết lại
```

**`burst + nodelay` hợp lý nhất cho API** vì traffic thật luôn có nhịp không đều — người dùng bấm một cái là trình duyệt bắn ra 5-10 request. Bắt họ xếp hàng thì trải nghiệm tệ; loại thẳng thì càng tệ.

Thêm `limit_req_status 429;` — mặc định nginx trả 503, nhưng **429 mới đúng nghĩa**. Và trả kèm `Retry-After: 30` để client tử tế biết đường chờ. *(Mục 6)*
</details>

**15.** Phân biệt **liveness** và **readiness**. Fail mỗi cái thì hệ thống làm gì?

<details>
<summary>Đáp án</summary>

```
READINESS — "tôi có sẵn sàng NHẬN traffic không?"
  Fail → LB rút khỏi pool, NGỪNG gửi request tới
       → process VẪN CHẠY, có cơ hội tự hồi phục
  Kiểm tra: kết nối được DB? cache? warm-up xong? đang draining?

LIVENESS  — "tôi còn SỐNG không, hay đã treo hẳn?"
  Fail → RESTART process (Kubernetes giết pod)
  Kiểm tra: DUY NHẤT việc process còn phản hồi được
            KHÔNG kiểm tra dependency bên ngoài
```

Câu chốt: **liveness chỉ hỏi "tôi còn thở không", readiness mới hỏi "tôi làm việc được không".** *(Mục 7)*
</details>

**16.** Vì sao liveness probe **không** nên kiểm tra kết nối database?

<details>
<summary>Đáp án</summary>

Vì liveness fail dẫn tới **restart process**, mà restart **không sửa được database**.

Kịch bản thảm hoạ: database chậm 30 giây → **tất cả** pod cùng trượt liveness → Kubernetes giết sạch → khởi động lại đồng loạt → cùng lúc mở connection mới đè lên database vốn đã yếu → database chết sâu hơn → **vòng lặp crash không thoát ra**.

Nếu đó là **readiness**: pod chỉ bị rút khỏi pool, **vẫn sống**, đợi database hồi phục rồi tự quay lại. Một sự cố nhỏ thay vì một outage toàn phần. *(Mục 7)*
</details>

**17.** Kể ba thứ **không nên** làm trong health check endpoint.

<details>
<summary>Đáp án</summary>

```
- Chạy query nặng (health check gọi RẤT thường xuyên — mỗi vài giây)
- Kiểm tra external service không quan trọng
  (dịch vụ phụ chết thì cả app bị coi là chết theo)
- Dùng CHUNG một endpoint cho cả liveness và readiness
```

Nên có hai endpoint riêng:
```
GET /health/live   → chỉ trả 200, không kiểm tra gì bên ngoài
GET /health/ready  → kiểm tra DB, cache, trạng thái draining
``` *(Mục 7)*
</details>

**18.** Viết các bước zero-downtime deploy cho 3 server. Điều kiện gì ở phía app để bước "draining" thật sự không mất request?

<details>
<summary>Đáp án</summary>

```
1. Thêm "down" cho server A trong upstream → nginx -t && nginx -s reload
2. Chờ request đang xử lý trên A xong (connection draining)
   ss -tn state established '( dport = :8080 )' | wc -l    → đợi về 0
3. Deploy lên A
4. until curl -sf http://A:8080/health/ready; do sleep 2; done   ← đợi READY
5. Bỏ "down", reload lại
6. CHỈ KHI A đã khoẻ mới lặp lại cho B, rồi C
```

**Điều kiện phía app**: phải **xử lý SIGTERM đúng cách** — nhận SIGTERM → lập tức trả readiness fail → xử lý nốt request đang chạy → mới thoát.

App thoát ngay khi nhận SIGTERM sẽ làm **rơi mọi request đang dở**. Và đây cũng chính là cách Kubernetes chấm dứt pod. *(Mục 8)*
</details>

**19.** So sánh Rolling · Blue-Green · Canary về chi phí và mức an toàn.

<details>
<summary>Đáp án</summary>

| Chiến lược | Cách làm | Chi phí | Rủi ro |
|---|---|---|---|
| **Rolling** | Thay từng phần | Rẻ | Có lúc chạy **song song 2 version** → API phải tương thích ngược |
| **Blue-Green** | Dựng full môi trường mới, gạt toàn bộ traffic một lần | **Gấp đôi tài nguyên** | Thấp — rollback tức thì |
| **Canary** | 5% traffic sang version mới, quan sát, tăng dần | Trung bình | **An toàn nhất**, nhưng cần hệ thống đo lường tốt |

Điểm hay bị bỏ qua ở Rolling: **API phải tương thích ngược**, vì trong lúc deploy có hai version cùng phục vụ. *(Mục 8)*
</details>

## Checklist bài 12

- [ ] Phân biệt forward proxy và reverse proxy
- [ ] Phân biệt L4 LB vs L7 LB, và vì sao L4 LB không ghi được `X-Forwarded-For`
- [ ] Cấu hình nginx upstream có keepalive đầy đủ 3 dòng
- [ ] Biết vì sao ba dòng đó lại làm chết WebSocket, và cách tách location riêng
- [ ] Biết nginx OSS chỉ có passive health check, và hệ quả là vài user vẫn ăn 502
- [ ] Giải thích được vì sao `proxy_next_upstream ... non_idempotent` có thể tạo đơn hàng hai lần
- [ ] Lấy được IP client thật qua XFF và giải thích vì sao không được tin nó vô điều kiện
- [ ] Cấu hình `limit_req` với `burst`/`nodelay`, hiểu vì sao phải có `set_real_ip_from` trước
- [ ] Phân biệt rõ liveness vs readiness và hậu quả khi nhầm lẫn
- [ ] Thực hiện được zero-downtime deploy
- [ ] **Lab**: dựng nginx LB, giết backend, xem `max_fails` tự loại nó ra
- [ ] **Lab**: chứng minh thiếu dòng keepalive làm TIME_WAIT tăng vọt

---

⬅️ [Bài 11 — Cổng vào hạ tầng: bastion host](./11-cong-vao-ha-tang-bastion.md) · [📚 Mục lục](./README.md) · [Bài 13 — Mạng trên cloud](./13-mang-tren-cloud.md) ➡️
