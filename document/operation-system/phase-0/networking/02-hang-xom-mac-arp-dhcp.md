# Bài 02 — Hàng xóm: MAC, ARP và DHCP

> **Bộ tài liệu**: [Networking document](./README.md) · **Thời lượng**: ~80 phút (đọc 45 + lab 35)
> **Bài trước**: [Bài 01 — Địa chỉ: IP và CIDR](./01-dia-chi-ip-va-cidr.md) · **Bài tiếp**: [Bài 03 — Ra khỏi nhà: routing, gateway, NAT](./03-ra-khoi-nha-routing-nat.md)
>
> **Lab**: 💻 chạy trọn trên máy bạn.

---

## Câu hỏi mở đầu

Bạn cắm laptop vào WiFi. Vài giây sau đã lướt web được.

**Không ai gõ IP, không ai cấu hình gì. Ai vừa cấp địa chỉ cho máy bạn, và cấp bằng cách nào?**

Câu hỏi thứ hai khó hơn: máy bạn đã biết hàng xóm của mình là `192.168.1.20` (nhờ [Bài 01](./01-dia-chi-ip-va-cidr.md)). Nhưng **biết địa chỉ vẫn chưa đủ để giao hàng** — vì sao?

---

## Chỗ này nằm đâu trong hệ thống bưu chính

> Bài 01 cho bạn **địa chỉ nhà**. Bài này là mọi thứ xảy ra **bên trong một khu phố**: làm sao nhận ra đúng mặt người nhận (MAC), làm sao hỏi được mặt đó (ARP), và ai là lễ tân phát số nhà cho người mới dọn đến (DHCP).
>
> → Bài này vẫn trả lời câu hỏi **AI?** — nhưng ở tầng thấp hơn Bài 01 một bậc: [tầng 2](./00-cau-hoi-mo-dau-va-ban-do.md#bốn-tầng-cần-thuộc).

---

## Học xong bài này bạn sẽ

- Hiểu vì sao IP không đủ để gửi dữ liệu, và ARP lấp chỗ trống đó thế nào
- Phân biệt switch và router — hai thiết bị làm việc ở hai tầng khác nhau
- Kể được 4 bước DHCP cấp IP, và **những thứ nó cấp ngoài IP**
- Biết `nameserver` trong `/etc/resolv.conf` từ đâu chui ra — nguồn của rất nhiều sự cố DNS

---

## 1. IP không đủ để giao hàng

Đây là điều gây bối rối nhất cho người mới: **máy tính không thực sự gửi dữ liệu bằng IP.**

**Ẩn dụ**: Bạn biết "Phòng 301, toà nhà ABC" — nhưng để trao tận tay, bưu tá vẫn cần nhận ra *khuôn mặt* người nhận.

| | IP | MAC |
|---|---|---|
| Là gì | Địa chỉ logic, do phần mềm cấp | Định danh vật lý của card mạng |
| Ai đặt | DHCP hoặc bạn tự đặt | Nhà sản xuất khắc vào lúc xuất xưởng |
| Đổi được không | Đổi thoải mái | Cố định (nhưng xem ghi chú dưới) |
| Phạm vi có nghĩa | Toàn cầu | **Chỉ trong cùng một mạng LAN** |
| Dạng | `192.168.1.10` | `a4:83:e7:1b:2c:9d` |

```
MAC:  a4:83:e7:1b:2c:9d
      └──┬──┘ └───┬──┘
      Hãng SX   Số seri
```

> **Ghi chú thời nay**: iOS, Android và Windows hiện **mặc định random hoá MAC** khi kết nối WiFi, để mạng công cộng không theo dõi được thiết bị của bạn. Nên đừng ngạc nhiên nếu tra 3 ký tự đầu ra một hãng lạ hoắc, hoặc điện thoại đổi MAC mỗi lần vào lại WiFi.

**Tầng 3 (IP) lo việc đi đường dài. Tầng 2 (MAC) lo chặng cuối cùng — trao tận tay.** Mọi gói tin đều cần cả hai.

---

## 2. ARP — "Ai là chủ của IP này?"

Tầng 3 định tuyến bằng IP, nhưng để **thật sự đẩy được gói tin đi một chặng**, máy cần biết địa chỉ MAC của thiết bị kế tiếp. ARP làm nhiệm vụ dịch IP → MAC.

```
Máy A (10.0.1.50) muốn gửi cho 10.0.1.60 (cùng subnet):

A hét lên toàn mạng LAN:  "Ai đang giữ 10.0.1.60? Cho tôi xin MAC!"   (ARP request)
Máy B đáp:                "Tôi đây, MAC của tôi là aa:bb:cc:dd:ee:ff"  (ARP reply)
A lưu vào bảng ARP cache, rồi mới gửi frame đi.

Nếu đích KHÁC subnet (ví dụ 8.8.8.8):
A không hỏi MAC của 8.8.8.8 — vô nghĩa, nó ở tận đâu.
A hỏi MAC của DEFAULT GATEWAY, rồi giao gói cho gateway lo tiếp.
```

> **Đọc kỹ đoạn cuối** — đây là chỗ nhiều người hiểu sai. Khi bạn `curl google.com`, máy bạn **không bao giờ** hỏi MAC của Google. Nó chỉ hỏi MAC của cái router ngay cạnh mình, rồi giao gói cho router lo. Giống bạn đưa thư cho bưu tá chứ không tự lái xe vào Sài Gòn.

```bash
ip neigh show           # bảng ARP — IP nào ứng với MAC nào
# 10.0.1.60 dev eth0 lladdr aa:bb:cc:dd:ee:ff REACHABLE
# 10.0.1.61 dev eth0 FAILED     ← không ai trả lời: máy tắt hoặc IP sai

ip link show            # trạng thái interface: UP hay DOWN
ip neigh flush all      # xoá cache ARP khi nghi thông tin cũ
```

> **Khi nào bạn thật sự cần tới ARP**: hai máy bị đặt trùng IP (bảng ARP nhảy qua lại giữa hai MAC), hoặc máy cùng mạng LAN không thấy nhau dù IP cấu hình đúng. Trên cloud thì hiếm gặp vì hạ tầng ảo hoá lo hết — nhưng trên máy ảo tự dựng và mạng công ty thì gặp thường xuyên.

> → ARP trả lời câu hỏi **AI?** ở mức vật lý: *ai đang thật sự giữ địa chỉ này?*

---

## 3. Switch vs Router — khác nhau chỗ nào

| | Switch | Router |
|---|---|---|
| Ẩn dụ | Bưu tá trong toà nhà | Bưu cục liên tỉnh |
| Làm việc ở tầng | **2** (MAC) | **3** (IP) |
| Nối cái gì | Các máy **trong cùng** một mạng | **Giữa các** mạng khác nhau |
| Nhìn vào đâu để quyết định | MAC address | IP address |
| Học ở bài | Bài này | [Bài 03](./03-ra-khoi-nha-routing-nat.md) |

**Cái "cục WiFi" ở nhà bạn thực ra là 3–4 thiết bị trong 1**: router + switch + wireless access point (+ thường có cả modem). Đó là lý do nó vừa cấp IP, vừa nối các máy trong nhà với nhau, vừa đưa bạn ra internet.

---

## 4. DHCP — ai cấp IP cho bạn?

**Ẩn dụ**: DHCP như **lễ tân khách sạn**. Bạn check-in, lễ tân cấp cho số phòng (IP), chỉ đường ra cổng (gateway), đưa số tổng đài (DNS server). Số phòng có **thời hạn** (lease) — ở tiếp thì phải gia hạn, trả phòng thì số đó được cấp cho khách khác.

Quy trình 4 bước, viết tắt **DORA**:

```
Máy mới vào mạng, chưa có IP nào:

1. DISCOVER → máy hét lên toàn mạng: "có server DHCP nào không?"  (broadcast)
2. OFFER    → server DHCP đáp: "lấy 10.0.1.50 nhé, kèm gateway và DNS"
3. REQUEST  → máy: "OK tôi nhận 10.0.1.50"   (broadcast, để các DHCP server khác biết)
4. ACK      → server: "xác nhận, lease 3600 giây"

Sau đó máy tự gia hạn khi lease còn ~50%, thường không ai để ý.
```

> **Tại sao bước 1 và 3 phải hét lên cả mạng (broadcast)?** Vì lúc đó máy bạn **chưa có IP nào cả** — nó không thể gửi gói tin có địa chỉ nguồn đàng hoàng, cũng không biết DHCP server nằm ở đâu. Cách duy nhất là hét lên và hy vọng có ai đó nghe thấy.

### DHCP không chỉ cấp IP

Đây là chỗ nhiều người bỏ sót, và là nguồn của rất nhiều sự cố khó hiểu:

```
IP address        → 10.0.1.50/24
Default gateway   → 10.0.1.1        (ra khỏi subnet thì đi đường này — Bài 03)
DNS servers       → 10.0.0.2        ← ĐÂY chính là dòng nameserver
                                       trong /etc/resolv.conf ở Bài 04
Search domain     → ap-southeast-1.compute.internal
NTP servers       → (đồng bộ thời gian)
```

→ Nghĩa là: **DNS sai có thể do DHCP sai**, không phải do file `resolv.conf` bị ai sửa tay. Khi cả một mạng con cùng lúc hỏng DNS, hãy nghi DHCP trước khi nghi từng máy.

> → DHCP trả lời cả ba câu hỏi cùng lúc: **AI?** (IP của tôi), **ĐI ĐÂU?** (gateway), và một phần **AI?** nữa (DNS server để tra tên).

---

## 5. Debug DHCP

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

> **Trong container và Kubernetes thì KHÔNG có DHCP.** Docker và CNI plugin tự quản lý việc cấp IP (gọi là IPAM), Kubernetes cấp IP cho pod qua CNI chứ không qua DHCP, và `/etc/resolv.conf` trong pod do kubelet ghi vào trỏ tới CoreDNS. Đừng đi tìm lease ở đó — xem Bài 16.

---

## 🔬 LAB 1 — Nhìn thấy hàng xóm của mình

💻 *Chạy trên máy bạn.*

```bash
# Bảng ARP — danh sách "khuôn mặt" máy đã học được
ip neigh
# macOS/cũ: arp -a
```

Kết quả:

```
192.168.1.1  dev wlan0 lladdr 3c:84:6a:1b:2c:9d REACHABLE   ← router nhà bạn
192.168.1.15 dev wlan0 lladdr a4:83:e7:aa:bb:cc STALE       ← một máy khác
```

**Giải mã từng dòng**:

| Bạn thấy | Nghĩa là |
|---|---|
| `lladdr a4:83:...` | MAC học được của IP đó |
| `REACHABLE` | Vừa xác nhận gần đây, tin được |
| `STALE` | Đã lâu không liên lạc — vẫn dùng, nhưng sẽ hỏi lại khi cần |
| `FAILED` | Hỏi mà không ai trả lời → máy tắt, hoặc IP đó không tồn tại |

### Tự tay gây ra một ARP request

```bash
# 1. Tìm gateway của bạn (đừng đoán, hỏi máy)
GW=$(ip route | awk '/^default/ {print $3; exit}')
echo "Gateway: $GW"

# 2. Xoá sạch bảng ARP
sudo ip neigh flush all
ip neigh                     # → trống hoặc rất ít dòng

# 3. Ping gateway để buộc máy hỏi lại
ping -c 2 "$GW"

# 4. Nhìn lại
ip neigh                     # → dòng của gateway xuất hiện lại, kèm MAC
```

**💡 Nhận ra điều gì chưa?** Bạn vừa xoá một thứ rồi thấy nó **tự mọc lại**. Không ai cấu hình gì cả — máy tự hỏi, hàng xóm tự trả lời. Đó chính là ARP, và nó chạy âm thầm hàng nghìn lần mỗi ngày trên máy bạn.

### Xem có bao nhiêu máy trong mạng nhà bạn

```bash
# Lấy đúng dải mạng của chính máy bạn, không hardcode
PREFIX=$(ip -o -f inet addr show scope global | awk '{print $4}' | head -1 | cut -d. -f1-3)
echo "Đang quét dải: $PREFIX.0/24"

for i in $(seq 1 254); do
  ping -c1 -W1 "$PREFIX.$i" >/dev/null 2>&1 &
done; wait

ip neigh | grep -v FAILED
```

> ⚠️ Chỉ quét mạng của **chính bạn**. Quét mạng công ty hoặc mạng công cộng có thể bị coi là hành vi dò quét và kích hoạt cảnh báo bảo mật.

### Xem DHCP đã cấp cho bạn những gì

```bash
resolvectl status | grep -A3 "Link.*$(ip route | awk '/^default/ {print $5; exit}')"
ip addr show | grep -E "inet .*dynamic"      # có chữ "dynamic" = do DHCP cấp
```

**💡 Chú ý**: nếu thấy `dynamic` kèm `valid_lft` đang đếm ngược — đó là **lease** đang chạy. Hết hạn mà không gia hạn được thì máy bạn mất IP, và đó là một trong những lý do "tự nhiên mất mạng" mà khởi động lại router thì hết.

---

## Sai lầm kinh điển

> **1. Sửa `/etc/resolv.conf` bằng tay rồi ngạc nhiên vì nó bị ghi đè.**
> Trên máy dùng DHCP, file đó được **sinh lại tự động** mỗi lần gia hạn lease. Sửa tay chỉ sống tới lần renew tiếp theo. Muốn đổi vĩnh viễn thì sửa ở nguồn: cấu hình DHCP client, netplan, hoặc chính DHCP server.

> **2. Đặt IP tĩnh trùng với dải DHCP đang cấp.**
> Router không biết bạn vừa tự lấy `192.168.1.50`, nên vài hôm sau nó cấp đúng số đó cho một máy khác. Kết quả là **trùng IP** — bảng ARP nhảy qua lại giữa hai MAC, kết nối chập chờn theo kiểu không thể lý giải. Đặt IP tĩnh thì phải chọn ngoài dải DHCP.

> **3. Nghĩ rằng ping được là tầng 2 chắc chắn tốt.**
> Ping thành công chứng minh cả tầng 2 và 3 đều thông. Nhưng **ping thất bại thì không kết luận được gì** — rất nhiều nơi chặn ICMP vì tưởng làm vậy là an toàn. Bài 06 và Bài 09 nói kỹ chỗ này.

---

## Tự kiểm tra

> Tự trả lời **trước** khi mở đáp án. Cuối mỗi đáp án có ghi mục để bạn quay lại đọc nếu chưa chắc.

**1.** Vì sao biết IP của hàng xóm vẫn **chưa đủ** để gửi dữ liệu cho họ?

<details>
<summary>Đáp án</summary>

Vì máy tính không thực sự gửi dữ liệu bằng IP. Để **trao tận tay** ở chặng cuối, nó cần địa chỉ **MAC** của card mạng bên nhận.

Chia vai trò cho rõ:
- **Tầng 3 (IP)** lo việc đi đường dài — định tuyến toàn cầu.
- **Tầng 2 (MAC)** lo chặng cuối cùng — trao tận tay trong cùng một mạng LAN.

Mọi gói tin đều cần **cả hai**. ARP là cầu nối dịch IP → MAC. *(Mục 1)*
</details>

**2.** Nêu ba khác biệt cốt lõi giữa IP và MAC.

<details>
<summary>Đáp án</summary>

| | IP | MAC |
|---|---|---|
| Ai đặt | DHCP hoặc bạn tự đặt | Nhà sản xuất khắc vào lúc xuất xưởng |
| Đổi được không | Đổi thoải mái | Cố định (nhưng xem ghi chú dưới) |
| Phạm vi có nghĩa | **Toàn cầu** | **Chỉ trong cùng một mạng LAN** |

Khác biệt thứ ba là quan trọng nhất — nó giải thích vì sao máy bạn hỏi MAC của router chứ không bao giờ hỏi MAC của Google.

**Ghi chú thời nay**: iOS, Android và Windows hiện mặc định **random hoá MAC** khi kết nối WiFi để chống theo dõi. Nên đừng ngạc nhiên nếu tra 3 ký tự đầu ra một hãng lạ hoắc. *(Mục 1)*
</details>

**3.** Máy bạn muốn gửi gói tới `8.8.8.8`. Nó gửi ARP request hỏi MAC của ai?

<details>
<summary>Đáp án</summary>

Hỏi MAC của **default gateway**, không phải của `8.8.8.8`.

`8.8.8.8` nằm ở tận đâu đó ngoài internet, không nằm trong mạng LAN của bạn — mà MAC chỉ có ý nghĩa **trong cùng một LAN**. Hỏi MAC của nó là vô nghĩa vì không ai trong khu phố bạn giữ địa chỉ đó cả.

Máy bạn chỉ cần trao gói cho router ngay cạnh mình, phần còn lại là việc của router. *(Mục 2)*
</details>

**4.** Trong `ip neigh`, ba trạng thái `REACHABLE`, `STALE`, `FAILED` khác nhau thế nào? Trạng thái nào đáng lo?

<details>
<summary>Đáp án</summary>

| Trạng thái | Nghĩa là | Đáng lo? |
|---|---|---|
| `REACHABLE` | Vừa xác nhận gần đây, tin được | Không |
| `STALE` | Đã lâu không liên lạc — vẫn dùng, sẽ hỏi lại khi cần | Không, hoàn toàn bình thường |
| `FAILED` | Hỏi mà **không ai trả lời** | Có — máy tắt, hoặc IP đó không tồn tại |

`FAILED` với chính default gateway là dấu hiệu nghiêm trọng: bạn sắp mất kết nối ra ngoài. Đây cũng là nguyên nhân của lỗi `No route to host` mà [Bài 03](./03-ra-khoi-nha-routing-nat.md) sẽ nói. *(Mục 2 · Lab)*
</details>

**5.** Switch và router khác nhau ở tầng nào, và nhìn vào đâu để ra quyết định?

<details>
<summary>Đáp án</summary>

| | Switch | Router |
|---|---|---|
| Ẩn dụ | Bưu tá **trong** toà nhà | Bưu cục **liên tỉnh** |
| Làm việc ở tầng | **2** (MAC) | **3** (IP) |
| Nối cái gì | Các máy **trong cùng** một mạng | **Giữa các** mạng khác nhau |
| Nhìn vào đâu | MAC address | IP address |

Cái "cục WiFi" ở nhà bạn thực ra là **3–4 thiết bị trong 1**: router + switch + wireless access point (+ thường có cả modem). Đó là lý do nó vừa cấp IP, vừa nối các máy trong nhà, vừa đưa bạn ra internet. *(Mục 3)*
</details>

**6.** Kể 4 bước **DORA** và cho biết bước nào dùng broadcast.

<details>
<summary>Đáp án</summary>

```
1. DISCOVER → máy hét lên toàn mạng: "có server DHCP nào không?"   (BROADCAST)
2. OFFER    → server đáp: "lấy 10.0.1.50 nhé, kèm gateway và DNS"
3. REQUEST  → máy: "OK tôi nhận 10.0.1.50"                          (BROADCAST)
4. ACK      → server: "xác nhận, lease 3600 giây"
```

**Bước 1 và 3 dùng broadcast.**

- Bước 1: máy **chưa có IP nào** và **chưa biết DHCP server ở đâu** → không thể gửi gói có địa chỉ đàng hoàng, cũng không biết gửi cho ai. Broadcast là cách duy nhất.
- Bước 3: broadcast để **các DHCP server khác cũng biết** địa chỉ đó đã có chủ, tránh cấp trùng.

Sau đó máy tự gia hạn khi lease còn ~50%, thường không ai để ý. *(Mục 4)*
</details>

**7.** DHCP cấp cho bạn những gì **ngoài IP**? Kể ít nhất ba thứ và nói rõ mỗi thứ dùng làm gì.

<details>
<summary>Đáp án</summary>

```
IP address        → 10.0.1.50/24
Default gateway   → 10.0.1.1     ← ra khỏi subnet thì đi đường này (Bài 03)
DNS servers       → 10.0.0.2     ← ĐÂY chính là dòng nameserver trong
                                    /etc/resolv.conf (Bài 04)
Search domain     → ap-southeast-1.compute.internal
NTP servers       → đồng bộ thời gian
```

Đây là chỗ nhiều người bỏ sót, và nó dẫn tới một kết luận rất hữu dụng khi debug: **DNS sai có thể do DHCP sai**, không phải do ai đó sửa tay file `resolv.conf`. *(Mục 4)*
</details>

**8.** Cả một tầng văn phòng đột nhiên không vào được web, dù `ping` bằng IP vẫn tốt. Bạn nghi gì đầu tiên?

<details>
<summary>Đáp án</summary>

**DHCP đang phát sai DNS server.**

Ping IP tốt → tầng 2 và 3 đều ổn. Không vào được web bằng tên → hỏng ở khâu tra tên. Mà DNS server thì do **DHCP phát cho toàn mạng** — nên một cấu hình sai ở DHCP làm cả tầng cùng hỏng một lúc.

Nếu chỉ một máy hỏng thì mới nghi cấu hình riêng của máy đó. **Hỏng đồng loạt thì nghi nguồn chung.** *(Mục 4, 5)*
</details>

**9.** Làm sao biết IP hiện tại của máy là do DHCP cấp hay do ai đó đặt tĩnh?

<details>
<summary>Đáp án</summary>

```bash
ip addr show eth0 | grep -E "inet |valid_lft"
```

- Có chữ **`dynamic`** và `valid_lft` **đang đếm ngược** → do DHCP cấp, đó là **lease** đang chạy.
- Không có → IP tĩnh.

Hiểu điều này giúp bạn giải thích được một sự cố kinh điển: *"tự nhiên mất mạng, khởi động lại router thì hết"* — lease hết hạn mà không gia hạn được thì máy mất IP. *(Mục 5 · Lab)*
</details>

**10.** Bạn sửa `/etc/resolv.conf` để đổi DNS server. Vài giờ sau nó tự quay về giá trị cũ. Vì sao, và sửa đúng ở đâu?

<details>
<summary>Đáp án</summary>

Vì trên máy dùng DHCP, file đó được **sinh lại tự động** mỗi lần gia hạn lease. Sửa tay chỉ sống tới lần renew tiếp theo.

Sửa đúng phải ở **nguồn**:
- Cấu hình DHCP client trên máy, hoặc
- `/etc/netplan/*.yaml` với `dhcp4: no` + khai `nameservers` thủ công, hoặc
- Sửa ở chính **DHCP server** nếu muốn áp cho cả mạng (trên AWS là **DHCP option set** — Bài 13).

Đây là ví dụ điển hình của nguyên tắc: **sửa ở nơi sinh ra giá trị, không sửa ở nơi hiển thị nó.** *(Mục 4, 5)*
</details>

**11.** Trong container và Kubernetes có DHCP không? Nếu không thì IP ở đâu ra?

<details>
<summary>Đáp án</summary>

**Không có DHCP.**

- **Docker** tự quản lý việc cấp IP cho container (gọi là **IPAM**).
- **Kubernetes** cấp IP cho pod qua **CNI plugin**, không qua DHCP.
- `/etc/resolv.conf` trong pod do **kubelet ghi vào**, trỏ tới CoreDNS.

Nên đừng đi tìm file lease trong container — không có đâu. Chi tiết ở Bài 16. *(Mục 5)*
</details>

## Checklist bài 02

- [ ] Giải thích được vì sao biết IP vẫn chưa đủ để gửi dữ liệu
- [ ] Giải thích được ARP làm gì, và vì sao gói đi ra internet lại hỏi MAC của gateway
- [ ] Đọc được `ip neigh` và hiểu ý nghĩa `REACHABLE` / `STALE` / `FAILED`
- [ ] Phân biệt switch và router — mỗi cái làm việc ở tầng nào
- [ ] Kể được 4 bước DORA và những thứ DHCP cấp **ngoài** IP
- [ ] Biết `nameserver` trong `/etc/resolv.conf` từ đâu ra
- [ ] Dùng `ip addr` xác định được IP đang dùng là do DHCP cấp hay đặt tĩnh
- [ ] **Lab**: tự xoá bảng ARP rồi làm nó mọc lại

---

⬅️ [Bài 01 — Địa chỉ: IP và CIDR](./01-dia-chi-ip-va-cidr.md) · [📚 Mục lục](./README.md) · [Bài 03 — Ra khỏi nhà: routing, gateway, NAT](./03-ra-khoi-nha-routing-nat.md) ➡️
