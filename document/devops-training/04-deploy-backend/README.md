# Module 04 — Deploy backend

> **Module trước**: [03 — Cài dependencies](../03-cai-dependencies/) · **Module tiếp**: [05 — Deploy frontend](../05-deploy-frontend/) · [📚 Mục lục](../README.md)

---

## Mục tiêu

Backend Spring Boot chạy trên server, kết nối được DB, phục vụ được API, **chạy nền** và **tự dậy lại** sau khi crash hoặc reboot.

---

## Yêu cầu

- [ ] JDK đúng version đã cài trên server
- [ ] Artifact được đưa lên server bằng **`scp` hoặc `rsync`** — module này cố tình **không** dùng Git, không dùng CI
- [ ] Config production nằm ngoài code (biến môi trường hoặc file config riêng), **không commit**
- [ ] App chạy nền bằng **`systemd`**, tự restart khi crash, tự chạy sau reboot
- [ ] `curl` từ chính server gọi được API
- [ ] App bind **đúng interface** — nghĩ kỹ về việc nên bind `127.0.0.1` hay `0.0.0.0` ở bước này

---

## Gợi ý

**Vì sao dùng `scp` chứ không Git**: đây là bước "nông dân" có chủ đích. Bạn sẽ thấy nó phiền đến mức nào — mỗi lần sửa một dòng code là phải build, upload, restart bằng tay. Nỗi đau đó chính là **lý do tồn tại** của module 9.

**Về build**: Java build tốn RAM và CPU. Cân nhắc build `.jar` ở **máy local** rồi chỉ upload artifact, thay vì cài Maven và build trên VPS 1GB.

**Về chạy nền**: đừng dùng `nohup ... &`. Nó không tự restart, không quản lý được, không có log chuẩn. `systemd` là cách đúng trên Ubuntu hiện đại. Viết unit file **khai báo mọi tham số trong file**, đừng nhét vào command line — không tái lập được.

**Về bind address**: đây là quyết định quan trọng và bạn sẽ phải nghĩ lại ở module 7. Gợi ý: nếu sắp có reverse proxy đứng trước, app có cần nghe từ internet không?

---

## Bẫy riêng của Spring Boot trên VPS nhỏ

- **JVM ăn RAM theo tỉ lệ máy.** Trên VPS 1GB, heap mặc định có thể vượt RAM khả dụng → app bị **OOM-killer giết** giữa chừng, log không để lại dấu vết rõ ràng. Bạn cần giới hạn heap thủ công. Kiểm tra bằng `dmesg | grep -i "killed process"`.
- **Graceful shutdown**: Spring Boot có tuỳ chọn tắt êm — nhận tín hiệu dừng thì xử lý nốt request đang chạy rồi mới thoát. Bật nó ngay từ bây giờ; module 9 và 11 sẽ cần.
- **`systemd` cần biết cách dừng Java đúng**. Tìm hiểu `KillSignal` và `TimeoutStopSec` — mặc định có thể quá ngắn cho app đang xử lý request.
- **File descriptor**: `/etc/security/limits.conf` **không** áp cho service systemd. Nếu sau này gặp `Too many open files`, đây là chỗ phải sửa.

---

## Đọc trước nếu cần

- [Bài 05 — Port và bind address](../../operation-system/phase-0/networking-tu-zero/05-so-phong-port-va-bind.md) — nguyên nhân số một của "Connection refused"
- [Bài 14 — TCP khi scale](../../operation-system/phase-0/networking-tu-zero/14-tcp-khi-scale.md) — mục file descriptor và systemd

---

## Tài liệu tự đọc

- [Spring Boot — Deploying as a systemd service](https://docs.spring.io/spring-boot/how-to/deployment/installing.html)
- [systemd unit file reference](https://www.freedesktop.org/software/systemd/man/systemd.service.html) — đọc phần `Restart=`, `KillSignal=`, `LimitNOFILE=`
- [Java container/VPS memory tuning](https://developers.redhat.com/articles/2022/04/19/java-17-whats-new-openjdks-container-awareness) — vì sao JVM cần được nói cho biết giới hạn RAM

---

## Tự đánh giá

- [ ] `systemctl status <service>` báo `active (running)`
- [ ] `kill -9 <pid>` app → vài giây sau nó **tự sống lại**
- [ ] `reboot` server → app tự chạy, không cần bạn làm gì
- [ ] `curl localhost:<port>/<endpoint>` trả đúng dữ liệu từ DB
- [ ] `ss -tlnp | grep <port>` — bạn giải thích được vì sao chọn địa chỉ bind đó
- [ ] Bạn đã **đếm được** deploy tay mất bao nhiêu bước và bao nhiêu phút. Ghi lại con số này — module 9 sẽ so sánh

---

## Nhật ký

`NHAT-KY.md` — module này thường có nhiều sự cố về memory và permission, ghi lại hết.
