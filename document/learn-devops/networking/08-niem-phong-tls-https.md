# Bài 08 — Niêm phong: TLS và HTTPS

> **Bộ tài liệu**: [Networking document](./README.md) · **Thời lượng**: ~90 phút (đọc 45 + lab 45)
> **Bài trước**: [Bài 07 — Ngôn ngữ: HTTP](./07-ngon-ngu-http.md) · **Bài tiếp**: [Bài 09 — Người gác cổng: firewall và conntrack](./09-nguoi-gac-cong-firewall.md)
>
> **Lab**: 💻 chạy trọn trên máy bạn.

---

## Câu hỏi mở đầu

Website của bạn mở bằng trình duyệt thì **xanh lè, hoàn toàn bình thường**. Nhưng service backend gọi sang lại báo:

```
x509: certificate signed by unknown authority
```

**Cùng một cert, cùng một server. Vì sao browser tin mà chương trình thì không?**

Và câu hỏi thứ hai: mọi thứ ở [Bài 07](./07-ngon-ngu-http.md) đều là **văn bản trần**. Bất kỳ ai trên đường đi — quán cafe, ISP, router — đều đọc được. **Làm sao TLS bịt lại được, và nó bịt được tới đâu?**

---

## Chỗ này nằm đâu trong hệ thống bưu chính

> TLS là **niêm phong lá thư**. Nhưng niêm phong thôi chưa đủ — bạn còn phải chắc mình đang đưa thư cho **đúng người**. Certificate chính là **hộ chiếu** do một cơ quan có thẩm quyền cấp.
>
> → Bài này trả lời câu hỏi **THẾ NÀO?** — cụ thể là vế *"không bị đọc trộm"*.

---

## Học xong bài này bạn sẽ

- Tự tay chứng minh HTTP để lộ mật khẩu còn HTTPS thì không
- Debug được 3 lỗi certificate kinh điển: hết hạn, sai hostname, thiếu chain
- Biết vì sao `openssl s_client` **luôn** phải kèm `-servername`
- Hiểu vì sao ISP vẫn biết bạn vào web nào dù đã dùng HTTPS

---

## 1. TLS giải quyết ba vấn đề

| Vấn đề | Ẩn dụ | TLS làm gì |
|---|---|---|
| **Bí mật** | Ai cũng đọc được thư | Mã hoá nội dung |
| **Toàn vẹn** | Ai đó sửa nội dung giữa đường | Ký để phát hiện thay đổi |
| **Xác thực** | Kẻ giả mạo dựng trang giống hệt | Chứng chỉ chứng minh danh tính |

**Vấn đề thứ ba quan trọng nhất và hay bị bỏ qua.** Mã hoá mà không xác thực thì vô nghĩa — bạn mã hoá rất kỹ rồi gửi thẳng cho kẻ gian. Đây cũng là lý do cờ `-k` của `curl` nguy hiểm hơn nhiều người tưởng (xem lab).

---

## 2. Chứng chỉ và chuỗi tin cậy

**Ẩn dụ hộ chiếu**:

- Bạn tự làm hộ chiếu → không ai tin (**self-signed certificate**)
- Chính phủ cấp hộ chiếu → cả thế giới tin, vì họ tin chính phủ
- **CA (Certificate Authority)** = "chính phủ" của Internet

```
Root CA (DigiCert, Let's Encrypt...)
   │  ký cho
   ▼
Intermediate CA
   │  ký cho
   ▼
Chứng chỉ của api.example.com
```

**Máy bạn đã cài sẵn** danh sách Root CA đáng tin, do hệ điều hành và trình duyệt cung cấp. Khi thấy chứng chỉ được ký bởi một chuỗi dẫn về Root CA trong danh sách đó → tin.

```bash
ls /etc/ssl/certs/ | wc -l     # máy bạn đang tin bao nhiêu CA
```

> **Đây là câu trả lời cho câu hỏi mở đầu.** Server chỉ gửi cert của chính nó mà **quên gửi intermediate**. Trình duyệt đủ thông minh để tự đi tải phần thiếu, còn `curl`, Java, Go thì **không** — chúng từ chối ngay. Chi tiết ở mục 4.

---

## 3. Bắt tay TLS và SNI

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

### SNI — vì sao luôn phải có `-servername`

Một server có thể phục vụ hàng trăm domain trên **cùng một IP**. Nhưng certificate phải được chọn **trước khi** dữ liệu HTTP được giải mã — lúc đó server chưa đọc được header `Host`. SNI giải quyết: client khai báo hostname ngay trong Client Hello, ở dạng chưa mã hoá.

> **💡 Đây chính là phiên bản HTTPS của header `Host`** ở [Bài 07](./07-ngon-ngu-http.md). Cùng một bài toán — nhiều domain một IP — nhưng phải giải sớm hơn một nhịp, vì lúc chọn cert thì chưa có gì được giải mã cả.

```bash
# THIẾU -servername → server không biết bạn hỏi domain nào
# → trả về certificate MẶC ĐỊNH (thường của domain khác)
# → bạn chẩn đoán sai hoàn toàn: "cert sai domain!" trong khi cert vẫn đúng
openssl s_client -connect api.example.com:443              # ✗ thiếu

openssl s_client -connect api.example.com:443 \
  -servername api.example.com                              # ✓ đúng
```

> `curl` tự gửi SNI dựa trên URL nên không gặp vấn đề này. Chỉ `openssl s_client` mới cần khai báo tay — và đây đúng là nguyên nhân của rất nhiều chẩn đoán nhầm.

> **Hệ quả riêng tư**: SNI **không được mã hoá**. Nghĩa là ISP và firewall vẫn **biết bạn vào website nào**, dù không biết bạn xem gì trong đó. Đây là cách nhiều hệ thống chặn web hoạt động. (ECH — Encrypted Client Hello — đang được triển khai để bịt lỗ này.)

---

## 4. Ba lỗi certificate kinh điển

### Lỗi 1: "certificate has expired"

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

### Lỗi 2: "hostname mismatch"

```bash
# Cert cấp cho www.example.com nhưng bạn đang dùng api.example.com
# Kiểm tra SAN
openssl x509 -noout -text -in cert.pem | grep -A1 "Subject Alternative Name"
# DNS:www.example.com  ← không có api.example.com → lỗi

# Fix: cấp cert mới bao gồm tất cả subdomains
certbot certonly -d example.com -d www.example.com -d api.example.com
```

> **Chỉ browser mới nhìn CN, và cũng đã ngừng từ lâu.** Trình duyệt hiện đại và phần lớn thư viện chỉ xác thực theo **SAN**. Cert có CN đúng nhưng thiếu SAN tương ứng vẫn bị từ chối.

> Wildcard `*.example.com` chỉ khớp **một cấp**: `api.example.com` khớp, còn `v2.api.example.com` thì không.

### Lỗi 3: "incomplete certificate chain"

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

**💡 Đây chính là câu hỏi mở đầu của bài** — và cũng là lỗi khó chịu nhất trong ba lỗi, vì cách kiểm tra quen thuộc nhất (mở browser) lại **không phát hiện được nó**.

---

## 5. Kiểm tra certificate — bộ lệnh cần thuộc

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
```

**Script kiểm tra hạn của nhiều domain cùng lúc** — chạy trong cron là có ngay hệ thống cảnh báo tối thiểu:

```bash
for domain in api.example.com www.example.com; do
  expiry=$(echo | openssl s_client -servername $domain -connect $domain:443 2>/dev/null \
    | openssl x509 -noout -enddate | cut -d= -f2)
  echo "$domain expires: $expiry"
done
```

---

## 6. Setup Let's Encrypt với nginx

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

> **💡 Để ý dòng `ssl_certificate` trỏ vào `fullchain.pem`** — không phải `cert.pem`. Đây chính là chỗ sinh ra lỗi thiếu chain ở mục 4, và là câu trả lời cho câu hỏi mở đầu của bài.

> **⚠️ HSTS là con dao hai lưỡi.** Bật rồi thì browser **từ chối** vào site bằng HTTP trong suốt `max-age` — kể cả khi TLS của bạn hỏng và bạn cần hạ xuống HTTP để cứu. Bắt đầu bằng `max-age=300` để test, chỉ nâng lên 1 năm khi đã chắc chắn.

---

## 🔬 LAB 1 — Chứng minh HTTP để lộ mọi thứ

💻 *Chạy trên máy bạn. Đây là lab thuyết phục nhất của bài.*

### Bước 1 — Bắt gói trên HTTP thường

```bash
# Terminal 1
sudo tcpdump -i any -A -n 'host example.com and port 80' -c 20
```

```bash
# Terminal 2 — đợi tcpdump sẵn sàng rồi mới gửi
sleep 1
curl -s "http://example.com/?password=SieuMatKhau123" > /dev/null
```

**💡 Bạn sẽ thấy rõ mồn một `password=SieuMatKhau123`** trong output tcpdump. Cùng với đường dẫn, header, và toàn bộ nội dung. Đây là lý do HTTP thuần đã bị khai tử.

### Bước 2 — Làm lại y hệt trên HTTPS

```bash
# Terminal 1
sudo tcpdump -i any -A -n 'host example.com and port 443' -c 30
```

```bash
# Terminal 2
sleep 1
curl -s "https://example.com/?password=SieuMatKhau123" > /dev/null
```

**💡 Lần này chỉ có ký tự rác.** Mật khẩu, đường dẫn, nội dung — không đọc được gì.

**Nhưng nhìn kỹ hơn**: bạn **vẫn thấy IP đích**, và nếu tìm kỹ trong gói Client Hello, bạn **vẫn thấy tên miền `example.com` dưới dạng chữ thường** — đó chính là SNI chưa mã hoá ở mục 3.

```bash
# Nhìn thẳng vào SNI
sudo tcpdump -i any -A -n 'port 443' -c 5 2>/dev/null | grep -a -o "example.com" | head -3 &
sleep 1; curl -s https://example.com > /dev/null; wait
```

→ **TLS giấu được *nội dung*, nhưng không giấu được *bạn đang nói chuyện với ai*.**

---

## 🔬 LAB 2 — Mổ xẻ một certificate thật

💻 *Chạy trên máy bạn.*

```bash
echo | openssl s_client -servername google.com -connect google.com:443 2>/dev/null \
  | openssl x509 -noout -subject -issuer -dates -ext subjectAltName
```

**Giải mã từng dòng**:

| Dòng | Nghĩa |
|---|---|
| `subject=CN = *.google.com` | Cert này cấp cho ai |
| `issuer=... CN = WR2` | Ai đã ký — phải là CA bạn tin |
| `notBefore` / `notAfter` | Khoảng thời gian có hiệu lực |
| `X509v3 Subject Alternative Name` | **Danh sách domain thật sự được chấp nhận** |

**💡 Chú ý dòng cuối.** Đó mới là thứ quyết định. `CN` chỉ còn là di sản — trình duyệt hiện đại và mọi thư viện đều xác thực theo **SAN**.

**Xem cả chuỗi tin cậy**:

```bash
openssl s_client -connect google.com:443 -servername google.com < /dev/null 2>/dev/null \
  | grep -A20 "Certificate chain"
```

**Chứng minh vì sao `-servername` quan trọng** — chạy hai lệnh và so sánh:

```bash
echo | openssl s_client -connect google.com:443 2>/dev/null \
  | openssl x509 -noout -subject                                  # thiếu SNI
echo | openssl s_client -connect google.com:443 -servername google.com 2>/dev/null \
  | openssl x509 -noout -subject                                  # có SNI
```

---

## 🔬 LAB 3 — Tự tạo cả ba lỗi certificate

💻 *Chạy trên máy bạn. Site `badssl.com` tồn tại chính để phục vụ lab kiểu này.*

```bash
# Lỗi 1 — cert hết hạn
curl https://expired.badssl.com
# → curl: (60) SSL certificate problem: certificate has expired

# Lỗi 2 — hostname mismatch
curl https://wrong.host.badssl.com
# → SSL: no alternative certificate subject name matches target host name

# Lỗi 3 — cert tự ký, không CA nào bảo lãnh
curl https://self-signed.badssl.com
# → SSL certificate problem: self signed certificate

# Lỗi 4 (bonus) — thiếu intermediate, ĐÚNG câu hỏi mở đầu của bài
curl https://incomplete-chain.badssl.com
# → unable to get local issuer certificate
```

**💡 Mở `https://incomplete-chain.badssl.com` bằng trình duyệt** — nó vào bình thường, không cảnh báo gì. Nhưng `curl` thì từ chối. **Bạn vừa tái hiện chính xác câu hỏi mở đầu của bài.**

```bash
# -k bỏ qua toàn bộ kiểm tra — xem điều gì xảy ra
curl -k https://self-signed.badssl.com -o /dev/null -s -w "%{http_code}\n"
# → 200
```

> **⚠️ Ghi nhớ về `-k`**: nó tắt toàn bộ phần **xác thực**, tức là vấn đề thứ ba trong ba vấn đề ở mục 1. Bạn vẫn được mã hoá, nhưng không còn biết mình đang mã hoá để gửi cho **ai**. Kẻ đứng giữa có thể thay thế cert bằng của họ và bạn không hề hay biết. **Đừng bao giờ để `-k` hay `verify=False` lọt vào code production.**

---

## Sai lầm kinh điển

> **1. Kiểm tra cert bằng cách mở trình duyệt rồi kết luận "ổn".**
> Trình duyệt tự vá giúp bạn chuỗi thiếu, nên nó là công cụ **tệ nhất** để kiểm tra chain. Luôn kiểm bằng `curl` hoặc `openssl s_client -showcerts` — vì service của bạn gọi nhau bằng thư viện, không bằng Chrome.

> **2. Cấu hình nginx trỏ vào `cert.pem` thay vì `fullchain.pem`.**
> Đây là nguyên nhân số một của lỗi thiếu chain. `cert.pem` chỉ có cert lá; `fullchain.pem` mới có kèm intermediate. Sai một chữ, browser vẫn xanh, còn mọi API client thì gãy.

> **3. Tin `certbot.timer` đang enabled nghĩa là cert sẽ tự gia hạn.**
> Timer chạy không có nghĩa là renew thành công — nó có thể fail âm thầm hàng tuần vì port 80 bị chặn hoặc DNS đổi. Phải **giám sát từ bên ngoài**, đo chính endpoint công khai, và alert khi còn 21 ngày.

---

## Tự kiểm tra

> Tự trả lời **trước** khi mở đáp án. Cuối mỗi đáp án có ghi mục để bạn quay lại đọc nếu chưa chắc.

**1.** TLS giải quyết **ba** vấn đề. Kể ra, và cho biết vấn đề nào quan trọng nhất mà hay bị bỏ qua nhất.

<details>
<summary>Đáp án</summary>

| Vấn đề | TLS làm gì |
|---|---|
| **Bí mật** | Mã hoá nội dung |
| **Toàn vẹn** | Ký để phát hiện thay đổi giữa đường |
| **Xác thực** | Chứng chỉ chứng minh danh tính |

**Vấn đề thứ ba — xác thực — quan trọng nhất và hay bị bỏ qua nhất.**

Mã hoá mà không xác thực thì vô nghĩa: bạn mã hoá rất kỹ rồi gửi thẳng cho kẻ gian. Đó cũng là lý do cờ `-k` của curl nguy hiểm hơn nhiều người tưởng — nó tắt đúng vế thứ ba này. *(Mục 1)*
</details>

**2.** Giải thích chuỗi tin cậy bằng ẩn dụ hộ chiếu. Vì sao máy bạn tin certificate của một trang chưa từng truy cập?

<details>
<summary>Đáp án</summary>

- Bạn **tự làm** hộ chiếu → không ai tin (**self-signed certificate**)
- **Chính phủ** cấp → cả thế giới tin, vì họ tin chính phủ
- **CA (Certificate Authority)** = "chính phủ" của Internet

```
Root CA (DigiCert, Let's Encrypt...)
   │ ký cho
   ▼
Intermediate CA
   │ ký cho
   ▼
Chứng chỉ của api.example.com
```

Máy bạn **đã cài sẵn** danh sách Root CA đáng tin (do hệ điều hành và trình duyệt cung cấp). Thấy cert được ký bởi chuỗi dẫn về một Root CA trong danh sách đó → tin, dù chưa từng gặp site này.

Xem máy bạn tin bao nhiêu CA: `ls /etc/ssl/certs/ | wc -l` *(Mục 2)*
</details>

**3.** Kể các bước bắt tay TLS. TLS 1.3 tốn mấy vòng đi–về, TLS 1.2 tốn mấy?

<details>
<summary>Đáp án</summary>

```
1. Client Hello   — "tôi support TLS 1.3, cipher X" + SNI + key share
2. Server Hello + Certificate
3. Client kiểm tra cert:  còn hạn? hostname khớp? chain hợp lệ?
4. Hai bên tính ra shared secret (ECDHE) — KHÔNG truyền qua mạng
5. Finished — bắt đầu encrypt data
```

**TLS 1.3 hoàn tất trong 1 vòng (1-RTT); TLS 1.2 cần 2 vòng.**

Đó là lý do nên bật TLS 1.3 — **nhanh hơn thấy rõ**, không chỉ an toàn hơn. Với server ở xa, tiết kiệm một RTT là tiết kiệm hàng trăm mili giây. *(Mục 3)*
</details>

**4.** Bước 4 nói hai bên "tính ra shared secret mà không cần truyền qua mạng". Điều đó có ý nghĩa gì về bảo mật?

<details>
<summary>Đáp án</summary>

Nghĩa là **kẻ nghe trộm ghi lại toàn bộ phiên bắt tay vẫn không tính ra được khoá**.

Cơ chế ECDHE cho phép hai bên trao đổi đủ thông tin công khai để **mỗi bên tự tính ra cùng một khoá**, nhưng người thứ ba nghe hết vẫn không tính được.

Hệ quả quan trọng hơn: kể cả sau này private key của server bị lộ, kẻ tấn công **vẫn không giải mã được các phiên đã ghi lại trước đó** — tính chất này gọi là **forward secrecy**. *(Mục 3)*
</details>

**5.** SNI là gì, và vì sao nó là "phiên bản HTTPS của header `Host`"?

<details>
<summary>Đáp án</summary>

**SNI (Server Name Indication)**: client khai báo hostname ngay trong Client Hello, ở dạng **chưa mã hoá**.

Cùng một bài toán với header `Host` ở [Bài 07](./07-ngon-ngu-http.md): **nhiều domain trên một IP**, server cần biết khách muốn vào đâu.

Nhưng phải giải **sớm hơn một nhịp**: certificate phải được chọn **trước khi** dữ liệu HTTP được giải mã — lúc đó server chưa đọc được `Host`. Nên SNI phải nằm ngay ở gói đầu tiên, và bắt buộc để trần. *(Mục 3)*
</details>

**6.** Vì sao `openssl s_client` **luôn** phải kèm `-servername`, còn `curl` thì không?

<details>
<summary>Đáp án</summary>

`curl` **tự gửi SNI** dựa trên URL bạn nhập. `openssl s_client` thì không — phải khai báo tay.

Thiếu `-servername`:
```bash
openssl s_client -connect api.example.com:443           # ✗
```
→ server không biết bạn hỏi domain nào → trả về **certificate MẶC ĐỊNH** (thường của domain khác) → bạn kết luận sai hoàn toàn: *"cert sai domain!"* trong khi cert vẫn đúng.

```bash
openssl s_client -connect api.example.com:443 -servername api.example.com   # ✓
```

Đây là nguyên nhân của rất nhiều chẩn đoán nhầm. *(Mục 3)*
</details>

**7.** Bạn dùng HTTPS. ISP có biết bạn đang vào `vnexpress.net` không? Giải thích.

<details>
<summary>Đáp án</summary>

**Có.** Hai đường rò rỉ:

1. **SNI** trong Client Hello được gửi **chưa mã hoá** — bắt buộc phải thế, vì server cần biết chọn cert nào trước khi có gì được mã hoá.
2. **Truy vấn DNS** trước đó cũng thường đi ở dạng thuần (trừ khi bạn dùng DoH/DoT).

TLS bảo vệ **nội dung** bạn xem, chứ **không giấu địa chỉ** bạn tới.

Đây cũng là cách nhiều hệ thống chặn web hoạt động — họ đọc SNI. **ECH (Encrypted Client Hello)** sinh ra để bịt lỗ này nhưng chưa phổ cập. *(Mục 3)*
</details>

**8.** Cert hết hạn. Vì sao đó gần như luôn là **lỗi quy trình chứ không phải lỗi kỹ thuật**? Đặt alert thế nào cho đúng?

<details>
<summary>Đáp án</summary>

Vì auto-renew **đã hỏng từ nhiều tuần trước** mà không ai biết — port 80 bị chặn, DNS đổi, hoặc certbot lỗi âm thầm. Cert không tự nhiên hết hạn trong một đêm.

**Đặt alert đúng cách**:
- Cảnh báo khi còn **21 ngày** (đủ thời gian xử lý thủ công)
- **Đo từ bên ngoài**, giám sát chính endpoint public
- **Đừng chỉ tin `certbot.timer` đang enabled** — timer chạy không có nghĩa là renew thành công

*(Mục 4, 6)*
</details>

**9.** Cert có `CN = api.example.com` nhưng SAN chỉ liệt kê `www.example.com`. Truy cập `api.example.com` có được không?

<details>
<summary>Đáp án</summary>

**Không.** Sẽ bị từ chối với lỗi hostname mismatch.

Trình duyệt hiện đại và phần lớn thư viện đã **ngừng nhìn CN từ lâu** — chúng chỉ xác thực theo **SAN (Subject Alternative Name)**. CN giờ chỉ còn giá trị hiển thị cho người đọc.

Bài học vận hành: khi cấp cert, phải liệt kê **mọi** hostname vào SAN:
```bash
certbot certonly -d example.com -d www.example.com -d api.example.com
``` *(Mục 4)*
</details>

**10.** Wildcard `*.example.com` khớp được những tên nào? Cho hai ví dụ khớp và không khớp.

<details>
<summary>Đáp án</summary>

Wildcard chỉ khớp **một cấp**:

- ✓ `api.example.com` — khớp
- ✓ `www.example.com` — khớp
- ✗ `v2.api.example.com` — **không** khớp (hai cấp)
- ✗ `example.com` — **không** khớp (chính apex, không có subdomain)

Muốn phủ `v2.api.example.com` thì cần thêm wildcard `*.api.example.com` hoặc liệt kê cụ thể vào SAN. *(Mục 4)*
</details>

**11.** Browser vào được, `curl` báo `unable to get local issuer certificate`. Sửa ở đâu?

<details>
<summary>Đáp án</summary>

**Ở cấu hình server** — nó đang gửi thiếu **intermediate certificate**.

Browser có cơ chế tự đi tải phần thiếu (AIA fetching) nên **che mất lỗi**. `curl`, Java, Go thì không có, nên từ chối ngay.

Với nginx + Let's Encrypt, sửa bằng cách trỏ `ssl_certificate` vào **`fullchain.pem`** thay vì `cert.pem`, rồi `nginx -t && systemctl reload nginx`.

Kiểm chứng:
```bash
openssl s_client -connect host:443 -servername host -showcerts
```
Phần `Certificate chain` phải thấy **từ 2 cert trở lên**.

Đây là lỗi khó chịu nhất trong ba lỗi, vì cách kiểm tra quen thuộc nhất (mở browser) **không phát hiện được nó**. *(Mục 2, 4, 6)*
</details>

**12.** Vì sao trình duyệt là công cụ **tệ nhất** để kiểm tra chuỗi certificate?

<details>
<summary>Đáp án</summary>

Vì nó **tự vá giúp bạn** phần chuỗi bị thiếu (AIA fetching) — nên nó hiện xanh lè kể cả khi server cấu hình sai.

Mà service của bạn gọi nhau bằng **thư viện** (Java, Go, Python), không bằng Chrome — và thư viện thì không vá giúp.

Luôn kiểm bằng:
```bash
curl https://host                                              # thấy lỗi ngay
openssl s_client -connect host:443 -servername host -showcerts # xem đủ chain chưa
``` *(Mục 4, 5)*
</details>

**13.** Viết lệnh xem nhanh: cert cấp cho ai, ai ký, hết hạn khi nào, và danh sách SAN.

<details>
<summary>Đáp án</summary>

```bash
echo | openssl s_client -servername api.example.com \
  -connect api.example.com:443 2>/dev/null \
  | openssl x509 -noout -subject -issuer -dates -ext subjectAltName
```

Đọc kết quả:

| Dòng | Nghĩa |
|---|---|
| `subject=CN = ...` | Cert cấp cho ai (chỉ để hiển thị) |
| `issuer=... CN = ...` | Ai đã ký — phải là CA bạn tin |
| `notBefore` / `notAfter` | Khoảng thời gian có hiệu lực |
| `X509v3 Subject Alternative Name` | **Danh sách domain thật sự được chấp nhận** |

Dòng cuối mới là thứ quyết định. *(Mục 5)*
</details>

**14.** `-k` (hay `--insecure`) của curl tắt cái gì? Vì sao không được dùng trong production?

<details>
<summary>Đáp án</summary>

Nó tắt toàn bộ phần **xác thực** — vấn đề thứ ba trong ba vấn đề ở mục 1.

Bạn **vẫn được mã hoá**, nhưng **không còn biết mình đang mã hoá để gửi cho ai**. Kẻ đứng giữa hoàn toàn có thể thay cert bằng của họ, giải mã, đọc, rồi mã hoá lại gửi tiếp — và bạn không hề hay biết.

Đừng bao giờ để `-k` hay `verify=False` lọt vào code production. Nếu cert nội bộ không được CA công khai ký, cách đúng là **thêm CA nội bộ vào trust store**, không phải tắt kiểm tra. *(Mục 1 · Lab 3)*
</details>

**15.** HSTS làm gì, và vì sao nó là "con dao hai lưỡi"?

<details>
<summary>Đáp án</summary>

```nginx
add_header Strict-Transport-Security "max-age=31536000" always;
```

HSTS buộc browser **chỉ dùng HTTPS** cho domain đó, chặn tấn công hạ cấp xuống HTTP.

**Con dao hai lưỡi**: bật rồi thì browser **TỪ CHỐI** vào bằng HTTP trong suốt `max-age` — kể cả khi TLS của bạn hỏng và bạn cần tạm hạ xuống HTTP để cứu. Browser đã ghi nhớ, bạn không gỡ ngược lại được từ phía server.

Cách an toàn: bắt đầu bằng `max-age=300` để test, chỉ nâng lên 1 năm khi đã chắc chắn. *(Mục 6)*
</details>

**16.** Trong nginx config, `fullchain.pem` khác `cert.pem` ở đâu? Nhầm thì hậu quả gì?

<details>
<summary>Đáp án</summary>

- **`cert.pem`** — chỉ có **cert lá** của site bạn.
- **`fullchain.pem`** — có cert lá **kèm intermediate certificate**.

Nhầm sang `cert.pem` → server gửi thiếu chain → **browser vẫn xanh** (nó tự vá), nhưng **mọi API client đều gãy** với lỗi `unable to get local issuer certificate`.

Đây là nguyên nhân số một của lỗi thiếu chain, và cũng là chỗ dễ sai nhất vì tên hai file rất giống nhau. *(Mục 6)*
</details>

## Checklist bài 08

- [ ] Kể được 3 vấn đề TLS giải quyết, và vì sao xác thực quan trọng nhất
- [ ] Giải thích được chuỗi tin cậy Root CA → Intermediate → cert của site
- [ ] Biết vì sao `openssl s_client` luôn phải kèm `-servername`
- [ ] Giải thích được SNI là phiên bản HTTPS của header `Host`
- [ ] Giải thích được vì sao ISP vẫn biết bạn vào web nào dù dùng HTTPS
- [ ] Debug được 3 lỗi: expired, hostname mismatch, incomplete chain
- [ ] Biết vì sao chỉ SAN mới có giá trị, còn CN thì không
- [ ] Biết `fullchain.pem` khác `cert.pem` ở đâu và hậu quả khi nhầm
- [ ] Hiểu `-k` tắt cái gì và vì sao không được dùng trong production
- [ ] **Lab 1**: tự tay thấy mật khẩu lộ trên HTTP rồi biến mất trên HTTPS
- [ ] **Lab 3**: tạo được cả 3 lỗi certificate kinh điển

---

⬅️ [Bài 07 — Ngôn ngữ: HTTP](./07-ngon-ngu-http.md) · [📚 Mục lục](./README.md) · [Bài 09 — Người gác cổng: firewall và conntrack](./09-nguoi-gac-cong-firewall.md) ➡️
