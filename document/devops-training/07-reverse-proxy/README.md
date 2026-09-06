# Module 07 — Reverse proxy

> **Module trước**: [06 — Dựng domain](../06-dung-domain/) · **Module tiếp**: [08 — Cài SSL](../08-cai-ssl/) · [📚 Mục lục](../README.md)
>
> ⚠️ **Đây là module khó nhất giai đoạn 1.** Tác giả nói thẳng: nhìn thì dễ nhưng làm đúng thì rất thử thách. Dành đủ thời gian.

---

## Mục tiêu

Nginx đứng trước, phục vụ **cả frontend lẫn backend trên cùng một domain**, không còn phải gõ port.

---

## Yêu cầu

- [ ] Nginx đã cài, bạn **chỉ ra được** cấu trúc thư mục config: `conf.d`, `sites-available`, `sites-enabled` dùng để làm gì
- [ ] Default vhost đã bị tắt — ai vào thẳng IP hoặc domain lạ ở port 80 thì bị **từ chối**
- [ ] Một vhost phục vụ:
  - `/` → frontend
  - `/api/` → backend, **strip prefix `/api/`** (client gọi `/api/auth/signup`, backend nhận `/auth/signup`)
- [ ] `nginx -t` pass trước mọi lần reload
- [ ] Trình duyệt vào `http://<domain>` — FE hiện đúng, **JS/CSS load được**, và **gọi được API**
- [ ] **Bonus**: tách thành hai domain — `domain.com` cho FE, `api.domain.com` cho BE

---

## Gợi ý

**Về strip prefix**: đây là chỗ tinh tế nhất. Có sự khác biệt rất lớn giữa `proxy_pass http://localhost:3000;` và `proxy_pass http://localhost:3000/;` — **chỉ khác một dấu gạch chéo**. Tìm hiểu kỹ, và test bằng cách log request path ở backend xem nó nhận được gì.

**Về location matching**: nginx có nhiều loại location (`=`, `^~`, `~`, `~*`, prefix thường) và thứ tự ưu tiên **không phải từ trên xuống**. Đọc kỹ trước khi viết.

**Về bonus tách hai domain**: đây là lúc **CORS quay lại và nặng hơn**. Tác giả nói rõ:

> *"Đừng chỉ làm theo hướng dẫn trên mạng bảo bypass CORS hoặc allow `*`. Chúng ta sẽ không làm thế. Hãy hiểu CORS hoàn toàn và cấu hình cẩn thận để bảo vệ backend khỏi bị gọi từ domain độc hại."*

Nghĩa là: chỉ cho phép **đúng origin frontend của bạn**, không phải `*`. Và nghĩ xem có cần `Access-Control-Allow-Credentials` không.

**Về bind address**: giờ là lúc quay lại quyết định ở module 4. Nếu nginx đứng trước, app **có nên** còn nghe từ internet không? Sửa lại nếu cần, và đóng port cũ trên firewall.

---

## Bẫy riêng của Spring Boot sau reverse proxy

- **Spring không tự biết nó đang đứng sau proxy.** Nó sẽ sinh ra redirect URL kiểu `http://localhost:8080/...` thay vì `https://domain.com/...`. Có một cấu hình để bảo Spring tin các header `X-Forwarded-*` — tìm nó, bạn sẽ cần ngay ở module 8 khi bật HTTPS.
- Nhưng **tin `X-Forwarded-*` vô điều kiện là lỗ hổng bảo mật**. Chỉ tin khi request đến từ proxy bạn kiểm soát.
- Nếu app dùng cookie/session, chú ý thuộc tính `Secure` và `SameSite` khi chuyển sang domain thật.

---

## Đọc trước nếu cần

- [Bài 12 — Load balancer](../../operation-system/phase-0/networking-tu-zero/12-chia-tai-load-balancer.md) — `proxy_set_header Host`, ba dòng keepalive, X-Forwarded-For và vì sao không tin nó vô điều kiện
- [Bài 07 — HTTP](../../operation-system/phase-0/networking-tu-zero/07-ngon-ngu-http.md) — mục 4 CORS đầy đủ: preflight, ba cái bẫy
- [Bài 15 — HTTP khi vận hành](../../operation-system/phase-0/networking-tu-zero/15-http-khi-van-hanh.md) — cấu hình `log_format` có `upstream_response_time` **ngay bây giờ**, đừng đợi có sự cố

---

## Tài liệu tự đọc

- [Nginx — Beginner's Guide](https://nginx.org/en/docs/beginners_guide.html)
- [Nginx location & proxy_pass — cách hoạt động](https://www.digitalocean.com/community/tutorials/understanding-nginx-server-and-location-block-selection-algorithms)
- [Spring Boot — Running behind a proxy](https://docs.spring.io/spring-boot/how-to/webserver.html) — tìm `forward-headers-strategy`
- [Nginx security hardening](https://www.acunetix.com/blog/web-security-zone/hardening-nginx/) — bảo vệ hidden file, chống XSS, clickjacking

---

## Tự đánh giá

- [ ] `curl http://<domain>/api/<endpoint>` trả đúng dữ liệu
- [ ] Backend log cho thấy nó nhận `/auth/signup`, **không phải** `/api/auth/signup`
- [ ] `curl http://<ip-server>` bị **từ chối** (default vhost đã tắt)
- [ ] Trình duyệt: JS, CSS, ảnh đều 200 — không có 404 trong tab Network
- [ ] Port của app **không còn mở** ra internet trên firewall
- [ ] Bonus: `api.domain.com` chạy, và CORS chỉ cho phép **đúng origin FE**, không phải `*`
- [ ] Log nginx đã có `urt`, `us`, `ua` — bạn đọc được backend nào phục vụ và mất bao lâu

---

## Nhật ký

`NHAT-KY.md` — module này sinh nhiều sự cố nhất giai đoạn 1. Ghi kỹ, đặc biệt phần dấu `/` trong `proxy_pass` và CORS.
