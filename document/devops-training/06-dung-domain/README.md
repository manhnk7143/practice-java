# Module 06 — Dựng domain

> **Module trước**: [05 — Deploy frontend](../05-deploy-frontend/) · **Module tiếp**: [07 — Reverse proxy](../07-reverse-proxy/) · [📚 Mục lục](../README.md)

---

## Mục tiêu

Đăng ký một domain **thật**, trỏ nó về server của bạn, và truy cập được app bằng tên miền thay vì IP.

---

## Yêu cầu

- [ ] Đã mua domain từ registrar cho phép **đổi nameserver**
- [ ] Nameserver đã trỏ về Cloudflare
- [ ] Có A record trỏ domain về IP server
- [ ] Truy cập được cả frontend và backend bằng tên miền
- [ ] **Proxy mode của Cloudflare đang TẮT** (chế độ DNS only)

---

## Gợi ý

**Về registrar**: đừng mua ở nơi không cho đổi NS record. Bạn cần toàn quyền quản lý DNS. Namecheap, Cloudflare, Matbao đều được.

**Vì sao dùng Cloudflare làm DNS**: miễn phí, nhanh, có nhiều tính năng sẽ dùng sau. Bạn giữ domain ở registrar nào cũng được, chỉ cần trỏ NS về Cloudflare.

**Vì sao TẮT Proxy mode ở module này**: bật Proxy nghĩa là Cloudflare đứng giữa bạn và user — nó che IP server, tự cấp SSL, cache nội dung. Nghe hay, nhưng nó sẽ **che mất** những thứ bạn cần thấy ở module 7 và 8. Học xong hai module đó rồi hãy bật.

**Về thời gian chờ**: đổi NS record có thể mất tới 24 giờ để lan ra toàn cầu. Đừng hoảng nếu chưa thấy ngay. Có công cụ để kiểm tra tiến độ lan truyền — tìm chúng.

**Mẹo trước khi đổi**: nếu bạn định đổi IP hoặc rollback, hãy nghĩ về TTL **trước khi** đổi, không phải sau.

---

## Bẫy

- Nhầm giữa **A record** và **CNAME record**. Và có một quy tắc về việc **không đặt được CNAME ở apex domain** — bạn sẽ đụng nó nếu dùng ALB hoặc dịch vụ chỉ cho hostname.
- Đổi record rồi test ngay, thấy vẫn ra IP cũ, tưởng làm sai. Rất có thể chỉ là cache.
- Quên rằng `dig` và trình duyệt của bạn có thể cho hai kết quả khác nhau.

---

## Đọc trước nếu cần

- [Bài 04 — DNS](../../operation-system/phase-0/networking-tu-zero/04-danh-ba-dns.md) — TTL, các loại record, quy trình migrate DNS, bẫy CNAME apex, negative caching

---

## Tài liệu tự đọc

- [Cloudflare — Change your nameservers](https://developers.cloudflare.com/dns/zone-setups/full-setup/setup/)
- [Cloudflare — DNS record types](https://developers.cloudflare.com/dns/manage-dns-records/reference/dns-record-types/)
- [Cloudflare Proxy status](https://developers.cloudflare.com/dns/proxy-status/) — đọc để hiểu vì sao module này tắt nó

---

## Tự đánh giá

- [ ] `dig <domain> +short` trả về đúng IP server của bạn
- [ ] `dig <domain> @8.8.8.8` và `@1.1.1.1` đều ra đúng — không chỉ máy bạn
- [ ] Trình duyệt vào `http://<domain>:<port>` thấy app
- [ ] Bạn đọc được TTL của record và biết nếu đổi IP thì bao lâu mới có hiệu lực toàn cầu
- [ ] Bạn giải thích được vì sao chưa nên bật Proxy mode

---

## Nhật ký

`NHAT-KY.md`
