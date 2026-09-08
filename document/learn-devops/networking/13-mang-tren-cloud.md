# Bài 13 — Mạng trên cloud: VPC, subnet và endpoint

> **Bộ tài liệu**: [Networking document](./README.md) · **Thời lượng**: ~90 phút
> **Bài trước**: [Bài 12 — Chia tải: load balancer](./12-chia-tai-load-balancer.md) · **Bài tiếp**: [Bài 14 — TCP khi scale](./14-tcp-khi-scale.md)
>
> **Lab**: 📖 chủ yếu là đọc và tính toán. Có tài khoản AWS thì làm được phần thực hành; không có cũng không sao.

---

## Câu hỏi mở đầu

Sáu tháng sau khi bạn dựng xong hạ tầng, công ty mua lại một hệ thống khác và cần nối hai VPC. Cả hai đều dùng `10.0.0.0/16`.

**Bạn phát hiện ra: không nối được, và cũng không sửa được. Vì sao?**

Câu hỏi thứ hai: bạn đọc hoá đơn AWS và thấy một dòng chi phí lớn bất thường cho thứ tên là **NAT Gateway** — trong khi bạn chỉ chạy vài server nhỏ.

**Tiền đó đi đâu, và cắt bằng cách nào?**

---

## Chỗ này nằm đâu trong hệ thống bưu chính

> Tới giờ bạn đã biết cách một khu phố hoạt động. Bài này là lúc bạn **quy hoạch cả thành phố**: chia số nhà cho từng quận (CIDR), quyết định quận nào có đường ra đại lộ (public subnet), và mở **cửa riêng đi thẳng tới đối tác** thay vì vòng ra đường lớn (VPC Endpoint).
>
> Mọi khái niệm ở đây đều là thứ bạn đã học, chỉ ở quy mô lớn hơn và **không sửa được sau khi đã dựng**.

---

## Học xong bài này bạn sẽ

- Chia được dải CIDR cho nhiều môi trường mà không bao giờ chồng lấn
- Biết chính xác 3 thứ **không đổi được** sau khi tạo — và dồn thời gian đúng vào đó
- Nói được điều gì làm cho một subnet là public hay private (chỉ một dòng route)
- Cắt được chi phí NAT Gateway bằng VPC Endpoint mà không tự khoá mình ra ngoài

---

## 1. Chia dải địa chỉ — quyết định gần như không sửa được

Đây là câu trả lời cho **câu hỏi mở đầu thứ nhất**: VPC peering **từ chối thẳng** khi CIDR chồng lấn, và bạn **không đổi được CIDR của một VPC đang chạy**. Chỉ còn cách dựng lại từ đầu rồi migrate toàn bộ.

Đọc CIDR ([Bài 01](./01-dia-chi-ip-va-cidr.md)) là kỹ năng của dev. **Chia CIDR là kỹ năng của DevOps** — và là một trong số rất ít quyết định hạ tầng không có nút undo.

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

> **Vì sao private subnet phải to hơn public nhiều lần**: gần như mọi thứ đều chạy ở private. Và trên EKS với CNI mặc định của AWS, **mỗi pod ăn một IP thật của subnet** — cluster 300 pod là 300 IP, chưa kể mỗi node còn giữ sẵn một nhúm IP dự phòng. Một subnet `/24` chỉ dùng được **251 IP** (xem mục 2) và sẽ hết chỗ nhanh hơn bạn tưởng. Lúc đó `Insufficient IP addresses` khiến pod không schedule được, giữa lúc đang scale vì tải cao.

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

---

## 2. DHCP trên cloud — 5 địa chỉ bị giữ lại

Trên VPC bạn không dựng DHCP server ([Bài 02](./02-hang-xom-mac-arp-dhcp.md)), nhưng nó vẫn chạy ngầm và có vài hệ quả rất cụ thể:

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

---

## 3. Public subnet vs Private subnet — khác nhau đúng một dòng route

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

**💡 Đây là [Bài 03](./03-ra-khoi-nha-routing-nat.md) hiện ra ở quy mô cloud.** Cùng một cây quyết định `default route trỏ đâu`, chỉ khác là giờ bạn là người viết dòng route đó.

> **Ba lỗi kinh điển ở chỗ này**:
> 1. Đặt NAT Gateway **trong private subnet** → chính NAT không ra được internet → cả subnet mất mạng.
> 2. Quên gắn Internet Gateway vào VPC → public subnet có public IP mà vẫn không đi đâu được.
> 3. Instance có public IP nhưng subnet thiếu route `0.0.0.0/0 → IGW` → có địa chỉ mà không có đường đi. **Có IP public không đủ, phải có route.**

---

## 4. NAT Gateway — dòng chi phí âm thầm lớn nhất

Đây là câu trả lời cho **câu hỏi mở đầu thứ hai**.

> NAT Gateway tính tiền theo **giờ tồn tại** *cộng* theo **mỗi GB đi qua** — và mọi thứ đều đi qua nó: `docker pull`, `apt update`, đẩy log lên S3, backup, gọi API đối tác. Kiến trúc chuẩn 3 AZ nghĩa là 3 NAT Gateway (dùng chung một cái thì rẻ hơn nhưng traffic cross-AZ lại tính tiền riêng, và AZ chứa nó chết là cả hệ thống mất đường ra).
>
> Hai cách cắt, làm được ngay: (1) cho traffic tới S3/ECR/SSM đi qua **VPC Endpoint** — xem mục ngay dưới; (2) giữ traffic **trong cùng một AZ** khi có thể, vì dữ liệu qua lại giữa hai AZ cũng tính tiền theo GB **cả hai chiều**. Đây là lý do các Service trong Kubernetes hay được cấu hình ưu tiên endpoint cùng zone.

---

## 5. VPC Endpoint — cho private subnet thoát khỏi NAT Gateway

**Vấn đề bạn sẽ gặp**: App trong private subnet gọi S3. Đường đi hiện tại: app → NAT Gateway → Internet Gateway → **ra internet** → vòng ngược vào S3. Traffic **rời khỏi mạng AWS rồi quay lại**, và bạn trả tiền cho từng GB đó ở NAT Gateway. Hoặc kịch bản ngược lại: bạn bỏ NAT Gateway đi cho an toàn và tiết kiệm, rồi phát hiện `aws ssm start-session` ở [Bài 11](./11-cong-vao-ha-tang-bastion.md) không còn vào được nữa — vì SSM agent cần gọi ra API công khai của AWS.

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
                     (đúng cơ chế longest prefix match ở Bài 03 — không tạo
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

> **⚠️ Thiếu bất kỳ cái nào trong nhóm SSM là không vào được instance nữa** — và bạn phát hiện ra điều đó đúng lúc cần vào để sửa. Đây là kiểu lock-out ở [Bài 10](./10-vao-server-ssh.md) nhưng ở tầng hạ tầng: không có SSH để mà cứu, vì bạn đã bỏ port 22 từ đầu. Dựng đủ endpoint và **test `start-session` thành công** rồi mới xoá NAT Gateway.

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

## 🔬 LAB — Quy hoạch một VPC trên giấy

📖 *Không cần tài khoản AWS. Chỉ cần Python có sẵn.*

### Bài toán

Công ty bạn cần: **prod**, **staging**, **dev** ở `ap-southeast-1`, cộng thêm **prod ở us-east-1** sau này, và một dải cho **VPN văn phòng**. Prod chạy EKS với khoảng 400 pod.

Hãy tự chia trước khi đọc tiếp.

### Kiểm chứng phương án của bạn

```bash
python3 - <<'EOF'
import ipaddress as i

plan = {
  "prod-apse1":    "10.0.0.0/16",
  "staging-apse1": "10.1.0.0/16",
  "dev-apse1":     "10.2.0.0/16",
  "prod-use1":     "10.10.0.0/16",
  "vpn-office":    "10.100.0.0/16",
}
nets = {k: i.ip_network(v) for k, v in plan.items()}

# 1. Có chồng lấn không?
bad = [(a,b) for x,(a,na) in enumerate(nets.items())
             for b,nb in list(nets.items())[x+1:] if na.overlaps(nb)]
print("Chồng lấn:", bad if bad else "KHÔNG CÓ ✓")

# 2. Có đụng dải Docker / wifi nhà không?
risky = [i.ip_network("172.17.0.0/16"), i.ip_network("192.168.0.0/16")]
print("Đụng Docker/wifi:",
      [k for k,n in nets.items() if any(n.overlaps(r) for r in risky)] or "KHÔNG ✓")

# 3. Prod chia subnet
prod = nets["prod-apse1"]
pub  = list(prod.subnets(new_prefix=20))[:2]
priv = list(prod.subnets(new_prefix=19))[2:4]
print("\nPublic (ALB, NAT):", [str(x) for x in pub])
print("Private (app, pod):", [str(x) for x in priv],
      "→", sum(x.num_addresses for x in priv), "IP")
EOF
```

### Câu hỏi tính toán

1. Một subnet `/24` trên AWS chứa được bao nhiêu pod EKS?
2. Cluster 400 pod thì subnet `/22` có đủ không?

<details>
<summary>Đáp án</summary>

**1.** `/24` = 256 địa chỉ, AWS giữ lại 5 → **251 pod**, không phải 254.

**2.** `/22` = 1024 địa chỉ, trừ 5 → **1019 IP**. Nghe thừa cho 400 pod, nhưng **chưa chắc đủ**:

- Mỗi node EKS **giữ sẵn một nhúm IP dự phòng** (warm pool) để gán nhanh cho pod mới — số này có thể lên tới vài chục IP mỗi node.
- Rolling update tạo pod mới **trước khi** xoá pod cũ → có lúc cần gấp đôi.
- Còn phải chừa chỗ cho node, ENI của các dịch vụ khác.

Thực tế nên tính **gấp 2–3 lần** số pod tối đa. Với 400 pod thì `/21` (2048 IP) là an toàn hơn — và nhớ rằng **subnet đã tạo không mở rộng được**.
</details>

---

## Sai lầm kinh điển

> **1. Dùng `10.0.0.0/16` cho mọi môi trường vì "nó là mặc định".**
> Đây là lỗi tốn kém nhất trong cả bộ tài liệu, vì nó chỉ lộ ra sau vài tháng khi cần peering — và lúc đó không sửa được. Chọn dải khác nhau ngay từ ngày đầu tốn của bạn 5 phút.

> **2. Đặt NAT Gateway trong private subnet.**
> Nghe hợp lý vì "NAT phục vụ private subnet mà". Nhưng chính NAT cần đường ra internet, nên nó **phải nằm trong public subnet**. Đặt sai là cả subnet mất mạng, và thông báo lỗi không hề gợi ý gì tới nguyên nhân.

> **3. Xoá NAT Gateway để tiết kiệm trước khi test đủ endpoint.**
> Thiếu nhóm `ssm`/`ssmmessages`/`ec2messages` là bạn không vào được instance nữa — mà bạn đã bỏ SSH từ trước. Luôn theo thứ tự: dựng endpoint → **test `start-session` thành công** → rồi mới xoá NAT.

---

## Tự kiểm tra

> Tự trả lời **trước** khi mở đáp án. Cuối mỗi đáp án có ghi mục để bạn quay lại đọc nếu chưa chắc.

**1.** Hai VPC cùng dùng `10.0.0.0/16` và bạn cần nối chúng. Vì sao không làm được, và sửa thế nào?

<details>
<summary>Đáp án</summary>

**VPC peering từ chối thẳng khi CIDR chồng lấn** — router không thể quyết định `10.0.1.50` là máy ở VPC nào.

Và bạn **không đổi được CIDR của một VPC đang chạy**. Chỉ còn cách **dựng lại từ đầu rồi migrate toàn bộ** — có thể là hàng tuần công việc.

Đây là lý do quy tắc "mỗi môi trường một dải riêng" phải được áp dụng **từ ngày đầu**, dù lúc đó bạn chưa nghĩ tới chuyện peering. *(Mục 1)*
</details>

**2.** Kể ba nguyên tắc chia dải CIDR. Nguyên tắc nào liên quan tới Docker và VPN nhân viên?

<details>
<summary>Đáp án</summary>

```
1. Mỗi môi trường / mỗi region một dải RIÊNG, không bao giờ trùng
2. Chừa chỗ trống giữa các dải — subnet đã tạo thì KHÔNG mở rộng được
3. Tránh 172.17.0.0/16 (Docker) và 192.168.0.0/16 (wifi nhà, VPN)
```

**Nguyên tắc 3**: trùng dải Docker → container không gọi ra được server nội bộ. Trùng dải wifi gia đình → dev bật VPN ở nhà là mất mạng.

Cả hai đều là loại lỗi mà triệu chứng **không hề gợi ý gì** tới nguyên nhân. *(Mục 1)*
</details>

**3.** Kể **ba thứ không đổi được** sau khi tạo trên AWS. Điều đó nên ảnh hưởng thế nào tới cách bạn phân bổ thời gian thiết kế?

<details>
<summary>Đáp án</summary>

1. **CIDR chính của VPC** — chỉ *thêm* được dải phụ, không sửa hay xoá được dải gốc.
2. **CIDR của subnet** — không mở rộng, không thu hẹp.
3. **AZ của subnet** — subnet gắn cứng với một Availability Zone.

Mọi thứ khác — route table, security group, NACL, gateway, endpoint, instance — đều **đổi được lúc nào cũng được**.

**Danh sách này rất ngắn**, nên hãy dồn toàn bộ thời gian thiết kế vào đúng ba thứ đó và đừng lo lắng quá nhiều về phần còn lại. *(Mục 1)*
</details>

**4.** Vì sao private subnet phải to hơn public **nhiều lần**? Con số nào trên EKS làm điều này nghiêm trọng hơn?

<details>
<summary>Đáp án</summary>

Vì gần như **mọi thứ đều chạy ở private**: app server, database, pod. Public subnet chỉ chứa ALB, NAT Gateway, bastion — rất ít máy.

**Trên EKS với CNI mặc định của AWS, mỗi pod ăn một IP thật của subnet.** Cluster 300 pod là 300 IP, chưa kể mỗi node còn giữ sẵn một nhúm IP dự phòng (warm pool).

Hết IP thì `Insufficient IP addresses` khiến pod **không schedule được** — thường xảy ra đúng lúc đang scale vì tải cao. Và subnet thì **không mở rộng được**. *(Mục 1)*
</details>

**5.** Một subnet `/24` trên AWS chứa được bao nhiêu máy? 5 địa chỉ bị giữ lại dùng làm gì?

<details>
<summary>Đáp án</summary>

**251 máy**, không phải 254.

```
10.0.1.0    → network address
10.0.1.1    → VPC router (default gateway)
10.0.1.2    → VPC DNS resolver   ← nguồn của "nameserver 10.0.0.2"
10.0.1.3    → dự phòng
10.0.1.255  → broadcast
```

So với mạng thường chỉ mất 2 địa chỉ ([Bài 01](./01-dia-chi-ip-va-cidr.md)), AWS lấy thêm 3.

Tính sai chỗ này là lúc scale lên mới phát hiện subnet không đủ chỗ — và lúc đó đã muộn. *(Mục 2)*
</details>

**6.** Private IP và public IP tự động — cái nào đổi sau khi stop/start instance? Hệ quả là gì?

<details>
<summary>Đáp án</summary>

```
Private IP (10.0.1.50)   → GIỮ NGUYÊN suốt vòng đời instance,
                           kể cả stop/start (gắn với ENI)
Public IP tự động        → ĐỔI mỗi lần stop/start
                           → muốn cố định phải dùng Elastic IP
```

**Hệ quả**: đừng bao giờ hard-code public IP tự động vào config, DNS record, hay whitelist của đối tác. Sau một lần stop/start là tất cả gãy, và không ai nhớ ra nguyên nhân.

Nếu cần địa chỉ cố định ra internet: dùng **Elastic IP**, hoặc tốt hơn là để traffic đi qua **NAT Gateway** (IP của NAT ổn định). *(Mục 2)*
</details>

**7.** `DHCP option set` trên AWS dùng để làm gì? Khi nào bạn cần đụng tới nó?

<details>
<summary>Đáp án</summary>

Đó là nơi bạn **đổi DNS server hoặc search domain cho cả VPC**.

Trường hợp dùng phổ biến nhất: muốn dùng **DNS server nội bộ của công ty** thay vì DNS mặc định của AWS — ví dụ để phân giải được các tên miền nội bộ on-premise.

Đây gần như là **lần duy nhất** bạn đụng tới DHCP một cách chủ động trên cloud, vì mọi thứ khác đã tự động.

Nhớ liên hệ với [Bài 04](./04-danh-ba-dns.md): DNS hỏng đồng loạt cả một subnet thì nghi ngay chỗ này. *(Mục 2)*
</details>

**8.** Điều gì làm cho một subnet là "public"? Instance có public IP mà thiếu điều đó thì sao?

<details>
<summary>Đáp án</summary>

**Đúng một dòng trong route table**: `0.0.0.0/0 → Internet Gateway`.

Không có thuộc tính nào tên là "public" cả. Cùng một subnet, đổi default route sang NAT Gateway là nó thành private ngay lập tức.

**Instance có public IP mà subnet thiếu dòng route đó** thì vẫn **không đi đâu được** — có địa chỉ nhưng không có đường. Đây chính là bài học `Network is unreachable` ở [Bài 03](./03-ra-khoi-nha-routing-nat.md), chỉ ở quy mô cloud.

Câu chốt: **có IP public không đủ, phải có route.** *(Mục 3)*
</details>

**9.** Kể ba lỗi kinh điển về NAT Gateway và Internet Gateway.

<details>
<summary>Đáp án</summary>

1. **Đặt NAT Gateway trong private subnet** → chính NAT không ra được internet → **cả subnet mất mạng**. Nghe hợp lý vì "NAT phục vụ private subnet mà", nhưng NAT cần đường ra nên phải nằm ở **public** subnet.
2. **Quên gắn Internet Gateway vào VPC** → public subnet có public IP mà vẫn không đi đâu được.
3. **Instance có public IP nhưng subnet thiếu route `0.0.0.0/0 → IGW`** → có địa chỉ mà không có đường đi.

Cả ba đều cho ra triệu chứng "mất mạng" nhưng nguyên nhân và cách sửa hoàn toàn khác nhau. *(Mục 3)*
</details>

**10.** NAT Gateway tính tiền theo cách nào? Kể những thứ hằng ngày đi qua nó mà bạn không để ý.

<details>
<summary>Đáp án</summary>

Tính tiền theo **giờ tồn tại** *cộng* theo **mỗi GB đi qua** — hai chiều cộng dồn.

Những thứ đi qua nó mà ít ai để ý:
```
docker pull          apt update / yum update
đẩy log lên S3       backup database
gọi API đối tác      tải dependency lúc build
```

Và kiến trúc chuẩn 3 AZ nghĩa là **3 NAT Gateway** — dùng chung một cái thì rẻ hơn nhưng traffic **cross-AZ lại tính tiền riêng**, và AZ chứa nó chết là cả hệ thống mất đường ra. *(Mục 4)*
</details>

**11.** Kể hai cách cắt chi phí NAT Gateway.

<details>
<summary>Đáp án</summary>

1. **Cho traffic tới S3/ECR/SSM đi qua VPC Endpoint** — Gateway Endpoint cho S3 hoàn toàn **miễn phí**.
2. **Giữ traffic trong cùng một AZ** khi có thể — dữ liệu qua lại giữa hai AZ cũng tính tiền theo GB **cả hai chiều**.

Cách 2 là lý do các Service trong Kubernetes hay được cấu hình **ưu tiên endpoint cùng zone** (topology-aware routing). *(Mục 4)*
</details>

**12.** So sánh Gateway Endpoint và Interface Endpoint trên 4 tiêu chí.

<details>
<summary>Đáp án</summary>

| | Gateway Endpoint | Interface Endpoint (PrivateLink) |
|---|---|---|
| Dịch vụ nào | **Chỉ S3 và DynamoDB** | Gần như mọi dịch vụ còn lại |
| Giá | **MIỄN PHÍ** | Tính phí theo giờ + theo GB |
| Cơ chế | Thêm một dòng vào **route table** | Tạo **ENI có IP private** + private DNS |
| Hay quên gì | Quên gắn vào route table → vô dụng | Quên mở **Security Group port 443** → timeout |

Lỗi ở cột phải đặc biệt đánh lừa: bạn sẽ đi tìm nguyên nhân ở IAM trong khi vấn đề là security group. *(Mục 5)*
</details>

**13.** Kể **bộ endpoint tối thiểu** để bỏ được NAT Gateway. Có cái nào phụ thuộc lẫn nhau không?

<details>
<summary>Đáp án</summary>

```
s3                              (Gateway)   — artifact, log, backup
ecr.api  +  ecr.dkr             (Interface) — kéo container image
ssm + ssmmessages + ec2messages (Interface) — Session Manager
logs                            (Interface) — CloudWatch Logs
```

**Có phụ thuộc**: ECR **lưu layer trên S3**, nên có `ecr.api` + `ecr.dkr` mà thiếu endpoint `s3` thì vẫn không kéo được image. Đây là bẫy rất hay gặp.

Và thiếu bất kỳ cái nào trong **nhóm SSM** là không vào được instance nữa. *(Mục 5)*
</details>

**14.** Bạn tạo Gateway Endpoint cho S3, trạng thái `available`, nhưng hoá đơn NAT không giảm. Vì sao? Kiểm tra bằng lệnh nào?

<details>
<summary>Đáp án</summary>

**Bạn quên gắn endpoint vào route table của subnet chứa app.**

Gateway Endpoint hoạt động bằng cách **thêm một dòng route** trỏ prefix list của S3 sang endpoint. Không tick đúng route table thì traffic vẫn đi theo default route → NAT Gateway → internet như cũ.

Không có cảnh báo, không có lỗi, endpoint vẫn hiện `available` — chỉ có hoá đơn cuối tháng nói cho bạn biết.

```bash
aws ec2 describe-route-tables --route-table-ids rtb-xxxxxxxx \
  --query 'RouteTables[].Routes[?DestinationPrefixListId!=`null`]'
# Phải thấy DestinationPrefixListId=pl-xxxx kèm GatewayId=vpce-xxxx
```

⚠️ **Đừng dùng `dig`** để kiểm tra Gateway Endpoint — DNS vẫn trả IP public dù endpoint đang hoạt động đúng. *(Mục 5)*
</details>

**15.** Với Interface Endpoint thì `dig` **có** dùng được để kiểm tra. Kết quả thế nào là đúng, thế nào là sai?

<details>
<summary>Đáp án</summary>

```bash
# Chạy TỪ TRONG instance
dig +short ssm.ap-southeast-1.amazonaws.com
```

- Trả về **IP private (10.x)** → private DNS của endpoint đang hoạt động, traffic đi đường tắt ✓
- Trả về **IP public** → chưa bật **"Enable DNS name"** trên endpoint → traffic vẫn vòng qua NAT và bạn vẫn đang trả tiền ✗

Khác biệt với Gateway Endpoint (câu 14) là vì Interface Endpoint **tạo ENI có IP private thật** và đè private DNS lên tên miền công khai. *(Mục 5)*
</details>

**16.** Vì sao **không** được xoá NAT Gateway trước khi test `start-session`?

<details>
<summary>Đáp án</summary>

Vì thiếu bất kỳ endpoint nào trong nhóm `ssm` / `ssmmessages` / `ec2messages` là **không vào được instance nữa** — và bạn phát hiện ra điều đó đúng lúc cần vào để sửa.

Đây là kiểu lock-out **nguy hiểm nhất**: không có SSH để mà cứu, vì kiến trúc này đã bỏ port 22 từ đầu. Giống lock-out ở [Bài 10](./10-vao-server-ssh.md) nhưng ở tầng hạ tầng.

**Thứ tự đúng**: dựng đủ endpoint → **test `aws ssm start-session` thành công** → rồi mới xoá NAT Gateway. *(Mục 5)*
</details>

## Checklist bài 13

- [ ] Chia được dải CIDR cho prod/staging/dev không chồng lấn, và nói được vì sao chồng lấn là không sửa được
- [ ] Kể được 3 thứ KHÔNG đổi được sau khi tạo (CIDR của VPC, CIDR của subnet, AZ của subnet)
- [ ] Biết tránh `172.17.0.0/16` (Docker) và `192.168.0.0/16` (wifi, VPN)
- [ ] Biết subnet `/24` trên AWS dùng được 251 IP chứ không phải 254, và 5 IP kia đi đâu
- [ ] Giải thích được vì sao private subnet phải to hơn public, đặc biệt khi chạy EKS
- [ ] Phân biệt được private IP (giữ nguyên) vs public IP tự động (đổi sau stop/start)
- [ ] Nói được điều gì làm cho một subnet là public hay private
- [ ] Kể được 3 lỗi kinh điển về NAT Gateway và Internet Gateway
- [ ] Phân biệt Gateway Endpoint (miễn phí, sửa route table) vs Interface Endpoint (tính phí, tạo ENI + private DNS)
- [ ] Kể được bộ endpoint tối thiểu để bỏ được NAT Gateway mà vẫn vào được instance

---

⬅️ [Bài 12 — Chia tải: load balancer](./12-chia-tai-load-balancer.md) · [📚 Mục lục](./README.md) · [Bài 14 — TCP khi scale](./14-tcp-khi-scale.md) ➡️
