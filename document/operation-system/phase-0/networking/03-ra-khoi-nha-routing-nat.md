# Bài 03 — Ra khỏi nhà: routing, gateway và NAT

> **Bộ tài liệu**: [Networking document](./README.md) · **Thời lượng**: ~80 phút (đọc 45 + lab 35)
> **Bài trước**: [Bài 02 — Hàng xóm: MAC, ARP, DHCP](./02-hang-xom-mac-arp-dhcp.md) · **Bài tiếp**: [Bài 04 — Danh bạ: DNS](./04-danh-ba-dns.md)
>
> **Lab**: 💻 chạy trọn trên máy bạn.

---

## Câu hỏi mở đầu

Máy bạn cấu hình IP đúng, ping hàng xóm cùng mạng vẫn tốt. Nhưng gọi ra ngoài thì nhận:

```
ping: connect: Network is unreachable
```

**IP không sai, mạng LAN không hỏng. Vậy cái gì hỏng?**

Và câu hỏi thứ hai, nối tiếp [Bài 01](./01-dia-chi-ip-va-cidr.md): cả nhà bạn có 5 thiết bị, nhưng ra internet thì chỉ thấy **một** IP public duy nhất. **Ai đã gộp 5 thành 1, và làm sao nó biết trả lời về cho đúng thiết bị?**

---

## Chỗ này nằm đâu trong hệ thống bưu chính

> [Bài 02](./02-hang-xom-mac-arp-dhcp.md) lo chuyện **trong khu phố**. Bài này là lúc thư phải **ra khỏi khu phố**: bưu điện phường quyết định đẩy đi đâu (routing), cổng ra của khu là ai (gateway), và lễ tân đổi địa chỉ người gửi thành địa chỉ toà nhà (NAT).
>
> → Bài này trả lời câu hỏi **ĐI ĐÂU?** — câu hỏi thứ hai trong [ba câu hỏi](./00-cau-hoi-mo-dau-va-ban-do.md#2-ba-câu-hỏi-mà-mọi-hệ-thống-mạng-phải-trả-lời).

---

## Học xong bài này bạn sẽ

- Đọc được `ip route` và giải thích kernel chọn đường thế nào
- Phân biệt `Network is unreachable` và `No route to host` — hai lỗi rất khác nhau
- Hiểu vì sao không ai trên đời biết toàn bộ đường đi từ máy bạn tới Google
- Giải thích được NAT, và vì sao bạn **không** host web tại nhà được nếu không cấu hình thêm

---

## 1. Default gateway — cửa ra của khu phố

Máy bạn có một quy tắc rất đơn giản, áp dụng cho **mọi** gói tin gửi đi:

```
Muốn gửi tới IP X:
   ├─ X có cùng phần mạng với tôi không?     (dùng subnet mask — Bài 01)
   │    ├─ CÓ    → hỏi ARP, gửi thẳng cho nó      (Bài 02)
   │    └─ KHÔNG → giao cho DEFAULT GATEWAY, nhờ nó lo
```

**Default gateway** = cửa ra của mạng, thường chính là router.

**Ẩn dụ**: bảo vệ toà nhà — *"cái gì không phải của toà nhà này, cứ đưa tôi, tôi gửi ra ngoài"*.

---

## 2. Routing table — bảng chỉ đường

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

> **Vì sao `0.0.0.0/0` luôn thua?** Nhớ lại [Bài 01](./01-dia-chi-ip-va-cidr.md): số sau `/` càng nhỏ thì mạng càng rộng. `/0` rộng nhất — khớp với **mọi** địa chỉ trên đời — nên nó cũng là **kém cụ thể nhất**. Quy tắc "cụ thể nhất thắng" tự động đẩy nó xuống cuối hàng.

```bash
# Lệnh hữu ích nhất: hỏi thẳng kernel sẽ đi đường nào
ip route get 8.8.8.8
# 8.8.8.8 via 10.0.1.1 dev eth0 src 10.0.1.50
#         ↑ qua gateway này    ↑ ra cửa này  ↑ với IP nguồn này

ip route get 10.0.1.60
# 10.0.1.60 dev eth0 src 10.0.1.50    ← không có "via" = gửi thẳng, cùng subnet
```

> **Trả lời câu hỏi mở đầu**: thấy `Network is unreachable` nghĩa là bảng định tuyến **không có dòng nào khớp** — thường là thiếu default route. IP vẫn đúng, LAN vẫn chạy, nhưng máy không biết đường nào để ra ngoài.
>
> Khác hẳn với `No route to host`: **có** route, nhưng chặng kế tiếp không trả lời — thường là vấn đề ARP/tầng 2, tức là gateway chết hoặc không tồn tại.

| Thông báo | Nghĩa là | Sửa ở đâu |
|---|---|---|
| `Network is unreachable` | Không có route nào khớp | Thêm default route |
| `No route to host` | Có route, nhưng chặng kế tiếp im lặng | Kiểm tra gateway còn sống không (Bài 02 — ARP) |
| `Connection timed out` | Route tốt, gói đi được, nhưng bị nuốt dọc đường | Firewall (Bài 09) |

---

## 3. Hop by hop — không ai biết toàn bộ đường đi

Đây là ý tưởng đẹp nhất của Internet, và cũng bất ngờ nhất với người mới:

**Không có bất kỳ ai — không máy nào, không tổ chức nào — biết toàn bộ đường đi từ máy bạn tới Google.**

Mỗi router chỉ biết đúng một việc: *"gói tin đi tới đích X thì tôi đẩy sang router kế bên nào"*. Cứ thế, gói tin nhảy từ router này sang router khác — mỗi lần nhảy gọi là một **hop** — cho tới khi tới đích.

> **Ẩn dụ**: bạn hỏi đường ở nơi lạ. Mỗi người chỉ nói *"đi thẳng, tới ngã tư rẽ phải rồi hỏi tiếp"*. Không ai vẽ cho bạn cả bản đồ, nhưng cuối cùng bạn vẫn tới nơi.

Điều này làm Internet **cực kỳ bền bỉ**: một tuyến cáp đứt, các router tự học đường khác trong vài giây, không cần ai điều phối trung tâm.

> → Routing trả lời câu hỏi **ĐI ĐÂU?** bằng cách chia nhỏ nó ra: mỗi thiết bị chỉ cần trả lời "chặng kế tiếp là ai", không cần biết cả hành trình.

---

## 4. NAT — cách 5 thiết bị dùng chung 1 địa chỉ

```
Server private (10.0.1.50) muốn gọi API ngoài internet:

10.0.1.50  →  NAT Gateway  →  Internet
              (đổi source IP thành IP public 203.0.113.5)

Bên ngoài nhìn thấy: request đến từ 203.0.113.5
NAT ghi nhớ ánh xạ để trả response về đúng 10.0.1.50
```

Ở nhà bạn cũng đúng cơ chế đó, chỉ khác quy mô:

```
Trong nhà                       Router                    Internet
                          (IP public: 1.2.3.4)

Laptop   192.168.1.10:52341 ──┐
                              ├──► 1.2.3.4:60001 ──► google.com:443
Điện thoại 192.168.1.11:33555─┘    1.2.3.4:60002 ──► facebook.com:443

Router ghi sổ:
  60001 → 192.168.1.10:52341
  60002 → 192.168.1.11:33555
```

Khi trả lời về, router tra sổ và chuyển đúng thiết bị. **Đó là câu trả lời cho câu hỏi mở đầu thứ hai.**

### Hệ quả quan trọng nhất — NAT không đối xứng

```
Từ trong ra ngoài:  ✅ Được (router tự ghi sổ khi bạn gửi đi)
Từ ngoài vào trong: ❌ KHÔNG (router không biết đưa cho ai)
```

Đây là lý do:

- Bạn chạy web server ở nhà thì bạn bè **không truy cập được** từ Internet. Muốn được phải cấu hình **port forwarding** trên router: *"ai gõ vào `1.2.3.4:80` thì chuyển cho `192.168.1.10:8080`"*.
- Đối tác whitelist IP của bạn → phải đưa họ **IP của NAT**, không phải IP nội bộ của server.
- Log của service bên ngoài chỉ thấy **một IP duy nhất** cho toàn bộ máy nội bộ — nên muốn truy vết ai làm gì thì phải có cơ chế khác (Bài 12 nói về `X-Forwarded-For`).
- NAT vô tình đóng vai trò một **tường lửa cơ bản**: mọi thứ từ ngoài vào đều bị chặn mặc định, không phải vì ai cấu hình mà vì router đơn giản là không biết đưa cho ai.

> Trên cloud, NAT là một dịch vụ riêng có tên **NAT Gateway**, và nó là dòng chi phí âm thầm lớn nhất trong hoá đơn mạng. Chi tiết ở Bài 13.

> → NAT trả lời câu hỏi **AI?** theo một cách bất ngờ: nó **viết lại** câu trả lời đó giữa đường, và ghi sổ để dịch ngược lại khi hồi âm.

---

## 🔬 LAB 1 — Đọc bảng định tuyến của chính bạn

💻 *Chạy trên máy bạn.*

```bash
ip route
# macOS: netstat -rn
```

Kết quả điển hình:

```
default via 192.168.1.1 dev wlan0 proto dhcp metric 600
192.168.1.0/24 dev wlan0 proto kernel scope link src 192.168.1.10
```

**Giải mã từng dòng**:

| Bạn thấy | Nghĩa là |
|---|---|
| `default via 192.168.1.1` | Không khớp dòng nào khác thì giao cho `192.168.1.1` |
| `dev wlan0` | Đẩy ra interface này |
| `proto dhcp` | Dòng route này **do DHCP cấp**, không phải bạn đặt (Bài 02) |
| `192.168.1.0/24 ... scope link` | Cả dải này là hàng xóm — gửi thẳng, không qua gateway |
| `src 192.168.1.10` | Gói đi ra sẽ mang IP nguồn này |

### So sánh hai quyết định định tuyến

```bash
# Lấy gateway và một IP hàng xóm của chính bạn
GW=$(ip route | awk '/^default/ {print $3; exit}')

ip route get "$GW"        # cùng subnet
ip route get 8.8.8.8      # ra internet
```

**💡 Nhận ra điều gì chưa?** Lệnh đầu **không có** chữ `via` — nghĩa là gửi thẳng cho hàng xóm. Lệnh sau **có** `via <gateway>` — phải nhờ router chuyển tiếp. Bạn vừa nhìn thấy đúng cái cây quyết định ở mục 1, do chính kernel trả lời.

### Theo dấu từng chặng tới Google

```bash
traceroute google.com
# hoặc tốt hơn:
sudo mtr -c 20 google.com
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
- Nhìn cột thời gian: chỗ nào **nhảy vọt** (ví dụ 12ms → 45ms) chính là lúc gói tin **ra khỏi Việt Nam**, đi qua cáp quang biển.
- Thấy `* * *` ở vài hop: router đó được cấu hình không trả lời. **Không phải lỗi.**

**💡 Bạn vừa nhìn thấy hình dạng vật lý của Internet.** Mỗi dòng là một thiết bị thật, ở một nơi thật trên Trái Đất. Và không dòng nào trong đó biết dòng cuối cùng là gì.

```bash
# So sánh trong nước và ngoài nước
traceroute vnexpress.net     # ít hop, latency thấp
traceroute github.com        # nhiều hop hơn hẳn
```

> ⚠️ **`traceroute` mặc định KHÔNG dùng ICMP.** Trên Linux nó gửi **UDP tới dải port cao (33434+)** rồi chờ ICMP "time exceeded" đi ngược về. Nên mở ICMP đầy đủ mà `traceroute` vẫn im lặng là chuyện bình thường — thứ bị chặn là UDP. Muốn dò đúng đường mà dịch vụ thật đi thì dùng `traceroute -I` (ICMP) hoặc `traceroute -T -p 443` (TCP).

---

## 🔬 LAB 2 — Tự tay tạo ra "Network is unreachable"

💻 *Chạy trên máy bạn — nhưng đọc kỹ phần khôi phục trước khi làm.*

> ⚠️ Lab này **cắt mạng của bạn** trong vài giây. Đừng làm khi đang SSH vào máy từ xa — bạn sẽ tự khoá mình ra ngoài. Làm trên máy đang ngồi trước mặt, hoặc trên VM.

```bash
# 1. Ghi lại gateway TRƯỚC khi phá
GW=$(ip route | awk '/^default/ {print $3; exit}')
DEV=$(ip route | awk '/^default/ {print $5; exit}')
echo "Sẽ khôi phục bằng: sudo ip route add default via $GW dev $DEV"

# 2. Xoá default route
sudo ip route del default

# 3. Quan sát
ip route                 # dòng default đã biến mất
ping -c 2 8.8.8.8        # → "Network is unreachable" NGAY LẬP TỨC
ping -c 2 "$GW"          # → vẫn chạy! hàng xóm không cần default route

# 4. Khôi phục
sudo ip route add default via "$GW" dev "$DEV"
ping -c 2 8.8.8.8        # → chạy lại bình thường
```

**💡 Nhận ra điều gì chưa?** Ba điều cùng lúc:

1. Lỗi trả về **ngay lập tức**, không phải chờ timeout — vì máy còn không thèm gửi gói đi, nó biết trước là không có đường.
2. Ping gateway **vẫn chạy** — mạng LAN hoàn toàn khoẻ mạnh. IP không sai chút nào.
3. Chỉ **một dòng** trong bảng định tuyến quyết định bạn có internet hay không.

Đây đúng là câu hỏi mở đầu của bài, và bạn vừa tự tạo ra nó.

---

## Sai lầm kinh điển

> **1. Thấy mất mạng là đi kiểm tra IP đầu tiên.**
> IP đúng không có nghĩa là đi được. Ba thứ phải đủ cả: **địa chỉ** (Bài 01), **route** (bài này), và **không bị chặn** (Bài 09). Thiếu bất kỳ cái nào cũng ra triệu chứng "mất mạng", nhưng cách sửa hoàn toàn khác nhau.

> **2. Nhầm `Network is unreachable` với `Connection timed out`.**
> Cái đầu là **máy bạn** từ chối gửi vì không có đường — lỗi trả về tức thì, vấn đề nằm ở chính máy bạn. Cái sau là gói **đã đi rồi** nhưng không ai trả lời — vấn đề nằm ở đâu đó phía ngoài. Đọc kỹ chữ trong thông báo lỗi tiết kiệm cho bạn hàng giờ.

> **3. Tưởng có IP public là truy cập được từ ngoài.**
> Có địa chỉ chưa đủ, còn phải có **đường đi vào** và **không bị NAT chặn**. Ở nhà thì cần port forwarding; trên cloud thì cần route và security group. Bài 13 nói kỹ.

---

## Tự kiểm tra

> Tự trả lời **trước** khi mở đáp án. Cuối mỗi đáp án có ghi mục để bạn quay lại đọc nếu chưa chắc.

**1.** Viết ra **cây quyết định** mà máy bạn chạy trước khi gửi bất kỳ gói tin nào.

<details>
<summary>Đáp án</summary>

```
Muốn gửi tới IP X:
   ├─ X có cùng phần mạng với tôi không?   (dùng subnet mask — Bài 01)
   │    ├─ CÓ    → hỏi ARP, gửi thẳng cho nó      (Bài 02)
   │    └─ KHÔNG → giao cho DEFAULT GATEWAY, nhờ nó lo
```

Chỉ có hai nhánh, và nó chạy cho **mọi** gói tin đi ra. Hiểu đúng cây này là hiểu được phần lớn các lỗi định tuyến. *(Mục 1)*
</details>

**2.** Bảng định tuyến có hai dòng cùng khớp đích `10.0.1.60`: `10.0.0.0/8` và `10.0.1.0/24`. Kernel chọn dòng nào? Quy tắc tên là gì?

<details>
<summary>Đáp án</summary>

Chọn **`10.0.1.0/24`** — quy tắc **longest prefix match**: prefix dài hơn (`/24` > `/8`) nghĩa là cụ thể hơn, và cụ thể hơn thì thắng.

Trực giác: `/24` mô tả đúng một khu phố, `/8` mô tả cả thành phố. Khi cả hai đều đúng, chỉ dẫn chi tiết hơn luôn hữu ích hơn. *(Mục 2)*
</details>

**3.** Vì sao `0.0.0.0/0` **luôn** là phương án cuối cùng, không bao giờ thắng dòng nào khác?

<details>
<summary>Đáp án</summary>

Vì `/0` là prefix **ngắn nhất có thể** — nó khớp với **mọi** địa chỉ trên đời, nên cũng là dòng **kém cụ thể nhất**.

Quy tắc "cụ thể nhất thắng" (longest prefix match) tự động đẩy nó xuống cuối hàng. Nó chỉ được dùng khi **không dòng nào khác khớp**.

Đó là lý do nó có tên là **default route** — phương án mặc định, không phải phương án đầu tiên. *(Mục 2)*
</details>

**4.** Phân biệt ba thông báo: `Network is unreachable` · `No route to host` · `Connection timed out`. Mỗi cái sửa ở đâu?

<details>
<summary>Đáp án</summary>

| Thông báo | Nghĩa là | Sửa ở đâu |
|---|---|---|
| `Network is unreachable` | **Không có route nào khớp** — máy bạn còn không gửi gói đi | Thêm default route |
| `No route to host` | **Có** route, nhưng chặng kế tiếp im lặng | Kiểm tra gateway còn sống không (ARP — Bài 02) |
| `Connection timed out` | Route tốt, gói **đã đi**, nhưng bị nuốt dọc đường | Firewall (Bài 09) |

Điểm phân biệt then chốt: cái đầu là **máy bạn** từ chối gửi (lỗi tức thì, vấn đề nội bộ); hai cái sau là gói **đã ra khỏi máy** rồi mới có chuyện. *(Mục 2)*
</details>

**5.** Vì sao xoá default route thì `ping 8.8.8.8` báo lỗi **ngay**, còn firewall chặn thì phải **chờ** rồi mới báo timeout?

<details>
<summary>Đáp án</summary>

Vì hai chỗ hỏng ở **hai giai đoạn khác nhau**:

- **Thiếu route**: máy bạn tra bảng, không thấy đường nào, nên **không gửi gói đi luôn**. Nó biết ngay lập tức là vô vọng → báo lỗi tức thì.
- **Firewall chặn**: gói **đã được gửi đi**, chỉ là bị nuốt ở đâu đó. Máy bạn không biết điều đó, nên kiên nhẫn gửi lại vài lần rồi mới bỏ cuộc — mất hơn hai phút.

**Thời gian chờ trước khi báo lỗi là một manh mối chẩn đoán.** [Bài 06](./06-chuyen-phat-tcp-udp.md) và [Bài 09](./09-nguoi-gac-cong-firewall.md) khai thác triệt để điều này. *(Mục 2 · Lab 2)*
</details>

**6.** Giải thích vì sao **không ai** biết toàn bộ đường đi từ máy bạn tới Google — và vì sao đó lại là **ưu điểm**.

<details>
<summary>Đáp án</summary>

Mỗi router chỉ biết đúng một việc: *"gói tới đích X thì tôi đẩy sang router kế bên nào"*. Cứ thế gói nhảy (hop) 10–15 lần cho tới nơi. Không máy nào, không tổ chức nào giữ bản đồ toàn cục.

**Đó là ưu điểm vì nó làm Internet cực kỳ bền**: một tuyến cáp đứt, các router tự học đường khác trong vài giây, **không cần ai điều phối trung tâm**. Nếu có một "bộ não" duy nhất biết mọi đường đi, thì bộ não đó chết là cả internet chết.

Ẩn dụ: bạn hỏi đường ở nơi lạ, mỗi người chỉ nói *"đi thẳng, tới ngã tư rẽ phải rồi hỏi tiếp"*. Không ai vẽ cả bản đồ, nhưng cuối cùng bạn vẫn tới nơi. *(Mục 3)*
</details>

**7.** Trong output `traceroute`, bạn thấy thời gian nhảy vọt từ 12ms lên 45ms ở hop thứ 4. Điều đó thường có nghĩa gì? Còn `* * *` thì sao?

<details>
<summary>Đáp án</summary>

**Nhảy vọt về thời gian** thường là lúc gói tin **ra khỏi Việt Nam** — đi qua cáp quang biển sang Singapore hoặc Hong Kong. Khoảng cách vật lý tăng đột ngột thì độ trễ tăng theo.

**`* * *`** nghĩa là router ở hop đó được cấu hình **không trả lời** các gói thăm dò. **Không phải lỗi** — nó vẫn forward traffic thật bình thường, chỉ là không thèm đáp lễ.

Quy tắc đọc `traceroute`/`mtr`: chỉ lo lắng khi mất gói **bắt đầu từ một hop và giữ nguyên tới cuối**. Chi tiết ở Bài 18. *(Mục 3 · Lab 1)*
</details>

**8.** `traceroute` mặc định trên Linux dùng giao thức gì? Hệ quả khi debug là gì?

<details>
<summary>Đáp án</summary>

**UDP**, gửi tới dải port cao (33434+), rồi chờ ICMP "time exceeded" đi ngược về. Không phải ICMP như nhiều người tưởng — chỉ `mtr` và `tracert` của Windows mới dùng ICMP echo.

**Hệ quả thực tế**: bạn mở ICMP đầy đủ trên firewall rồi mà `traceroute` vẫn im lặng — chuyện hoàn toàn bình thường, vì thứ đang bị chặn là **UDP**.

Muốn dò đúng đường mà dịch vụ thật đi thì dùng:
- `traceroute -I` → ICMP
- `traceroute -T -p 443` → TCP, đúng cổng dịch vụ *(Mục 3 · Lab 1)*
</details>

**9.** Giải thích bằng lời cơ chế NAT: router làm gì khi bạn gửi ra, và làm gì khi response quay về?

<details>
<summary>Đáp án</summary>

**Khi gửi ra**: router thay **IP nguồn** (private, ví dụ `192.168.1.10:52341`) bằng **IP public của chính nó** kèm một port mới (`1.2.3.4:60001`), rồi **ghi vào sổ** cặp ánh xạ đó.

**Khi response về**: gói tới `1.2.3.4:60001`, router tra sổ, thấy `60001 → 192.168.1.10:52341`, viết lại địa chỉ đích và chuyển đúng thiết bị.

Cuốn sổ đó chính là **bảng conntrack** — thứ mà [Bài 09](./09-nguoi-gac-cong-firewall.md) sẽ nói kỹ khi nó đầy. *(Mục 4)*
</details>

**10.** Bạn dựng web server ở nhà, `curl localhost:8080` chạy tốt. Bạn bè truy cập bằng IP public thì không vào được. Kể **hai** nguyên nhân có thể.

<details>
<summary>Đáp án</summary>

**1. NAT không đối xứng** (nội dung bài này). Router chỉ ghi sổ cho kết nối **đi từ trong ra**. Gói từ internet gõ vào `1.2.3.4:8080` thì router tra sổ không thấy mục nào → không biết trong 5 thiết bị nhà bạn phải đưa cho ai → vứt gói.
→ Sửa: cấu hình **port forwarding** trên router.

**2. App bind vào `127.0.0.1`** thay vì `0.0.0.0`. Khi đó ngay cả máy trong cùng LAN cũng không vào được, chứ chưa nói internet.
→ Kiểm tra bằng `ss -tlnp`. Đây là chủ đề của [Bài 05](./05-so-phong-port-va-bind.md).

Phép thử để phân biệt: nhờ một máy **cùng mạng LAN** gọi thử. Vào được → nguyên nhân 1. Không vào được → nguyên nhân 2. *(Mục 4)*
</details>

**11.** Kể ba hệ quả thực tế của việc NAT chỉ hoạt động một chiều.

<details>
<summary>Đáp án</summary>

1. **Không host được dịch vụ tại nhà** nếu không cấu hình port forwarding.
2. **Đối tác whitelist IP** thì phải đưa họ IP của NAT, không phải IP nội bộ của server.
3. **Log của service bên ngoài chỉ thấy một IP duy nhất** cho toàn bộ máy nội bộ — muốn truy vết ai làm gì thì phải có cơ chế khác (`X-Forwarded-For`, Bài 12).

Và một hệ quả tích cực: NAT vô tình đóng vai trò **tường lửa cơ bản** — mọi thứ từ ngoài vào đều bị chặn mặc định, không phải vì ai cấu hình mà vì router đơn giản là không biết đưa cho ai. *(Mục 4)*
</details>

## Checklist bài 03

- [ ] Giải thích được cây quyết định "cùng subnet → gửi thẳng, khác subnet → giao gateway"
- [ ] Đọc được `ip route` và giải mã từng cột
- [ ] Giải thích được longest prefix match và vì sao `0.0.0.0/0` luôn thua
- [ ] Dùng `ip route get` để hỏi kernel sẽ đi đường nào
- [ ] Phân biệt `Network is unreachable`, `No route to host` và `Connection timed out`
- [ ] Giải thích được vì sao không ai biết toàn bộ đường đi tới Google
- [ ] Đọc được output `traceroute` và chỉ ra chỗ gói tin ra khỏi Việt Nam
- [ ] Biết `traceroute` mặc định dùng UDP chứ không phải ICMP
- [ ] Giải thích được NAT và vì sao nó khiến bạn không host web tại nhà được
- [ ] **Lab 2**: tự tay tạo ra `Network is unreachable` rồi khôi phục

---

⬅️ [Bài 02 — Hàng xóm: MAC, ARP, DHCP](./02-hang-xom-mac-arp-dhcp.md) · [📚 Mục lục](./README.md) · [Bài 04 — Danh bạ: DNS](./04-danh-ba-dns.md) ➡️
