# Module 11 — Deploy bằng Swarm

> **Module trước**: [10 — Deploy bằng Docker](../10-deploy-bang-docker/) · **Module tiếp**: [12 — Logging](../12-logging/) · [📚 Mục lục](../README.md)
>
> ℹ️ Module này **cố tình dùng công nghệ đang lỗi thời**. Đọc phần "Vì sao" trước khi than.

---

## Vì sao học Swarm khi cả thế giới dùng Kubernetes

Đây là ví dụ rõ nhất của nguyên tắc *"đừng ngại làm cái nông dân trước"*.

Swarm dạy bạn **toàn bộ khái niệm** của orchestration — service, replica, rolling update, overlay network, secret, healthcheck — với khoảng **1/10 độ phức tạp** của Kubernetes. Bạn dựng được cluster trong 2 phút bằng một lệnh.

Sang module 13, bạn chỉ phải học **cách khai báo mới**, không phải học lại **khái niệm mới**. Nhảy thẳng vào K8s là học YAML mà không hiểu YAML đó đang mô tả cái gì.

---

## Mục tiêu

App chạy **nhiều bản sao**, cập nhật phiên bản mới **không rơi request**, và bạn hiểu vì sao chạy nhiều container lại sinh ra một loạt vấn đề mới.

---

## Yêu cầu

- [ ] Swarm đã init, deploy được stack từ compose file
- [ ] Backend chạy **3 replica**
- [ ] **Rolling update không downtime** — đo được, không phải đoán
- [ ] Có **healthcheck**, container không khoẻ bị thay tự động
- [ ] Dùng **secret** của Swarm cho credentials, không nhét vào env
- [ ] Các service gọi nhau bằng **tên service** qua overlay network
- [ ] Nginx phân tải được cho 3 replica

---

## Gợi ý

**Về stateless**: đây là lúc module 1 trả bài. Nếu app còn lưu session trong RAM, scale lên 3 replica là user bị đăng xuất ngẫu nhiên. Nếu chưa sửa, giờ là lúc phải sửa — đẩy session ra Redis (bro đã có Redis trong compose).

**Về rolling update không downtime**, bốn thứ phải khớp nhau:
1. Healthcheck phải phản ánh đúng *"tôi sẵn sàng nhận traffic"*, không phải *"process tôi còn sống"*
2. App phải xử lý tín hiệu dừng đúng cách — nhận SIGTERM thì ngừng nhận request mới, xử lý nốt cái đang chạy, rồi mới thoát
3. Swarm phải đợi bản mới khoẻ **rồi mới** gỡ bản cũ
4. Thời gian chờ phải đủ cho JVM khởi động — Java lâu hơn Node.js đáng kể

**Về Spring Boot healthcheck**: Actuator có sẵn endpoint sức khoẻ, và từ Spring Boot 2.3 có **hai loại riêng biệt** — một cho "còn sống", một cho "sẵn sàng". Tìm hiểu khác biệt; module 13 sẽ dùng đúng hai cái này.

**Cách đo downtime**: chạy vòng lặp curl liên tục trong lúc update, đếm số request không phải 200.

---

## Bẫy

- **Healthcheck kiểm tra cả database.** Nghe hợp lý nhưng sai: DB chậm 30 giây → **cả 3 replica** cùng bị coi là chết → Swarm giết sạch → khởi động lại đồng loạt đè lên DB đang yếu → vòng lặp crash. Đọc bài 12 của bộ networking để hiểu vì sao.
- `start_period` quá ngắn cho JVM → container bị giết ngay khi đang khởi động, lặp vô hạn.
- Quên rằng volume trong Swarm gắn với **node cụ thể** — nếu có nhiều node, DB không tự chuyển sang node khác được.

---

## Đọc trước nếu cần

- [Bài 12 — Load balancer](../../operation-system/phase-0/networking-tu-zero/12-chia-tai-load-balancer.md) — mục 7: **liveness vs readiness** và vì sao nhầm hai cái là outage toàn phần; mục 8: zero-downtime deploy
- [Bài 16 — Container và K8s](../../operation-system/phase-0/networking-tu-zero/16-container-va-kubernetes.md)

---

## Tài liệu tự đọc

- [Docker Swarm — Getting started](https://docs.docker.com/engine/swarm/swarm-tutorial/)
- [Compose file — deploy section](https://docs.docker.com/reference/compose-file/deploy/) — `replicas`, `update_config`, `restart_policy`
- [Docker — Healthcheck](https://docs.docker.com/reference/dockerfile/#healthcheck)
- [Spring Boot — Kubernetes probes](https://docs.spring.io/spring-boot/reference/actuator/endpoints.html#actuator.endpoints.kubernetes-probes) — hai loại probe, dùng được cả cho Swarm

---

## Tự đánh giá

- [ ] `docker service ls` — backend `3/3`
- [ ] Chạy vòng lặp curl trong lúc `docker service update` → **0 request lỗi**
- [ ] `docker service scale backend=5` → nginx tự phân tải cho cả 5
- [ ] Giết một container bằng tay → Swarm tự tạo lại
- [ ] Đăng nhập rồi F5 nhiều lần → **không bị đăng xuất** (đã stateless)
- [ ] Bạn giải thích được: nếu healthcheck kiểm tra DB thì chuyện gì xảy ra khi DB chậm

---

## Nhật ký

`NHAT-KY.md`
