# Bài 08 — DNS — phân giải tên miền

> **Bộ tài liệu**: Phase 0 → [Networking](./README.md) · **Thời lượng**: ~90 phút (đọc 60 + lab 30)
> **Bài trước**: [Bài 07](./07-bastion-host.md) · **Bài tiếp**: [Bài 09](./09-http-giao-thuc.md)

DNS nằm ở tầng 7 nhưng phải kiểm tra **rất sớm** khi debug — xem lại bảng tra ở [Bài 00](./00-tong-quan-mo-hinh-phan-tang.md). Lý do: hỏng DNS thì mọi tầng trên đều hỏng theo, mà triệu chứng lại không giống lỗi DNS chút nào.

## Học xong bài này bạn sẽ

- Debug được "đổi DNS rồi mà chưa có hiệu lực"
- Biết quy trình đúng khi cần migrate DNS
- Hiểu vì sao app Java vẫn gọi IP cũ dù `dig` đã trả IP mới

---

**Vấn đề bạn sẽ gặp**: Đổi DNS record nhưng mãi không có hiệu lực. Service không kết nối được dù server vẫn chạy. Deploy xong bị "Could not resolve host".

> **Hình dung**: DNS như **danh bạ điện thoại toàn cầu**. Bạn nhớ tên "google.com" (dễ nhớ), DNS tra ra số điện thoại "142.250.185.46" (IP) để gọi. TTL là "hạn sử dụng của tờ danh bạ đã photo" — dù số điện thoại thay đổi, bạn vẫn gọi số cũ cho đến khi tờ danh bạ hết hạn.

## DNS Resolution — Từng bước diễn ra gì

```
Bạn gõ "api.example.com" trên browser:

Bước 0: Kiểm tra /etc/hosts
  → Đây KHÔNG phải cache mà là file override tĩnh, luôn được đọc trước
  → Có khớp → dùng luôn, không hỏi ai cả

Bước 1: Kiểm tra cache local
  → Browser cache (vài giây)
  → OS cache (systemd-resolved)
  → Nếu có → dùng ngay, không cần hỏi ai

Bước 2: Hỏi Recursive Resolver (thường là 8.8.8.8 hoặc của ISP)
  → Resolver cũng có cache
  → Nếu có → trả về ngay

Bước 3: Resolver hỏi Root Nameserver
  → "api.example.com" → TLD là .com
  → Root trả về: "Hỏi a.gtld-servers.net"

Bước 4: Resolver hỏi .com TLD Nameserver
  → Trả về: "Hỏi ns1.cloudflare.com (nameserver của example.com)"

Bước 5: Resolver hỏi Authoritative Nameserver của example.com
  → Trả về: "api.example.com = 10.0.1.100, TTL=300"

Bước 6: Resolver cache kết quả (theo TTL), trả về cho bạn

Toàn bộ: < 100ms lần đầu, ~0ms những lần sau (đã cache)
```

## Các loại record cần biết

```
A       → tên miền  →  IPv4          api.example.com → 10.0.1.100
AAAA    → tên miền  →  IPv6
CNAME   → tên miền  →  tên miền khác  www.example.com → example.com
MX      → mail server
TXT     → text tuỳ ý (xác thực domain, SPF/DKIM cho email)
NS      → nameserver quản lý zone này
```

> **Bẫy CNAME ở apex domain**: chuẩn DNS **cấm** đặt CNAME ở đỉnh zone (`example.com`, không có subdomain), vì apex bắt buộc phải có sẵn record NS và SOA. Nên khi muốn trỏ `example.com` vào một AWS ALB (thứ chỉ cho bạn hostname, không cho IP tĩnh) thì CNAME không dùng được. Giải pháp là record giả lập riêng của từng nhà cung cấp: **ALIAS** (Route 53 gọi là Alias record), **ANAME**, hoặc **CNAME flattening** (Cloudflare). Với `www.example.com` thì CNAME bình thường vẫn tốt.

## Tình huống 1: Đổi DNS record — tại sao chưa có hiệu lực?

```bash
# Kiểm tra TTL hiện tại của record
dig api.example.com +noall +answer
# api.example.com.  300  IN  A  10.0.1.100
#                   ↑
#     Hỏi qua resolver: đây là số giây CÒN LẠI trong cache
#     Hỏi thẳng authoritative: đây là TTL gốc được cấu hình

# Xem record ở authoritative nameserver (bỏ qua cache)
dig api.example.com @ns1.cloudflare.com +noall +answer

# Kiểm tra từ nhiều resolver khác nhau
dig api.example.com @8.8.8.8         # Google DNS
dig api.example.com @1.1.1.1         # Cloudflare DNS
dig api.example.com @9.9.9.9         # Quad9 DNS
```

**Quy trình đúng khi cần migrate DNS**:
```
T-24h: Giảm TTL xuống 60 giây (chờ cache cũ expire)
T-0:   Đổi IP record
T+1m:  Kiểm tra bằng dig
T+5m:  Hầu hết user đã nhận IP mới
T+24h: Tăng TTL trở lại (300-3600)

Không làm bước giảm TTL trước → có thể mất nhiều giờ để rollback nếu lỗi
```

> Lưu ý thêm: kết quả **NXDOMAIN cũng được cache** (theo TTL trong record SOA, gọi là negative caching). Tạo record mới rồi truy cập ngay mà báo không tìm thấy, thì đợi hết negative TTL chứ không phải bạn cấu hình sai.

## Tình huống 2: Ứng dụng Java không nhận IP mới sau khi đổi DNS

Đây là sự cố kinh điển và rất khó đoán nếu không biết trước: **JVM có cache DNS riêng, bỏ qua hoàn toàn TTL của record**.

```
networkaddress.cache.ttl          mặc định 30 giây
                                  (là VĨNH VIỄN nếu chạy có SecurityManager)
networkaddress.cache.negative.ttl mặc định 10 giây
```

Hệ quả: sau khi failover DNS, `dig` trên chính server đó trả về IP mới, mọi service khác đã chuyển sang IP mới, nhưng riêng app Java vẫn đang nã request vào IP cũ đã chết.

```bash
# Cách 1: đặt trong $JAVA_HOME/conf/security/java.security
networkaddress.cache.ttl=5

# Cách 2: system property khi khởi động
java -Dsun.net.inetaddr.ttl=5 -jar app.jar

# Cách 3 (tốt nhất cho app hiện đại): dùng HTTP client có sẵn cơ chế
# refresh DNS theo connection pool, và không giữ connection quá lâu
```

> Bài học tổng quát vượt ra ngoài Java: **runtime và connection pool có thể cache DNS lâu hơn TTL rất nhiều**. Sau mỗi lần đổi DNS, phải kiểm tra ở tầng ứng dụng chứ không chỉ bằng `dig`.

## Tình huống 3: Debug DNS trong container / server

```bash
# Xem server đang dùng DNS nào
cat /etc/resolv.conf
# nameserver 127.0.0.53   → systemd-resolved
# nameserver 10.0.0.2     → VPC DNS (AWS/GCP)
# Dòng này do DHCP ghi vào, không phải ai đó sửa tay — xem [Bài 02](./02-dhcp-nat-va-mang-tren-cloud.md).
# DNS sai bất thường trên cả một subnet → nghi DHCP option set trước tiên.

# Flush DNS cache
systemd-resolve --flush-caches          # Ubuntu 20.04
resolvectl flush-caches                 # Ubuntu 22.04+

# Trace đường đi DNS đầy đủ
dig api.example.com +trace

# Kiểm tra reverse DNS (IP → domain, quan trọng cho email)
dig -x 10.0.1.100

# Kiểm tra MX record (email)
dig example.com MX

# Trong container không có dig/nslookup? Cài nhanh hoặc dùng getent
getent hosts api.example.com
```

> Trong container, `/etc/resolv.conf` **do runtime sinh ra**, không phải copy từ host. Với Kubernetes nó trỏ tới CoreDNS và có thêm `search` domain đặc thù — xem [Bài 13](./13-container-va-kubernetes.md).

## Tình huống 4: /etc/hosts — Override DNS cục bộ

```bash
# /etc/hosts được check TRƯỚC khi hỏi DNS
# Dùng cho: development, testing, bypass DNS

cat /etc/hosts
# 127.0.0.1  localhost
# 10.0.1.100 api.example.com   ← override: api.example.com → IP này

# Dùng cho testing: trỏ production domain về staging server
sudo nano /etc/hosts
# Thêm: 10.0.2.100 api.example.com

# Sau khi test xong nhớ xóa, không để lại!
```

> Với `curl` có cách sạch hơn, không cần sửa file hệ thống — chỉ ảnh hưởng đúng lệnh đó:
> ```bash
> curl --resolve api.example.com:443:10.0.2.100 https://api.example.com/health
> ```
> Rất hợp để test một backend cụ thể phía sau load balancer mà vẫn giữ đúng hostname cho TLS và routing.

---

## Lab 5 — DNS và thứ tự phân giải

```bash
# Trên VM-A
dig example.com +noall +answer        # xem record và TTL
dig example.com +trace | tail -20     # đi từ root nameserver xuống

# /etc/hosts được đọc TRƯỚC DNS — tự chứng minh:
echo "10.0.2.20 myapp.local" | sudo tee -a /etc/hosts
curl http://myapp.local:8080          # trỏ về VM-B, không cần DNS server nào
getent hosts myapp.local              # xem hệ thống phân giải ra gì

# Cách sạch hơn, không sửa file hệ thống:
curl --resolve myapp.local:8080:10.0.2.20 http://myapp.local:8080

# Dọn: xoá dòng vừa thêm trong /etc/hosts
```

**Quan sát được gì**: `dig` **không đọc `/etc/hosts`** (nó hỏi thẳng DNS server), nhưng `curl` và `getent` thì có. Đây là lý do kinh điển của tình huống *"`dig` bảo IP này mà app lại đi vào IP khác"*.

---

## Checklist bài 08

- [ ] Debug được "tại sao đổi DNS mà chưa có hiệu lực"
- [ ] Biết quy trình đúng khi cần migrate DNS (giảm TTL trước)
- [ ] Biết vì sao app Java vẫn gọi IP cũ dù `dig` đã trả về IP mới
- [ ] Biết vì sao không đặt được CNAME ở apex domain, và dùng gì thay thế
- [ ] **Lab 5**: chứng minh `dig` không đọc `/etc/hosts` còn `curl` thì có

---

⬅️ [Bài 07 — Bastion host — cổng vào hạ tầng](./07-bastion-host.md) · [📚 Mục lục](./README.md) · [Bài 09 — HTTP — giao thức](./09-http-giao-thuc.md) ➡️
