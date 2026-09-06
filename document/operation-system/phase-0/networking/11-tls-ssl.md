# Bài 11 — TLS/SSL — bảo mật kết nối

> **Bộ tài liệu**: Phase 0 → [Networking](./README.md) · **Thời lượng**: ~90 phút (đọc 45 + lab 45)
> **Bài trước**: [Bài 10](./10-http-van-hanh-va-debug.md) · **Bài tiếp**: [Bài 12](./12-load-balancer.md)

Cert hết hạn gần như luôn là **lỗi quy trình, không phải lỗi kỹ thuật**. Bài này dạy cả hai mặt: cách debug khi đã hỏng, và cách bố trí để nó không hỏng.

## Học xong bài này bạn sẽ

- Debug được 3 lỗi certificate kinh điển: hết hạn, sai hostname, thiếu chain
- Biết vì sao `openssl s_client` luôn phải kèm `-servername`
- Setup Let's Encrypt và đặt alert đúng chỗ để không bao giờ outage vì cert

---

**Vấn đề bạn sẽ gặp**: HTTPS bị lỗi "certificate expired", "SSL handshake failed", "certificate is not trusted". Cần hiểu để debug và không bị outage vì cert hết hạn.

> **Hình dung**: TLS giống **nói chuyện qua ống truyền âm thanh được mã hoá**. Trước hết cần xác minh đang nói đúng người — Certificate là CMND do cơ quan có thẩm quyền (CA) cấp. Sau khi verify, 2 bên thoả thuận "mật mã" mà không cần truyền qua mạng (chỉ truyền đủ thông tin để cả 2 tự tính ra mật mã giống nhau).

## TLS Handshake — Diễn ra gì trong 100ms đầu

```
1. Client Hello:
   "Tôi support TLS 1.3, cipher: AES-256-GCM"
   + SNI: "tôi muốn nói chuyện với api.example.com"
   + Key share (TLS 1.3 gửi luôn từ bước này để tiết kiệm 1 vòng)

2. Server Hello + Certificate:
   "Dùng TLS 1.3 + AES-256-GCM.
    Đây là certificate của tôi (ký bởi Let's Encrypt)"

3. Client kiểm tra certificate:
   - Còn hạn không? (notBefore < now < notAfter)
   - Hostname khớp không? (CN hoặc SAN)
   - Chain hợp lệ không? (ký bởi CA tin tưởng)

4. Cả hai tính ra shared secret (ECDHE) mà không cần truyền qua mạng

5. Finished: xác nhận, bắt đầu encrypt data

TLS 1.3 hoàn tất trong 1 vòng (1-RTT); TLS 1.2 cần 2 vòng.
Đây là lý do nên bật TLS 1.3 — nhanh hơn thấy rõ, không chỉ an toàn hơn.
```

## SNI — vì sao luôn phải có `-servername`

Một server có thể phục vụ hàng trăm domain trên **cùng một IP**. Nhưng certificate phải được chọn **trước khi** dữ liệu HTTP được giải mã — lúc đó server chưa đọc được header `Host`. SNI giải quyết: client khai báo hostname ngay trong Client Hello, ở dạng chưa mã hoá.

```bash
# THIẾU -servername → server không biết bạn hỏi domain nào
# → trả về certificate MẶC ĐỊNH (thường của domain khác)
# → bạn chẩn đoán sai hoàn toàn: "cert sai domain!" trong khi cert vẫn đúng
openssl s_client -connect api.example.com:443              # ✗ thiếu

openssl s_client -connect api.example.com:443 \
  -servername api.example.com                              # ✓ đúng
```

> `curl` tự gửi SNI dựa trên URL nên không gặp vấn đề này. Chỉ `openssl s_client` mới cần khai báo tay — và đây đúng là nguyên nhân của rất nhiều chẩn đoán nhầm.

## Tình huống 1: Debug SSL certificate

```bash
# Kiểm tra certificate của domain
openssl s_client -connect api.example.com:443 -servername api.example.com

# Xem nhanh thông tin cert
echo | openssl s_client -servername api.example.com \
  -connect api.example.com:443 2>/dev/null \
  | openssl x509 -noout -text | grep -E "Subject:|Issuer:|Not Before:|Not After:|DNS:"

# Output quan trọng:
# Not After: Apr 21 00:00:00 2026 GMT  ← hết hạn khi nào
# Subject: CN = api.example.com         ← cert cấp cho domain nào
# DNS: api.example.com, *.example.com   ← SAN (Subject Alternative Names)

# Kiểm tra bằng curl
curl -v https://api.example.com 2>&1 | grep -E "SSL|TLS|expire|issuer"

# Script check expiry tất cả domains
for domain in api.example.com www.example.com; do
  expiry=$(echo | openssl s_client -servername $domain -connect $domain:443 2>/dev/null \
    | openssl x509 -noout -enddate | cut -d= -f2)
  echo "$domain expires: $expiry"
done
```

> **Chỉ browser mới nhìn CN, và cũng đã ngừng từ lâu.** Trình duyệt hiện đại và phần lớn thư viện chỉ xác thực theo **SAN**. Cert có CN đúng nhưng thiếu SAN tương ứng vẫn bị từ chối.

## Tình huống 2: Các lỗi SSL hay gặp và cách fix

**Lỗi: "certificate has expired"**
```bash
# Kiểm tra ngày hết hạn
echo | openssl s_client -connect api.example.com:443 2>/dev/null \
  | openssl x509 -noout -dates

# Let's Encrypt: tự động renew
certbot renew --dry-run   # test trước
certbot renew             # renew thật

# Kiểm tra certbot timer có chạy không
systemctl status certbot.timer
```

> Cert hết hạn gần như luôn là **lỗi quy trình, không phải lỗi kỹ thuật**: auto-renew đã hỏng từ nhiều tuần trước mà không ai biết. Hãy đặt **alert ở ngày còn lại 21 ngày**, đo từ bên ngoài (giám sát chính endpoint public), đừng chỉ tin `certbot.timer` đang enabled.

**Lỗi: "hostname mismatch"**
```bash
# Cert cấp cho www.example.com nhưng bạn đang dùng api.example.com
# Kiểm tra SAN
openssl x509 -noout -text -in cert.pem | grep -A1 "Subject Alternative Name"
# DNS:www.example.com  ← không có api.example.com → lỗi

# Fix: cấp cert mới bao gồm tất cả subdomains
certbot certonly -d example.com -d www.example.com -d api.example.com
```

> Wildcard `*.example.com` chỉ khớp **một cấp**: `api.example.com` khớp, còn `v2.api.example.com` thì không.

**Lỗi: "incomplete certificate chain"**
```bash
# Server chỉ gửi leaf cert, thiếu intermediate cert
# Browser tự fetch intermediate (thường OK)
# Nhưng curl, Java, Go, API client thường KHÔNG → lỗi

# Triệu chứng đặc trưng: mở browser thì xanh lè bình thường,
# nhưng service gọi nhau lại báo cert không tin cậy.

# Kiểm tra chain
openssl s_client -connect api.example.com:443 -servername api.example.com -showcerts

# Fix nginx: chỉ định fullchain
ssl_certificate /etc/letsencrypt/live/example.com/fullchain.pem;  # ← fullchain, không phải cert.pem
ssl_certificate_key /etc/letsencrypt/live/example.com/privkey.pem;
```

## Tình huống 3: Setup Let's Encrypt với Nginx

```bash
# Bước 1: Cài certbot
apt install certbot python3-certbot-nginx

# Bước 2: Lấy cert (certbot tự sửa nginx config)
certbot --nginx -d example.com -d www.example.com

# Bước 3: Kiểm tra auto-renew
certbot renew --dry-run

# Bước 4: Kiểm tra timer
systemctl list-timers | grep certbot
# certbot.timer → chạy 2 lần/ngày để check expiry
```

**Nginx config nên dùng sau khi có cert**:
```nginx
server {
    listen 443 ssl;
    http2 on;                      # nginx >= 1.25 dùng directive riêng
                                   # (cú pháp cũ "listen 443 ssl http2" đã deprecated)
    server_name example.com;

    ssl_certificate     /etc/letsencrypt/live/example.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/example.com/privkey.pem;

    # Chỉ TLS 1.2 và 1.3
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_prefer_server_ciphers off;    # với TLS 1.3, để client chọn là tốt nhất

    # Tái dùng session → giảm handshake cho client quay lại
    ssl_session_cache shared:SSL:10m;
    ssl_session_timeout 1d;
    ssl_session_tickets off;

    # HSTS: buộc browser chỉ dùng HTTPS, chặn tấn công hạ cấp
    # CẨN THẬN: bật rồi thì browser TỪ CHỐI vào bằng HTTP trong suốt max-age,
    # kể cả khi TLS của bạn hỏng. Test kỹ trước, bắt đầu bằng max-age nhỏ.
    add_header Strict-Transport-Security "max-age=31536000" always;
}

server {
    listen 80;
    server_name example.com;
    return 301 https://$host$request_uri;
}
```

---

## Lab 7 — TLS và các lỗi certificate

```bash
# Trên VM-B — tự ký một cert cho tên "myapp.local"
sudo openssl req -x509 -newkey rsa:2048 -nodes -days 365 \
  -keyout /tmp/key.pem -out /tmp/cert.pem \
  -subj "/CN=myapp.local" -addext "subjectAltName=DNS:myapp.local"

sudo tee /etc/nginx/sites-available/tls-lab > /dev/null <<'EOF'
server {
    listen 8443 ssl;
    server_name myapp.local;
    ssl_certificate     /tmp/cert.pem;
    ssl_certificate_key /tmp/key.pem;
    ssl_protocols TLSv1.2 TLSv1.3;
    location / { return 200 "TLS OK\n"; }
}
EOF
sudo ln -sf /etc/nginx/sites-available/tls-lab /etc/nginx/sites-enabled/tls-lab
sudo nginx -t && sudo systemctl reload nginx
```

```bash
# Trên VM-A — lần lượt tạo ra 3 lỗi kinh điển ở phần trên:

# 1. Cert không do CA tin cậy ký (vì mình tự ký)
curl https://10.0.2.20:8443/
# → "self-signed certificate"
curl -k https://10.0.2.20:8443/          # -k: bỏ qua kiểm tra, chỉ dùng khi test

# 2. Hostname mismatch — cert cấp cho myapp.local, ta gọi bằng IP
curl -k -v https://10.0.2.20:8443/ 2>&1 | grep -i "subject\|CN\|SAN"
curl --resolve myapp.local:8443:10.0.2.20 --cacert /tmp/cert.pem \
  https://myapp.local:8443/                # → khớp tên, chạy được

# 3. Xem cert bằng openssl — CÓ và KHÔNG có -servername
openssl s_client -connect 10.0.2.20:8443 -servername myapp.local </dev/null 2>/dev/null \
  | openssl x509 -noout -subject -dates -ext subjectAltName
```

**Quan sát được gì**: cùng một cert, cùng một server — gọi bằng IP thì lỗi, gọi bằng đúng tên trong SAN thì chạy. Đó chính là "hostname mismatch" ở phần trên, và là lý do phải luôn kèm `-servername`.

---

## Checklist bài 11

- [ ] Debug được lỗi SSL (expired, hostname mismatch, incomplete chain) và biết vì sao phải có `-servername`
- [ ] Biết vì sao chỉ SAN mới có giá trị, còn CN thì không
- [ ] Giải thích được vì sao browser xanh mà service gọi nhau lại báo cert không tin cậy
- [ ] Đặt được alert cert expiry đo từ bên ngoài, không chỉ tin `certbot.timer`
- [ ] **Lab 7**: tự tạo cả 3 lỗi certificate kinh điển

---

⬅️ [Bài 10 — HTTP — vận hành và debug](./10-http-van-hanh-va-debug.md) · [📚 Mục lục](./README.md) · [Bài 12 — Load Balancer — phân tải và health check](./12-load-balancer.md) ➡️
