# Module 03 — Cài dependencies

> **Module trước**: [02 — Dựng server](../02-dung-server/) · **Module tiếp**: [04 — Deploy backend](../04-deploy-backend/) · [📚 Mục lục](../README.md)

---

## Mục tiêu

Database chạy trên server, cấu hình cơ bản hợp lý, bảo mật đúng cách, và **không bao giờ lộ ra internet**.

---

## Yêu cầu

- [ ] DB server đã cài và chạy (MySQL / PostgreSQL / MongoDB — theo app của bạn)
- [ ] Bạn **chỉ ra được** thư mục config và thư mục data nằm ở đâu
- [ ] Đã tweak vài tham số hiệu năng cơ bản, và **giải thích được vì sao** chỉnh cái đó
- [ ] Đã áp dụng cấu hình bảo mật: đặt password, giới hạn địa chỉ lắng nghe, bỏ db mặc định/guest
- [ ] Có **database riêng + user riêng** cho app, không dùng user root
- [ ] Firewall **chặn port DB khỏi internet**. Muốn kết nối từ máy local thì qua SSH tunnel
- [ ] Từ laptop, bạn kết nối được vào DB **qua tunnel** bằng GUI tool

---

## Gợi ý

**Vì sao phải biết data folder ở đâu**: ngày disk đầy, bạn cần di chuyển data sang disk khác. Lúc đó mới đi tìm thì đã muộn.

**Về cấu hình lắng nghe**: `localhost` thường quá chặt (app và DB có thể ở máy khác về sau), `0.0.0.0` thì quá hở. Có một lựa chọn ở giữa — tìm hiểu về địa chỉ LAN.

**Về bảo mật mặc định**: nhiều DB có cấu hình mặc định **không an toàn** — MySQL và MongoDB là ví dụ điển hình. Đừng giả định cài xong là xong; đọc security best practices của chính DB đó và áp dụng.

**Về SSH tunnel**: đây là cách chuẩn để truy cập DB production từ máy local. Có một tuỳ chọn SSH mà thiếu nó thì tunnel **thất bại im lặng** và bạn kết nối nhầm vào DB khác đang giữ port. Tìm nó.

**Bro đã có sẵn**: [`docker-compose.yml`](../../../docker-compose.yml) với MySQL, Postgres, Redis. Nhưng **module này cố tình cài trực tiếp lên server, không dùng Docker** — để bạn thấy nỗi đau mà Docker sẽ giải ở module 10.

---

## Bẫy riêng của Spring Boot

- **Timezone**: DB và JVM khác timezone là nguồn của những bug ngày giờ rất khó tìm. Thống nhất UTC ở cả hai, hoặc khai báo rõ trong connection URL.
- **Connection pool**: HikariCP mặc định `maximumPoolSize=10`. Trên VPS nhỏ, 10 connection × nhiều instance có thể vượt `max_connections` của DB. Kiểm tra hai con số này khớp nhau.
- **Charset**: MySQL cũ mặc định `latin1` — tiếng Việt sẽ thành dấu hỏi. Kiểm tra `utf8mb4` ở cả DB, table và connection URL.

---

## Đọc trước nếu cần

- [Bài 05 — Port và bind address](../../operation-system/phase-0/networking-tu-zero/05-so-phong-port-va-bind.md) — vì sao `127.0.0.1` vs `0.0.0.0` quyết định ai vào được
- [Bài 09 — Firewall](../../operation-system/phase-0/networking-tu-zero/09-nguoi-gac-cong-firewall.md)
- [Bài 11 — Bastion](../../operation-system/phase-0/networking-tu-zero/11-cong-vao-ha-tang-bastion.md) — mục 4: tunnel tới DB cho GUI tool

---

## Tài liệu tự đọc

- [How to install MySQL on Ubuntu 22.04](https://www.digitalocean.com/community/tutorials/how-to-install-mysql-on-ubuntu-22-04)
- [How to install MongoDB on Ubuntu 22.04](https://www.cherryservers.com/blog/install-mongodb-ubuntu-22-04)
- [OS Optimization for MySQL Performance](https://www.linkedin.com/pulse/os-optimization-mysql-performance-prabhat-kumar-q9osc/) — tập thói quen tra OS tweak khi cài bất cứ thứ gì
- [OWASP Database Security Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Database_Security_Cheat_Sheet.html)

---

## Tự đánh giá

- [ ] Từ máy khác, `nc -zv <ip-server> 3306` **timeout** (không phải refused — bạn giải thích được khác biệt chứ?)
- [ ] Bạn kết nối được bằng GUI tool qua SSH tunnel
- [ ] `SHOW VARIABLES` (hoặc tương đương) khớp với những gì bạn đã cấu hình
- [ ] Bạn biết chính xác data folder ở đâu và nó đang chiếm bao nhiêu disk
- [ ] Reboot server, DB tự khởi động lại

---

## Nhật ký

`NHAT-KY.md`
