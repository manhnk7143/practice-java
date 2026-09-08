# CI/CD

> **5 bài · ~4 tiếng** · Định dạng **nhanh**: kết quả đứng đầu bài, lab là thân bài.
> Phục vụ [devops-training](../devops-training/) module **09** và **14**.

---

## Bộ này để làm gì

Sau [module 04](../devops-training/04-deploy-backend/), bro deploy bằng tay: build → `scp` → `ssh` → restart. Mỗi lần sửa một dòng code là lặp lại toàn bộ.

Bộ này biến chuỗi đó thành **một lần `git push`** — và quan trọng hơn, cho bro **quay về bản cũ trong 14 giây** khi bản mới hỏng.

---

## Các bài

| # | Bài | Kết quả sau 30–40 phút |
|---|---|---|
| 00 | [Pipeline đầu tiên](./00-pipeline-dau-tien.md) | Push code → job chạy xanh, tải được jar do máy GitHub build |
| 01 | [Chuyện gì vừa xảy ra](./01-chuyen-gi-vua-xay-ra.md) | Đọc được bất kỳ file CI nào · pipeline 2 stage |
| 02 | [Secret và quyền](./02-secret-va-quyen.md) | Pipeline SSH vào server mà repo không có credential nào |
| 03 | [Deploy tự động](./03-deploy-tu-dong.md) | Push `dev` → site đổi · **đo được** downtime |
| 04 | [Rollback và chiến lược](./04-rollback-va-chien-luoc.md) | Deploy bản hỏng rồi quay về bản cũ trong 14 giây |

---

## Ba thứ đáng nhớ nhất

**Viết script trước, bọc CI sau.** CI chỉ là cái máy gõ hộ những lệnh bro đã biết. Script chạy tay được khi CI hỏng, và debug nhanh hơn nhiều.

**`latest` giết rollback.** Nếu bản cũ và bản mới cùng tên thì không có gì để quay về. Tag theo commit SHA.

**Có script rollback ≠ có khả năng rollback.** Chưa test thì mới chỉ là giả định — và lúc cần dùng là lúc đang hoảng.

---

## Chuẩn bị

- Repo Spring Boot trên GitHub hoặc GitLab
- Server đã xong [module 02–08](../devops-training/) — có app chạy, có domain, có HTTPS
- SSH key riêng cho CI (bài 02 hướng dẫn tạo)

Ví dụ dùng **GitHub Actions**; mỗi bài có ghi chú cú pháp GitLab CI tương đương.

---

⬅️ [Học DevOps](../README.md)
