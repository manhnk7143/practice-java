# Bài 04 — Danh bạ: DNS

> **Bộ tài liệu**: [Networking document](./README.md) · **Thời lượng**: ~90 phút (đọc 55 + lab 35)
> **Bài trước**: [Bài 03 — Ra khỏi nhà: routing, gateway, NAT](./03-ra-khoi-nha-routing-nat.md) · **Bài tiếp**: [Bài 05 — Số phòng: port, socket và bind address](./05-so-phong-port-va-bind.md)
>
> **Lab**: 💻 chạy trọn trên máy bạn.

---

## Câu hỏi mở đầu

Bạn đổi DNS record trỏ `api.example.com` sang server mới. Hai tiếng sau, **một nửa người dùng vẫn vào server cũ**.

**Bạn đã làm đúng thao tác. Vậy ai đang giữ thông tin cũ, và giữ tới bao giờ?**

Câu hỏi thứ hai còn khó chịu hơn: bạn chạy `dig` ngay trên server đó, nó trả về IP mới hoàn toàn chính xác. Nhưng ứng dụng Java chạy trên **chính máy đó** vẫn nã request vào IP cũ đã chết.

**`dig` và app cùng một máy, sao lại thấy hai kết quả khác nhau?**

---

## Chỗ này nằm đâu trong hệ thống bưu chính

> DNS là **cuốn danh bạ / tổng đài 1080**. Bạn nhớ tên công ty, tổng đài tra ra địa chỉ. Nhưng đây là cuốn danh bạ **phân tán toàn cầu** — không ai sở hữu toàn bộ nó — và mỗi bản photo đều có **hạn sử dụng**.
>
> → Bài này trả lời câu hỏi **AI?** — và là **bước 1** trong [hành trình lá thư](./00-cau-hoi-mo-dau-va-ban-do.md#4-hành-trình-một-lá-thư). Chưa xong bước này thì không có bước nào sau cả.

---

## Học xong bài này bạn sẽ

- Debug được "đổi DNS rồi mà chưa có hiệu lực" — và biết phải đợi bao lâu
- Biết quy trình đúng khi cần chuyển server: **hạ TTL trước**
- Hiểu vì sao app Java vẫn gọi IP cũ dù `dig` đã trả IP mới
- Biết dùng `/etc/hosts` và `curl --resolve` để test trước khi đổi DNS thật

---

## 1. Cấu trúc tên miền — đọc từ PHẢI sang TRÁI

```
       www  .  google  .  com  .
        │       │         │    │
        │       │         │    └─ Root (dấu chấm ẩn, thường không viết)
        │       │         └────── TLD (Top-Level Domain)
        │       └──────────────── Domain (tên bạn mua)
        └──────────────────────── Subdomain (bạn tự tạo, miễn phí)
```

**Ẩn dụ địa chỉ**: `Việt Nam → Hà Nội → Cầu Giấy → Số 5`. Đọc ngược từ rộng tới hẹp.

Hiểu chiều đọc này rất quan trọng, vì **quá trình tra cứu cũng đi đúng chiều đó**: hỏi root trước, rồi `.com`, rồi mới tới `google.com`.

---

## 2. Quá trình phân giải — từng bước diễn ra gì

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

> **Điểm quan trọng**: bạn chỉ hỏi **một câu**. Resolver đi hỏi ba nơi hộ bạn. Đây gọi là **recursive query** — và cũng là lý do bước 0 và 1 quan trọng đến thế: nếu cache có sẵn thì cả chuỗi ba chặng kia không xảy ra chút nào.

Nhớ lại [Bài 02](./02-hang-xom-mac-arp-dhcp.md): **địa chỉ của resolver ở bước 2 là do DHCP cấp cho bạn.** Đó là lý do DNS hỏng đồng loạt cả một mạng thì phải nghi DHCP trước.

---

## 3. Các loại bản ghi cần biết

```
A       → tên miền  →  IPv4          api.example.com → 10.0.1.100
AAAA    → tên miền  →  IPv6
CNAME   → tên miền  →  tên miền khác  www.example.com → example.com
MX      → mail server
TXT     → text tuỳ ý (xác thực domain, SPF/DKIM cho email)
NS      → nameserver quản lý zone này
```

> **Bẫy CNAME ở apex domain**: chuẩn DNS **cấm** đặt CNAME ở đỉnh zone (`example.com`, không có subdomain), vì apex bắt buộc phải có sẵn record NS và SOA. Nên khi muốn trỏ `example.com` vào một AWS ALB (thứ chỉ cho bạn hostname, không cho IP tĩnh) thì CNAME không dùng được. Giải pháp là record giả lập riêng của từng nhà cung cấp: **ALIAS** (Route 53 gọi là Alias record), **ANAME**, hoặc **CNAME flattening** (Cloudflare). Với `www.example.com` thì CNAME bình thường vẫn tốt.

---

## 4. TTL và cache — con dao hai lưỡi

Mỗi bản ghi có **TTL (Time To Live)** — thời gian được phép cache, tính bằng giây.

| TTL | Ưu | Nhược |
|---|---|---|
| Cao (86400 = 1 ngày) | Nhanh, ít tải lên DNS server | **Đổi IP thì cả ngày sau người dùng mới thấy** |
| Thấp (60 giây) | Đổi IP là có hiệu lực gần như ngay | Tải lên DNS server cao hơn |

**Đây chính là câu trả lời cho câu hỏi mở đầu.** Bạn đã đổi record đúng, nhưng hàng nghìn resolver trên đường vẫn đang giữ bản photo cũ — và chúng chỉ hỏi lại khi hết hạn.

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

### Quy trình đúng khi cần migrate DNS

```
T-24h: Giảm TTL xuống 60 giây (chờ cache cũ expire)
T-0:   Đổi IP record
T+1m:  Kiểm tra bằng dig
T+5m:  Hầu hết user đã nhận IP mới
T+24h: Tăng TTL trở lại (300-3600)

Không làm bước giảm TTL trước → có thể mất nhiều giờ để rollback nếu lỗi
```

> **Đọc kỹ dòng cuối.** Rủi ro lớn nhất không phải là "đổi chậm có hiệu lực" — mà là **không rollback nhanh được khi server mới có vấn đề**. TTL cao biến một sự cố 5 phút thành một sự cố cả ngày.

> Lưu ý thêm: kết quả **NXDOMAIN cũng được cache** (theo TTL trong record SOA, gọi là negative caching). Tạo record mới rồi truy cập ngay mà báo không tìm thấy, thì đợi hết negative TTL chứ không phải bạn cấu hình sai.

---

## 5. Vì sao app Java vẫn gọi IP cũ dù `dig` đã đúng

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

> **Bài học tổng quát vượt ra ngoài Java**: **runtime và connection pool có thể cache DNS lâu hơn TTL rất nhiều**. Sau mỗi lần đổi DNS, phải kiểm tra ở tầng ứng dụng chứ không chỉ bằng `dig`.
>
> Đây là câu trả lời cho câu hỏi mở đầu thứ hai: `dig` là một tiến trình riêng, hỏi thẳng resolver mỗi lần chạy. App Java là một tiến trình sống lâu, **nhớ kết quả trong bộ nhớ của chính nó** và không ai bảo nó quên đi cả.

---

## 6. Debug DNS trên server và trong container

```bash
# Xem server đang dùng DNS nào
cat /etc/resolv.conf
# nameserver 127.0.0.53   → systemd-resolved
# nameserver 10.0.0.2     → VPC DNS (AWS/GCP)
# Dòng này do DHCP ghi vào, không phải ai đó sửa tay — xem Bài 02.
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

> Trong container, `/etc/resolv.conf` **do runtime sinh ra**, không phải copy từ host. Với Kubernetes nó trỏ tới CoreDNS và có thêm `search` domain đặc thù — xem Bài 16.

---

## 7. `/etc/hosts` — override DNS cục bộ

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

## 🔬 LAB — Tra cứu DNS bằng tay

💻 *Chạy trên máy bạn.*

```bash
sudo apt install -y dnsutils     # để có lệnh dig
```

### Bước 1 — Tra cơ bản và đọc kết quả

```bash
dig google.com
```

**Giải mã output** — chú ý ba phần:

```
;; QUESTION SECTION:
;google.com.            IN  A              ← câu hỏi bạn gửi đi

;; ANSWER SECTION:
google.com.     212     IN  A   142.250.190.78
                 ↑                    ↑
              TTL còn lại (giây)    câu trả lời

;; Query time: 24 msec                    ← mất bao lâu
;; SERVER: 192.168.1.1#53                 ← ai trả lời (chính là resolver ở bước 2)
```

### Bước 2 — Nhìn thấy cache hoạt động

```bash
dig google.com | grep -E "Query time|IN.*A"
# Chạy lại NGAY LẬP TỨC:
dig google.com | grep -E "Query time|IN.*A"
```

**💡 Nhận ra điều gì chưa?** Lần hai nhanh hơn hẳn (24ms → 0ms) và **TTL đã giảm xuống**. Không ai đi hỏi lại root server cả — resolver trả lời từ trí nhớ. Đây chính là thứ đang giữ IP cũ trong câu hỏi mở đầu của bài.

### Bước 3 — Xem toàn bộ hành trình 5 chặng

```bash
dig +trace google.com
```

Bạn sẽ thấy đúng chuỗi ở mục 2: Root → TLD `.com` → Authoritative của Google.

**💡 Đây là lab quan trọng nhất của bài** — nó biến sơ đồ 6 bước thành thứ nhìn thấy được. Chú ý mỗi chặng đều **không trả lời câu hỏi**, chỉ nói *"đi hỏi chỗ này"*, cho tới chặng cuối.

### Bước 4 — Tra từng loại bản ghi

```bash
dig google.com A          # IPv4
dig google.com AAAA       # IPv6
dig google.com MX         # mail server
dig google.com NS         # ai quản lý
dig google.com TXT        # ghi chú
dig -x 8.8.8.8            # reverse: IP → tên
```

### Bước 5 — So sánh các resolver

```bash
time dig @8.8.8.8 github.com +short     # Google DNS
time dig @1.1.1.1 github.com +short     # Cloudflare DNS
time dig @$(ip route | awk '/^default/ {print $3; exit}') github.com +short   # router nhà bạn
```

**💡 Có thể kết quả IP khác nhau — không phải lỗi.** Các site lớn dùng CDN và trả về IP gần bạn nhất. Đây cũng là lý do "so sánh IP giữa hai máy" không phải cách hay để kiểm tra DNS đúng hay sai.

### Bước 6 — Chứng minh `/etc/hosts` được đọc trước

```bash
echo "127.0.0.1  my-app.local" | sudo tee -a /etc/hosts

getent hosts my-app.local     # → 127.0.0.1, hệ thống phân giải được
dig my-app.local +short       # → TRỐNG!
```

**💡 Đây là bẫy kinh điển**: `dig` **không đọc `/etc/hosts`** — nó hỏi thẳng DNS server. Còn `curl`, `ping`, và ứng dụng của bạn thì **có** đọc.

Đó là lý do của tình huống *"`dig` bảo IP này mà app lại đi vào IP khác"* — hai bên hỏi hai nguồn khác nhau.

```bash
# Cách sạch hơn, không sửa file hệ thống:
curl -s --resolve my-app.local:80:127.0.0.1 http://my-app.local/ -o /dev/null -w "%{http_code}\n"

# Dọn dẹp
sudo sed -i '/my-app.local/d' /etc/hosts
```

---

## Sai lầm kinh điển

> **1. Đổi DNS xong kiểm tra bằng `dig` trên máy mình rồi kết luận "xong rồi".**
> Máy bạn chỉ là **một** resolver trong hàng nghìn. Phải kiểm tra ít nhất `@8.8.8.8` và `@1.1.1.1`, và quan trọng hơn — kiểm tra ở **tầng ứng dụng** vì runtime có cache riêng (mục 5).

> **2. Không hạ TTL trước khi chuyển server.**
> Đây là lỗi quy trình đắt nhất trong bài. Hạ TTL trước 24 giờ tốn của bạn một dòng cấu hình; không hạ có thể tốn cả ngày outage vì không rollback nhanh được.

> **3. Sửa `/etc/hosts` để test rồi quên xoá.**
> Vài tuần sau, máy bạn là máy duy nhất trên đời trỏ domain đó về một IP đã chết, và bạn sẽ debug rất lâu trước khi nghĩ tới file đó. Dùng `curl --resolve` thay thế bất cứ khi nào có thể.

---

## Tự kiểm tra

> Tự trả lời **trước** khi mở đáp án. Cuối mỗi đáp án có ghi mục để bạn quay lại đọc nếu chưa chắc.

**1.** Tên miền được đọc theo chiều nào? Trong `www.google.com`, đâu là TLD, đâu là phần bạn mua, đâu là phần bạn tự tạo miễn phí?

<details>
<summary>Đáp án</summary>

Đọc **từ PHẢI sang TRÁI**, từ rộng tới hẹp — giống `Việt Nam → Hà Nội → Cầu Giấy → Số 5`.

```
       www  .  google  .  com  .
        │       │         │    └─ Root (dấu chấm ẩn)
        │       │         └────── TLD (Top-Level Domain)
        │       └──────────────── Domain — phần bạn MUA
        └──────────────────────── Subdomain — bạn tự tạo, MIỄN PHÍ
```

Hiểu chiều đọc này quan trọng vì **quá trình tra cứu cũng đi đúng chiều đó**: hỏi root trước, rồi `.com`, rồi mới tới `google.com`. *(Mục 1)*
</details>

**2.** Kể các chặng của quá trình phân giải DNS. Hai bước nào có thể khiến **toàn bộ** phần còn lại không xảy ra?

<details>
<summary>Đáp án</summary>

```
Bước 0: /etc/hosts          ← file override tĩnh, LUÔN đọc trước
Bước 1: cache local         ← browser + OS
Bước 2: hỏi recursive resolver
Bước 3: resolver → Root Nameserver      ("hỏi TLD .com đi")
Bước 4: resolver → TLD .com             ("hỏi ns1.google.com")
Bước 5: resolver → Authoritative        ("142.250.190.78, TTL=300")
Bước 6: resolver cache lại, trả về cho bạn
```

**Bước 0 và 1** có thể khiến cả chuỗi ba chặng kia không xảy ra chút nào — nếu có sẵn kết quả thì dừng luôn.

Đó cũng là lý do bước 0 gây ra sự cố kinh điển: một dòng cũ trong `/etc/hosts` khiến máy bạn là máy duy nhất trên đời trỏ sai. *(Mục 2)*
</details>

**3.** Bạn chỉ hỏi **một** câu nhưng resolver đi hỏi **ba** nơi. Cơ chế đó tên là gì, và ai chịu công sức?

<details>
<summary>Đáp án</summary>

Gọi là **recursive query**. Resolver (thường là router nhà bạn hoặc `8.8.8.8`) chịu toàn bộ công sức đi hỏi hộ.

Đây là lý do resolver phải có **cache mạnh** — nó phục vụ hàng nghìn client, và nếu mỗi câu hỏi đều đi ba chặng thì root server sẽ sập.

Nhớ thêm: **địa chỉ của resolver này do DHCP cấp** cho bạn ([Bài 02](./02-hang-xom-mac-arp-dhcp.md)) — nên DNS hỏng đồng loạt cả một mạng thì phải nghi DHCP trước. *(Mục 2)*
</details>

**4.** Phân biệt các record: A · AAAA · CNAME · MX · NS · TXT.

<details>
<summary>Đáp án</summary>

| Record | Ánh xạ | Ví dụ |
|---|---|---|
| **A** | tên → **IPv4** | `api.example.com → 10.0.1.100` |
| **AAAA** | tên → **IPv6** | `→ 2404:6800::200e` |
| **CNAME** | tên → **tên khác** (bí danh) | `www.abc.com → abc.com` |
| **MX** | máy chủ **nhận email** | `gmail-smtp-in.l.google.com` |
| **NS** | **ai quản lý** zone này | `ns1.google.com` |
| **TXT** | text tuỳ ý | xác thực domain, SPF/DKIM |

*(Mục 3)*
</details>

**5.** Vì sao **không** đặt được CNAME cho `example.com` (không có `www`)? Dùng gì thay thế?

<details>
<summary>Đáp án</summary>

Vì chuẩn DNS quy định đỉnh zone (**apex**) **bắt buộc** phải có sẵn record `NS` và `SOA`, mà CNAME thì **không được phép tồn tại cùng bất kỳ record nào khác** trên cùng một tên.

Hệ quả thực tế: muốn trỏ `example.com` vào một AWS ALB — thứ chỉ cho bạn hostname chứ không cho IP tĩnh — thì CNAME không dùng được.

Thay bằng record giả lập riêng của từng nhà cung cấp:
- **ALIAS** (Route 53 gọi là Alias record)
- **ANAME**
- **CNAME flattening** (Cloudflare)

Còn `www.example.com` không phải apex nên CNAME bình thường vẫn tốt. *(Mục 3)*
</details>

**6.** Bạn đổi record lúc 10:00, TTL đang là 3600. Đến mấy giờ thì **chắc chắn** mọi người đã thấy IP mới?

<details>
<summary>Đáp án</summary>

**11:00** — sau đúng một khoảng TTL đầy đủ.

Lý do: một resolver có thể vừa cache lại record cũ lúc 9:59, và nó có quyền giữ tới 10:59. Bạn không biết resolver nào hỏi lúc nào, nên phải giả định trường hợp xấu nhất.

Đây chính là lý do quy trình migrate bắt đầu bằng **hạ TTL trước 24 giờ**: để cửa sổ bất định đó thu lại còn 60 giây. *(Mục 4)*
</details>

**7.** Viết ra quy trình 5 mốc khi cần chuyển DNS sang server mới. Rủi ro **lớn nhất** nếu bỏ qua bước đầu là gì?

<details>
<summary>Đáp án</summary>

```
T-24h: Giảm TTL xuống 60 giây (chờ cache cũ expire)
T-0:   Đổi IP record
T+1m:  Kiểm tra bằng dig
T+5m:  Hầu hết user đã nhận IP mới
T+24h: Tăng TTL trở lại (300-3600)
```

**Rủi ro lớn nhất không phải là "đổi chậm có hiệu lực"** — mà là **không rollback nhanh được** khi server mới có vấn đề.

TTL cao biến một sự cố 5 phút thành một sự cố cả ngày: bạn phát hiện lỗi sau 10 phút, đổi record về cũ ngay, nhưng vẫn phải đợi hết TTL thì user mới quay lại được. *(Mục 4)*
</details>

**8.** Bạn tạo record mới rồi truy cập ngay, nhận `NXDOMAIN`. Bạn cấu hình sai hay chuyện gì khác?

<details>
<summary>Đáp án</summary>

Rất có thể bạn **không sai gì cả** — đó là **negative caching**.

Kết quả `NXDOMAIN` cũng được cache, theo TTL ghi trong record **SOA** của zone. Nếu trước đó có ai (kể cả chính bạn) đã hỏi tên này khi nó chưa tồn tại, resolver đã nhớ "không có" và giữ câu trả lời đó một thời gian.

Cách xử lý: đợi hết negative TTL, hoặc hỏi thẳng authoritative nameserver để bỏ qua cache:
```bash
dig api.example.com @ns1.cloudflare.com
``` *(Mục 4)*
</details>

**9.** `dig` trả về IP mới, nhưng ứng dụng vẫn gọi IP cũ. Kể **ba** nguyên nhân có thể.

<details>
<summary>Đáp án</summary>

1. **Runtime cache DNS riêng.** JVM mặc định `networkaddress.cache.ttl = 30` giây — và là **vĩnh viễn** nếu chạy có SecurityManager. Nhiều HTTP client cũng giữ IP đã resolve rất lâu.
2. **Connection pool đang giữ kết nối cũ.** Kết nối TCP đã mở tới IP cũ vẫn được tái dùng, không ai resolve lại. DNS mới chỉ áp dụng cho kết nối **mới**.
3. **`/etc/hosts` có dòng override** mà bạn quên.

Bài học tổng quát: `dig` là tiến trình riêng, hỏi resolver mỗi lần chạy. App là tiến trình sống lâu, **nhớ kết quả trong bộ nhớ của chính nó** và không ai bảo nó quên đi cả.

→ Sau mỗi lần đổi DNS, phải kiểm tra ở **tầng ứng dụng**, không chỉ bằng `dig`. *(Mục 5)*
</details>

**10.** Kể ba cách chỉnh DNS cache của JVM, và cách nào là tốt nhất cho app hiện đại?

<details>
<summary>Đáp án</summary>

```bash
# Cách 1: đặt trong $JAVA_HOME/conf/security/java.security
networkaddress.cache.ttl=5

# Cách 2: system property khi khởi động
java -Dsun.net.inetaddr.ttl=5 -jar app.jar

# Cách 3 (TỐT NHẤT): dùng HTTP client có sẵn cơ chế refresh DNS
#          theo connection pool, và không giữ connection quá lâu
```

**Cách 3 tốt nhất** vì nó xử lý cả nguyên nhân thứ hai ở câu trên — connection pool giữ kết nối cũ. Chỉnh TTL của JVM mà pool vẫn giữ kết nối tới IP chết thì cũng vô ích. *(Mục 5)*
</details>

**11.** `/etc/resolv.conf` của server chứa `nameserver 10.0.0.2`. Dòng này từ đâu ra? Nếu cả subnet cùng hỏng DNS thì nghi gì?

<details>
<summary>Đáp án</summary>

Dòng đó **do DHCP ghi vào**, không phải ai đó sửa tay ([Bài 02](./02-hang-xom-mac-arp-dhcp.md)).

Nếu **cả một subnet** cùng hỏng DNS → nghi **DHCP option set** (trên AWS) hoặc cấu hình DHCP server trước tiên. Hỏng đồng loạt thì nghi nguồn chung.

Nếu chỉ **một máy** hỏng → mới nghi cấu hình riêng của máy đó, hoặc `/etc/hosts`. *(Mục 6)*
</details>

**12.** Vì sao `dig` và `curl` có thể cho ra hai kết quả khác nhau cho cùng một tên miền?

<details>
<summary>Đáp án</summary>

Vì **`dig` không đọc `/etc/hosts`** — nó hỏi thẳng DNS server. Còn `curl`, `ping`, `getent` và ứng dụng của bạn thì **có** đọc.

Đây là nguyên nhân của tình huống kinh điển: *"`dig` bảo IP này mà app lại đi vào IP khác"*. Hai bên hỏi hai nguồn khác nhau.

Kiểm chứng nhanh:
```bash
dig myapp.local +short       # trống
getent hosts myapp.local     # ra IP trong /etc/hosts
``` *(Mục 7 · Lab bước 6)*
</details>

**13.** Bạn muốn test một backend cụ thể phía sau load balancer mà vẫn giữ đúng hostname cho TLS. Dùng cách nào, và vì sao tốt hơn sửa `/etc/hosts`?

<details>
<summary>Đáp án</summary>

```bash
curl --resolve api.example.com:443:10.0.2.100 https://api.example.com/health
```

Tốt hơn vì:
- **Chỉ ảnh hưởng đúng lệnh đó** — không đụng vào file hệ thống, không ảnh hưởng process khác.
- **Không để lại rác.** Sửa `/etc/hosts` rồi quên xoá là sự cố kinh điển: vài tuần sau máy bạn là máy duy nhất trỏ domain đó về một IP đã chết.
- Vẫn **giữ nguyên hostname** nên TLS SNI và routing theo `Host` header đều đúng (Bài 07, Bài 08).

*(Mục 7)*
</details>

## Checklist bài 04

- [ ] Kể được các chặng phân giải DNS, và vì sao bước 0 và 1 quan trọng nhất
- [ ] Phân biệt A, AAAA, CNAME, MX, NS, TXT
- [ ] Giải thích được TTL và tính được khi nào chắc chắn mọi người thấy IP mới
- [ ] Biết quy trình đúng khi cần migrate DNS (hạ TTL trước)
- [ ] Biết vì sao app Java vẫn gọi IP cũ dù `dig` đã trả về IP mới
- [ ] Biết vì sao không đặt được CNAME ở apex domain, và dùng gì thay thế
- [ ] Biết `nameserver` trong `/etc/resolv.conf` từ đâu ra
- [ ] Dùng được `curl --resolve` thay cho sửa `/etc/hosts`
- [ ] **Lab**: chứng minh `dig` không đọc `/etc/hosts` còn `getent`/`curl` thì có
- [ ] **Lab**: chạy `dig +trace` và chỉ ra từng chặng root → TLD → authoritative

---

⬅️ [Bài 03 — Ra khỏi nhà: routing, gateway, NAT](./03-ra-khoi-nha-routing-nat.md) · [📚 Mục lục](./README.md) · [Bài 05 — Số phòng: port, socket và bind address](./05-so-phong-port-va-bind.md) ➡️
