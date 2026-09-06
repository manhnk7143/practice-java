# Module 05 — Deploy frontend

> **Module trước**: [04 — Deploy backend](../04-deploy-backend/) · **Module tiếp**: [06 — Dựng domain](../06-dung-domain/) · [📚 Mục lục](../README.md)

---

## Mục tiêu

Frontend chạy trên server, và **trình duyệt gọi được backend** — cả phía server lẫn phía client.

---

## Yêu cầu

- [ ] Code frontend được đưa lên server bằng **Git với deploy key read-only** — không dùng token cá nhân
- [ ] Build được trên server (hoặc build local rồi upload artifact)
- [ ] Static files được phục vụ bởi một web server
- [ ] Không xung đột port với backend
- [ ] Truy cập được `http://<ip-server>:<port>` từ trình duyệt
- [ ] **Frontend gọi được backend và hiển thị dữ liệu thật**

---

## Gợi ý

**Về deploy key**: đừng dùng personal access token của bạn trên server. Nếu server bị chiếm, kẻ tấn công có quyền vào **mọi repo** của bạn. Deploy key chỉ đọc được **một repo**. Tìm hiểu Deploy Keys (GitHub) hoặc Project Deploy Tokens (GitLab).

**Yêu cầu khó nhất của module này là dòng cuối** — FE gọi được BE. Tác giả nói thẳng: đây là chỗ bạn sẽ vấp. Ba nguyên nhân thường gặp, xếp theo thứ tự nên kiểm tra:

1. **Địa chỉ backend sai** — FE build ra bundle chạy trong **trình duyệt của user**, không phải trên server. `localhost:8080` trong code FE nghĩa là *máy của user*, không phải server của bạn.
2. **Firewall** chưa mở port của FE hoặc BE.
3. **CORS** — FE ở origin này gọi API ở origin khác thì trình duyệt chặn.

**Về CORS**: bạn sẽ gặp lại nó nặng hơn ở module 7. Ở đây cứ giải quyết cho chạy được, nhưng **đừng dùng `Access-Control-Allow-Origin: *`**. Module 7 sẽ bắt bạn làm cho đúng.

---

## Bẫy

- **Biến môi trường của FE được nhúng vào bundle lúc build**, không phải lúc chạy. Đổi `API_URL` là phải **build lại**, không phải restart. Đây là khác biệt lớn so với backend.
- Build frontend cần Node.js dù backend là Java. Chú ý dung lượng RAM khi build trên VPS nhỏ.
- Serve SPA cần cấu hình fallback về `index.html` cho mọi route, không thì F5 ở trang con là 404.

---

## Đọc trước nếu cần

- [Bài 07 — HTTP](../../operation-system/phase-0/networking-tu-zero/07-ngon-ngu-http.md) — mục 4 CORS: vì sao `curl` không báo lỗi mà browser thì có
- [Bài 05 — Port và bind](../../operation-system/phase-0/networking-tu-zero/05-so-phong-port-va-bind.md)

---

## Tài liệu tự đọc

- [GitHub Deploy Keys](https://docs.github.com/en/authentication/connecting-to-github-with-ssh/managing-deploy-keys)
- [MDN — CORS](https://developer.mozilla.org/en-US/docs/Web/HTTP/CORS) — đọc kỹ phần preflight
- [Nginx — serving static content](https://docs.nginx.com/nginx/admin-guide/web-server/serving-static-content/)

---

## Tự đánh giá

- [ ] Mở trình duyệt vào `http://<ip>:<port>`, thấy giao diện
- [ ] Tab Network của DevTools cho thấy request tới backend **thành công**, không đỏ
- [ ] F5 ở một route con vẫn hiển thị đúng, không 404
- [ ] Bạn giải thích được vì sao `curl` gọi API thành công mà trình duyệt thì bị chặn
- [ ] Server bị reboot, cả FE và BE đều tự lên

---

## Nhật ký

`NHAT-KY.md` — CORS chắc chắn sẽ xuất hiện ở đây, ghi lại triệu chứng và cách bạn hiểu ra.
