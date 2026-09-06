# Module 02 — Dựng server

> **Module trước**: [01 — Chuẩn bị dự án](../01-chuan-bi-du-an/) · **Module tiếp**: [03 — Cài dependencies](../03-cai-dependencies/) · [📚 Mục lục](../README.md)

---

## Mục tiêu

Một server Ubuntu **sẵn sàng dùng**, đã hardening cơ bản, và bạn **không tự khoá mình ra ngoài** trong lúc làm.

---

## Yêu cầu

- [ ] VPS Ubuntu LTS đang chạy, bạn SSH vào được
- [ ] Có user riêng có quyền `sudo` — **không dùng `root` để quản trị**
- [ ] Đăng nhập **chỉ bằng SSH key**, password auth **tắt hoàn toàn**
- [ ] `root` login **bị tắt**
- [ ] SSH đổi sang port khác (1024–65535)
- [ ] Firewall bật, **chỉ mở** SSH (port mới), HTTP, HTTPS
- [ ] Đã cài bộ công cụ cơ bản: `vim`, `curl`, `wget`, `htop`, `net-tools`
- [ ] **Kiểm chứng firewall thật sự chặn** — không chỉ tin `ufw status`

---

## Gợi ý

**Thứ tự làm rất quan trọng.** Sai thứ tự là mất server, và VPS free tier thì dựng lại mất thời gian. Nguyên tắc: **luôn giữ một terminal đang mở**, mọi thay đổi đều test bằng **terminal thứ hai** trước khi đóng cái cũ.

**Về SSH**: có một lệnh kiểm tra cú pháp config trước khi áp dụng. Tìm nó. Đó là thứ cứu bạn khỏi việc daemon không load được mà phiên hiện tại vẫn sống, khiến bạn không biết mình vừa làm gì.

**Về đổi port SSH**: phải mở port mới trên firewall **trước** khi reload sshd. Và nhớ cloud provider thường có firewall riêng ở tầng hạ tầng — hai lớp, phải mở cả hai.

**Về kiểm chứng firewall**: `ufw status` chỉ nói rule đang tồn tại, không nói nó có hiệu lực. Dùng `telnet` hoặc `nc -zv` **từ máy khác** để kiểm tra thật. Chú ý thời gian chờ trước khi báo lỗi — nó cho bạn biết firewall đang DROP hay REJECT.

**Mẹo phòng thân**: có cách đặt "cầu chì" — hẹn hệ thống tự khôi phục config cũ sau 10 phút nếu bạn không huỷ lệnh. Tìm hiểu lệnh `at`.

---

## Bẫy

- Bật `ufw default deny incoming` mà **chưa** `ufw allow <port SSH>` → phiên hiện tại vẫn sống nhờ stateful, bạn tưởng không sao, đóng terminal là mất server.
- Đổi port SSH mà quên mở trên **cloud firewall** (Security Group) → cùng kết quả.
- Cài đủ thứ linh tinh lên server. Server này sẽ chạy production — càng ít package càng ít bề mặt tấn công.

---

## Đọc trước nếu cần

- [Bài 10 — SSH](../../operation-system/phase-0/networking-tu-zero/10-vao-server-ssh.md) — key auth, `sshd -t`, cầu chì với `at`, cách vào lại khi bị lock out
- [Bài 09 — Firewall](../../operation-system/phase-0/networking-tu-zero/09-nguoi-gac-cong-firewall.md) — thứ tự bật ufw an toàn, DROP vs REJECT

---

## Tài liệu tự đọc

- [15 ways to secure and harden your Linux VPS](https://krystal.io/blog/post/securing-and-hardening-your-vps) — danh sách từ khoá để tự tra
- [How to secure a VPS](https://help.ovhcloud.com/csm/asia-vps-security-tips?id=kb_article_view&sysparm_article=KB0047695) — hướng dẫn chi tiết hơn
- [vps-harden script](https://github.com/akcryptoguy/vps-harden) — script all-in-one. **Đọc hiểu từng dòng trước khi chạy**, đừng chạy mù

---

## Tự đánh giá

- [ ] Từ máy khác, `ssh root@<ip>` **thất bại**
- [ ] `ssh -o PreferredAuthentications=password <user>@<ip>` **thất bại**
- [ ] `nc -zv <ip> 22` timeout (đã đổi port), `nc -zv <ip> <port mới>` thành công
- [ ] Bạn giải thích được vì sao `nc` tới port bị chặn phải **chờ rất lâu** thay vì báo lỗi ngay
- [ ] Reboot server, mọi thứ vẫn như cũ

---

## Nhật ký

Ghi vào `NHAT-KY.md`. Module này rất dễ có sự cố — đó là chuyện tốt.
