# Bài 01 — Địa chỉ: IP và CIDR

> **Bộ tài liệu**: [Networking document](./README.md) · **Thời lượng**: ~80 phút (đọc 45 + lab 35)
> **Bài trước**: [Bài 00 — Câu hỏi mở đầu và bản đồ](./00-cau-hoi-mo-dau-va-ban-do.md) · **Bài tiếp**: Bài 02 — Hàng xóm: MAC, ARP, DHCP
>
> **Lab**: 💻 chạy trọn trên máy bạn, không cần dựng gì.

---

## Câu hỏi mở đầu

Bạn mở terminal gõ `ip addr`, thấy máy mình là `192.168.1.10`. Bạn lên Google tra "what is my ip", nó hiện `113.161.42.7`.

**Hai con số hoàn toàn khác nhau. Cái nào mới là "IP của bạn"?**

Và câu hỏi thứ hai, thứ bạn sẽ gặp ngay ngày đầu làm DevOps: mở file Terraform thấy `cidr_block = "10.0.0.0/16"`, mở Security Group thấy `source: 10.0.1.0/24`, mở Kubernetes thấy `podCIDR: 10.244.1.0/24`.

**Mấy con số sau dấu gạch chéo đó nghĩa là gì?**

---

## Chỗ này nằm đâu trong hệ thống bưu chính

> **IP là địa chỉ nhà.** Subnet mask là ranh giới **khu phố** — nhà trong cùng khu phố nói chuyện trực tiếp với nhau, ra khỏi khu phố phải đi qua cổng. CIDR (`/24`) chỉ là cách ghi gọn xem khu phố đó rộng bao nhiêu.
>
> → Bài này trả lời câu hỏi **AI?** trong ba câu hỏi ở [Bài 00](./00-cau-hoi-mo-dau-va-ban-do.md#2-ba-câu-hỏi-mà-mọi-hệ-thống-mạng-phải-trả-lời).

---

## Học xong bài này bạn sẽ

- Đọc được mọi CIDR gặp trong Terraform, Security Group, Kubernetes
- Phân biệt IP public và private, và giải thích được vì sao máy bạn có cả hai
- Nhìn `10.0.1.0/24` là biết ngay có bao nhiêu máy nhét vừa
- Biết `0.0.0.0/0` trong một firewall rule nghĩa là gì — và khi nào phải giật mình

---

## 1. IP là gì

**IP address** là địa chỉ của một máy trong mạng. Giống địa chỉ nhà: phải duy nhất trong phạm vi của nó, và phải có thì bưu tá mới tìm được.

Dạng phổ biến nhất — **IPv4** — gồm 4 số, mỗi số từ 0 đến 255:

```
192.168.1.10
 │   │  │  │
 └───┴──┴──┴─→ mỗi phần gọi là "octet", 8 bit → tổng 32 bit
```

Tổng cộng có 2³² ≈ **4,3 tỷ** địa chỉ. Nghe nhiều, nhưng thế giới có 8 tỷ người và mỗi người vài thiết bị → **đã hết từ lâu**. Đó là lý do sinh ra NAT (Bài 03) và IPv6.

**IPv6** dùng 128 bit, dạng `2001:0db8:85a3::8a2e:0370:7334`. Số lượng địa chỉ nhiều tới mức mỗi hạt cát trên Trái Đất có thể có hàng tỷ địa chỉ.

---

## 2. Public vs Private — phân biệt sống còn

Đây là khái niệm mà **phần lớn người mới bị nhầm**, và là câu trả lời cho câu hỏi mở đầu.

| | IP Private | IP Public |
|---|---|---|
| Ẩn dụ | Số phòng trong toà nhà ("P.301") | Địa chỉ toà nhà ("Số 10 Nguyễn Huệ") |
| Ai thấy được | Chỉ trong mạng nội bộ | Cả Internet |
| Duy nhất? | Chỉ duy nhất **trong mạng đó** | Duy nhất **toàn cầu** |
| Ví dụ | `192.168.1.5`, `10.0.0.3` | `113.161.42.7` |
| Ai cấp | Router nhà bạn / VPC | Nhà mạng (ISP) hoặc cloud |

**Ba dải IP private** — quy ước trong RFC 1918, không bao giờ được định tuyến ra internet. Nhớ thuộc lòng, bạn sẽ gặp hằng ngày:

```
10.0.0.0/8        → 10.0.0.0    - 10.255.255.255    (hay dùng nhất cho VPC)
172.16.0.0/12     → 172.16.0.0  - 172.31.255.255    (Docker mặc định dùng dải này)
192.168.0.0/16    → 192.168.0.0 - 192.168.255.255   (mạng gia đình, router wifi)
```

**Hàng triệu nhà cùng dùng `192.168.1.1` — và không sao cả**, vì địa chỉ đó chỉ có ý nghĩa bên trong mỗi nhà. Giống như hàng triệu toà nhà đều có "Phòng 301".

> **Trả lời câu hỏi mở đầu**: cả hai đều là IP của bạn. `192.168.1.10` là **số phòng** — chỉ có nghĩa trong nhà bạn. `113.161.42.7` là **địa chỉ toà nhà** — cả internet nhìn thấy, và **cả nhà bạn dùng chung nó**: laptop, điện thoại, TV. Cơ chế làm được điều đó tên là NAT, học ở Bài 03.

---

## 3. Subnet mask và CIDR — "hàng xóm của tôi là ai?"

Máy tính cần trả lời đúng một câu hỏi trước khi gửi bất cứ thứ gì: *địa chỉ này là hàng xóm cùng khu phố (gửi thẳng), hay ở tỉnh khác (phải nhờ bưu điện)?*

**Subnet mask** trả lời câu hỏi đó. Nó chia địa chỉ IP thành 2 phần:

```
IP:      192.168.1.  10
Mask:    255.255.255.0     hay viết gọn:  /24
         └────┬────┘  └┬┘
         Phần MẠNG    Phần MÁY
        (khu phố)     (số nhà)
```

Nghĩa là: **mọi máy có 3 số đầu giống nhau (`192.168.1.x`) đều là hàng xóm**, nói chuyện trực tiếp được.

### Đọc CIDR trong 30 giây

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

> **Tại sao 256 mà chỉ dùng được 254?** Địa chỉ đầu (`10.0.1.0`) là "tên của khu phố" — **network address**. Địa chỉ cuối (`10.0.1.255`) là "loa phường" — **broadcast address**, gửi vào đó là mọi máy trong khu đều nhận. Hai địa chỉ này không gán cho máy nào.

Bảng tra nhanh — chỉ cần nhớ mấy dòng này:

```
/32  → 1 địa chỉ         (dùng khi chỉ định đúng 1 máy trong firewall rule)
/24  → 256 địa chỉ       (subnet phổ biến nhất)
/16  → 65.536 địa chỉ    (cỡ 1 VPC)
/8   → 16 triệu địa chỉ
/0   → tất cả mọi địa chỉ (0.0.0.0/0 = "toàn bộ internet")

Quy tắc: /số càng nhỏ → mạng càng rộng
```

> **Hai giá trị bạn sẽ gặp hằng ngày trong DevOps**:
> `0.0.0.0/0` trong Security Group nghĩa là **mở cho cả internet** — thấy nó ở rule port 22 hay 3306 là phải giật mình.
> `10.0.1.50/32` nghĩa là **đúng một máy duy nhất** — dùng khi whitelist chính xác.

> → CIDR trả lời câu hỏi **AI?** *(ai là hàng xóm của tôi)* và mở đường cho câu hỏi **ĐI ĐÂU?** ở Bài 03.

---

## 4. Vài địa chỉ đặc biệt phải biết

| Địa chỉ | Ý nghĩa | Khi nào gặp |
|---|---|---|
| `127.0.0.1` | **localhost** — chính máy này | Chạy app local |
| `0.0.0.0` | "Mọi địa chỉ" / "không xác định" | Cấu hình app lắng nghe (Bài 05) |
| `192.168.1.1` | Thường là router/gateway ở nhà | Vào trang quản trị WiFi |
| `255.255.255.255` | Broadcast toàn mạng | DHCP (Bài 02) |
| `8.8.8.8` | DNS công cộng của Google | Cấu hình DNS (Bài 04) |
| `169.254.169.254` | Metadata endpoint của cloud | Bài 13 — và là mục tiêu của lỗ hổng SSRF |

Hai dải cần biết thêm:

```
127.0.0.0/8       → loopback, chỉ chính máy đó (127.0.0.1 = localhost)
169.254.0.0/16    → link-local
  169.254.169.254 → metadata endpoint của AWS/GCP/Azure
                    (từ trong EC2 curl vào đây lấy được IAM credentials
                     → cũng chính là mục tiêu của lỗ hổng SSRF)
```

---

## 5. Lệnh cần thuộc

```bash
ip addr show              # xem IP của các interface
ip -br addr               # bản rút gọn, dễ đọc
ip route                  # bảng định tuyến — packet đi ra đường nào  (Bài 03)
ip route get 8.8.8.8      # packet tới 8.8.8.8 sẽ đi qua interface nào? (Bài 03)

# Xem IP public thật của mình (sau NAT)
curl -s ifconfig.me
```

> **macOS**: `ip addr` → `ifconfig`. Các lệnh `ip route` dùng ở Bài 03 → `netstat -rn`.

---

## 🔬 LAB 1 — Nhìn địa chỉ của chính mình

💻 *Chạy trên máy bạn, không cần chuẩn bị gì.*

```bash
ip addr
# macOS: ifconfig
```

Bạn sẽ thấy đại loại:

```
1: lo: <LOOPBACK,UP> mtu 65536
    inet 127.0.0.1/8 scope host lo

2: wlan0: <BROADCAST,MULTICAST,UP> mtu 1500
    inet 192.168.1.10/24 brd 192.168.1.255 scope global wlan0
```

**Giải mã từng dòng**:

| Bạn thấy | Nghĩa là |
|---|---|
| `lo` | loopback — chính máy này. Interface ảo, luôn tồn tại |
| `inet 127.0.0.1/8` | localhost. `/8` nghĩa là cả dải `127.x.x.x` đều trỏ về máy này |
| `wlan0` | card WiFi (có thể tên khác: `eth0`, `enp0s3`, `en0`) |
| `inet 192.168.1.10/24` | IP private của bạn, khu phố là `192.168.1.x` |
| `brd 192.168.1.255` | địa chỉ broadcast — "loa phường" của khu này |
| `mtu 1500` | kích thước gói tin tối đa (byte). Nhớ con số này — Bài 14 sẽ quay lại |

**Bản rút gọn dễ đọc hơn**:

```bash
ip -br addr
# lo     UNKNOWN  127.0.0.1/8
# wlan0  UP       192.168.1.10/24
```

**Bây giờ xem IP public thật của bạn**:

```bash
curl -s ifconfig.me; echo
# hoặc
curl -s https://api.ipify.org; echo
```

**💡 Nhận ra điều gì chưa?** IP bạn thấy trong `ip addr` (`192.168.x.x`) **hoàn toàn khác** IP mà Internet nhìn thấy. Bạn vừa tự tay chứng minh câu hỏi mở đầu của bài. Cả nhà bạn — laptop, điện thoại, TV — đều dùng **chung một IP public** đó.

**Tự trả lời trước khi đi tiếp**:

1. IP trong `ip addr` của bạn thuộc dải private nào trong ba dải ở mục 2?
2. Hàng xóm của bạn có dải từ địa chỉ nào tới địa chỉ nào?

---

## 🔬 LAB 2 — Tự tính subnet

💻 *Không cần công cụ, chỉ cần logic.*

Cho `192.168.1.10/24`, tự suy ra:

- Phần mạng: `192.168.1` (24 bit đầu = 3 octet đầu)
- Dải địa chỉ: `192.168.1.0` → `192.168.1.255`
- Dùng được: `192.168.1.1` → `192.168.1.254`
- Broadcast: `192.168.1.255`

**Kiểm chứng bằng công cụ**:

```bash
sudo apt install -y ipcalc
ipcalc 192.168.1.10/24
ipcalc 10.0.0.5/16
ipcalc 172.17.0.2/16    # ← dải Docker hay dùng, thử xem
```

**Không có `ipcalc`?** Python có sẵn mọi thứ bạn cần — và đây cũng là công cụ bạn sẽ dùng thật khi quy hoạch VPC ở Bài 13:

```bash
python3 -c "
import ipaddress as i
n = i.ip_network('192.168.1.0/24')
print('Dải       :', n[0], '→', n[-1])
print('Dùng được :', n.num_addresses - 2, 'địa chỉ')
print('Broadcast :', n.broadcast_address)"
```

### Bài tập — tự trả lời rồi mới mở đáp án

1. `10.0.5.20/16` — hàng xóm của nó là dải nào?
2. Một mạng `/26` có bao nhiêu địa chỉ dùng được?
3. `192.168.1.10` và `192.168.2.10` có phải hàng xóm không (mask `/24`)?
4. Trong Security Group bạn thấy rule `port 22, source 0.0.0.0/0`. Có vấn đề gì?

<details>
<summary>Đáp án</summary>

**1.** `10.0.0.0` → `10.0.255.255`. `/16` nghĩa là 16 bit đầu (`10.0`) là phần mạng, 16 bit sau là phần host.

**2.** 2^(32−26) = 64 địa chỉ, **dùng được 62** (trừ network address và broadcast).

**3.** **Không.** Octet thứ 3 khác nhau (1 vs 2), mà `/24` coi 3 octet đầu là phần mạng. Chúng ở hai "khu phố" khác nhau → phải đi qua router mới nói chuyện được. Đây chính là nội dung Bài 03.

**4.** `0.0.0.0/0` = **toàn bộ internet**. Rule này mở cổng SSH cho cả thế giới — bất kỳ ai cũng có thể thử brute-force vào server của bạn. Đây là một trong những lỗi cấu hình phổ biến và nguy hiểm nhất trên cloud. Đúng ra phải giới hạn về IP văn phòng (`x.x.x.x/32`) hoặc bỏ hẳn SSH public và dùng bastion (Bài 11).
</details>

---

## Sai lầm kinh điển

> **1. Tưởng `/24` luôn có nghĩa là "254 máy".**
> Đúng với mạng thường, nhưng **sai trên cloud**. AWS giữ lại 5 địa chỉ mỗi subnet nên `/24` chỉ dùng được **251**. Tính nhầm chỗ này thì tới lúc scale mới phát hiện subnet không đủ chỗ — mà subnet đã tạo thì **không mở rộng được**. Chi tiết ở Bài 13.

> **2. Hard-code IP public vào config.**
> IP public do ISP hoặc cloud cấp và **có thể đổi**. Trên AWS, public IP tự động đổi mỗi lần stop/start instance. Ghi nó vào config, DNS record, hay whitelist của đối tác là tự đặt bom hẹn giờ.

> **3. Chọn dải private trùng với Docker.**
> Docker mặc định dùng `172.17.0.0/16`. Nếu mạng công ty bạn cũng dùng dải đó, container sẽ không gọi ra được server nội bộ — và triệu chứng thì không hề gợi ý gì tới nguyên nhân. Bài 13 nói kỹ cách tránh.

---

## Tự kiểm tra

> Tự trả lời **trước** khi mở đáp án. Cuối mỗi đáp án có ghi mục để bạn quay lại đọc nếu chưa chắc.

**1.** IPv4 có bao nhiêu địa chỉ, và vì sao con số đó lại "hết từ lâu" dù nghe rất nhiều?

<details>
<summary>Đáp án</summary>

**2³² ≈ 4,3 tỷ** địa chỉ.

Nghe nhiều, nhưng thế giới có 8 tỷ người và mỗi người dùng vài thiết bị — laptop, điện thoại, TV, đồng hồ. Cộng thêm server, thiết bị IoT, hạ tầng mạng.

Hai giải pháp ra đời từ đây: **NAT** (nhiều máy dùng chung một IP public — Bài 03) và **IPv6** (128 bit, nhiều tới mức mỗi hạt cát trên Trái Đất có thể có hàng tỷ địa chỉ). *(Mục 1)*
</details>

**2.** Vì sao hàng triệu gia đình cùng dùng `192.168.1.1` mà không xung đột?

<details>
<summary>Đáp án</summary>

Vì đó là **địa chỉ private** — chỉ có ý nghĩa bên trong mỗi mạng nội bộ, không bao giờ được định tuyến ra internet.

Giống như hàng triệu toà nhà đều có "Phòng 301": chỉ cần duy nhất *trong toà nhà đó*, không cần duy nhất toàn cầu. *(Mục 2)*
</details>

**3.** Kể **ba dải private IP** và cho biết dải nào hay gây rắc rối nhất với Docker, dải nào với VPN công ty.

<details>
<summary>Đáp án</summary>

```
10.0.0.0/8        (10.0.0.0    – 10.255.255.255)   hay dùng nhất cho VPC
172.16.0.0/12     (172.16.0.0  – 172.31.255.255)   ← Docker mặc định
192.168.0.0/16    (192.168.0.0 – 192.168.255.255)  ← wifi nhà, VPN nhân viên
```

- **`172.17.0.0/16`** nằm trong dải thứ hai — Docker chọn mặc định ở đây. Nếu mạng công ty cũng dùng dải này thì container không gọi ra được server nội bộ.
- **`192.168.0.0/16`** là dải router wifi gia đình. Chọn nó cho VPC thì nhân viên bật VPN ở nhà là xung đột ngay.

Đây là lý do quy tắc chia dải ở Bài 13 khuyên **tránh cả hai dải này**. *(Mục 2)*
</details>

**4.** `10.0.0.0/8` và `10.0.0.0/16` — cái nào rộng hơn, và rộng hơn bao nhiêu lần?

<details>
<summary>Đáp án</summary>

**`/8` rộng hơn**, gấp **256 lần**.

`/8` dành 8 bit cho phần mạng, còn 24 bit cho host → 2²⁴ ≈ 16,7 triệu địa chỉ.
`/16` dành 16 bit cho mạng, còn 16 bit cho host → 2¹⁶ = 65.536 địa chỉ.

Nhớ quy tắc: **số sau dấu `/` càng nhỏ thì mạng càng rộng.** *(Mục 3)*
</details>

**5.** Một mạng `/26` có bao nhiêu địa chỉ **dùng được**? Trình bày cách tính.

<details>
<summary>Đáp án</summary>

**62 địa chỉ.**

Cách tính: 32 − 26 = 6 bit dành cho host → 2⁶ = **64** địa chỉ tổng cộng.

Trừ đi 2 địa chỉ không gán cho máy được:
- Địa chỉ **đầu** = network address ("tên của khu phố")
- Địa chỉ **cuối** = broadcast address ("loa phường")

→ 64 − 2 = **62**.

⚠️ Nhưng trên AWS thì khác: nhà cung cấp giữ thêm 3 địa chỉ nữa, nên `/26` chỉ còn **59**. Chi tiết ở Bài 13. *(Mục 3)*
</details>

**6.** Máy bạn là `10.0.1.50/24`. Nó muốn gửi gói tới `10.0.2.50`. Nó gửi thẳng hay phải nhờ ai?

<details>
<summary>Đáp án</summary>

**Phải nhờ router (default gateway).**

Với `/24`, phần mạng là 3 octet đầu: máy bạn ở khu `10.0.1`, đích ở khu `10.0.2` — **khác khu phố**. Máy sẽ không hỏi trực tiếp mà giao gói cho gateway lo tiếp.

Nếu đích là `10.0.1.60` thì cùng khu → gửi thẳng. Cơ chế quyết định này là nội dung [Bài 03](./03-ra-khoi-nha-routing-nat.md). *(Mục 3)*
</details>

**7.** Trong Security Group bạn thấy rule `port 22, source 0.0.0.0/0`. Có vấn đề gì? Nếu có thì sửa thế nào?

<details>
<summary>Đáp án</summary>

**Rất có vấn đề.** `0.0.0.0/0` = **toàn bộ internet**. Rule này mở cổng SSH cho cả thế giới — bất kỳ ai cũng có thể thử brute-force vào server của bạn.

Đây là một trong những lỗi cấu hình phổ biến và nguy hiểm nhất trên cloud.

Cách sửa, theo thứ tự ưu tiên:
1. **Bỏ hẳn SSH public**, dùng bastion host (Bài 11) hoặc Session Manager.
2. Nếu buộc phải mở, giới hạn về IP văn phòng: `x.x.x.x/32` — đúng một máy.

Nhớ hai giá trị gặp hằng ngày: `0.0.0.0/0` = cả internet · `/32` = đúng một máy. *(Mục 3)*
</details>

**8.** `169.254.169.254` là địa chỉ gì, và vì sao nó liên quan tới bảo mật?

<details>
<summary>Đáp án</summary>

Đó là **metadata endpoint** của AWS/GCP/Azure — nằm trong dải link-local `169.254.0.0/16`.

Từ bên trong một EC2 instance, `curl` vào địa chỉ này lấy được thông tin về chính instance đó, **bao gồm cả IAM credentials tạm thời**.

Vì thế nó là mục tiêu kinh điển của lỗ hổng **SSRF**: nếu app của bạn cho phép người dùng nhập một URL rồi server tự đi gọi, kẻ tấn công nhập chính địa chỉ này và lấy được credentials của server.

Phòng chống: chặn địa chỉ này ở tầng app, và dùng IMDSv2 (yêu cầu token). *(Mục 4)*
</details>

**9.** Bạn chạy `ip addr` thấy `192.168.1.10`, nhưng `curl ifconfig.me` trả về `113.161.42.7`. Cả hai có phải IP của bạn không?

<details>
<summary>Đáp án</summary>

**Cả hai đều là IP của bạn**, chỉ ở hai phạm vi khác nhau.

- `192.168.1.10` là **số phòng** — địa chỉ private, chỉ có nghĩa trong nhà bạn.
- `113.161.42.7` là **địa chỉ toà nhà** — IP public mà cả internet nhìn thấy.

Điểm quan trọng: **cả nhà bạn dùng chung IP public đó** — laptop, điện thoại, TV. Cơ chế làm được điều này gọi là **NAT**, học ở [Bài 03](./03-ra-khoi-nha-routing-nat.md). *(Mục 1, 2, 5)*
</details>

**10.** Trong output `ip addr`, dòng `inet 127.0.0.1/8 scope host lo` nghĩa là gì? Vì sao là `/8` chứ không phải `/32`?

<details>
<summary>Đáp án</summary>

`lo` là **loopback** — interface ảo luôn tồn tại, trỏ về chính máy này.

`/8` nghĩa là **cả dải `127.x.x.x`** đều là loopback, không chỉ riêng `127.0.0.1`. Bạn có thể ping `127.0.0.5` và nó vẫn trả lời — tất cả đều về máy bạn.

Điều này đôi khi hữu dụng: một số ứng dụng bind vào các địa chỉ loopback khác nhau để tách biệt service mà không cần thêm interface. *(Mục 4 · Lab 1)*
</details>

## Checklist bài 01

- [ ] Giải thích được vì sao máy bạn có hai IP khác nhau, và cái nào dùng khi nào
- [ ] Kể được 3 dải private IP mà không nhìn tài liệu
- [ ] Đọc được `10.0.1.0/24` gồm bao nhiêu địa chỉ, dùng được bao nhiêu, vì sao mất 2
- [ ] Nói được `0.0.0.0/0` nghĩa là gì và khi nào thấy nó phải giật mình
- [ ] Nhìn hai IP bất kỳ + mask, xác định được chúng có cùng subnet không
- [ ] Chạy `ip addr` và giải mã được từng dòng output
- [ ] **Lab 1**: tự tay chứng minh IP private khác IP public
- [ ] **Lab 2**: tính được dải, broadcast, số host của một CIDR mà không cần công cụ

---

⬅️ [Bài 00 — Câu hỏi mở đầu và bản đồ](./00-cau-hoi-mo-dau-va-ban-do.md) · [📚 Mục lục](./README.md) · [Bài 02 — Hàng xóm: MAC, ARP, DHCP](./02-hang-xom-mac-arp-dhcp.md) ➡️
