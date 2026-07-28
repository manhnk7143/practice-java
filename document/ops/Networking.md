# Networking từ con số 0 — Hiểu mạng máy tính như hiểu một hệ thống bưu chính

> **Dành cho ai**: Người chưa biết gì về mạng, hoặc biết lõm bõm nhưng chưa có bức tranh tổng thể.
>
> **Không dành cho ai**: Người muốn đào sâu vào kernel networking, TCP congestion control, BGP. (Đó là tài liệu tầng tiếp theo.)
>
> **Cách đọc**: Đọc hết Phần I trước — đó là bộ khung để treo mọi kiến thức sau này. Nếu bạn cố nhảy vào Phần II mà chưa có khung, mọi thứ sẽ chỉ là một mớ thuật ngữ rời rạc.
>
> **Cách làm lab**: Mọi lab đều chạy được trên Linux/macOS/WSL2. Gõ tay, đừng copy-paste.

---

## Mục lục

**PHẦN I — TỔNG QUAN (không cần biết kỹ thuật)**
- [1. Câu hỏi mở đầu](#1-câu-hỏi-mở-đầu)
- [2. Mạng máy tính = Hệ thống bưu chính](#2-mạng-máy-tính--hệ-thống-bưu-chính)
- [3. Tại sao phải chia tầng?](#3-tại-sao-phải-chia-tầng)
- [4. Hành trình một lá thư](#4-hành-trình-một-lá-thư)

**PHẦN II — TỪNG NHÁNH CHI TIẾT (kèm lab)**
- [5. Địa chỉ — IP](#5-địa-chỉ--ip)
- [6. Trong cùng một toà nhà — LAN, MAC, ARP, DHCP](#6-trong-cùng-một-toà-nhà--lan-mac-arp-dhcp)
- [7. Ra khỏi toà nhà — Router, Gateway, Routing](#7-ra-khỏi-toà-nhà--router-gateway-routing)
- [8. Danh bạ — DNS](#8-danh-bạ--dns)
- [9. Số phòng — Port và Socket](#9-số-phòng--port-và-socket)
- [10. Chuyển phát — TCP và UDP](#10-chuyển-phát--tcp-và-udp)
- [11. Ngôn ngữ — HTTP](#11-ngôn-ngữ--http)
- [12. Niêm phong — TLS/HTTPS](#12-niêm-phong--tlshttps)
- [13. Người gác cổng — NAT, Firewall, Proxy, Load Balancer](#13-người-gác-cổng--nat-firewall-proxy-load-balancer)

**PHẦN III — GÓC NHÌN DEVELOPER**
- [14. Ba nhầm lẫn kinh điển](#14-ba-nhầm-lẫn-kinh-điển)
- [15. Đọc lỗi mạng như đọc bản đồ](#15-đọc-lỗi-mạng-như-đọc-bản-đồ)
- [16. Bộ công cụ và dùng khi nào](#16-bộ-công-cụ-và-dùng-khi-nào)

**PHẦN IV — RÁP LẠI**
- [17. Trả lời câu hỏi mở đầu](#17-trả-lời-câu-hỏi-mở-đầu)
- [18. Checklist tự đánh giá](#18-checklist-tự-đánh-giá)

---

# PHẦN I — TỔNG QUAN

## 1. Câu hỏi mở đầu

Bạn mở trình duyệt, gõ `google.com`, nhấn Enter. Nửa giây sau trang web hiện ra.

**Trong nửa giây đó, có khoảng 15 sự kiện khác nhau đã xảy ra, liên quan tới ít nhất 5 máy tính ở 3 quốc gia.**

Đọc xong tài liệu này, bạn sẽ kể lại được đầy đủ 15 sự kiện đó. Đừng vội tra Google — hãy để câu hỏi treo lơ lửng, chúng ta sẽ quay lại ở Phần IV.

---

## 2. Mạng máy tính = Hệ thống bưu chính

Đây là phép ẩn dụ sẽ theo bạn suốt tài liệu. Hãy đọc kỹ bảng này — mọi thứ phía sau chỉ là mở rộng của nó.

| Trong đời thật | Trong mạng máy tính |
|---|---|
| Địa chỉ nhà (số 5, ngõ 3, Cầu Giấy) | **Địa chỉ IP** (`192.168.1.5`) |
| Tên công ty ("Công ty ABC") | **Tên miền** (`google.com`) |
| Danh bạ điện thoại / tổng đài 1080 | **DNS** — tra tên ra địa chỉ |
| Số phòng trong toà nhà (P.301 - Kế toán) | **Port** (`:8080`, `:443`) |
| Lá thư (nội dung bên trong) | **Payload** — dữ liệu thật |
| Phong bì (ghi người gửi, người nhận) | **Header** — thông tin điều khiển |
| Bưu cục địa phương | **Switch** — chuyển thư trong khu phố |
| Trung tâm chia chọn liên tỉnh | **Router** — chuyển thư giữa các mạng |
| Xe tải, máy bay chở thư | **Dây cáp, sóng WiFi, cáp quang** |
| Thư bảo đảm (có ký nhận, gửi lại nếu mất) | **TCP** |
| Thư thường (thả vào hòm, không đảm bảo) | **UDP** |
| Niêm phong thư, chỉ người nhận mở được | **TLS / HTTPS** |
| Bảo vệ toà nhà (ai được vào, ai không) | **Firewall** |
| Lễ tân nhận thư rồi chuyển vào trong | **NAT / Reverse Proxy** |
| Nhân viên phân thư đều cho 5 phòng ban | **Load Balancer** |

### 2.1. Ba câu hỏi mà mọi hệ thống mạng phải trả lời

Bất kể công nghệ gì, mạng luôn phải giải quyết đúng 3 bài toán:

```
┌─────────────────────────────────────────────────────┐
│  1. AI?      → Làm sao xác định được người nhận?    │
│                (IP, MAC, tên miền)                   │
├─────────────────────────────────────────────────────┤
│  2. ĐI ĐÂU?  → Làm sao tìm đường tới đó?            │
│                (Routing, gateway, DNS)               │
├─────────────────────────────────────────────────────┤
│  3. THẾ NÀO? → Làm sao đảm bảo đến nơi, đúng thứ    │
│                tự, không bị đọc trộm?                │
│                (TCP/UDP, TLS)                        │
└─────────────────────────────────────────────────────┘
```

Mỗi khi bạn học một khái niệm mạng mới, hãy tự hỏi: *"Cái này trả lời câu hỏi nào trong ba câu trên?"* Bạn sẽ không bao giờ bị lạc.

---

## 3. Tại sao phải chia tầng?

### 3.1. Câu chuyện

Hãy tưởng tượng bạn gửi một hợp đồng từ Hà Nội sang Tokyo.

- **Bạn** chỉ quan tâm: nội dung hợp đồng, gửi cho ai.
- **Nhân viên bưu điện** không đọc hợp đồng. Họ chỉ quan tâm: địa chỉ đúng chưa, cân nặng bao nhiêu, cước phí thế nào.
- **Người lái xe tải** không quan tâm địa chỉ cuối cùng. Anh ta chỉ cần chở kiện hàng này tới sân bay Nội Bài.
- **Phi công** không quan tâm gì ngoài việc bay từ Nội Bài tới Narita.

**Không ai cần biết toàn bộ hệ thống.** Mỗi người chỉ làm đúng việc của mình, và tin rằng tầng dưới sẽ lo phần còn lại.

Đây chính xác là ý tưởng **phân tầng (layering)** trong mạng. Lợi ích khổng lồ:
- Đổi từ xe tải sang tàu hoả? Bạn không cần viết lại hợp đồng.
- Đổi từ WiFi sang 4G? App của bạn không cần sửa một dòng code.

### 3.2. Mô hình 5 tầng (đủ dùng cho 95% trường hợp)

Bạn sẽ nghe nói về "mô hình OSI 7 tầng". Nó đúng về lý thuyết nhưng rườm rà trong thực tế. Đây là bản 5 tầng thực dụng:

```
┌──────────────────────────────────────────────────────────────┐
│ TẦNG 5 — ỨNG DỤNG                                             │
│ "Nội dung lá thư"                                             │
│ HTTP, DNS, SMTP, SSH, FTP                                     │
│ → Bạn (developer) làm việc chủ yếu ở đây                      │
├──────────────────────────────────────────────────────────────┤
│ TẦNG 4 — VẬN CHUYỂN                                           │
│ "Thư bảo đảm hay thư thường? Gửi tới phòng số mấy?"           │
│ TCP, UDP  |  Port                                             │
├──────────────────────────────────────────────────────────────┤
│ TẦNG 3 — MẠNG                                                 │
│ "Địa chỉ nhà ở đâu? Đi đường nào?"                            │
│ IP, Routing, ICMP (ping)                                      │
├──────────────────────────────────────────────────────────────┤
│ TẦNG 2 — LIÊN KẾT                                             │
│ "Trao tay cho hàng xóm kế bên"                                │
│ Ethernet, WiFi, MAC address, ARP, Switch                      │
├──────────────────────────────────────────────────────────────┤
│ TẦNG 1 — VẬT LÝ                                               │
│ "Dây, sóng, ánh sáng"                                         │
│ Cáp đồng, cáp quang, sóng radio                               │
└──────────────────────────────────────────────────────────────┘
```

### 3.3. Đóng gói — Phong bì trong phong bì

Khi dữ liệu đi **xuống** các tầng, mỗi tầng bọc thêm một lớp phong bì (header) của mình:

```
Bạn viết:                    [ Xin chào ]

Tầng 5 (HTTP) bọc:      [HTTP][ Xin chào ]
Tầng 4 (TCP) bọc:   [TCP][HTTP][ Xin chào ]
Tầng 3 (IP) bọc: [IP][TCP][HTTP][ Xin chào ]
Tầng 2 bọc: [Eth][IP][TCP][HTTP][ Xin chào ][Eth-đuôi]
                                              ↓
                                    Truyền qua dây/sóng
                                              ↓
Bên nhận bóc ngược lại từng lớp → cuối cùng còn: [ Xin chào ]
```

**Một hình ảnh dễ nhớ**: giống búp bê Nga Matryoshka. Mỗi tầng chỉ mở đúng lớp của mình, không quan tâm bên trong là gì.

**Hệ quả thực tế bạn sẽ gặp**:
- Mỗi lớp header tốn vài chục byte → gọi là **overhead**. Gửi 1 byte dữ liệu thực tế tốn ~60 byte trên dây.
- Router chỉ đọc tới **tầng 3** (IP). Nó không biết bên trong là HTTP hay gì.
- Firewall đọc tầng 3-4 (IP + port) gọi là **firewall tầng 4**. Loại đọc được cả nội dung HTTP gọi là **firewall tầng 7** (đắt hơn nhiều).

---

## 4. Hành trình một lá thư

Hãy đi chậm qua một ví dụ hoàn toàn phi kỹ thuật trước.

**Bối cảnh**: Bạn (ở Hà Nội) muốn gửi thư cho Phòng Kế Toán của Công ty ABC (ở Sài Gòn).

**Bước 1 — Bạn không biết địa chỉ, chỉ biết tên công ty.**
→ Bạn gọi tổng đài 1080 hỏi: "Công ty ABC ở đâu?"
→ Tổng đài trả lời: "Số 10, đường Nguyễn Huệ, Q1, TP.HCM"
> Đây là **DNS**.

**Bước 2 — Bạn viết thư, cho vào phong bì.**
→ Ghi: Người nhận (địa chỉ + Phòng Kế Toán), Người gửi (địa chỉ nhà bạn).
> Địa chỉ = **IP**. Phòng Kế Toán = **Port**.

**Bước 3 — Bạn ra bưu điện phường.**
→ Bưu điện phường nhìn địa chỉ, thấy không phải trong phường mình.
→ Chuyển lên trung tâm chia chọn Hà Nội.
> Đây là **default gateway** — "cái gì không phải của tôi thì đẩy lên trên".

**Bước 4 — Trung tâm Hà Nội → Trung tâm TP.HCM.**
→ Đi qua nhiều chặng: xe tải, kho trung chuyển, máy bay.
→ **Mỗi chặng chỉ biết chặng tiếp theo, không ai biết toàn bộ hành trình.**
> Đây là **routing**. Mỗi router chỉ biết "gói này thì đẩy ra cổng nào".

**Bước 5 — Bưu điện Q1 → Toà nhà ABC.**
→ Bảo vệ toà nhà kiểm tra: thư này có được phép vào không?
> Đây là **firewall**.

**Bước 6 — Lễ tân nhận thư, nhìn "Phòng Kế Toán", chuyển lên tầng 3.**
> Đây là **NAT / reverse proxy** — bên ngoài chỉ thấy một địa chỉ toà nhà, bên trong có nhiều phòng.

**Bước 7 — Kế toán mở thư, đọc, viết thư trả lời.**
→ Toàn bộ quá trình lặp lại theo chiều ngược.

**Nếu bạn hiểu được 7 bước này, bạn đã hiểu 70% networking.** Phần còn lại chỉ là chi tiết kỹ thuật của từng bước.

---

# PHẦN II — TỪNG NHÁNH CHI TIẾT

## 5. Địa chỉ — IP

### 5.1. IP là gì

**IP address** là địa chỉ của một máy trong mạng. Giống địa chỉ nhà: phải duy nhất trong phạm vi của nó, và phải có thì bưu tá mới tìm được.

Dạng phổ biến nhất — **IPv4** — gồm 4 số, mỗi số từ 0 đến 255:

```
192.168.1.10
 │   │  │  │
 └───┴──┴──┴─→ mỗi phần gọi là "octet", 8 bit → tổng 32 bit
```

Tổng cộng có 2³² ≈ **4,3 tỷ** địa chỉ. Nghe nhiều, nhưng thế giới có 8 tỷ người và mỗi người vài thiết bị → **đã hết từ lâu**. Đó là lý do sinh ra NAT (mục 13) và IPv6.

**IPv6** dùng 128 bit, dạng: `2001:0db8:85a3::8a2e:0370:7334`. Số lượng địa chỉ nhiều tới mức mỗi hạt cát trên Trái Đất có thể có hàng tỷ địa chỉ.

### 5.2. IP Public vs IP Private — phân biệt sống còn

Đây là khái niệm mà **90% người mới bị nhầm**.

| | IP Private | IP Public |
|---|---|---|
| Ẩn dụ | Số phòng trong toà nhà ("P.301") | Địa chỉ toà nhà ("Số 10 Nguyễn Huệ") |
| Ai thấy được | Chỉ trong mạng nội bộ | Cả Internet |
| Duy nhất? | Chỉ duy nhất trong mạng đó | Duy nhất toàn cầu |
| Ví dụ | `192.168.1.5`, `10.0.0.3` | `123.45.67.89` |

**Ba dải IP private** (nhớ thuộc lòng, bạn sẽ gặp hàng ngày):

```
10.0.0.0     – 10.255.255.255      (10.0.0.0/8)      ← thường dùng ở công ty lớn, cloud
172.16.0.0   – 172.31.255.255      (172.16.0.0/12)   ← Docker hay dùng dải này!
192.168.0.0  – 192.168.255.255     (192.168.0.0/16)  ← router WiFi ở nhà
```

**Hàng triệu nhà cùng dùng `192.168.1.1` — và không sao cả**, vì địa chỉ đó chỉ có ý nghĩa bên trong mỗi nhà. Giống như hàng triệu toà nhà đều có "Phòng 301".

### 5.3. Subnet mask và CIDR — "hàng xóm của tôi là ai?"

Máy tính cần biết: *địa chỉ này là hàng xóm cùng khu phố (gửi thẳng), hay ở tỉnh khác (phải nhờ bưu điện)?*

**Subnet mask** trả lời câu hỏi đó. Nó chia địa chỉ IP thành 2 phần:

```
IP:      192.168.1.  10
Mask:    255.255.255.0     hay viết gọn:  /24
         └────┬────┘  └┬┘
         Phần MẠNG    Phần MÁY
        (khu phố)     (số nhà)
```

Nghĩa là: **mọi máy có 3 số đầu giống nhau (`192.168.1.x`) đều là hàng xóm**, nói chuyện trực tiếp được.

Ký hiệu `/24` gọi là **CIDR**, nghĩa là "24 bit đầu là phần mạng".

| CIDR | Số địa chỉ | Dùng khi |
|---|---|---|
| `/24` | 256 (254 dùng được) | Mạng LAN gia đình, văn phòng nhỏ |
| `/16` | 65.536 | Mạng công ty lớn, VPC trên cloud |
| `/8` | 16.7 triệu | Rất lớn |
| `/32` | 1 | Chỉ đúng một máy (hay dùng trong firewall rule) |

> **Tại sao 256 mà chỉ dùng được 254?** Địa chỉ đầu (`192.168.1.0`) là "tên của khu phố" (network address), địa chỉ cuối (`192.168.1.255`) là "loa phường" (broadcast address) — gửi vào đó là mọi máy đều nhận.

### 5.4. Vài địa chỉ đặc biệt phải biết

| Địa chỉ | Ý nghĩa | Khi nào gặp |
|---|---|---|
| `127.0.0.1` | **localhost** — chính máy này | Chạy app local |
| `0.0.0.0` | "Mọi địa chỉ" / "không xác định" | Cấu hình app lắng nghe |
| `192.168.1.1` | Thường là router/gateway ở nhà | Vào trang quản trị WiFi |
| `255.255.255.255` | Broadcast toàn mạng | DHCP |
| `8.8.8.8` | DNS server công cộng của Google | Cấu hình DNS |

---

### 🔬 LAB 1 — Nhìn địa chỉ của chính mình

```bash
# Xem tất cả interface mạng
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
- `lo` = loopback = chính máy này. IP `127.0.0.1`. Interface ảo, luôn tồn tại.
- `wlan0` = card WiFi. IP `192.168.1.10`, mask `/24`.
- `brd 192.168.1.255` = địa chỉ broadcast của mạng này.
- `mtu 1500` = kích thước gói tin tối đa (byte). Dữ liệu lớn hơn sẽ bị chia nhỏ.

**Câu hỏi tự trả lời**:
1. IP của bạn là public hay private? (Xem lại 3 dải ở mục 5.2)
2. Hàng xóm của bạn có dải IP từ đâu đến đâu?

**Xem IP public thật của bạn** (khác hoàn toàn IP private ở trên):

```bash
curl ifconfig.me
# hoặc
curl -s https://api.ipify.org
```

**💡 Nhận ra điều gì chưa?** IP bạn thấy trong `ip addr` (192.168.x.x) **hoàn toàn khác** IP mà Internet thấy. Cả nhà bạn — điện thoại, laptop, TV — đều dùng **chung một IP public**. Cơ chế làm điều đó tên là NAT, sẽ nói ở mục 13.

---

### 🔬 LAB 2 — Tự tính subnet

Không cần công cụ, chỉ cần logic. Cho `192.168.1.10/24`:

- Phần mạng: `192.168.1` (24 bit đầu = 3 octet đầu)
- Dải địa chỉ: `192.168.1.0` → `192.168.1.255`
- Dùng được: `192.168.1.1` → `192.168.1.254`
- Broadcast: `192.168.1.255`

**Kiểm chứng bằng công cụ**:

```bash
sudo apt install ipcalc -y
ipcalc 192.168.1.10/24
ipcalc 10.0.0.5/16
ipcalc 172.17.0.2/16    # ← dải Docker hay dùng, thử xem
```

**Bài tập**: Không nhìn công cụ, tự trả lời rồi mới kiểm chứng:
1. `10.0.5.20/16` — hàng xóm của nó là dải nào?
2. Một mạng `/26` có bao nhiêu địa chỉ dùng được?
3. `192.168.1.10` và `192.168.2.10` có phải hàng xóm không (mask `/24`)?

<details>
<summary>Đáp án</summary>

1. `10.0.0.0` → `10.0.255.255` (16 bit đầu = `10.0`)
2. 2^(32-26) = 64 địa chỉ, dùng được 62
3. **Không**. Octet thứ 3 khác nhau (1 vs 2), mà `/24` coi 3 octet đầu là phần mạng. Chúng phải đi qua router mới nói chuyện được.
</details>

---

## 6. Trong cùng một toà nhà — LAN, MAC, ARP, DHCP

### 6.1. Vấn đề: IP không đủ để giao hàng

Đây là điều gây bối rối nhất cho người mới: **máy tính không thực sự gửi dữ liệu bằng IP.**

Ẩn dụ: Bạn biết "Phòng 301, toà nhà ABC" — nhưng để trao tận tay, bưu tá vẫn cần biết *khuôn mặt* người nhận.

- **IP** = địa chỉ (có thể thay đổi, do phần mềm cấp)
- **MAC address** = "khuôn mặt", định danh vật lý của card mạng, được nhà sản xuất khắc vào

```
MAC:  a4:83:e7:1b:2c:9d
      └──┬──┘ └───┬──┘
      Hãng SX   Số seri
```

MAC chỉ có ý nghĩa **trong cùng một mạng LAN**. Ra khỏi LAN là vô nghĩa.

### 6.2. ARP — "Ai là chủ của IP này?"

Máy A (`192.168.1.10`) muốn gửi cho máy B (`192.168.1.20`). Nó biết IP nhưng không biết MAC. Nó làm gì?

**Nó hét lên cho cả mạng nghe** (broadcast):

```
A → TẤT CẢ:  "Ai đang giữ IP 192.168.1.20? Cho tôi biết MAC của bạn!"
B → A:        "Tôi đây! MAC của tôi là a4:83:e7:1b:2c:9d"
```

Đây là **ARP (Address Resolution Protocol)**. Máy A lưu kết quả vào **ARP cache** để lần sau khỏi hỏi lại.

> Giống như bạn hỏi lớn trong phòng: "Ai là anh Minh phòng kế toán?" — người đó giơ tay, và bạn nhớ mặt anh ta cho lần sau.

### 6.3. Switch vs Router — khác nhau chỗ nào

| | Switch | Router |
|---|---|---|
| Ẩn dụ | Bưu tá trong toà nhà | Bưu cục liên tỉnh |
| Làm việc ở tầng | 2 (MAC) | 3 (IP) |
| Nối cái gì | Các máy **trong cùng** một mạng | **Giữa các** mạng khác nhau |
| Nhìn vào đâu để quyết định | MAC address | IP address |

**Cái "cục WiFi" ở nhà bạn thực ra là 3 thiết bị trong 1**: router + switch + wireless access point (+ thường có cả modem).

### 6.4. DHCP — Ai cấp IP cho bạn?

Bạn cắm laptop vào WiFi, tự nhiên có IP. Ai cấp?

**DHCP server** (thường chính là router). Quy trình gọi là **DORA**:

```
1. DISCOVER  Máy mới → cả mạng: "Có ai cấp IP cho tôi không?" (broadcast)
2. OFFER     DHCP server → máy:  "Lấy 192.168.1.50 nhé, gateway là .1, DNS là .1"
3. REQUEST   Máy → server:       "OK tôi lấy cái đó"
4. ACK       Server → máy:       "Xác nhận. Dùng trong 24 giờ."
```

**Hệ quả thực tế**: IP của bạn có **thời hạn thuê (lease)**. Hết hạn phải gia hạn. Đây là lý do IP máy bạn có thể đổi sau khi restart router — và tại sao server thì nên đặt **IP tĩnh**.

---

### 🔬 LAB 3 — Nhìn thấy hàng xóm của mình

```bash
# Xem bảng ARP — danh sách "khuôn mặt" máy đã học được
ip neigh
# macOS/cũ: arp -a
```

Kết quả:

```
192.168.1.1 dev wlan0 lladdr 3c:84:6a:1b:2c:9d REACHABLE   ← router
192.168.1.15 dev wlan0 lladdr a4:83:e7:aa:bb:cc STALE      ← máy khác
```

**Thực hành gây ra một ARP request**:

```bash
# Xoá cache
sudo ip neigh flush all
ip neigh                     # → trống

# Ping router để buộc học lại
ping -c 2 192.168.1.1        # ← đổi thành IP router của bạn
ip neigh                     # → xuất hiện lại!
```

**Quét xem có bao nhiêu máy trong mạng nhà bạn**:

```bash
# Ping toàn dải (chỉ làm trên mạng của chính bạn!)
for i in $(seq 1 254); do
  ping -c1 -W1 192.168.1.$i >/dev/null 2>&1 && echo "Sống: 192.168.1.$i" &
done; wait
ip neigh
```

**Xem thông tin DHCP đã nhận**:

```bash
# Ubuntu/Debian
cat /var/lib/dhcp/dhclient.leases 2>/dev/null | tail -20
# hoặc với NetworkManager
nmcli device show | grep -E "IP4|GATEWAY|DNS"
```

**Câu hỏi**: Router nhà bạn cấp cho bạn những thông tin gì ngoài IP? (Gợi ý: có ít nhất 3 thứ)

---

## 7. Ra khỏi toà nhà — Router, Gateway, Routing

### 7.1. Default Gateway — "cửa ra"

Máy bạn có một quy tắc rất đơn giản:

```
Muốn gửi tới IP X:
   ├─ X có cùng phần mạng với tôi không?
   │    ├─ CÓ  → Hỏi ARP, gửi thẳng cho nó
   │    └─ KHÔNG → Gửi cho DEFAULT GATEWAY, nhờ nó lo
```

**Default gateway** = cửa ra của mạng, thường là router. Ẩn dụ: bảo vệ toà nhà — "cái gì không phải của toà nhà này, cứ đưa tôi, tôi gửi ra ngoài".

### 7.2. Routing Table — bảng chỉ đường

Mỗi máy (và mỗi router) có một bảng định tuyến. Đọc từ trên xuống, khớp cái nào cụ thể nhất thì dùng:

```
Đích                Gateway         Interface
192.168.1.0/24      (trực tiếp)     wlan0      ← hàng xóm, gửi thẳng
0.0.0.0/0           192.168.1.1     wlan0      ← "tất cả còn lại", đẩy cho router
```

`0.0.0.0/0` nghĩa là "khớp với mọi địa chỉ" — đây chính là **default route**.

### 7.3. Hop by hop — không ai biết toàn bộ đường đi

Đây là ý tưởng đẹp nhất của Internet, và cũng bất ngờ nhất với người mới:

**Không có bất kỳ ai — không máy nào, không tổ chức nào — biết toàn bộ đường đi từ máy bạn tới Google.**

Mỗi router chỉ biết đúng một việc: *"gói tin đi tới đích X thì tôi đẩy sang router kế bên nào"*. Cứ thế, gói tin nhảy từ router này sang router khác (mỗi lần nhảy gọi là một **hop**) cho tới khi tới đích.

> Giống như bạn hỏi đường ở nơi lạ: mỗi người chỉ nói "đi thẳng, tới ngã tư rẽ phải rồi hỏi tiếp". Không ai vẽ cho bạn cả bản đồ, nhưng cuối cùng bạn vẫn tới nơi.

Điều này làm Internet **cực kỳ bền bỉ**: một tuyến đứt, router tự tìm tuyến khác, không cần ai điều phối trung tâm.

---

### 🔬 LAB 4 — Đọc bảng định tuyến và theo dấu gói tin

```bash
ip route
# macOS: netstat -rn
```

Kết quả điển hình:

```
default via 192.168.1.1 dev wlan0 proto dhcp metric 600
192.168.1.0/24 dev wlan0 proto kernel scope link src 192.168.1.10
```

Dòng 1 = default route. Dòng 2 = mạng trực tiếp.

**Kiểm tra máy sẽ đi đường nào tới một IP cụ thể**:

```bash
ip route get 8.8.8.8
# → 8.8.8.8 via 192.168.1.1 dev wlan0 src 192.168.1.10
#            ↑ qua gateway

ip route get 192.168.1.20
# → 192.168.1.20 dev wlan0 src 192.168.1.10
#    (không có "via" = gửi thẳng, là hàng xóm)
```

**Theo dấu từng chặng tới Google**:

```bash
traceroute google.com
# hoặc tốt hơn:
sudo apt install mtr -y && sudo mtr google.com
```

Kết quả:

```
1  192.168.1.1        1.2 ms     ← router nhà bạn
2  10.x.x.x           8.5 ms     ← mạng của ISP (VNPT/Viettel/FPT)
3  113.x.x.x         12.1 ms     ← router biên của ISP
4  ...               45.3 ms     ← ra quốc tế (thường qua Singapore/Hong Kong)
...
12 142.250.x.x       68.2 ms     ← Google
```

**Quan sát và suy ngẫm**:
- Đếm số hop. Thường 8–15 chặng để tới Google.
- Nhìn cột thời gian: chỗ nào nhảy vọt (VD từ 12ms lên 45ms) chính là lúc gói tin **ra khỏi Việt Nam** (cáp quang biển).
- Nếu thấy `* * *` ở vài hop: router đó được cấu hình không trả lời, **không phải lỗi**.

**So sánh**:

```bash
traceroute vnexpress.net     # server trong nước — ít hop, latency thấp
traceroute github.com        # server nước ngoài — nhiều hop hơn
```

**💡 Bạn vừa nhìn thấy hình dạng vật lý của Internet.** Mỗi dòng là một thiết bị thật, ở một nơi thật trên Trái Đất.

---

## 8. Danh bạ — DNS

### 8.1. Vấn đề

Con người nhớ `google.com`. Máy tính cần `142.250.190.78`. Cần một cuốn danh bạ ở giữa.

**DNS (Domain Name System)** chính là cuốn danh bạ đó — nhưng là một cuốn danh bạ **phân tán toàn cầu**, không ai sở hữu toàn bộ.

### 8.2. Cấu trúc tên miền — đọc từ PHẢI sang TRÁI

```
       www  .  google  .  com  .
        │       │         │    │
        │       │         │    └─ Root (dấu chấm ẩn, thường không viết)
        │       │         └────── TLD (Top-Level Domain)
        │       └──────────────── Domain (tên bạn mua)
        └──────────────────────── Subdomain (bạn tự tạo, miễn phí)
```

Ẩn dụ địa chỉ: `Việt Nam → Hà Nội → Cầu Giấy → Số 5`. Đọc ngược từ rộng tới hẹp.

### 8.3. Quá trình phân giải — 5 chặng

Bạn gõ `www.google.com`. Máy bạn thực sự làm gì?

```
Bước 0: Kiểm tra cache trong máy         → có rồi? Xong luôn.
        Kiểm tra file /etc/hosts          → có ghi đè? Dùng luôn.
              ↓ không có
Bước 1: Hỏi RESOLVER (thường là router hoặc 8.8.8.8)
        "www.google.com ở đâu?"
              ↓ resolver cũng không biết, nó đi hỏi hộ bạn
Bước 2: Resolver → ROOT SERVER
        "Ai quản lý .com?"
        Root: "Hỏi TLD server của .com đi, đây là địa chỉ"
              ↓
Bước 3: Resolver → TLD SERVER (.com)
        "Ai quản lý google.com?"
        TLD: "Hỏi ns1.google.com, đây là địa chỉ"
              ↓
Bước 4: Resolver → AUTHORITATIVE SERVER (của Google)
        "www.google.com là IP nào?"
        Google: "142.250.190.78, giữ trong 300 giây nhé"
              ↓
Bước 5: Resolver lưu cache, trả về cho bạn
```

**Điểm quan trọng**: Bạn chỉ hỏi **một câu**. Resolver đi hỏi 3 nơi hộ bạn. Đây gọi là **recursive query**.

### 8.4. Các loại bản ghi cần biết

| Loại | Ý nghĩa | Ví dụ |
|---|---|---|
| **A** | Tên → IPv4 | `google.com → 142.250.190.78` |
| **AAAA** | Tên → IPv6 | `google.com → 2404:6800::200e` |
| **CNAME** | Tên → Tên khác (bí danh) | `www.abc.com → abc.com` |
| **MX** | Máy chủ nhận email | `gmail-smtp-in.l.google.com` |
| **TXT** | Ghi chú tự do | Xác thực domain, SPF chống giả mạo email |
| **NS** | Ai quản lý domain này | `ns1.google.com` |

### 8.5. TTL và cache — con dao hai lưỡi

Mỗi bản ghi có **TTL (Time To Live)** — thời gian được phép cache, tính bằng giây.

- TTL cao (86400 = 1 ngày): nhanh, ít tải, nhưng **đổi IP thì cả ngày sau người dùng mới thấy**.
- TTL thấp (60 giây): đổi IP là có hiệu lực gần như ngay, nhưng tải lên DNS server cao hơn.

**Mẹo vận hành**: Trước khi chuyển server, hạ TTL xuống 60 giây **trước vài ngày**. Chuyển xong, ổn định rồi mới nâng lại.

---

### 🔬 LAB 5 — Tra cứu DNS bằng tay

```bash
sudo apt install dnsutils -y     # cài dig
```

**Tra cơ bản**:

```bash
dig google.com
```

Đọc kết quả — chú ý 3 phần:

```
;; QUESTION SECTION:
;google.com.            IN  A              ← câu hỏi

;; ANSWER SECTION:
google.com.     212     IN  A   142.250.190.78
                 ↑                    ↑
              TTL còn lại (giây)    câu trả lời

;; Query time: 24 msec                    ← mất bao lâu
;; SERVER: 192.168.1.1#53                 ← ai trả lời
```

**Chạy lại ngay lập tức**:

```bash
dig google.com | grep "Query time"
```

**💡 Quan sát**: Lần 2 nhanh hơn hẳn (24ms → 0ms) và TTL đã giảm. Đó là **cache** đang hoạt động.

**Xem toàn bộ hành trình 5 chặng ở mục 8.3**:

```bash
dig +trace google.com
```

Bạn sẽ thấy đúng chuỗi: Root → TLD `.com` → Authoritative của Google. **Đây là lab quan trọng nhất của mục này** — nó biến lý thuyết thành thứ nhìn thấy được.

**Tra từng loại bản ghi**:

```bash
dig google.com A          # IPv4
dig google.com AAAA       # IPv6
dig google.com MX         # mail server
dig google.com NS         # ai quản lý
dig google.com TXT        # ghi chú
dig -x 8.8.8.8            # reverse: IP → tên
```

**So sánh các DNS resolver**:

```bash
time dig @8.8.8.8 github.com +short     # Google DNS
time dig @1.1.1.1 github.com +short     # Cloudflare DNS
time dig @192.168.1.1 github.com +short # Router nhà bạn
```

Có thể kết quả **IP khác nhau** — không phải lỗi. Các site lớn dùng CDN, trả IP gần bạn nhất.

**Ghi đè DNS bằng /etc/hosts** (rất hữu ích khi dev):

```bash
echo "127.0.0.1  my-app.local" | sudo tee -a /etc/hosts
ping my-app.local        # → trỏ về chính máy bạn
```

**💡 Điều bạn vừa làm**: `/etc/hosts` được kiểm tra **trước cả DNS**. Đây là cách bạn "lừa" máy tính trỏ một domain về bất kỳ đâu — cực kỳ hữu ích để test trước khi đổi DNS thật.

Nhớ dọn dẹp sau khi test:
```bash
sudo sed -i '/my-app.local/d' /etc/hosts
```

---

## 9. Số phòng — Port và Socket

### 9.1. Vấn đề

Một máy chủ chỉ có **một** IP, nhưng chạy **nhiều** dịch vụ cùng lúc: web, database, SSH, email. Gói tin đến, làm sao biết giao cho ai?

→ **Port**. Ẩn dụ: toà nhà có một địa chỉ, nhưng nhiều phòng ban đánh số.

```
192.168.1.10 : 8080
     │           │
   Toà nhà    Phòng số
```

Port là số từ **0 đến 65535**.

### 9.2. Các port cần thuộc lòng

| Port | Dịch vụ | Ghi nhớ |
|---|---|---|
| **22** | SSH | Đăng nhập server từ xa |
| **53** | DNS | Tra tên miền |
| **80** | HTTP | Web không mã hoá |
| **443** | HTTPS | Web có mã hoá |
| **3306** | MySQL | |
| **5432** | PostgreSQL | |
| **6379** | Redis | |
| **27017** | MongoDB | |
| **8080** | HTTP thay thế | Dev hay dùng |

**Ba khoảng port**:

```
0    – 1023   : Well-known. Cần quyền root/admin mới bind được.
1024 – 49151  : Registered. App thường dùng.
49152– 65535  : Ephemeral. Hệ điều hành tự cấp cho kết nối ra ngoài.
```

> **Tại sao port < 1024 cần root?** Cơ chế bảo mật cũ: để user thường không giả mạo được dịch vụ hệ thống. Đây cũng là lý do app Node/Java của bạn thường chạy port 3000/8080 rồi để nginx (chạy root) đứng trước ở port 80/443.

### 9.3. Socket — một kết nối được định danh thế nào

Một kết nối TCP được xác định bởi **bộ 4 giá trị**:

```
(IP nguồn, Port nguồn, IP đích, Port đích)
```

Ví dụ bạn mở 3 tab cùng vào google.com:

```
Tab 1:  192.168.1.10:52341  →  142.250.190.78:443
Tab 2:  192.168.1.10:52342  →  142.250.190.78:443
Tab 3:  192.168.1.10:52343  →  142.250.190.78:443
                    └───┬──┘
              Port nguồn KHÁC nhau → 3 kết nối riêng biệt
```

**Đây là lý do server chỉ mở một port 443 mà phục vụ được hàng triệu người cùng lúc** — mỗi client có port nguồn riêng.

### 9.4. LISTEN vs ESTABLISHED

- **LISTEN**: server đang mở cửa chờ khách. Chưa có ai kết nối.
- **ESTABLISHED**: đã có một kết nối thật đang hoạt động.

---

### 🔬 LAB 6 — Xem cửa nào đang mở

```bash
# Liệt kê mọi port đang lắng nghe + tiến trình nào giữ
sudo ss -tulpn
```

Giải mã flag: `t`=TCP, `u`=UDP, `l`=listening, `p`=process, `n`=hiện số thay vì tên.

```
Netid  State   Local Address:Port    Process
tcp    LISTEN  0.0.0.0:22            sshd
tcp    LISTEN  127.0.0.1:5432        postgres
tcp    LISTEN  0.0.0.0:80            nginx
```

**💡 Chú ý cột địa chỉ — đây là điểm cực kỳ quan trọng**:
- `0.0.0.0:22` = lắng nghe trên **mọi** interface → **truy cập được từ ngoài**
- `127.0.0.1:5432` = **chỉ** lắng nghe localhost → **bên ngoài KHÔNG vào được**

Sự khác biệt này gây ra vô số giờ debug. Chúng ta sẽ nói kỹ ở mục 14.

**Xem các kết nối đang hoạt động**:

```bash
ss -tn state established
```

**Thực hành — tự tạo một server**:

```bash
# Terminal 1: mở "phòng" số 9999
nc -l 9999

# Terminal 2: kiểm tra
sudo ss -tulpn | grep 9999

# Terminal 3: kết nối vào và gõ gì đó
nc localhost 9999
```

Gõ ở Terminal 3 → chữ hiện ở Terminal 1. **Bạn vừa tạo ra một ứng dụng mạng.**

**Thử port đã bị chiếm**:

```bash
# Terminal 4, trong khi Terminal 1 còn chạy
nc -l 9999
# → nc: Address already in use
```

**💡 Một port chỉ được một tiến trình giữ.** Đây là nguồn gốc của lỗi `port already in use` mà bạn gặp hàng ngày.

**Tìm và giết tiến trình đang chiếm port**:

```bash
sudo ss -tulpn | grep :9999
sudo lsof -i :9999
# kill <PID>
```

**Kiểm tra port của máy khác có mở không**:

```bash
nc -zv google.com 443     # → succeeded
nc -zv google.com 22      # → treo rồi timeout (Google không mở SSH cho bạn)
```

---

## 10. Chuyển phát — TCP và UDP

### 10.1. Hai triết lý

| | TCP | UDP |
|---|---|---|
| Ẩn dụ | **Thư bảo đảm** — ký nhận, mất thì gửi lại | **Thả tờ rơi** — gửi xong là xong |
| Đảm bảo tới nơi | Có | Không |
| Đảm bảo đúng thứ tự | Có | Không |
| Tốc độ | Chậm hơn | Nhanh hơn |
| Thiết lập kết nối | Có (bắt tay 3 bước) | Không |
| Dùng cho | Web, email, file, database | Video call, game, DNS, streaming |

### 10.2. TCP — Bắt tay 3 bước

Trước khi gửi dữ liệu, hai bên phải "chào hỏi":

```
Client                              Server
   │                                   │
   │ ──── 1. SYN ────────────────────▶ │   "Chào, tôi muốn kết nối"
   │                                   │
   │ ◀─── 2. SYN + ACK ─────────────── │   "OK, tôi cũng sẵn sàng"
   │                                   │
   │ ──── 3. ACK ────────────────────▶ │   "Xác nhận. Bắt đầu nhé"
   │                                   │
   │ ═══════ Dữ liệu ═══════════════▶  │
```

**Hệ quả thực tế**: Mỗi kết nối TCP tốn **một vòng đi-về (RTT)** trước khi gửi được byte dữ liệu đầu tiên. Nếu server ở Mỹ (RTT ~200ms), bạn mất 200ms chỉ để bắt tay. Đây là lý do người ta phát minh ra connection pooling, keep-alive, HTTP/2.

**TCP còn làm gì nữa**:
- **Đánh số thứ tự** mỗi gói → bên nhận ráp lại đúng thứ tự dù gói tới lộn xộn
- **Xác nhận (ACK)** → gói nào không được xác nhận thì gửi lại
- **Điều khiển luồng** → gửi chậm lại nếu bên nhận xử lý không kịp
- **Điều khiển tắc nghẽn** → gửi chậm lại nếu mạng đang nghẽn

### 10.3. UDP — Không hứa hẹn gì cả

UDP gửi và quên. Không bắt tay, không xác nhận, không gửi lại.

**Nghe có vẻ tệ, nhưng tại sao vẫn dùng?**

Hãy nghĩ về một cuộc gọi video. Nếu một khung hình bị mất:
- **TCP** sẽ dừng lại, yêu cầu gửi lại khung hình đó, đợi nó tới → **video bị giật, trễ tăng dồn**
- **UDP** kệ nó, chạy tiếp khung hình mới → **hình hơi xấu một giây rồi bình thường**

Với dữ liệu thời gian thực, **trễ còn tệ hơn mất mát**. Đó là lý do UDP tồn tại.

**DNS cũng dùng UDP** vì: câu hỏi và trả lời đều nhỏ (vừa 1 gói), mất thì hỏi lại còn nhanh hơn bắt tay TCP.

---

### 🔬 LAB 7 — Nhìn thấy cái bắt tay

```bash
sudo apt install tcpdump -y

# Terminal 1: bắt gói tin tới example.com
sudo tcpdump -i any -n 'host example.com and tcp' -c 10

# Terminal 2: tạo kết nối
curl -s http://example.com > /dev/null
```

Quan sát Terminal 1:

```
IP 192.168.1.10.52341 > 93.184.216.34.80: Flags [S]      ← SYN
IP 93.184.216.34.80 > 192.168.1.10.52341: Flags [S.]     ← SYN-ACK
IP 192.168.1.10.52341 > 93.184.216.34.80: Flags [.]      ← ACK
IP 192.168.1.10.52341 > 93.184.216.34.80: Flags [P.]     ← dữ liệu HTTP
```

**Bạn vừa nhìn thấy cái bắt tay 3 bước bằng mắt thật.** `[S]`=SYN, `[S.]`=SYN-ACK, `[.]`=ACK, `[P.]`=Push data, `[F.]`=FIN (đóng kết nối).

**So sánh TCP và UDP bằng netcat**:

```bash
# --- TCP ---
# Terminal 1
nc -l 9999
# Terminal 2
nc localhost 9999
```
Gõ ở T2 → hiện ở T1. Bây giờ **đóng T1** (Ctrl+C), gõ tiếp ở T2 → T2 **báo lỗi và thoát**. TCP biết bên kia đã chết.

```bash
# --- UDP ---
# Terminal 1
nc -u -l 9999
# Terminal 2
nc -u localhost 9999
```
Gõ ở T2 → hiện ở T1. Bây giờ **đóng T1**, gõ tiếp ở T2 → **T2 vẫn gõ được bình thường, không lỗi gì**.

**💡 PLOT TWIST**: UDP **không biết** bên kia đã chết. Nó cứ gửi vào hư không. Đây chính là bản chất "connectionless" — và cũng là lý do ứng dụng dùng UDP phải tự xử lý mất mát.

---

## 11. Ngôn ngữ — HTTP

### 11.1. HTTP là gì

Đến giờ ta đã có: địa chỉ (IP), đường đi (routing), cửa (port), cách vận chuyển (TCP). Còn thiếu: **hai bên nói chuyện bằng ngôn ngữ gì?**

HTTP là ngôn ngữ đó cho web. Nó cực kỳ đơn giản: **client hỏi, server trả lời.**

### 11.2. Cấu trúc một request

```
GET /search?q=docker HTTP/1.1          ← Dòng đầu: Làm gì? Ở đâu? Version nào?
Host: google.com                       ← Header: metadata
User-Agent: Mozilla/5.0
Accept: text/html
                                       ← Dòng trống ngăn cách
(body — GET thường không có)
```

**Và response**:

```
HTTP/1.1 200 OK                        ← Trạng thái
Content-Type: text/html                ← Header
Content-Length: 1256

<html>...</html>                       ← Body: nội dung thật
```

### 11.3. Method — làm gì với tài nguyên

| Method | Ý nghĩa | Có thay đổi dữ liệu? |
|---|---|---|
| `GET` | Lấy về | Không |
| `POST` | Tạo mới | Có |
| `PUT` | Thay thế toàn bộ | Có |
| `PATCH` | Sửa một phần | Có |
| `DELETE` | Xoá | Có |

### 11.4. Status code — đọc chữ số đầu là hiểu

**Nhớ theo nhóm, đừng học thuộc từng số**:

```
1xx  → Đang xử lý (hiếm gặp)
2xx  → THÀNH CÔNG          200 OK, 201 Created, 204 No Content
3xx  → CHUYỂN HƯỚNG        301 Moved Permanently, 302 Found, 304 Not Modified
4xx  → LỖI CỦA BẠN         400 Bad Request, 401 Unauthorized,
                            403 Forbidden, 404 Not Found, 429 Too Many Requests
5xx  → LỖI CỦA SERVER      500 Internal Error, 502 Bad Gateway,
                            503 Unavailable, 504 Gateway Timeout
```

**Phân biệt hai cặp hay nhầm**:

| | Nghĩa là |
|---|---|
| **401** Unauthorized | "Bạn là ai? Chưa đăng nhập" |
| **403** Forbidden | "Biết bạn là ai rồi, nhưng bạn không có quyền" |
| **502** Bad Gateway | Proxy/LB có gọi backend, nhưng backend **trả lời lỗi hoặc chết** |
| **504** Gateway Timeout | Proxy/LB gọi backend, backend **không trả lời kịp** |

> **502 và 504 cực kỳ quan trọng với bạn.** Nhớ Lab 7.2 trong tài liệu Docker chứ? Nginx gửi traffic vào container đã chết → **502**. Còn nếu backend còn sống nhưng xử lý quá lâu → **504**. Nhìn mã lỗi là đoán được vấn đề nằm ở đâu.

### 11.5. Stateless — và tại sao cần cookie

HTTP **không nhớ gì cả**. Mỗi request là một tờ giấy trắng, server không biết bạn là ai.

Ẩn dụ: nhân viên lễ tân bị mất trí nhớ sau mỗi câu hỏi. Bạn hỏi "phòng kế toán ở đâu?", trả lời xong là quên bạn ngay.

**Giải pháp**: server phát cho bạn một **thẻ** (cookie/token), mỗi lần hỏi bạn giơ thẻ ra.

```
Lần 1:  Client → Server: "Đăng nhập, user=manh, pass=***"
        Server → Client: "OK. Set-Cookie: session=abc123"

Lần 2:  Client → Server: "Cho tôi xem đơn hàng. Cookie: session=abc123"
        Server:          "À, abc123 là Manh. Đây là đơn của bạn."
```

### 11.6. HTTP/1.1 → HTTP/2 → HTTP/3

| | Đặc điểm | Vấn đề còn lại |
|---|---|---|
| **HTTP/1.1** (1997) | Mỗi request đợi response xong mới gửi tiếp trên cùng connection | Chậm; trình duyệt phải mở 6 connection song song |
| **HTTP/2** (2015) | Nhiều request song song trên **một** connection, nén header | Vẫn chạy trên TCP → 1 gói mất là cả stream bị chặn |
| **HTTP/3** (2022) | Chạy trên **QUIC** (nền UDP) | Giải quyết được vấn đề trên; chuyển mạng WiFi↔4G không đứt kết nối |

**💡 Bất ngờ**: HTTP/3 chạy trên **UDP** — cái giao thức "không đảm bảo" ở mục 10. Vì QUIC tự cài đặt lại cơ chế tin cậy ở tầng ứng dụng, linh hoạt hơn TCP vốn nằm cứng trong kernel.

---

### 🔬 LAB 8 — Nói chuyện HTTP bằng tay

**Gõ HTTP thủ công — cảm nhận nó chỉ là văn bản**:

```bash
nc example.com 80
```

Rồi gõ chính xác (nhớ nhấn **Enter hai lần** ở cuối):

```
GET / HTTP/1.1
Host: example.com

```

**💡 Bạn vừa duyệt web mà không cần trình duyệt.** HTTP chỉ là văn bản thuần. Trình duyệt chỉ là thứ tự động hoá việc gõ này và vẽ kết quả ra màn hình.

**Dùng curl để xem đầy đủ**:

```bash
curl -v http://example.com
```

- Dòng bắt đầu `>` = bạn **gửi** đi
- Dòng bắt đầu `<` = server **trả** về
- Dòng bắt đầu `*` = ghi chú của curl (DNS, kết nối, TLS)

**Chỉ xem header**:

```bash
curl -I https://google.com
```

**Xem chuyển hướng 3xx**:

```bash
curl -I http://google.com
# → 301 Moved Permanently
# → Location: http://www.google.com/

curl -IL http://google.com     # -L = tự đi theo redirect
```

**Thử các status code**:

```bash
curl -s -o /dev/null -w "%{http_code}\n" https://httpbin.org/status/200
curl -s -o /dev/null -w "%{http_code}\n" https://httpbin.org/status/404
curl -s -o /dev/null -w "%{http_code}\n" https://httpbin.org/status/500
```

**Gửi POST với JSON**:

```bash
curl -X POST https://httpbin.org/post \
  -H "Content-Type: application/json" \
  -d '{"ten":"ManhNK","nghe":"backend dev"}'
```

httpbin trả về đúng những gì nó nhận — cách tuyệt vời để hiểu request của bạn thực sự trông thế nào.

**Đo thời gian từng giai đoạn** — lab rất đáng làm:

```bash
curl -o /dev/null -s -w "\
DNS:        %{time_namelookup}s
Kết nối TCP: %{time_connect}s
Bắt tay TLS: %{time_appconnect}s
Byte đầu:    %{time_starttransfer}s
TỔNG:        %{time_total}s
" https://google.com
```

**💡 Bạn vừa nhìn thấy toàn bộ tài liệu này trong một lệnh**: DNS (mục 8) → TCP handshake (mục 10) → TLS (mục 12) → HTTP (mục 11). Bốn con số, bốn chương.

**So sánh version HTTP**:

```bash
curl -s -o /dev/null -w "%{http_version}\n" https://google.com     # → 2 hoặc 3
curl -s -o /dev/null -w "%{http_version}\n" https://example.com    # → 1.1
```

---

## 12. Niêm phong — TLS/HTTPS

### 12.1. Vấn đề: mọi thứ đều công khai

Mọi thứ tới giờ đều là **văn bản trần**. Bất kỳ ai trên đường đi — quán cafe, ISP, router — đều đọc được.

**Chứng minh** (dùng lại Lab 7):

```bash
sudo tcpdump -i any -A -n 'host example.com and port 80' -c 20 &
curl "http://example.com/?password=SieuMatKhau123"
```

Bạn sẽ **thấy rõ mật khẩu** trong output tcpdump. Đây là lý do HTTP thuần đã bị khai tử.

### 12.2. TLS giải quyết 3 vấn đề

| Vấn đề | Ẩn dụ | TLS làm gì |
|---|---|---|
| **Bí mật** | Ai cũng đọc được thư | Mã hoá nội dung |
| **Toàn vẹn** | Ai đó sửa nội dung giữa đường | Ký để phát hiện thay đổi |
| **Xác thực** | Kẻ giả mạo dựng trang giống hệt | Chứng chỉ chứng minh danh tính |

Vấn đề thứ 3 là quan trọng nhất và hay bị bỏ qua. **Mã hoá mà không xác thực thì vô nghĩa** — bạn mã hoá rất kỹ rồi gửi thẳng cho kẻ gian.

### 12.3. Chứng chỉ và chuỗi tin cậy

Ẩn dụ **hộ chiếu**:

- Bạn tự làm hộ chiếu → không ai tin (self-signed certificate)
- Chính phủ cấp hộ chiếu → cả thế giới tin, vì họ tin chính phủ
- **CA (Certificate Authority)** = "chính phủ" của Internet

```
Root CA (DigiCert, Let's Encrypt...)
   │  ký cho
   ▼
Intermediate CA
   │  ký cho
   ▼
Chứng chỉ của google.com
```

**Máy bạn đã cài sẵn** danh sách Root CA đáng tin (do hệ điều hành/trình duyệt cung cấp). Khi thấy chứng chỉ được ký bởi chuỗi dẫn về một Root CA trong danh sách đó → tin.

```bash
ls /etc/ssl/certs/ | head -20     # xem một phần danh sách CA máy bạn tin
ls /etc/ssl/certs/ | wc -l
```

### 12.4. Bắt tay TLS — rút gọn

```
1. Client: "Chào, tôi hỗ trợ các thuật toán này. Tôi muốn vào google.com"
                                                    └─ SNI
2. Server: "Đây là chứng chỉ của tôi"
3. Client: Kiểm tra chứng chỉ:
              ├─ Ký bởi CA tôi tin không?
              ├─ Còn hạn không?
              └─ Tên trong chứng chỉ có khớp google.com không?
4. Hai bên thống nhất khoá phiên (session key)
5. Từ đây mọi thứ được mã hoá
```

Với **TLS 1.3**, quá trình này chỉ tốn **1 vòng đi-về**.

### 12.5. SNI — một IP, nhiều website

**Câu hỏi hay**: Một server có 1 IP, host 100 website HTTPS. Khi client kết nối, server chưa biết client muốn vào site nào — vậy gửi chứng chỉ nào?

→ **SNI (Server Name Indication)**: client nói tên miền **ngay ở bước 1**, trước khi mã hoá.

**Hệ quả**: SNI **không được mã hoá**. Nghĩa là ISP/firewall vẫn **biết bạn vào website nào** (dù không biết bạn xem gì trong đó). Đây là cách nhiều hệ thống chặn web hoạt động. (ECH — Encrypted Client Hello — đang được triển khai để bịt lỗ này.)

---

### 🔬 LAB 9 — Mổ xẻ HTTPS

**Xem chứng chỉ của một site**:

```bash
echo | openssl s_client -connect google.com:443 -servername google.com 2>/dev/null \
  | openssl x509 -noout -subject -issuer -dates
```

Kết quả:

```
subject=CN = *.google.com              ← cấp cho ai
issuer=C = US, O = Google Trust Services, CN = WR2   ← ai cấp
notBefore=...                          ← có hiệu lực từ
notAfter=...                           ← hết hạn
```

**Xem cả chuỗi tin cậy**:

```bash
openssl s_client -connect google.com:443 -servername google.com < /dev/null 2>/dev/null | head -25
```

Tìm phần `Certificate chain` — bạn sẽ thấy chuỗi từ chứng chỉ site → intermediate CA.

**Xem TLS version và thuật toán đang dùng**:

```bash
curl -v https://google.com 2>&1 | grep -E "SSL connection|TLS|ALPN"
```

**Chứng minh HTTPS thực sự mã hoá** — làm lại thí nghiệm ở 12.1:

```bash
# Terminal 1
sudo tcpdump -i any -A -n 'host example.com and port 443' -c 30

# Terminal 2
curl -s "https://example.com/?password=SieuMatKhau123" > /dev/null
```

**💡 So sánh với thí nghiệm HTTP ở mục 12.1**: Lần này bạn chỉ thấy **ký tự rác**. Mật khẩu, đường dẫn, nội dung — tất cả đều không đọc được. Nhưng bạn **vẫn thấy IP đích và tên miền trong SNI**.

**Kiểm tra một site có chứng chỉ hỏng**:

```bash
curl https://expired.badssl.com
# → curl: (60) SSL certificate problem: certificate has expired

curl https://self-signed.badssl.com
# → SSL certificate problem: self signed certificate

curl -k https://self-signed.badssl.com     # -k = bỏ qua kiểm tra
```

**💡 Ghi nhớ**: `-k` (hay `--insecure`) tắt toàn bộ phần **xác thực**. Bạn vẫn được mã hoá, nhưng không còn biết đang nói chuyện với ai. Đừng bao giờ dùng trong production code.

**Trang badssl.com có cả bộ test** — mở trình duyệt vào `https://badssl.com` để thấy trình duyệt phản ứng thế nào với từng loại lỗi chứng chỉ.

---

## 13. Người gác cổng — NAT, Firewall, Proxy, Load Balancer

### 13.1. NAT — Phép màu khiến Internet không sập

**Vấn đề**: Chỉ có 4.3 tỷ địa chỉ IPv4, nhưng có hàng chục tỷ thiết bị.

**Giải pháp**: Cả nhà bạn dùng chung **một** IP public. Router làm nhiệm vụ "lễ tân".

```
Trong nhà                    Router                Internet
                          (IP public: 1.2.3.4)

Laptop  192.168.1.10:52341 ──┐
                             ├──▶ 1.2.3.4:60001 ──▶ google.com:443
Điện thoại 192.168.1.11:33555┘     1.2.3.4:60002 ──▶ facebook.com:443

Router ghi sổ:
  60001 → 192.168.1.10:52341
  60002 → 192.168.1.11:33555
```

Khi trả lời về, router tra sổ và chuyển đúng thiết bị.

**Hệ quả cực kỳ quan trọng — NAT không đối xứng**:

```
Từ trong ra ngoài:  ✅ Được (router tự ghi sổ)
Từ ngoài vào trong: ❌ KHÔNG (router không biết đưa cho ai)
```

Đây là lý do:
- Bạn chạy web server ở nhà thì bạn bè **không truy cập được** từ Internet.
- Muốn được, phải cấu hình **port forwarding** trên router: "ai gõ vào 1.2.3.4:80 thì chuyển cho 192.168.1.10:8080".
- NAT vô tình đóng vai trò một tường lửa cơ bản.

### 13.2. Firewall — ai được đi qua

Firewall lọc gói tin theo luật. Ẩn dụ: bảo vệ toà nhà với một danh sách.

**Ba yếu tố mỗi luật**:
1. **Hướng**: vào (inbound) hay ra (outbound)
2. **Điều kiện**: IP nguồn/đích, port, giao thức
3. **Hành động**: cho qua (ALLOW) / chặn im lặng (DROP) / chặn có báo (REJECT)

> **DROP vs REJECT**: DROP = không trả lời gì, kẻ quét cổng phải chờ timeout, không biết máy có tồn tại không. REJECT = trả lời "cấm", nhanh hơn nhưng lộ sự tồn tại. Server public thường dùng DROP.

**Nguyên tắc vàng**: **Default DENY**. Chặn tất cả, chỉ mở đúng cái cần. Đừng làm ngược lại.

### 13.3. Proxy — có hai loại, đừng nhầm

Đây là chỗ người mới hay lẫn lộn nhất.

**Forward Proxy — đứng trước CLIENT, bảo vệ/che giấu client**

```
Bạn ──▶ [Proxy] ──▶ Internet
```
- Server chỉ thấy IP của proxy, không thấy bạn
- Dùng cho: VPN, vượt kiểm duyệt, công ty kiểm soát nhân viên truy cập gì

**Reverse Proxy — đứng trước SERVER, bảo vệ/che giấu server**

```
Internet ──▶ [Reverse Proxy] ──▶ Server thật
```
- Client chỉ thấy proxy, không biết có bao nhiêu server phía sau
- Dùng cho: nginx, load balancing, kết thúc TLS, cache, chống DDoS (Cloudflare)

**Mẹo nhớ**: Forward = **che client**. Reverse = **che server**.

### 13.4. Load Balancer

Reverse proxy chia đều tải cho nhiều server phía sau.

**Các thuật toán phân phối**:
- **Round Robin**: lần lượt 1, 2, 3, 1, 2, 3...
- **Least Connections**: gửi cho server đang ít việc nhất
- **IP Hash**: cùng một client luôn về cùng một server (giữ session)

**Health check** — thứ quan trọng nhất: LB liên tục hỏi thăm "còn sống không?". Server không trả lời → tạm loại khỏi danh sách.

> Nhớ Lab 7.2 trong tài liệu Docker chứ? Đó chính xác là vấn đề LB **không có** health check tự động. Và mục 10.4 (K8s Service tự cập nhật endpoints) là lời giải.

---

### 🔬 LAB 10 — Firewall và Reverse Proxy

**Xem trạng thái firewall**:

```bash
sudo ufw status verbose
# Nếu chưa cài: sudo apt install ufw -y
```

**Thực hành trên VM (đừng làm trên server đang chạy thật, có thể tự khoá mình ra ngoài)**:

```bash
sudo ufw default deny incoming      # chặn hết vào
sudo ufw default allow outgoing     # cho phép hết ra
sudo ufw allow 22/tcp               # MỞ SSH TRƯỚC — nếu quên bạn sẽ tự khoá mình!
sudo ufw allow 80/tcp
sudo ufw enable
sudo ufw status numbered
```

**⚠️ Quy tắc sống còn**: Trên server từ xa, **luôn `allow 22` TRƯỚC khi `enable`**. Rất nhiều người đã tự khoá mình khỏi server production vì quên bước này.

**Kiểm chứng firewall hoạt động**:

```bash
# Terminal 1: mở một service ở port 9999
nc -l 9999

# Terminal 2 (từ MÁY KHÁC trong mạng)
nc -zv <IP-server> 9999      # → timeout, vì ufw chặn

# Trên server, mở port
sudo ufw allow 9999/tcp

# Thử lại từ máy khác
nc -zv <IP-server> 9999      # → succeeded
```

**Dựng một reverse proxy trong 5 phút**:

```bash
# 2 backend giả, trả về nội dung khác nhau
mkdir -p /tmp/be1 /tmp/be2
echo "TOI LA BACKEND SO 1" > /tmp/be1/index.html
echo "TOI LA BACKEND SO 2" > /tmp/be2/index.html
(cd /tmp/be1 && python3 -m http.server 8001 &)
(cd /tmp/be2 && python3 -m http.server 8002 &)

# Kiểm tra 2 backend chạy
curl localhost:8001
curl localhost:8002
```

Cấu hình nginx:

```bash
sudo apt install nginx -y
sudo tee /etc/nginx/sites-available/lab <<'EOF'
upstream my_backends {
    server 127.0.0.1:8001;
    server 127.0.0.1:8002;
}
server {
    listen 8080;
    location / {
        proxy_pass http://my_backends;
    }
}
EOF
sudo ln -sf /etc/nginx/sites-available/lab /etc/nginx/sites-enabled/
sudo nginx -t && sudo systemctl reload nginx
```

**Thấy load balancing hoạt động**:

```bash
for i in $(seq 1 6); do curl -s localhost:8080; done
```

Kết quả:
```
TOI LA BACKEND SO 1
TOI LA BACKEND SO 2
TOI LA BACKEND SO 1
TOI LA BACKEND SO 2
...
```

**💡 Bạn vừa tự dựng một load balancer.** Cùng một địa chỉ, request được chia đều cho 2 server. Client không hề biết có 2 server phía sau.

**Thử giết một backend**:

```bash
# Tìm và giết backend 1
kill $(lsof -ti :8001)

for i in $(seq 1 6); do curl -s localhost:8080; done
```

**Quan sát**: Vẫn có request trả về được (nginx tự phát hiện backend chết và thử backend còn lại), nhưng bạn có thể thấy độ trễ hoặc lỗi thoáng qua. Đây là lý do **health check chủ động** quan trọng đến thế.

**Dọn dẹp**:
```bash
kill $(lsof -ti :8001) $(lsof -ti :8002) 2>/dev/null
sudo rm /etc/nginx/sites-enabled/lab && sudo systemctl reload nginx
```

---

# PHẦN III — GÓC NHÌN DEVELOPER

## 14. Ba nhầm lẫn kinh điển

### 14.1. `127.0.0.1` vs `0.0.0.0` vs IP thật

**Đây là nhầm lẫn số 1 của người mới, và nó tốn hàng nghìn giờ debug mỗi năm.**

| Khi app **lắng nghe** ở | Nghĩa là | Ai truy cập được |
|---|---|---|
| `127.0.0.1:8080` | Chỉ cổng loopback | **Chỉ chính máy đó** |
| `0.0.0.0:8080` | Mọi cổng mạng | Chính máy đó + mọi máy khác |
| `192.168.1.10:8080` | Chỉ cổng đó | Chính máy đó + máy trong LAN |

**Tình huống thực tế**: Bạn chạy Spring Boot trong container, cấu hình `server.address=127.0.0.1`. Container chạy ngon, `curl localhost:8080` **bên trong container** OK. Nhưng từ ngoài `curl localhost:8080` → **Connection refused**.

**Vì sao**: `127.0.0.1` bên trong container là loopback **của container đó**, không phải của host. Docker port mapping chuyển gói tin vào IP mạng của container, không phải loopback của nó.

**Quy tắc**: App chạy trong container **phải** bind `0.0.0.0`.

**Kiểm tra nhanh**:

```bash
sudo ss -tulpn | grep 8080
# 127.0.0.1:8080  → app chỉ nghe local, đây là nguyên nhân
# 0.0.0.0:8080    → app nghe mọi nơi, vấn đề nằm chỗ khác
```

### 14.2. `localhost` trong container không phải máy bạn

Ba context, ba nghĩa hoàn toàn khác nhau của cùng chữ `localhost`:

| Bạn gõ `localhost` ở đâu | Nó trỏ tới |
|---|---|
| Terminal máy bạn | Máy bạn |
| Bên trong container A | **Container A** |
| Bên trong Pod K8s | **Pod đó** |

**Muốn container gọi container khác**: dùng **tên service**, không dùng `localhost`.

```bash
# SAI
DB_URL=jdbc:postgresql://localhost:5432/db

# ĐÚNG (trong Docker Compose / K8s)
DB_URL=jdbc:postgresql://db:5432/db
```

**Muốn container gọi ứng dụng chạy trên host thật**: dùng `host.docker.internal` (Docker Desktop) hoặc IP của bridge (`172.17.0.1` trên Linux).

### 14.3. Nhầm giữa "port đóng" và "firewall chặn"

Hai tình huống, hai cách sửa hoàn toàn khác nhau, nhưng triệu chứng dễ nhầm:

| Triệu chứng | Nghĩa là | Sửa thế nào |
|---|---|---|
| **Connection refused** (ngay lập tức) | Tới được máy, nhưng **không có gì lắng nghe** ở port đó | Kiểm tra app có chạy không, có bind đúng port không |
| **Connection timed out** (chờ lâu) | Gói tin **không tới nơi** — firewall DROP hoặc routing sai | Kiểm tra firewall, security group, routing |

**Mẹo phân biệt**: đếm thời gian. Lỗi **ngay** = refused. Lỗi sau **10-30 giây** = timeout.

---

## 15. Đọc lỗi mạng như đọc bản đồ

Mỗi thông báo lỗi cho bạn biết **chính xác nó chết ở tầng nào**. Đây là bảng tra cứu đáng in ra dán bàn:

| Lỗi | Chết ở tầng | Nguyên nhân thường gặp |
|---|---|---|
| `Name or service not known` / `getaddrinfo failed` | **DNS** (mục 8) | Sai tên miền, DNS server chết, thiếu record |
| `Connection refused` | **TCP** (mục 10) | App không chạy, sai port, bind vào 127.0.0.1 |
| `Connection timed out` | **IP/Firewall** (mục 7, 13) | Firewall DROP, security group, routing sai |
| `No route to host` | **Routing** (mục 7) | Sai gateway, khác subnet, chưa có route |
| `SSL certificate problem` | **TLS** (mục 12) | Cert hết hạn, self-signed, sai tên miền |
| `502 Bad Gateway` | **HTTP** (mục 11) | Backend chết hoặc trả lời sai |
| `504 Gateway Timeout` | **HTTP** (mục 11) | Backend quá chậm |
| `429 Too Many Requests` | **HTTP** (mục 11) | Bị rate limit |

### Quy trình debug 6 bước — đi từ dưới lên

Khi "không kết nối được", đừng đoán mò. Chạy tuần tự:

```bash
# BƯỚC 1 — Máy tôi có mạng không?
ping -c2 8.8.8.8
#   Fail → vấn đề ở mạng cục bộ/gateway. Dừng lại, sửa cái này trước.

# BƯỚC 2 — DNS có hoạt động không?
dig +short target.com
#   Không ra IP → vấn đề DNS. Thử: dig @8.8.8.8 target.com

# BƯỚC 3 — Tới được máy đích không?
ping -c2 target.com
#   Fail nhưng bước 1,2 OK → có thể server chặn ICMP (bình thường), đi tiếp

# BƯỚC 4 — Port có mở không?
nc -zv target.com 443
#   refused → không có gì lắng nghe
#   timeout → firewall chặn

# BƯỚC 5 — Đường đi có tắc ở đâu không?
mtr -c 20 target.com
#   Xem hop nào mất gói / latency vọt lên

# BƯỚC 6 — Tầng ứng dụng
curl -v https://target.com
#   Đọc kỹ từng dòng: DNS → TCP → TLS → HTTP
```

**Nguyên tắc vàng**: **Luôn debug từ tầng thấp lên tầng cao.** Đừng ngồi sửa cấu hình nginx trong khi vấn đề thật là DNS.

---

## 16. Bộ công cụ và dùng khi nào

| Công cụ | Dùng khi | Lệnh mẫu |
|---|---|---|
| `ip addr` | Xem IP của mình | `ip addr` |
| `ip route` | Xem/kiểm tra đường đi | `ip route get 8.8.8.8` |
| `ping` | Máy đích còn sống không | `ping -c4 google.com` |
| `traceroute` / `mtr` | Đường đi tắc ở đâu | `mtr google.com` |
| `dig` | Mọi thứ về DNS | `dig +trace google.com` |
| `ss` | Port nào đang mở, ai giữ | `sudo ss -tulpn` |
| `nc` | Test port, tạo server tạm | `nc -zv host 443` |
| `curl` | Test HTTP/HTTPS chi tiết | `curl -v https://x.com` |
| `tcpdump` | Nhìn gói tin thật | `sudo tcpdump -i any -n port 80` |
| `openssl s_client` | Kiểm tra chứng chỉ TLS | `openssl s_client -connect x:443` |
| `lsof` | Tiến trình nào giữ port | `sudo lsof -i :8080` |
| `ipcalc` | Tính subnet | `ipcalc 10.0.0.5/16` |

**Cài một lần cho đủ bộ**:

```bash
sudo apt install -y iproute2 dnsutils netcat-openbsd curl \
     tcpdump mtr-tiny traceroute ipcalc net-tools lsof openssl
```

---

# PHẦN IV — RÁP LẠI

## 17. Trả lời câu hỏi mở đầu

**Bạn gõ `google.com` và nhấn Enter. Đây là toàn bộ những gì xảy ra:**

**1. Trình duyệt kiểm tra cache của chính nó** — đã truy cập gần đây chưa?

**2. Kiểm tra `/etc/hosts`** — có ghi đè thủ công không? *(Mục 8.3)*

**3. Hỏi DNS resolver**: "google.com là IP nào?" *(Mục 8)*

**4. Resolver đi hỏi hộ**: Root server → TLD `.com` → Authoritative của Google → trả về `142.250.190.78` *(Mục 8.3)*

**5. Máy bạn kiểm tra routing table**: `142.250.190.78` có cùng subnet với tôi không? → Không → gửi cho **default gateway** *(Mục 7)*

**6. Cần MAC của gateway** → gửi **ARP request** ra LAN → router trả lời *(Mục 6.2)*

**7. Đóng gói nhiều lớp**: `[Ethernet][IP][TCP][TLS][HTTP][dữ liệu]` *(Mục 3.3)*

**8. Gói tin ra khỏi nhà, tới router** → router **NAT**: đổi `192.168.1.10:52341` thành `1.2.3.4:60001`, ghi vào bảng *(Mục 13.1)*

**9. Nhảy qua 10-15 hop**: ISP → mạng backbone → cáp quang biển → datacenter Google. Mỗi router chỉ biết chặng kế tiếp *(Mục 7.3)*

**10. Bắt tay TCP** với `142.250.190.78:443`: SYN → SYN-ACK → ACK *(Mục 10.2)*

**11. Bắt tay TLS**: gửi SNI "google.com" → nhận chứng chỉ → kiểm tra chuỗi CA → thống nhất khoá mã hoá *(Mục 12.4)*

**12. Gửi HTTP request** (đã mã hoá): `GET / HTTP/2` + header `Host: google.com` *(Mục 11.2)*

**13. Load balancer của Google** nhận, chọn một trong hàng nghìn server, chuyển tiếp *(Mục 13.4)*

**14. Server trả về** `200 OK` + HTML

**15. Trình duyệt đọc HTML**, thấy cần thêm CSS/JS/ảnh → **lặp lại toàn bộ quá trình trên** cho từng tài nguyên (nhưng nhanh hơn nhiều nhờ cache DNS và tái sử dụng connection) → vẽ ra màn hình

**Tất cả trong khoảng 200-500 mili giây.**

### Xem toàn bộ 15 bước bằng một lệnh

```bash
curl -v -o /dev/null -s -w "\n\
=== THỜI GIAN TỪNG GIAI ĐOẠN ===
DNS lookup:      %{time_namelookup}s   ← bước 3-4
TCP connect:     %{time_connect}s      ← bước 10
TLS handshake:   %{time_appconnect}s   ← bước 11
Byte đầu tiên:   %{time_starttransfer}s ← bước 12-14
TỔNG:            %{time_total}s
" https://google.com 2>&1 | tail -30
```

Nếu bạn đọc hiểu được output của lệnh này và giải thích được từng con số, **bạn đã nắm được toàn bộ tài liệu này**.

---

## 18. Checklist tự đánh giá

Đánh dấu khi bạn **giải thích được cho người khác mà không nhìn tài liệu**:

**Tổng quan**
- [ ] Giải thích được ẩn dụ bưu chính: IP, DNS, port, router, TCP, TLS tương ứng với gì
- [ ] Nêu được 3 câu hỏi mà mọi hệ thống mạng phải trả lời
- [ ] Giải thích được tại sao phải chia tầng và đóng gói

**Địa chỉ & mạng cục bộ**
- [ ] Phân biệt IP public và private, kể được 3 dải private
- [ ] Nhìn `192.168.1.10/24` biết ngay dải mạng và số host
- [ ] Giải thích được ARP hoạt động thế nào
- [ ] Phân biệt switch và router

**Đường đi**
- [ ] Giải thích default gateway bằng ngôn ngữ của mình
- [ ] Giải thích được tại sao không ai biết toàn bộ đường đi tới Google
- [ ] Đọc được output `traceroute` và chỉ ra chỗ ra khỏi Việt Nam

**DNS**
- [ ] Kể được 5 chặng phân giải DNS
- [ ] Phân biệt A, CNAME, MX, NS
- [ ] Giải thích tại sao phải hạ TTL trước khi đổi server

**Port & vận chuyển**
- [ ] Giải thích bộ 4 giá trị định danh một kết nối
- [ ] Vẽ được bắt tay 3 bước TCP
- [ ] Giải thích tại sao video call dùng UDP chứ không TCP

**HTTP & TLS**
- [ ] Nhìn status code đoán được vấn đề ở đâu (đặc biệt 401/403, 502/504)
- [ ] Giải thích TLS giải quyết 3 vấn đề gì
- [ ] Giải thích được tại sao ISP vẫn biết bạn vào web nào dù dùng HTTPS

**Gác cổng**
- [ ] Giải thích tại sao NAT khiến bạn không host web tại nhà được
- [ ] Phân biệt forward proxy và reverse proxy
- [ ] Giải thích vai trò health check của load balancer

**Thực chiến**
- [ ] Phân biệt `127.0.0.1` và `0.0.0.0` khi bind
- [ ] Nhìn `Connection refused` vs `timed out` biết ngay hướng sửa
- [ ] Chạy được quy trình debug 6 bước mà không cần nhìn tài liệu

---

## Đường đi tiếp theo

Tài liệu này cố ý **dừng ở tầng tổng quan**. Những chủ đề sau sẽ nằm ở các tài liệu chuyên sâu tiếp theo:

**Nhánh hệ thống**: TCP internals (cửa sổ trượt, congestion control), MTU & phân mảnh, netfilter/iptables, network namespace, eBPF

**Nhánh hạ tầng**: VLAN, VPN, BGP & AS, CDN & anycast, IPv6 chi tiết

**Nhánh container/K8s** (nối tiếp lộ trình DevOps của bạn): Docker network driver, CNI, kube-proxy & iptables/IPVS, Service mesh, Ingress controller

**Nhánh bảo mật**: TLS chi tiết, mTLS, chứng chỉ nội bộ, tấn công mạng phổ biến và cách phòng

**Nhánh vận hành**: Đo lường & giám sát mạng, phân tích gói tin sâu với Wireshark, tối ưu hiệu năng

Nói cho mình biết bạn muốn đi nhánh nào trước.