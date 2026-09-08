# Bài 05 — Số phòng: port, socket và bind address

> **Bộ tài liệu**: [Networking document](./README.md) · **Thời lượng**: ~90 phút (đọc 45 + lab 45)
> **Bài trước**: [Bài 04 — Danh bạ: DNS](./04-danh-ba-dns.md) · **Bài tiếp**: [Bài 06 — Chuyển phát: TCP và UDP](./06-chuyen-phat-tcp-udp.md)
>
> **Lab**: 💻 chạy trọn trên máy bạn.

---

## Câu hỏi mở đầu

App của bạn chạy ngon trên laptop. Deploy lên server, `ss` cho thấy port **đang listen** rõ ràng. Nhưng đồng nghiệp gọi vào thì nhận:

```
curl: (7) Failed to connect to 10.0.1.50 port 8080: Connection refused
```

**App đang chạy. Port đang mở. Firewall chưa bật. Vậy tại sao "refused"?**

Câu hỏi thứ hai: một server chỉ mở **đúng một** cổng 443, nhưng phục vụ được hàng vạn người cùng lúc mà không lẫn lộn ai với ai.

**Làm sao nó phân biệt được?**

---

## Chỗ này nằm đâu trong hệ thống bưu chính

> Toà nhà có **một** địa chỉ nhưng **nhiều phòng ban**. Port chính là **số phòng** — thứ quyết định lá thư đã tới đúng toà nhà rồi thì được giao cho ai.
>
> → Bài này vẫn trả lời câu hỏi **AI?**, nhưng ở mức chi tiết hơn Bài 01: không chỉ *máy nào*, mà là *tiến trình nào trong máy đó*.

---

## Học xong bài này bạn sẽ

- Giải thích được vì sao một cổng 443 phục vụ được hàng vạn client
- Đọc thành thạo `ss -tulpn` — lệnh bạn sẽ gõ nhiều nhất khi debug
- Hiểu **bind address** — nguyên nhân số một của "Connection refused" trong đời làm ops
- Tự tay tạo ra lỗi đó rồi sửa nó, chỉ bằng cách đổi một tham số

---

## 1. Port — cửa vào của tầng 4

Một máy chỉ có một IP, nhưng chạy nhiều dịch vụ. Port là cách phân biệt gói tin này dành cho dịch vụ nào.

```
0    - 1023   Well-known: cần quyền root mới bind được
1024 - 49151  Registered: dịch vụ thông dụng
49152- 65535  Ephemeral: hệ điều hành tự cấp cho CLIENT khi gọi đi
              (Linux thực tế dùng 32768-60999, xem Bài 14 — TIME_WAIT)
```

Bảng port phải thuộc, vì bạn sẽ đọc chúng trong firewall rule hằng ngày:

```
22   SSH          80   HTTP         443  HTTPS
53   DNS          25   SMTP         123  NTP
3306 MySQL        5432 PostgreSQL   6379 Redis
27017 MongoDB     9092 Kafka        8080 HTTP app (quy ước)
```

> **Tại sao port < 1024 cần quyền root?** Một cơ chế bảo mật từ thời Unix sơ khai: để user thường không giả mạo được dịch vụ hệ thống. Đây cũng là lý do app Node/Java của bạn thường chạy ở 3000/8080 rồi để nginx đứng trước ở 80/443 — nginx khởi động bằng root để chiếm được cổng thấp, rồi hạ quyền cho các tiến trình con.

---

## 2. Socket — một kết nối được định danh thế nào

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

**Đây là câu trả lời cho câu hỏi mở đầu thứ hai.** Server chỉ mở một cổng 443, nhưng mỗi client dùng một **port nguồn** khác nhau nên bộ bốn giá trị không bao giờ trùng. Port nguồn đó do hệ điều hành của client tự bốc ngẫu nhiên trong dải ephemeral.

> → Bộ 4 giá trị này trả lời câu hỏi **AI?** một cách trọn vẹn: không chỉ "gửi cho máy nào, tiến trình nào", mà còn "thuộc cuộc hội thoại nào trong hàng vạn cuộc đang diễn ra".

### LISTEN vs ESTABLISHED

| Trạng thái | Nghĩa là |
|---|---|
| **LISTEN** | Server đang mở cửa chờ khách. Chưa có ai kết nối |
| **ESTABLISHED** | Đã có một kết nối thật đang hoạt động |

Một socket LISTEN có thể sinh ra hàng vạn socket ESTABLISHED. Nhớ điều này khi đọc `ss` ở lab.

---

## 3. Bind address — nguyên nhân số một của "Connection refused"

Đây là kiến thức nhỏ nhưng gây ra nhiều sự cố nhất trong đời làm ops, và là câu trả lời cho câu hỏi mở đầu:

```
App bind 127.0.0.1:8080  → CHỈ chính máy đó gọi được
                           máy khác gọi vào = Connection refused

App bind 0.0.0.0:8080    → mọi network interface đều nhận
                           máy khác gọi được (nếu firewall cho phép)
```

**Ẩn dụ**: `127.0.0.1` giống mở một quầy tiếp khách **bên trong phòng riêng của bạn** — đúng là có quầy, đúng là có người trực, nhưng không ai từ ngoài vào tới đó được. `0.0.0.0` là dọn quầy đó ra sảnh.

```bash
# Kiểm tra app đang bind ở đâu
ss -tlnp | grep 8080
# LISTEN 0 128 127.0.0.1:8080  → chỉ localhost, đây là vấn đề
# LISTEN 0 128     0.0.0.0:8080  → nhận mọi nơi, OK
# LISTEN 0 128        [::]:8080  → IPv6 (thường kèm cả IPv4)
```

> **Bẫy IPv6**: `localhost` trên hệ thống hiện đại resolve ra **`::1` (IPv6) trước**, không phải `127.0.0.1`. Nếu app chỉ bind IPv4 mà bạn `curl http://localhost:8080` thì nhận "Connection refused" dù `ss` rõ ràng thấy port đang listen. Thử `curl http://127.0.0.1:8080` — vào được là đúng bệnh này.

> **Trong container thì gần như luôn phải bind `0.0.0.0`.** `127.0.0.1` bên trong container là loopback **của chính container đó**, không phải của host — nên publish port cũng vô ích. Chi tiết ở Bài 16.

---

## 🔬 LAB 1 — Xem cửa nào đang mở

💻 *Chạy trên máy bạn.*

```bash
sudo ss -tulpn
```

**Giải mã flag**: `t`=TCP, `u`=UDP, `l`=listening, `p`=process nào giữ, `n`=hiện số thay vì tên dịch vụ.

```
Netid  State   Local Address:Port    Process
tcp    LISTEN  0.0.0.0:22            sshd
tcp    LISTEN  127.0.0.1:5432        postgres
tcp    LISTEN  0.0.0.0:80            nginx
```

**💡 Chú ý cột địa chỉ — đây là thứ quan trọng nhất của cả bài**:

| Bạn thấy | Nghĩa là |
|---|---|
| `0.0.0.0:22` | Lắng nghe trên **mọi** interface → truy cập được từ ngoài |
| `127.0.0.1:5432` | **Chỉ** localhost → bên ngoài KHÔNG vào được |
| `[::]:80` | IPv6, thường kèm cả IPv4 |

Postgres bind `127.0.0.1` là **cố ý và đúng** — database không nên mở ra mạng. Nhưng nếu app của bạn cũng thế thì đó là bug.

**Xem các kết nối đang hoạt động** (khác với đang listen):

```bash
ss -tn state established
```

---

## 🔬 LAB 2 — Tự tay tạo ra "Connection refused"

💻 *Đây là lab quan trọng nhất của bài. Chạy trọn trên một máy.*

### Bước 1 — Chạy server chỉ bind localhost

```bash
# Terminal 1
python3 -m http.server 8080 --bind 127.0.0.1
```

### Bước 2 — Lấy IP LAN của chính máy bạn

```bash
# Terminal 2
MYIP=$(ip -o -f inet addr show scope global | awk '{print $4}' | head -1 | cut -d/ -f1)
echo "IP LAN của bạn: $MYIP"

sudo ss -tlnp | grep 8080
# → LISTEN 127.0.0.1:8080     ← để ý địa chỉ này
```

### Bước 3 — Gọi bằng hai đường khác nhau

```bash
curl -s -o /dev/null -w "qua 127.0.0.1 → %{http_code}\n" http://127.0.0.1:8080/
curl -s -o /dev/null -w "qua $MYIP → %{http_code}\n"    "http://$MYIP:8080/"
```

Kết quả:

```
qua 127.0.0.1 → 200
curl: (7) Failed to connect to 192.168.1.10 port 8080: Connection refused
```

**💡 Nhận ra điều gì chưa?** **Cùng một máy, cùng một tiến trình, cùng một cổng** — nhưng gọi bằng địa chỉ này thì được, địa chỉ kia thì bị từ chối. Không có firewall nào tham gia cả.

Đây chính xác là câu hỏi mở đầu của bài. Đồng nghiệp của bạn gọi vào IP LAN, còn bạn thì test bằng `localhost` — nên bạn không bao giờ thấy lỗi.

### Bước 4 — Sửa bằng cách đổi đúng một tham số

```bash
# Terminal 1: Ctrl+C rồi chạy lại
python3 -m http.server 8080 --bind 0.0.0.0
```

```bash
# Terminal 2
sudo ss -tlnp | grep 8080          # → LISTEN 0.0.0.0:8080
curl -s -o /dev/null -w "qua $MYIP → %{http_code}\n" "http://$MYIP:8080/"
# → 200
```

**💡 App không đổi một dòng code. Port không đổi. Chỉ địa chỉ bind đổi** — và từ hỏng thành chạy.

**Câu hỏi tự kiểm tra**: lỗi ở bước 3 trả về **ngay lập tức** hay phải chờ? Nhớ câu trả lời — Bài 06 sẽ dùng nó.

---

## 🔬 LAB 3 — Một port chỉ thuộc về một tiến trình

💻 *Chạy trên máy bạn.*

```bash
# Terminal 1: mở "phòng" số 9999
nc -l 9999
```

```bash
# Terminal 2: kiểm tra ai đang giữ
sudo ss -tulpn | grep 9999
sudo lsof -i :9999
```

```bash
# Terminal 3: kết nối vào và gõ gì đó
nc localhost 9999
```

Gõ ở Terminal 3 → chữ hiện ở Terminal 1. **Bạn vừa tạo ra một ứng dụng mạng bằng hai lệnh.**

Giờ thử chiếm port đã có chủ:

```bash
# Terminal 4, trong khi Terminal 1 còn chạy
nc -l 9999
# → nc: Address already in use
```

**💡 Một port chỉ được một tiến trình giữ.** Đây là nguồn gốc của lỗi `port already in use` mà bạn gặp hằng ngày — và cách xử lý luôn là tìm xem **ai** đang giữ, chứ không phải đổi port cho xong:

```bash
sudo lsof -i :9999            # PID nào đang giữ
# kill <PID>
```

**Kiểm tra port của máy khác có mở không**:

```bash
nc -zv google.com 443     # → succeeded
nc -zv google.com 22      # → treo rất lâu rồi timeout (Google không mở SSH cho bạn)
```

**💡 Để ý sự khác biệt về thời gian** giữa hai lệnh trên. Cái đầu trả lời ngay, cái sau treo hơn hai phút. Bài 06 và Bài 09 sẽ khai thác chính điều này để chẩn đoán.

---

## Sai lầm kinh điển

> **1. Test bằng `localhost` rồi kết luận "app chạy tốt".**
> `localhost` **luôn** đi qua loopback nên nó không bao giờ phát hiện được lỗi bind. Muốn biết ngoài vào được không thì phải gọi bằng **IP LAN** của máy, như Lab 2. Đây là lý do lỗi này sống sót qua mọi vòng test rồi mới nổ trên server.

> **2. Gặp `port already in use` thì đổi sang port khác.**
> Bạn vừa che một triệu chứng. Rất có thể tiến trình cũ chưa chết hẳn, hoặc có hai bản app cùng chạy. `sudo lsof -i :<port>` mất 2 giây và cho bạn biết sự thật.

> **3. Nhầm "port đang listen" với "dịch vụ đang hoạt động".**
> `ss` chỉ nói có tiến trình giữ cổng đó. Nó không nói tiến trình ấy còn xử lý được request hay đã treo cứng. Bài 12 sẽ phân biệt hai thứ này bằng khái niệm liveness và readiness.

---

## Tự kiểm tra

> Tự trả lời **trước** khi mở đáp án. Cuối mỗi đáp án có ghi mục để bạn quay lại đọc nếu chưa chắc.

**1.** Kể ba dải port và ý nghĩa của từng dải. Dải nào hệ điều hành tự cấp cho bạn?

<details>
<summary>Đáp án</summary>

```
0    - 1023   Well-known  — cần quyền root mới bind được
1024 - 49151  Registered  — dịch vụ thông dụng
49152- 65535  Ephemeral   — HỆ ĐIỀU HÀNH TỰ CẤP cho client khi gọi đi
```

Dải thứ ba là dải OS tự bốc. Trên Linux thực tế dùng `32768–60999` — kiểm tra bằng:
```bash
cat /proc/sys/net/ipv4/ip_local_port_range
```

Dải này có giới hạn, và đó là gốc rễ của lỗi `Cannot assign requested address` ở Bài 14. *(Mục 1)*
</details>

**2.** Vì sao port dưới 1024 cần quyền root? Điều đó dẫn tới kiến trúc phổ biến nào?

<details>
<summary>Đáp án</summary>

Một cơ chế bảo mật từ thời Unix sơ khai: để user thường **không giả mạo được dịch vụ hệ thống**. Nếu ai cũng bind được cổng 22, thì bất kỳ user nào cũng dựng được một SSH giả để lừa lấy mật khẩu.

**Kiến trúc phổ biến từ đó**: app Node/Java chạy ở cổng cao (3000/8080) dưới quyền user thường, rồi để **nginx đứng trước** ở 80/443. Nginx khởi động bằng root để chiếm được cổng thấp, rồi **hạ quyền** cho các tiến trình con.

Đây cũng là một lý do reverse proxy trở thành chuẩn mực (Bài 12). *(Mục 1)*
</details>

**3.** Đọc thuộc các port sau: 22, 53, 80, 443, 3306, 5432, 6379, 27017.

<details>
<summary>Đáp án</summary>

```
22   SSH          80   HTTP         443  HTTPS
53   DNS          25   SMTP         123  NTP
3306 MySQL        5432 PostgreSQL   6379 Redis
27017 MongoDB     9092 Kafka        8080 HTTP app (quy ước)
```

Phải thuộc vì bạn sẽ đọc chúng trong firewall rule **hằng ngày** — nhìn một rule `allow 6379 from 0.0.0.0/0` mà không giật mình thì rất nguy hiểm. *(Mục 1)*
</details>

**4.** Một kết nối TCP được định danh bằng bao nhiêu giá trị? Kể ra.

<details>
<summary>Đáp án</summary>

**Bốn** giá trị:

```
(IP nguồn, Port nguồn, IP đích, Port đích)
```

Bộ bốn này **duy nhất** cho mỗi kết nối. Đó là lý do kernel luôn biết gói tin nào thuộc cuộc hội thoại nào, kể cả khi có hàng vạn cuộc đang diễn ra cùng lúc. *(Mục 2)*
</details>

**5.** Một server web phục vụ 50.000 người cùng lúc trên cổng 443. Có bao nhiêu socket, và chúng khác nhau ở đâu?

<details>
<summary>Đáp án</summary>

**1 socket LISTEN + 50.000 socket ESTABLISHED.**

Tất cả đều có cùng `IP đích` và `port đích` (443). Chúng khác nhau ở **IP nguồn và port nguồn** của từng client. Vì bộ bốn giá trị là duy nhất, kernel luôn phân biệt được.

Điều này cũng cho thấy: giới hạn thật **không nằm ở số cổng** của server, mà ở bộ nhớ và số file descriptor — chủ đề của Bài 14. *(Mục 2)*
</details>

**6.** Bạn mở 3 tab cùng vào `google.com`. Ba kết nối đó khác nhau ở đâu?

<details>
<summary>Đáp án</summary>

Khác nhau ở **port nguồn**:

```
Tab 1:  192.168.1.10:52341  →  142.250.190.78:443
Tab 2:  192.168.1.10:52342  →  142.250.190.78:443
Tab 3:  192.168.1.10:52343  →  142.250.190.78:443
                    └───┬──┘
              Port nguồn KHÁC nhau → 3 kết nối riêng biệt
```

Ba port nguồn đó do **hệ điều hành của bạn** bốc ngẫu nhiên trong dải ephemeral, không phải do server chọn. *(Mục 2)*
</details>

**7.** Phân biệt `LISTEN` và `ESTABLISHED`. Một socket LISTEN có thể sinh ra bao nhiêu socket ESTABLISHED?

<details>
<summary>Đáp án</summary>

- **LISTEN**: server đang mở cửa chờ khách. **Chưa có ai kết nối.**
- **ESTABLISHED**: đã có một kết nối thật đang hoạt động.

Một socket LISTEN có thể sinh ra **hàng vạn** socket ESTABLISHED — như câu 5.

Lệnh xem hai loại:
```bash
ss -tlnp                    # chỉ LISTEN
ss -tn state established    # chỉ ESTABLISHED
``` *(Mục 2 · Lab 1)*
</details>

**8.** `ss -tlnp` cho thấy `LISTEN 127.0.0.1:3000`. Đồng nghiệp gọi vào không được. Bạn sửa ở firewall hay ở app?

<details>
<summary>Đáp án</summary>

**Ở app.** Firewall hoàn toàn vô can.

Tiến trình đang nói với kernel: *"chỉ nhận kết nối đến qua loopback"*. Gói tin từ ngoài vào interface mạng thật sẽ bị kernel từ chối bằng RST **trước khi** đến được app — nên có mở firewall thoải mái cũng không giúp gì.

Sửa bằng cách đổi cấu hình bind của app sang `0.0.0.0`:
- Spring Boot: `server.address`
- Node: tham số thứ hai của `listen()`
- Python: `--bind` *(Mục 3)*
</details>

**9.** Giải thích **bẫy IPv6**: `ss` báo port đang listen, nhưng `curl http://localhost:8080` vẫn nhận `Connection refused`.

<details>
<summary>Đáp án</summary>

Trên hệ thống hiện đại, `localhost` resolve ra **`::1` (IPv6) trước**, không phải `127.0.0.1`.

Nếu app chỉ bind IPv4 mà bạn gọi `localhost`, hệ thống thử `::1` trước → không có ai nghe ở đó → refused, dù `ss` rõ ràng thấy port đang listen ở `0.0.0.0`.

**Phép thử phân biệt**:
```bash
curl http://127.0.0.1:8080     # ép IPv4 — vào được là đúng bệnh này
```

Nhận dạng trong `ss`: `0.0.0.0:8080` là IPv4, `[::]:8080` là IPv6 (thường kèm cả IPv4). *(Mục 3)*
</details>

**10.** Vì sao test bằng `localhost` **không bao giờ** phát hiện được lỗi bind address?

<details>
<summary>Đáp án</summary>

Vì `localhost` **luôn** đi qua loopback — mà app bind `127.0.0.1` thì chính là đang lắng nghe trên loopback. Nên nó luôn chạy.

Muốn biết ngoài vào được không thì phải gọi bằng **IP LAN** của máy:
```bash
MYIP=$(ip -o -f inet addr show scope global | awk '{print $4}' | head -1 | cut -d/ -f1)
curl "http://$MYIP:8080/"
```

Đây là lý do lỗi này **sống sót qua mọi vòng test** rồi mới nổ trên server: dev test bằng localhost, còn người dùng thì gọi bằng địa chỉ thật. *(Mục 3 · Lab 2)*
</details>

**11.** Bạn gặp `Address already in use`. Vì sao **không nên** đổi sang port khác cho xong?

<details>
<summary>Đáp án</summary>

Vì bạn vừa **che một triệu chứng** mà chưa biết nguyên nhân. Rất có thể:
- Tiến trình cũ chưa chết hẳn (zombie, hoặc systemd chưa dừng xong).
- Có **hai bản app cùng chạy** — và bản cũ đang phục vụ traffic thật.

Kiểm tra mất 2 giây và cho bạn sự thật:
```bash
sudo lsof -i :9999          # PID nào đang giữ
sudo ss -tulpn | grep :9999
```

Nguyên tắc: **một port chỉ được một tiến trình giữ** — nên khi thấy lỗi này, luôn có một tiến trình cụ thể để đi tìm. *(Mục 2 · Lab 3)*
</details>

**12.** Vì sao `nc -zv google.com 443` trả lời ngay, còn `nc -zv google.com 22` phải chờ rất lâu?

<details>
<summary>Đáp án</summary>

- **Cổng 443**: Google có dịch vụ đang lắng nghe → bắt tay thành công ngay → trả lời tức thì.
- **Cổng 22**: firewall của Google **nuốt gói im lặng** (DROP), không trả lời gì cả. Máy bạn không biết chuyện gì xảy ra nên cứ gửi lại nhiều lần rồi mới bỏ cuộc — mất hơn hai phút.

Nếu Google *từ chối* (REJECT) thay vì *im lặng* (DROP), bạn đã nhận `Connection refused` ngay lập tức.

**Thời gian chờ chính là manh mối**: nhanh = có ai đó trả lời; lâu = không ai trả lời. [Bài 06](./06-chuyen-phat-tcp-udp.md) và [Bài 09](./09-nguoi-gac-cong-firewall.md) khai thác triệt để điều này. *(Mục 3 · Lab 3)*
</details>

## Checklist bài 05

- [ ] Kể được 3 dải port và ý nghĩa của từng dải
- [ ] Thuộc các port thông dụng: 22, 53, 80, 443, 3306, 5432, 6379
- [ ] Giải thích được bộ 4 giá trị định danh một kết nối
- [ ] Giải thích được vì sao một cổng 443 phục vụ được hàng vạn client
- [ ] Phân biệt LISTEN và ESTABLISHED
- [ ] Đọc được `ss -tulpn` và giải mã cột địa chỉ
- [ ] Giải thích được khác biệt giữa bind `127.0.0.1` và `0.0.0.0`
- [ ] Biết bẫy IPv6 khi `localhost` resolve ra `::1` trước
- [ ] **Lab 2**: tự tạo ra "Connection refused" rồi sửa bằng cách đổi bind address
- [ ] **Lab 3**: tìm được tiến trình nào đang giữ một port bằng `lsof`

---

⬅️ [Bài 04 — Danh bạ: DNS](./04-danh-ba-dns.md) · [📚 Mục lục](./README.md) · [Bài 06 — Chuyển phát: TCP và UDP](./06-chuyen-phat-tcp-udp.md) ➡️
