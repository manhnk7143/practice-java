# Module 08 — Cài SSL

> **Module trước**: [07 — Reverse proxy](../07-reverse-proxy/) · **Module tiếp**: [09 — CI/CD cơ bản](../09-cicd-co-ban/) · [📚 Mục lục](../README.md)
>
> 🎉 Xong module này là bạn có **`https://domain-cua-ban.com`** chạy thật. Kết thúc giai đoạn 1.

---

## Mục tiêu

HTTPS hoạt động trên toàn bộ site, và **tự động gia hạn** certificate mà bạn không phải nhớ.

---

## Yêu cầu

- [ ] Hiểu được: SSL/TLS bảo vệ cái gì, cert tin cậy khác self-signed thế nào, ACME là gì, có mấy cách xác minh sở hữu domain
- [ ] Certbot đã cài, lấy được cert bằng **ACME HTTP challenge**
- [ ] Nginx nghe port 443 với cert đó
- [ ] HTTP **redirect** sang HTTPS
- [ ] **Auto-renew đã cấu hình và test được**
- [ ] Trình duyệt: khoá xanh, JS/CSS load được, FE gọi được BE
- [ ] **Bonus**: cert nhiều domain hoặc wildcard (`domain.com` + `*.domain.com`) qua **DNS challenge**

---

## Gợi ý

**Về ACME challenge**: có ít nhất hai cách chứng minh bạn sở hữu domain — một cách qua HTTP, một cách qua DNS. Mỗi cách có ưu nhược riêng, và **wildcard cert bắt buộc dùng cách thứ hai**. Tìm hiểu vì sao.

**Cái bẫy lớn nhất của module này**: sau khi ép HTTPS, nginx vẫn **phải** phục vụ được request ACME qua HTTP — nếu không, lần renew sau sẽ thất bại và bạn chỉ biết khi cert hết hạn 90 ngày sau. Nghĩ kỹ chỗ này khi viết rule redirect.

**Về auto-renew**: Let's Encrypt hết hạn sau **90 ngày**. Certbot cài timer tự động, nhưng:
- Timer chạy **không có nghĩa** renew thành công
- Renew thành công **không có nghĩa** nginx đã load cert mới

Phải test cả hai. Và nên có giám sát từ bên ngoài — cert hết hạn gần như luôn là **lỗi quy trình**, không phải lỗi kỹ thuật.

**Về Spring Boot**: giờ là lúc cấu hình `forward-headers-strategy` (module 7 đã nhắc) thật sự cần thiết — không có nó, Spring sinh link `http://` trong khi user đang ở `https://`, gây mixed-content bị trình duyệt chặn.

---

## Bẫy

- Cấu hình nginx trỏ vào **file cert sai**. Có hai file rất giống tên nhau, chọn nhầm thì **trình duyệt vẫn xanh** nhưng mọi API client (curl, Java, Go) đều báo cert không tin cậy. Đây là lỗi khó chịu nhất vì cách kiểm tra quen thuộc nhất không phát hiện được.
- Bật HSTS quá sớm với `max-age` dài. Nó buộc trình duyệt **từ chối** vào bằng HTTP trong suốt thời gian đó — kể cả khi TLS của bạn hỏng và bạn cần hạ xuống HTTP để cứu.
- Quên rằng trình duyệt chặn **mixed content**: trang HTTPS mà gọi API qua HTTP thì bị chặn.

---

## Đọc trước nếu cần

- [Bài 08 — TLS/HTTPS](../../operation-system/phase-0/networking-tu-zero/08-niem-phong-tls-https.md) — chuỗi tin cậy, SNI, ba lỗi cert kinh điển, `fullchain.pem` vs `cert.pem`, cảnh báo HSTS, setup Let's Encrypt

---

## Tài liệu tự đọc

- [Certbot instructions](https://certbot.eff.org/) — chọn đúng OS và web server
- [Let's Encrypt — How it works](https://letsencrypt.org/how-it-works/)
- [ACME challenge types](https://letsencrypt.org/docs/challenge-types/) — HTTP-01 vs DNS-01
- [SSL Labs Server Test](https://www.ssllabs.com/ssltest/) — chấm điểm cấu hình TLS của bạn, nhắm A trở lên

---

## Tự đánh giá

- [ ] `https://<domain>` — khoá xanh, không cảnh báo
- [ ] `http://<domain>` tự chuyển sang `https://`
- [ ] `curl https://<domain>/api/<endpoint>` chạy **không cần `-k`** ← quan trọng nhất
- [ ] `certbot renew --dry-run` pass
- [ ] `openssl s_client -connect <domain>:443 -servername <domain> -showcerts` cho thấy **từ 2 cert trở lên** trong chain
- [ ] SSL Labs chấm A trở lên
- [ ] Bạn đã đặt cách nào đó để **biết trước 21 ngày** khi cert sắp hết hạn

---

## Nhật ký

`NHAT-KY.md`

---

## 🎉 Hết giai đoạn 1

Nhìn lại: bạn vừa đưa một ứng dụng từ máy local lên internet với domain thật và HTTPS, **hoàn toàn bằng tay**. Không Docker, không CI/CD, không magic.

Trước khi sang module 9, hãy trả lời: **để deploy một thay đổi nhỏ, bạn phải làm bao nhiêu bước, mất bao lâu?** Ghi con số đó lại. Đó chính là vấn đề mà giai đoạn 2 sinh ra để giải.
