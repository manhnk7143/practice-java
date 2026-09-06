# Bài 01 — IP, CIDR và định tuyến

> **Bộ tài liệu**: Phase 0 → [Networking](./README.md) · **Thời lượng**: ~90 phút (đọc 60 + lab 30)
> **Bài trước**: [Bài 00](./00-tong-quan-mo-hinh-phan-tang.md) · **Bài tiếp**: [Bài 02](./02-dhcp-nat-va-mang-tren-cloud.md)

Bài này là **tầng 3** trong bản đồ ở [Bài 00](./00-tong-quan-mo-hinh-phan-tang.md). Không nắm chắc phần này thì mọi thứ về sau chỉ là copy-paste config.

## Học xong bài này bạn sẽ

- Đọc được mọi CIDR gặp trong Terraform, Security Group, Kubernetes
- Chia được dải địa chỉ cho nhiều môi trường mà không chồng lấn
- Đọc `ip route` và giải thích được kernel chọn đường đi thế nào
- Hiểu bind address — nguyên nhân số một của "Connection refused"

---

**Vấn đề bạn sẽ gặp**: Bạn mở file Terraform thấy `cidr_block = "10.0.0.0/16"`, mở Security Group thấy `source: 10.0.1.0/24`, mở Kubernetes thấy `podCIDR: 10.244.1.0/24`. Không hiểu mấy con số này thì mọi thứ về sau chỉ là copy-paste.

> **Hình dung**: IP là **địa chỉ nhà**. Subnet mask là ranh giới **khu phố** — nhà trong cùng khu phố nói chuyện trực tiếp với nhau, ra khỏi khu phố phải đi qua cổng (gateway). CIDR (`/24`) chỉ là cách ghi gọn xem khu phố đó rộng bao nhiêu.

## Đọc CIDR trong 30 giây

IPv4 có 32 bit. Số sau dấu `/` là **số bit dành cho phần mạng**, phần còn lại dành cho host.

```
10.0.1.50/24
         ↑
  24 bit đầu = phần mạng (10.0.1)
   8 bit cuối = phần host (.50) → 2^8 = 256 địa chỉ

Dải: 10.0.1.0  →  10.0.1.255
     ↑ network address (không gán cho máy)
                    ↑ broadcast (không gán cho máy)
     → dùng được 254 địa chỉ
```

Bảng tra nhanh — chỉ cần nhớ mấy dòng này:

```
/32  → 1 địa chỉ         (dùng khi chỉ định đúng 1 máy trong firewall rule)
/24  → 256 địa chỉ       (subnet phổ biến nhất)
/16  → 65.536 địa chỉ    (cỡ 1 VPC)
/8   → 16 triệu địa chỉ
/0   → tất cả mọi địa chỉ (0.0.0.0/0 = "toàn bộ internet")

Quy tắc: /số càng nhỏ → mạng càng rộng
```

> **Hai giá trị gặp hằng ngày trong DevOps**:
> `0.0.0.0/0` trong Security Group nghĩa là **mở cho cả internet** — thấy nó ở rule port 22 hay 3306 là phải giật mình.
> `10.0.1.50/32` nghĩa là **đúng một máy duy nhất** — dùng khi whitelist chính xác.

## Private IP — vì sao server nội bộ không có IP public

Ba dải này được quy ước là **private** (RFC 1918), không bao giờ định tuyến ra internet:

```
10.0.0.0/8        → 10.0.0.0    - 10.255.255.255    (hay dùng nhất cho VPC)
172.16.0.0/12     → 172.16.0.0  - 172.31.255.255    (Docker mặc định dùng dải này)
192.168.0.0/16    → 192.168.0.0 - 192.168.255.255   (mạng gia đình, router wifi)
```

Vài dải đặc biệt khác cũng nên biết:

```
127.0.0.0/8       → loopback, chỉ chính máy đó (127.0.0.1 = localhost)
169.254.0.0/16    → link-local
  169.254.169.254 → metadata endpoint của AWS/GCP/Azure
                    (từ trong EC2 curl vào đây lấy được IAM credentials
                     → cũng chính là mục tiêu của lỗ hổng SSRF)
```

## Chia dải địa chỉ — quyết định gần như không sửa được

**Vấn đề bạn sẽ gặp**: Sáu tháng sau, công ty mua lại một hệ thống khác và cần nối hai VPC lại. Cả hai đều dùng `10.0.0.0/16`. **Không nối được** — VPC peering từ chối thẳng khi CIDR chồng lấn, và bạn **không đổi được CIDR của một VPC đang chạy**. Chỉ còn cách dựng lại từ đầu rồi migrate toàn bộ.

Đọc CIDR là kỹ năng của dev. **Chia CIDR là kỹ năng của DevOps** — và đây là một trong số rất ít quyết định hạ tầng không có nút undo.

**Ba nguyên tắc**:

```
1. Mỗi môi trường / mỗi region một dải RIÊNG, không bao giờ trùng nhau
   → sớm muộn cũng phải peering, VPN, hoặc Transit Gateway

2. Chừa chỗ trống giữa các dải — chắc chắn sẽ phải thêm subnet
   → subnet đã tạo thì KHÔNG mở rộng được, chỉ tạo thêm cái mới

3. Tránh 172.17.0.0/16 (Docker mặc định) và 192.168.0.0/16 (wifi nhà, VPN)
   → trùng là dev bật VPN vào thì mất mạng, hoặc container không gọi ra được
```

Một cách chia dùng được ngay, chỉ cần đổi tên cho hợp công ty:

```
10.0.0.0/8  — không gian của toàn công ty
│
├── 10.0.0.0/16    prod    ap-southeast-1
│   ├── 10.0.0.0/20    public   AZ-a    (4096 IP — ALB, NAT GW)
│   ├── 10.0.16.0/20   public   AZ-b
│   ├── 10.0.32.0/19   private  AZ-a    (8192 IP — app, pod)
│   ├── 10.0.64.0/19   private  AZ-b
│   ├── 10.0.96.0/22   data     AZ-a    (1024 IP — RDS, cache)
│   ├── 10.0.100.0/22  data     AZ-b
│   └── 10.0.104.0 trở đi  →  CHỪA TRỐNG, để dành
│
├── 10.1.0.0/16    staging ap-southeast-1
├── 10.2.0.0/16    dev
├── 10.10.0.0/16   prod    us-east-1        ← region khác thì dải khác
└── 10.100.0.0/16  VPN / mạng văn phòng
```

> **Vì sao private subnet phải to hơn public nhiều lần**: gần như mọi thứ đều chạy ở private. Và trên EKS với CNI mặc định của AWS, **mỗi pod ăn một IP thật của subnet** — cluster 300 pod là 300 IP, chưa kể mỗi node còn giữ sẵn một nhúm IP dự phòng. Một subnet `/24` chỉ dùng được **251 IP** (xem [Bài 02](./02-dhcp-nat-va-mang-tren-cloud.md#cloud-dhcp-trên-cloud--thứ-bạn-thật-sự-cần-biết)) và sẽ hết chỗ nhanh hơn bạn tưởng. Lúc đó `Insufficient IP addresses` khiến pod không schedule được, giữa lúc đang scale vì tải cao.

```bash
# Kiểm tra chồng lấn TRƯỚC khi viết Terraform
python3 -c "
import ipaddress as i
a, b = i.ip_network('10.0.0.0/16'), i.ip_network('10.1.0.0/16')
print('CHỒNG LẤN' if a.overlaps(b) else 'OK')"

# Xem trước một /16 chia thành các /20 thì ra những dải nào
python3 -c "
import ipaddress as i
for n in list(i.ip_network('10.0.0.0/16').subnets(new_prefix=20))[:4]: print(n)"

# Một IP có nằm trong dải không (dùng khi soát firewall rule)
python3 -c "
import ipaddress as i
print(i.ip_address('10.0.35.7') in i.ip_network('10.0.32.0/19'))"
```

> **Danh sách "không sửa được" rất ngắn — hãy dồn thời gian đúng vào nó**: CIDR chính của VPC (chỉ **thêm** được dải phụ, không sửa được dải gốc), CIDR của subnet, và AZ của subnet. Còn lại — route table, security group, gateway, endpoint — đổi lúc nào cũng được.

## Routing table — máy quyết định gửi gói đi đâu

**Vấn đề bạn sẽ gặp**: "Network is unreachable" dù IP cấu hình đúng. Hoặc server trong private subnet không gọi được ra internet dù NAT Gateway đã dựng.

Mỗi khi gửi một gói tin, kernel tra bảng định tuyến để trả lời đúng một câu hỏi: **gói này đẩy ra interface nào, giao cho ai?**

```bash
ip route
# default via 10.0.1.1 dev eth0                      ← không khớp dòng nào khác thì đi đây
# 10.0.1.0/24 dev eth0 proto kernel scope link       ← cùng subnet: gửi THẲNG, không qua gateway
# 172.17.0.0/16 dev docker0                          ← Docker tự thêm dòng này
```

Cách kernel chọn — **longest prefix match**: dòng nào có prefix **cụ thể nhất** (số sau `/` lớn nhất) mà vẫn khớp đích thì thắng.

```
Gửi tới 10.0.1.60  → khớp 10.0.1.0/24  → cùng mạng, gửi trực tiếp (dùng ARP)
Gửi tới 8.8.8.8    → không khớp dòng nào → dùng default (/0) → giao cho gateway 10.0.1.1

"default" chính là 0.0.0.0/0 — prefix ngắn nhất, nên luôn thua mọi dòng khác.
Nó là phương án cuối cùng, không phải phương án đầu tiên.
```

```bash
# Lệnh hữu ích nhất: hỏi thẳng kernel sẽ đi đường nào
ip route get 8.8.8.8
# 8.8.8.8 via 10.0.1.1 dev eth0 src 10.0.1.50
#         ↑ qua gateway này    ↑ ra cửa này  ↑ với IP nguồn này

ip route get 10.0.1.60
# 10.0.1.60 dev eth0 src 10.0.1.50    ← không có "via" = gửi thẳng, cùng subnet
```

> Thấy **"Network is unreachable"** nghĩa là bảng định tuyến **không có dòng nào khớp** — thường là thiếu default route. Khác hẳn với "No route to host" (có route nhưng chặng kế tiếp không trả lời, thường là vấn đề ARP/tầng 2).

## Bind address — nguyên nhân số một của "Connection refused"

Đây là kiến thức nhỏ nhưng gây ra nhiều sự cố nhất trong đời làm ops:

```
App bind 127.0.0.1:8080  → CHỈ chính máy đó gọi được
                           máy khác gọi vào = Connection refused

App bind 0.0.0.0:8080    → mọi network interface đều nhận
                           máy khác gọi được (nếu firewall cho phép)
```

```bash
# Kiểm tra app đang bind ở đâu
ss -tlnp | grep 8080
# LISTEN 0 128 127.0.0.1:8080  → chỉ localhost, đây là vấn đề
# LISTEN 0 128     0.0.0.0:8080  → nhận mọi nơi, OK
# LISTEN 0 128        [::]:8080  → IPv6 (thường kèm cả IPv4)
```

> **Bẫy IPv6**: `localhost` trên hệ thống hiện đại resolve ra **`::1` (IPv6) trước**, không phải `127.0.0.1`. Nếu app chỉ bind IPv4 mà bạn `curl http://localhost:8080` thì nhận "Connection refused" dù `ss` rõ ràng thấy port đang listen. Thử `curl http://127.0.0.1:8080` — vào được là đúng bệnh này.

## Lệnh cần thuộc

```bash
ip addr show              # xem IP của các interface
ip -br addr               # bản rút gọn, dễ đọc
ip route                  # bảng định tuyến — packet đi ra đường nào
ip route get 8.8.8.8      # packet tới 8.8.8.8 sẽ đi qua interface nào?

# Xem IP public thật của mình (sau NAT)
curl -s ifconfig.me
```

---

## Lab 1 — Địa chỉ, định tuyến, và tầng 2

**Mục tiêu**: nhìn thấy tận mắt quyết định định tuyến đã học ở [Bài 00](./00-tong-quan-mo-hinh-phan-tang.md) và ở phần trên.

```bash
# Trên VM-A
ip -br addr                      # IP của mình là gì, trên interface nào
ip route                         # có mấy đường đi, default trỏ đâu

# Kernel sẽ đi đường nào? So sánh 2 lệnh này:
ip route get 10.0.2.20           # cùng subnet
ip route get 8.8.8.8             # ra internet

ping -c 3 10.0.2.20              # gọi VM-B
ip neigh show                    # sau khi ping, bảng ARP đã có MAC của B
```

**Quan sát được gì**:
- `ip route get 10.0.2.20` **không có** chữ `via` → gửi thẳng, không qua gateway.
- `ip route get 8.8.8.8` **có** `via <gateway>` → phải nhờ gateway chuyển tiếp.
- Trước khi ping thì `ip neigh` chưa có VM-B; sau khi ping thì xuất hiện dòng `REACHABLE` kèm MAC. Đó chính là ARP đã chạy.

**Tự phá**: `sudo ip route del default` rồi `ping 8.8.8.8` → nhận **"Network is unreachable"**. Đây là lỗi thiếu route, khác hẳn timeout. Khôi phục: `sudo ip route add default via <gateway>` hoặc `sudo netplan apply`.

---

## Checklist bài 01

- [ ] Đọc được `10.0.1.0/24` gồm bao nhiêu địa chỉ, và `0.0.0.0/0` nghĩa là gì
- [ ] Kể được 3 dải private IP và giải thích vì sao cần NAT
- [ ] Giải thích được khác biệt giữa bind `127.0.0.1` và `0.0.0.0`
- [ ] Đọc được `ip route`, giải thích longest prefix match và default route
- [ ] Phân biệt "Network is unreachable" và "No route to host"
- [ ] Chia được dải CIDR cho prod/staging/dev không chồng lấn, và nói được vì sao chồng lấn là không sửa được
- [ ] Kể được 3 thứ KHÔNG đổi được sau khi tạo (CIDR của VPC, CIDR của subnet, AZ của subnet)
- [ ] Giải thích được vì sao private subnet phải to hơn public, đặc biệt khi chạy EKS
- [ ] **Lab 1**: nhìn ra khác biệt giữa `ip route get` cùng subnet và khác subnet

---

⬅️ [Bài 00 — Tổng quan — Bản đồ của mọi thứ](./00-tong-quan-mo-hinh-phan-tang.md) · [📚 Mục lục](./README.md) · [Bài 02 — DHCP, NAT và mạng trên cloud](./02-dhcp-nat-va-mang-tren-cloud.md) ➡️
