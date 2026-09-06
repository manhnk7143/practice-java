# Module 09 — CI/CD cơ bản

> **Module trước**: [08 — Cài SSL](../08-cai-ssl/) · **Module tiếp**: [10 — Deploy bằng Docker](../10-deploy-bang-docker/) · [📚 Mục lục](../README.md)

---

## Mục tiêu

Push code lên nhánh `dev` là **tự động deploy**. Nhánh `main` thì phải bấm nút thủ công.

---

## Yêu cầu

- [ ] Có script `deploy.sh` làm **đúng những gì bạn đang gõ tay** ở module 4 và 5
- [ ] Pipeline CI (GitLab CI hoặc GitHub Actions) SSH vào server và chạy script đó
- [ ] Nhánh `dev` → **deploy tự động**
- [ ] Nhánh `main` → **deploy thủ công** (bấm nút mới chạy)
- [ ] **Không có secret nào trong repo** — dùng CI variables, và không echo ra console
- [ ] Downtime khi deploy **giảm đáng kể** so với cách làm tay

---

## Gợi ý

**Thứ tự làm rất quan trọng — viết script trước, CI sau.** Tác giả cố ý bắt bạn làm vậy để bạn hiểu CI/CD chỉ là *"cái máy gõ hộ những lệnh bạn đã biết"*, không phải phép màu.

Script cần làm gì? Chính là những gì bạn đã làm tay:
- Lấy code/artifact mới
- Cài/cập nhật dependencies
- Build (nếu cần)
- Restart app

Script cho BE và FE sẽ khác nhau.

**Về SSH từ CI**: CI runner cần key riêng để vào server. Nghĩ về nguyên tắc **quyền tối thiểu** — key này nên làm được gì và không nên làm được gì?

**Về zero-downtime** — tác giả đặt đây là thử thách chính:

> *"Có thể khó đạt zero downtime với setup hiện tại. Nhưng hãy tìm cách qua deploy script. Ít nhất hãy giảm downtime nhiều nhất có thể bằng cách pull/install dependencies vào thư mục tạm trước khi restart."*

Ý tưởng: mọi việc **nặng và chậm** (tải, build) làm vào thư mục tạm; việc **đổi sang bản mới** phải nhanh nhất có thể. Với Java, bạn còn một khoảng chết nữa mà Node.js không có — thời gian JVM khởi động. Nghĩ cách xử lý.

---

## Bẫy

- **Echo secret ra console** để debug. Log CI thường ai trong team cũng xem được, và nhiều nơi giữ log rất lâu.
- Script chạy được ở local nhưng fail trong CI vì **shell khác nhau** hoặc **biến môi trường thiếu**. Thêm `set -euo pipefail` vào đầu script.
- Deploy fail giữa chừng để lại trạng thái nửa vời. Nghĩ về việc rollback.
- Với Java: build trong CI thì cần cache Maven repository, không thì mỗi lần build tải lại toàn bộ dependency.

---

## Đọc trước nếu cần

- [Bài 10 — SSH](../../operation-system/phase-0/networking-tu-zero/10-vao-server-ssh.md) — key auth, deploy key, `~/.ssh/config`
- [Bài 12 — Load balancer](../../operation-system/phase-0/networking-tu-zero/12-chia-tai-load-balancer.md) — mục 8: các bước zero-downtime deploy và điều kiện app phải xử lý SIGTERM đúng

---

## Tài liệu tự đọc

- [GitLab CI/CD — Get started](https://docs.gitlab.com/ee/ci/)
- [GitHub Actions — Quickstart](https://docs.github.com/en/actions/quickstart)
- [GitLab CI — Rules and manual jobs](https://docs.gitlab.com/ee/ci/jobs/job_control.html) — cho yêu cầu auto vs manual theo nhánh
- [Bash strict mode](http://redsymbol.net/articles/unofficial-bash-strict-mode/)

---

## Tự đánh giá

- [ ] Sửa một dòng code, push lên `dev` → vài phút sau thấy thay đổi trên site, **không đụng tay**
- [ ] Push lên `main` → pipeline dừng chờ bạn bấm nút
- [ ] `git log -p | grep -iE "password|secret|token"` — sạch
- [ ] Log CI không lộ secret nào
- [ ] Bạn **đo được** downtime khi deploy (dùng `while true; do curl -s -o /dev/null -w "%{http_code}\n" https://domain; sleep 0.5; done` trong lúc deploy)
- [ ] So sánh với con số bạn ghi ở cuối module 8 — nhanh hơn bao nhiêu lần?

---

## Nhật ký

`NHAT-KY.md`
