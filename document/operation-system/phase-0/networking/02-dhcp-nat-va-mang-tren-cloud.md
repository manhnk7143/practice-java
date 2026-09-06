# Bài 02 — DHCP, NAT và mạng trên cloud

> **Bộ tài liệu**: Phase 0 → [Networking](./README.md) · **Thời lượng**: ~90 phút
> **Bài trước**: [Bài 01](./01-ip-cidr-va-dinh-tuyen.md) · **Bài tiếp**: [Bài 03](./03-tcp-va-4-loi-ket-noi.md)

Bài [01](./01-ip-cidr-va-dinh-tuyen.md) trả lời *"địa chỉ nghĩa là gì"*. Bài này trả lời *"địa chỉ đó từ đâu ra, và đi ra internet bằng đường nào"*.

> Các mục gắn nhãn `[Cloud]` nói về AWS/GCP. Đang học trên VirtualBox và chưa có tài khoản cloud thì **cứ bỏ qua** — quay lại khi có hạ tầng thật.

## Học xong bài này bạn sẽ

- Biết IP, gateway và DNS của một máy từ đâu mà có
- Hiểu NAT, và vì sao đối tác phải whitelist IP của NAT Gateway chứ không phải IP server
- Nói được điều gì làm cho một subnet là public hay private (chỉ một dòng route)
- Cắt được chi phí NAT Gateway bằng VPC Endpoint mà không tự khoá mình ra ngoài

---

## DHCP — máy nhận IP từ đâu

**Vấn đề bạn sẽ gặp**: Server sau khi reboot đổi IP, mọi thứ trỏ vào nó gãy hết. Hoặc container/VM không resolve được tên miền và bạn không hiểu `nameserver` trong `/etc/resolv.conf` từ đâu chui ra.

> **Hình dung**: DHCP như **lễ tân khách sạn**. Bạn check-in, lễ tân cấp cho số phòng (IP), chỉ đường ra cổng (gateway), đưa số tổng đài (DNS server). Số phòng có **thời hạn** (lease) — ở tiếp thì phải gia hạn, trả phòng thì số đó được cấp cho khách khác.

Quy trình 4 bước, viết tắt **DORA**:

```
Máy mới vào mạng, chưa có IP nào:

1. DISCOVER → máy hét lên toàn mạng: "có server DHCP nào không?"  (broadcast)
2. OFFER    → server DHCP đáp: "lấy 10.0.1.50 nhé, kèm gateway và DNS"
3. REQUEST  → máy: "OK tôi nhận 10.0.1.50"   (broadcast, để các DHCP server khác biết)
4. ACK      → server: "xác nhận, lease 3600 giây"

Sau đó máy tự gia hạn khi lease còn ~50%, thường không ai để ý.
```

**DHCP không chỉ cấp IP** — đây là chỗ nhiều người bỏ sót:

```
IP address        → 10.0.1.50/24
Default gateway   → 10.0.1.1        (ra khỏi subnet thì đi đường này)
DNS servers       → 10.0.0.2        ← ĐÂY chính là dòng nameserver
                                       trong /etc/resolv.conf ở Bài 08
Search domain     → ap-southeast-1.compute.internal
NTP servers       → (đồng bộ thời gian)
```

→ Nghĩa là: **DNS sai có thể do DHCP sai**, không phải do file resolv.conf bị ai sửa tay.

## `[Cloud]` DHCP trên cloud — thứ bạn thật sự cần biết

Trên VPC bạn không dựng DHCP server, nhưng nó vẫn chạy ngầm và có vài hệ quả rất cụ thể:

```
Mỗi subnet AWS bị GIỮ LẠI 5 địa chỉ, không cấp cho máy nào:
  10.0.1.0    → network address
  10.0.1.1    → VPC router (default gateway)
  10.0.1.2    → VPC DNS resolver   ← nguồn của "nameserver 10.0.0.2"
  10.0.1.3    → dự phòng
  10.0.1.255  → broadcast

→ Subnet /24 chỉ dùng được 251 IP, KHÔNG phải 254.
→ Tính sai chỗ này là lúc scale lên mới phát hiện subnet không đủ chỗ.
```

**DHCP option set** (AWS) là nơi bạn đổi DNS server hoặc search domain cho cả VPC — ví dụ khi muốn dùng DNS server nội bộ của công ty thay vì DNS mặc định của AWS. Đây gần như là lần duy nhất bạn đụng tới DHCP một cách chủ động trên cloud.

**IP có đổi sau khi reboot không?** Phân biệt rõ hai loại, đây là nguồn gốc của rất nhiều sự cố:

```
Private IP (10.0.1.50)   → GIỮ NGUYÊN suốt vòng đời instance,
                           kể cả stop/start (gắn với ENI)

Public IP tự động        → ĐỔI mỗi lần stop/start
                           → muốn cố định phải dùng Elastic IP

Kết luận: đừng bao giờ hard-code public IP tự động vào config,
          DNS record, hay whitelist của đối tác.
```

## Debug DHCP

```bash
# Địa chỉ này do DHCP cấp hay đặt tĩnh?
ip -br addr show eth0
ip addr show eth0 | grep -E "inet |valid_lft"
# có chữ "dynamic" và valid_lft đếm ngược → DHCP cấp
# không có → IP tĩnh

# Xem lease hiện tại
cat /run/systemd/netif/leases/*          # systemd-networkd (Ubuntu 20.04+)
cat /var/lib/dhcp/dhclient.leases        # isc-dhcp-client (bản cũ hơn)

# Xin lại lease (khi nghi IP/DNS bị sai)
dhclient -r && dhclient          # release rồi renew
netplan apply                    # Ubuntu dùng netplan

# Xem DNS thực tế đang dùng và nó đến từ đâu
resolvectl status
# Link 2 (eth0)
#   DNS Servers: 10.0.0.2        ← do DHCP cấp
#   DNS Domain: ap-southeast-1.compute.internal

# Cấu hình tĩnh trên Ubuntu: /etc/netplan/*.yaml
#   dhcp4: no  +  addresses/gateway4/nameservers
```

> **Trong container và Kubernetes thì KHÔNG có DHCP.** Docker và CNI plugin tự quản lý việc cấp IP (gọi là IPAM), Kubernetes cấp IP cho pod qua CNI chứ không qua DHCP, và `/etc/resolv.conf` trong pod do kubelet ghi vào trỏ tới CoreDNS. Đừng đi tìm lease ở đó — xem [Bài 13](./13-container-va-kubernetes.md).

## NAT — cầu nối giữa private và public

```
Server private (10.0.1.50) muốn gọi API ngoài internet:

10.0.1.50  →  NAT Gateway  →  Internet
              (đổi source IP thành IP public 203.0.113.5)

Bên ngoài nhìn thấy: request đến từ 203.0.113.5
NAT ghi nhớ ánh xạ để trả response về đúng 10.0.1.50
```

Hệ quả thực tế bạn sẽ gặp:

- Đối tác whitelist IP của bạn → phải đưa họ **IP của NAT Gateway**, không phải IP server.
- Log của service bên ngoài chỉ thấy một IP duy nhất cho toàn bộ server nội bộ.
- Chiều ngược lại (internet → server private) **không tự động hoạt động** — muốn thế phải có Load Balancer hoặc DNAT/port forwarding.

> **`[Cloud]` NAT Gateway là dòng chi phí âm thầm lớn nhất trong hoá đơn mạng.** Nó tính tiền theo **giờ tồn tại** *cộng* theo **mỗi GB đi qua** — và mọi thứ đều đi qua nó: `docker pull`, `apt update`, đẩy log lên S3, backup, gọi API đối tác. Kiến trúc chuẩn 3 AZ nghĩa là 3 NAT Gateway (dùng chung một cái thì rẻ hơn nhưng traffic cross-AZ lại tính tiền riêng, và AZ chứa nó chết là cả hệ thống mất đường ra).
>
> Hai cách cắt, làm được ngay: (1) cho traffic tới S3/ECR/SSM đi qua **VPC Endpoint** — xem mục ngay dưới; (2) giữ traffic **trong cùng một AZ** khi có thể, vì dữ liệu qua lại giữa hai AZ cũng tính tiền theo GB **cả hai chiều**. Đây là lý do các Service trong Kubernetes hay được cấu hình ưu tiên endpoint cùng zone.

## `[Cloud]` Public subnet vs Private subnet — khác nhau đúng một dòng route

Đây là khái niệm VPC quan trọng nhất, và nó đơn giản hơn nhiều người tưởng. Một subnet **không** có thuộc tính "public" hay "private" nào cả — tất cả nằm ở **default route trỏ vào đâu**:

```
PUBLIC SUBNET                          PRIVATE SUBNET
route: 0.0.0.0/0 → Internet Gateway    route: 0.0.0.0/0 → NAT Gateway
                                                          (đặt trong public subnet)

Máy ở đây CÓ THỂ có public IP          Máy ở đây chỉ có private IP
Internet gọi VÀO được                  Internet KHÔNG gọi vào được
                                       Nhưng vẫn gọi RA internet được (qua NAT)

Đặt gì: Load Balancer, Bastion,        Đặt gì: App server, Database
        NAT Gateway                            — tức là gần như mọi thứ
```

```
Kiến trúc chuẩn 2 tầng:

Internet
   │
   ├──► [Public subnet]  ALB + NAT Gateway
   │           │
   │           ▼
   └──────[Private subnet]  App servers ──► DB (private subnet khác)

App server không có IP public, không ai từ internet gọi thẳng vào được.
Nhưng nó vẫn tải được package, gọi được API bên ngoài — nhờ NAT Gateway.
```

> **Ba lỗi kinh điển ở chỗ này**:
> 1. Đặt NAT Gateway **trong private subnet** → chính NAT không ra được internet → cả subnet mất mạng.
> 2. Quên gắn Internet Gateway vào VPC → public subnet có public IP mà vẫn không đi đâu được.
> 3. Instance có public IP nhưng subnet thiếu route `0.0.0.0/0 → IGW` → có địa chỉ mà không có đường đi. **Có IP public không đủ, phải có route.**

## `[Cloud]` VPC Endpoint — cho private subnet thoát khỏi NAT Gateway

**Vấn đề bạn sẽ gặp**: App trong private subnet gọi S3. Đường đi hiện tại: app → NAT Gateway → Internet Gateway → **ra internet** → vòng ngược vào S3. Traffic **rời khỏi mạng AWS rồi quay lại**, và bạn trả tiền cho từng GB đó ở NAT Gateway. Hoặc kịch bản ngược lại: bạn bỏ NAT Gateway đi cho an toàn và tiết kiệm, rồi phát hiện `aws ssm start-session` ở [Bài 07](./07-bastion-host.md) không còn vào được nữa — vì SSM agent cần gọi ra API công khai của AWS.

VPC Endpoint mở một **cửa riêng đi thẳng từ VPC tới dịch vụ AWS**, không qua internet, không qua NAT.

```
Không có Endpoint:                         Có Endpoint:
app → NAT GW → IGW → internet → S3         app → VPC Endpoint → S3
        ↑ tính tiền từng GB                        ↑ Gateway Endpoint: MIỄN PHÍ
```

Có **hai loại**, khác nhau ở cả cơ chế lẫn giá — nhầm chỗ này là vừa mất tiền vừa mất thời gian debug:

```
Gateway Endpoint     CHỈ dành cho S3 và DynamoDB. MIỄN PHÍ hoàn toàn.
                     Hoạt động bằng cách THÊM MỘT DÒNG VÀO ROUTE TABLE
                     (đúng cơ chế longest prefix match ở mục trên — không tạo
                      IP mới, không tạo ENI, không đụng gì tới DNS)
                     → Quên gắn vào route table của subnet = endpoint vô dụng
                       mà không có lỗi nào báo cho bạn biết

Interface Endpoint   Cho gần như mọi dịch vụ còn lại: SSM, ECR, CloudWatch Logs,
  (PrivateLink)      Secrets Manager, KMS, STS... CÓ TÍNH PHÍ theo giờ + theo GB
                     (vẫn rẻ hơn NAT Gateway đáng kể nếu lưu lượng lớn)
                     Tạo một ENI có IP PRIVATE ngay trong subnet của bạn,
                     kèm private DNS đè lên tên miền công khai của dịch vụ
                     → PHẢI mở Security Group cho port 443 tới ENI đó.
                       Quên là timeout, và bạn sẽ đi tìm nguyên nhân ở IAM
```

**Bộ tối thiểu cho một private subnet KHÔNG có NAT Gateway** — đây là kiến trúc đáng nhắm tới:

```
s3                          (Gateway)  — kéo artifact, đẩy log, backup
ecr.api  +  ecr.dkr         (Interface) — kéo container image
                            ⚠ ECR lưu layer trên S3 → BẮT BUỘC có cả endpoint s3
ssm + ssmmessages + ec2messages (Interface) — Session Manager
logs                        (Interface) — CloudWatch Logs
```

> **Thiếu bất kỳ cái nào trong nhóm SSM là không vào được instance nữa** — và bạn phát hiện ra điều đó đúng lúc cần vào để sửa. Đây là kiểu lock-out ở [Bài 06](./06-ssh.md) nhưng ở tầng hạ tầng: không có SSH để mà cứu, vì bạn đã bỏ port 22 từ đầu. Dựng đủ endpoint và **test `start-session` thành công** rồi mới xoá NAT Gateway.

```bash
# Interface Endpoint (SSM, ECR...): kiểm tra bằng DNS, chạy TỪ TRONG instance
dig +short ssm.ap-southeast-1.amazonaws.com
# Trả IP PRIVATE (10.x) → private DNS của endpoint đang hoạt động, đi đường tắt
# Trả IP public         → chưa bật "Enable DNS name" trên endpoint,
#                         traffic vẫn đang vòng qua NAT và bạn vẫn đang trả tiền

# Gateway Endpoint (S3): DNS VẪN trả IP public — đừng dùng dig để kiểm tra.
# Phải soi route table của subnet:
aws ec2 describe-route-tables --route-table-ids rtb-xxxxxxxx \
  --query 'RouteTables[].Routes[?DestinationPrefixListId!=`null`]'
# Có dòng DestinationPrefixListId=pl-xxxx kèm GatewayId=vpce-xxxx → đúng rồi
```

> Sai lầm hay gặp nhất với Gateway Endpoint: tạo xong endpoint, thấy trạng thái `available`, rồi yên tâm. Nhưng nếu không tick đúng **route table của subnet chứa app**, traffic vẫn đi qua NAT như cũ. Không có cảnh báo, không có lỗi — chỉ có hoá đơn cuối tháng.

---

## Checklist bài 02

- [ ] Kể được 4 bước DORA và những thứ DHCP cấp ngoài IP (gateway, DNS, search domain)
- [ ] Biết subnet `/24` trên AWS dùng được 251 IP chứ không phải 254, và 5 IP kia đi đâu
- [ ] Phân biệt được private IP (giữ nguyên) vs public IP tự động (đổi sau stop/start)
- [ ] Dùng `ip addr` xác định được IP đang dùng là do DHCP cấp hay đặt tĩnh
- [ ] Nói được điều gì làm cho một subnet là public hay private (gợi ý: chỉ một dòng route)
- [ ] Phân biệt Gateway Endpoint (miễn phí, sửa route table) vs Interface Endpoint (tính phí, tạo ENI + private DNS)
- [ ] Kể được bộ endpoint tối thiểu để bỏ được NAT Gateway mà vẫn vào được instance

---

⬅️ [Bài 01 — IP, CIDR và định tuyến](./01-ip-cidr-va-dinh-tuyen.md) · [📚 Mục lục](./README.md) · [Bài 03 — TCP và bốn lỗi kết nối kinh điển](./03-tcp-va-4-loi-ket-noi.md) ➡️
