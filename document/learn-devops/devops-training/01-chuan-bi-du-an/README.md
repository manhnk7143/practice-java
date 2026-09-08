# Module 01 — Chuẩn bị dự án

> **Module tiếp**: [02 — Dựng server](../02-dung-server/) · [📚 Mục lục](../README.md)
> **Không cần server, không cần domain.** Làm được ngay hôm nay.

---

## Mục tiêu

Có một ứng dụng **3 tầng** chạy được ở local, được tài liệu hoá đủ để người khác hiểu, và viết theo chuẩn **12-Factor App** để những module sau không phải sửa lại.

---

## Yêu cầu

Làm xong module này, bạn phải có:

- [ ] **Backend** là RESTful API, chạy được ở local trên một port riêng
- [ ] **Frontend** là SPA, chạy được ở local trên một port khác
- [ ] **Database** có schema rõ ràng, FE gọi được BE, BE đọc được DB
- [ ] **Tài liệu** cho cả ba tầng: schema DB kèm quan hệ, API docs, mockup UI
- [ ] **Hai repo riêng** cho BE và FE, có gitflow (`main` / `dev` / feature branch)
- [ ] Code tuân theo **12-Factor**, ít nhất là: config qua biến môi trường, log ra stdout, process stateless
- [ ] `.gitignore` sạch — không có secret, không có `target/`, `node_modules/`, `.env`

---

## Gợi ý

**Về ứng dụng**: bạn đã có [`practice-java`](../../../../pom.xml). Việc cần làm là kiểm tra nó có đủ ba tầng chưa và có vi phạm 12-Factor chỗ nào không. Thiếu frontend thì viết một SPA đơn giản — không cần đẹp, cần **gọi được API và hiển thị dữ liệu**.

**Về 12-Factor, ba điều quan trọng nhất cho module sau**:
- Config **không được hard-code** — phải đọc từ biến môi trường. Spring hỗ trợ sẵn, nhưng bạn phải kiểm tra xem có chỗ nào còn cắm cứng `localhost:3306` không.
- Log phải ra **stdout**, không ghi thẳng ra file. Module 12 sẽ cần điều này.
- Process phải **stateless** — không lưu session trong RAM. Module 11 scale lên 3 replica là hỏng ngay nếu vi phạm.

**Về tài liệu**: đừng viết dài. Một file `ARCHITECTURE.md` có sơ đồ 3 tầng, một file `API.md` liệt kê endpoint, một ảnh mockup là đủ. Mục đích là **buộc bạn nghĩ rõ** trước khi deploy, không phải để đẹp.

**Về gitflow**: quan trọng vì module 9 sẽ dùng nhánh để quyết định deploy tự động hay thủ công.

---

## Bẫy riêng của Spring Boot

- **`application.yml` cắm cứng giá trị** là vi phạm 12-Factor phổ biến nhất. Kiểm tra mọi giá trị có thể khác nhau giữa local và production: DB URL, credentials, URL của service ngoài, log level.
- **Profile** (`application-dev.yml`, `application-prod.yml`) tiện nhưng dễ bị lạm dụng — đừng để secret trong file profile rồi commit lên.
- Nếu app đang lưu session trong RAM (`HttpSession` mặc định), ghi lại điều đó vào tài liệu. Module 11 bạn sẽ phải sửa.

---

## Tài liệu tự đọc

- [The Twelve-Factor App](https://12factor.net/) — đọc hết, mỗi mục chỉ 1 trang
- [Gitflow Workflow](https://www.atlassian.com/git/tutorials/comparing-workflows/gitflow-workflow)
- [Spring Boot Externalized Configuration](https://docs.spring.io/spring-boot/reference/features/external-config.html) — thứ tự ưu tiên config, quan trọng cho module 4

---

## Tự đánh giá

Xong module này khi bạn trả lời được:

- [ ] Nếu đổi `DB_HOST` mà **không sửa một dòng code nào**, app có chạy được không?
- [ ] Nếu chạy **hai instance** cùng lúc, user đăng nhập ở instance 1 rồi request rơi vào instance 2 — có bị đăng xuất không?
- [ ] Người khác đọc tài liệu của bạn có dựng lại được hệ thống không?
- [ ] `git log` có commit nào lỡ chứa secret không? (`git log -p | grep -i password`)

---

## Nhật ký

Tạo file `NHAT-KY.md` trong thư mục này. Mỗi lần vướng gì thì ghi 4 dòng: triệu chứng → mình đoán → thật ra là → lần sau nhận ra bằng gì.
