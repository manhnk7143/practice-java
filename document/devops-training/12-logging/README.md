# Module 12 — Logging

> **Module trước**: [11 — Deploy bằng Swarm](../11-deploy-bang-swarm/) · **Module tiếp**: [13 — Deploy bằng Kubernetes](../13-deploy-bang-kubernetes/) · [📚 Mục lục](../README.md)

---

## Mục tiêu

Khi có sự cố, bạn tìm được **một request cụ thể** đi qua nginx → backend → database, ở một chỗ duy nhất, không phải SSH vào từng container.

---

## Yêu cầu

- [ ] Mọi service log ra **stdout** — không ghi file trong container
- [ ] Log backend ở dạng **JSON có cấu trúc**, không phải text tự do
- [ ] Có hệ thống gom log tập trung (Loki + Promtail, hoặc ELK)
- [ ] Nginx log đã có `upstream_response_time`, `upstream_status`, `upstream_addr`
- [ ] Có **correlation ID** xuyên suốt: một request từ trình duyệt tới DB đều mang cùng một ID
- [ ] Truy được một request cụ thể bằng ID đó, thấy đủ mọi chặng
- [ ] Log **không chứa** password, token, thông tin cá nhân

---

## Gợi ý

**Vì sao stdout**: đây là nguyên tắc của 12-Factor mà module 1 đã yêu cầu. App không nên quan tâm log đi đâu — đó là việc của môi trường. Ghi file trong container thì log chết cùng container.

**Vì sao JSON**: `grep` trên text tự do không scale. JSON cho phép truy vấn theo trường: *"tất cả request của user X có status 500 trong 10 phút qua"*.

**Về correlation ID** — đây là phần khó và giá trị nhất của module:
- Ai sinh ra ID? (gợi ý: nginx làm được, tìm biến `$request_id`)
- Truyền đi bằng cách nào? (header)
- Backend lấy ra rồi đưa vào **mọi** dòng log của request đó bằng cách nào? (gợi ý: tìm hiểu **MDC** trong logback)
- Nếu backend gọi service khác thì có truyền tiếp không?

**Về chọn công cụ**: Loki nhẹ hơn ELK rất nhiều, chạy được trên VPS nhỏ, và tích hợp sẵn với Grafana — mà bro đã có Grafana trong [`docker-compose.yml`](../../../docker-compose.yml). ELK mạnh hơn nhưng ăn RAM khủng khiếp.

---

## Bẫy riêng của Spring Boot

- Logback mặc định in text kèm màu ANSI — trong log tập trung nó thành ký tự rác. Tắt màu khi chạy production.
- Log level `DEBUG` ở production sẽ làm ngập ổ đĩa trong vài giờ.
- **Rất dễ vô tình log secret**: log toàn bộ request body có thể chứa password; log exception của JDBC có thể chứa connection string kèm credentials. Rà lại.
- Stack trace nhiều dòng bị hệ thống gom log coi là **nhiều dòng log riêng biệt** — làm mất ngữ cảnh. JSON encoder giải quyết được.

---

## Đọc trước nếu cần

- [Bài 15 — HTTP khi vận hành](../../operation-system/phase-0/networking-tu-zero/15-http-khi-van-hanh.md) — mục 3: `log_format` với `rt`/`urt`/`us`/`ua` và cách đọc chúng; mục 4: quy trình điều tra 504
- [Bài 18 — Quy trình debug](../../operation-system/phase-0/networking-tu-zero/18-quy-trinh-debug-va-cong-cu.md)

---

## Tài liệu tự đọc

- [Grafana Loki — Getting started](https://grafana.com/docs/loki/latest/get-started/)
- [Logstash Logback Encoder](https://github.com/logfellow/logstash-logback-encoder) — JSON logging cho Spring Boot
- [SLF4J MDC](https://logback.qos.ch/manual/mdc.html) — correlation ID
- [Nginx `$request_id`](https://nginx.org/en/docs/http/ngx_http_core_module.html#var_request_id)

---

## Tự đánh giá

- [ ] Gọi một API, lấy correlation ID từ response header, tìm được **mọi dòng log** của request đó
- [ ] Truy vấn được: tất cả request có status 5xx trong 1 giờ qua
- [ ] Từ log, bạn biết được request nào chậm và chậm ở **chặng nào** (nginx hay backend)
- [ ] Container bị xoá → log cũ **vẫn còn** trong hệ thống tập trung
- [ ] `grep -iE "password|token|secret"` trên log — sạch
- [ ] Stack trace hiển thị như **một** log entry, không bị vỡ thành nhiều dòng rời

---

## Nhật ký

`NHAT-KY.md`
