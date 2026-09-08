# Observability

> **4 bài · ~2,5 tiếng** · Định dạng **nhanh**: kết quả đứng đầu bài, lab là thân bài.
> Phục vụ [devops-training](../devops-training/) module **12** và **15**.

---

## Bộ này để làm gì

Deploy xong rồi làm sao biết nó **tốt hơn hay tệ hơn**? Và khi có sự cố, làm sao biết hỏng ở đâu mà không phải SSH vào từng máy `grep` log?

Mục tiêu cuối: bro biết hệ thống có vấn đề **trước khi** người dùng gọi điện.

**Lợi thế sẵn có**: [`docker-compose.yml`](../../../docker-compose.yml) của bro đã có Prometheus, Grafana và 5 exporter. Bộ này **cắm app vào cái đang chạy**, không dựng lại từ đầu.

---

## Các bài

| # | Bài | Kết quả sau 30–40 phút |
|---|---|---|
| 00 | [Dashboard đầu tiên](./00-dashboard-dau-tien.md) | Grafana hiện latency, error rate, heap của app **thật** |
| 01 | [Log truy được](./01-log-truy-duoc.md) | Một mã → thấy đủ hành trình request qua nginx, app, DB |
| 02 | [Bốn golden signals](./02-bon-golden-signals.md) | Dashboard trả lời "khoẻ không" trong 10 giây |
| 03 | [Alert đáng tin](./03-alert-dang-tin.md) | Tắt một pod → điện thoại rung sau 2 phút |

---

## Ba thứ đáng nhớ nhất

**Latency trung bình là con số vô nghĩa.** 99 request 10ms + 1 request 5 giây = trung bình 60ms, nghe ổn, trong khi có người đợi 5 giây. Luôn dùng percentile.

**Alert không hành động được thì nên xoá.** Mười alert nhiễu mỗi ngày là ba ngày sau không ai đọc nữa — kể cả cái thật.

**Uptime check phải ở ngoài hạ tầng.** Server sập thì Prometheus chạy trên đó cũng sập, và không ai báo cho bro.

---

## Chuẩn bị

- App Spring Boot đang chạy (sau [module 04](../devops-training/04-deploy-backend/))
- Prometheus + Grafana — đã có sẵn trong `docker-compose.yml`
- `k6` để tạo tải — cũng đã có trong repo

---

⬅️ [Học DevOps](../README.md)
