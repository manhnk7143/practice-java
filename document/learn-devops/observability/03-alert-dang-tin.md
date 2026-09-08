# Bài 03 — Alert đáng tin

> **Bộ**: [Observability](./README.md) · **Thời lượng**: ~40 phút · **Bài trước**: [02](./02-bon-golden-signals.md) · Bài cuối của bộ

---

## 🎯 Kết quả sau 40 phút

Bro tắt một instance app. Điện thoại rung sau 2 phút:

```
🔴 myapp — Không còn instance nào phục vụ
   Bắt đầu   14:22:31
   Giá trị   up{job="myapp"} = 0
   Việc cần làm: kiểm tra systemctl status myapp trên srv-01
   → Dashboard | → Runbook
```

Bật lại. Hai phút sau:

```
🟢 myapp — Đã hồi phục (kéo dài 4 phút)
```

Và quan trọng không kém: trong 24 giờ tiếp theo, bro **không nhận thêm alert vô nghĩa nào**.

---

## 🔨 Làm cho nó chạy

### Bước 1 — Năm alert đầu tiên

Tạo `alerts.yml` cho Prometheus. Chỉ **năm** cái, đừng nhiều hơn ở lần đầu:

```yaml
groups:
- name: myapp
  rules:

  # 1. App chết hẳn
  - alert: AppDown
    expr: up{job="myapp"} == 0
    for: 2m
    labels: { severity: critical }
    annotations:
      summary: "myapp không phản hồi"
      action: "Kiểm tra systemctl status myapp trên {{ $labels.instance }}"

  # 2. Tỉ lệ lỗi cao
  - alert: HighErrorRate
    expr: |
      sum(rate(http_server_requests_seconds_count{application="myapp",status=~"5.."}[5m]))
      / sum(rate(http_server_requests_seconds_count{application="myapp"}[5m])) > 0.05
    for: 5m
    labels: { severity: critical }
    annotations:
      summary: "Lỗi 5xx vượt 5% trong 5 phút"
      action: "Xem log lỗi gần nhất, kiểm tra DB và service phụ thuộc"

  # 3. Chậm bất thường
  - alert: HighLatency
    expr: |
      histogram_quantile(0.95,
        sum by (le) (rate(http_server_requests_seconds_bucket{application="myapp"}[5m]))) > 1
    for: 10m
    labels: { severity: warning }
    annotations:
      summary: "p95 vượt 1 giây trong 10 phút"
      action: "Kiểm tra slow query, connection pool, GC pause"

  # 4. Sắp hết heap
  - alert: HeapNearFull
    expr: |
      sum(jvm_memory_used_bytes{application="myapp",area="heap"})
      / sum(jvm_memory_max_bytes{application="myapp",area="heap"}) > 0.9
    for: 10m
    labels: { severity: warning }
    annotations:
      summary: "Heap trên 90% suốt 10 phút"
      action: "Xem GC log. Nếu tăng đều không giảm → nghi memory leak"

  # 5. Đĩa sắp đầy
  - alert: DiskFilling
    expr: |
      (node_filesystem_avail_bytes{mountpoint="/"}
       / node_filesystem_size_bytes{mountpoint="/"}) < 0.15
    for: 15m
    labels: { severity: warning }
    annotations:
      summary: "Còn dưới 15% dung lượng đĩa"
      action: "du -sh /var/* — thường là log hoặc image Docker cũ"
```

### Bước 2 — Gửi tới nơi bro thật sự đọc

`alertmanager.yml` — ví dụ Telegram, vì nó rung điện thoại thật:

```yaml
route:
  receiver: telegram
  group_by: [alertname]
  group_wait: 30s
  repeat_interval: 4h        # đừng nhắc lại mỗi 5 phút

receivers:
- name: telegram
  telegram_configs:
  - bot_token: '<token>'
    chat_id: <id>
    message: |
      {{ range .Alerts }}{{ if eq .Status "firing" }}🔴{{ else }}🟢{{ end }} {{ .Annotations.summary }}
      {{ .Annotations.action }}
      {{ end }}
```

### Bước 3 — Uptime check từ bên ngoài

Đây là thứ **bắt buộc** phải nằm ngoài hạ tầng của bro:

- [UptimeRobot](https://uptimerobot.com/) — miễn phí, 5 phút/lần
- Hoặc [Better Stack](https://betterstack.com/), Healthchecks.io

Trỏ vào `https://<domain>/actuator/health`. Bật thêm cảnh báo **SSL sắp hết hạn** — nhớ [networking Bài 08](../networking/08-niem-phong-tls-https.md): cert hết hạn gần như luôn là lỗi quy trình, và `certbot.timer` đang chạy **không** có nghĩa là renew thành công.

### Bước 4 — Thử từng cái

Alert chưa test là **giả định**, không phải alert:

```bash
# 1. AppDown
sudo systemctl stop myapp        # đợi 2 phút → phải rung
sudo systemctl start myapp       # đợi 2 phút → phải báo hồi phục

# 2. HighErrorRate — bắn request vào endpoint trả 500
for i in $(seq 500); do curl -s -o /dev/null https://<domain>/api/loi-co-y; done

# 3. DiskFilling — tạo file lớn có kiểm soát, NHỚ XOÁ
fallocate -l 20G /tmp/test-alert && sleep 900 && rm /tmp/test-alert
```

---

## 🔍 Chuyện gì vừa xảy ra

**`for:` là thứ ngăn alert nhiễu.** `for: 5m` nghĩa là điều kiện phải đúng **liên tục 5 phút** mới bắn. Không có nó, một spike 10 giây cũng làm điện thoại rung lúc 3 giờ sáng.

Chọn `for:` theo mức độ khẩn: app chết thì 2 phút, latency cao thì 10 phút, disk đầy thì 15 phút — disk đầy chậm, không cần vội.

**Mỗi alert phải có `action`.** Nhận alert lúc 3 giờ sáng, đầu óc chưa tỉnh — dòng đó nói cho bro biết gõ lệnh gì đầu tiên. Alert không có action là alert bắt người ta tự nghĩ ra quy trình lúc đang hoảng.

**`repeat_interval` chống spam.** Không có nó, Alertmanager nhắc lại mỗi vài phút cho tới khi vấn đề được sửa — và bro sẽ tắt thông báo.

**Uptime check phải ở ngoài.** Nếu server sập, Prometheus chạy trên chính server đó cũng sập — **không ai báo cho bro cả**. Đây là điểm mù mà nhiều người chỉ phát hiện sau lần sập đầu tiên.

### Alert thế nào là đáng tin

Ba câu hỏi cho mỗi alert. Trả lời "không" ở bất kỳ câu nào thì **xoá nó đi**:

| Câu hỏi | Nếu "không" |
|---|---|
| Có người dùng nào đang bị ảnh hưởng, hoặc sắp bị? | Đây là metric để xem, không phải alert |
| Có việc cụ thể để làm khi nhận được không? | Viết runbook, hoặc xoá alert |
| Nó có nổ khi **không** có vấn đề không? | Sửa ngưỡng hoặc `for:`, không thì người ta sẽ tắt |

**Alert fatigue giết hệ thống giám sát nhanh hơn là không có alert.** Mười alert nhiễu mỗi ngày là ba ngày sau không ai đọc nữa — kể cả cái thật.

---

## ⚠️ Bẫy

> **1. Alert dựa trên ngưỡng tuyệt đối cho traffic.**
> "Request/giây > 1000" sẽ nổ mỗi lần có chiến dịch marketing. Alert theo **tỉ lệ lỗi** và **latency**, không theo lượng traffic ([bài 02](./02-bon-golden-signals.md)).

> **2. Không có `for:`.**
> Một spike 10 giây làm rung điện thoại. Mọi alert đều nên có `for:` — trừ những cái thật sự tức thời như "cluster mất quorum".

> **3. Giám sát chính mình.**
> Prometheus chạy cùng server với app. Server sập là mất cả hai, và không ai báo. Luôn có ít nhất một check từ bên ngoài.

> **4. Alert gửi vào email không ai mở.**
> Gửi tới nơi thật sự có người đọc: Telegram, Slack có tag, hoặc PagerDuty nếu có on-call thật.

> **5. Copy 200 alert từ awesome-prometheus-alerts.**
> Nghe tiện, nhưng bro sẽ có 200 alert không hiểu, phần lớn nổ vô ích. Bắt đầu bằng **năm** cái ở trên, thêm dần khi gặp sự cố thật mà alert hiện tại không bắt được.

---

## ✅ Tự kiểm tra

**1.** Vì sao `for: 5m` quan trọng hơn việc chọn đúng ngưỡng?

<details>
<summary>Đáp án</summary>

Vì phần lớn alert nhiễu đến từ **spike ngắn**, không phải từ ngưỡng sai.

Error rate vọt lên 8% trong 15 giây rồi về 0 — có thể chỉ là một pod đang restart theo kế hoạch, hoặc một batch job. Không cần ai thức dậy.

`for: 5m` lọc sạch loại đó: điều kiện phải đúng **liên tục** 5 phút mới bắn. Ngưỡng hơi sai mà có `for:` vẫn dùng được; ngưỡng hoàn hảo mà không có `for:` thì vẫn spam.

Chọn `for:` theo tốc độ diễn biến: app chết 2 phút, latency 10 phút, disk đầy 15 phút.
</details>

**2.** Vì sao uptime check phải chạy từ bên ngoài hạ tầng của bro?

<details>
<summary>Đáp án</summary>

Vì nếu server sập, **hệ thống giám sát chạy trên server đó cũng sập** — và không ai báo cho bro. Bro chỉ biết khi khách hàng gọi điện.

Đây là điểm mù kinh điển: dashboard xanh không phải vì hệ thống khoẻ, mà vì **không còn ai đo**.

Cần ít nhất một check độc lập ở nơi khác — UptimeRobot miễn phí là đủ. Nó cũng đo được thứ Prometheus nội bộ không thấy: DNS hỏng, cert hết hạn, firewall chặn nhầm, mạng ISP có vấn đề.
</details>

**3.** Team bro có 40 alert, mỗi ngày nổ 15 cái, phần lớn tự hết. Vấn đề là gì và sửa thế nào?

<details>
<summary>Đáp án</summary>

**Alert fatigue.** Nổ nhiều mà không cần làm gì → người ta ngừng đọc → alert thật cũng bị bỏ qua. Tình trạng này **tệ hơn không có alert**, vì nó tạo cảm giác an toàn giả.

Cách sửa:

1. Với mỗi alert, hỏi: *lần gần nhất nó nổ, tôi đã làm gì?* Không làm gì → **xoá**.
2. Alert còn lại nhưng hay nổ sai → tăng `for:` hoặc nới ngưỡng.
3. Tách `severity`: `critical` mới rung điện thoại, `warning` chỉ vào kênh chat để xem lúc rảnh.
4. Về lại **năm** alert cốt lõi, thêm dần khi gặp sự cố thật mà chúng không bắt được.

Nguyên tắc: **alert không hành động được thì nên là dashboard, không phải alert.**
</details>

**4.** Vì sao mỗi alert phải có dòng `action`?

<details>
<summary>Đáp án</summary>

Vì người nhận alert lúc 3 giờ sáng **không phải người viết alert**, và đầu óc chưa tỉnh.

`"Lỗi 5xx vượt 5%"` cho biết *có chuyện*, nhưng không cho biết *làm gì*. `"Xem log lỗi gần nhất, kiểm tra DB và service phụ thuộc"` tiết kiệm 10 phút mò mẫm ngay lúc mỗi phút đều đắt.

Với alert phức tạp, `action` nên là **link tới runbook** — một trang ghi rõ: triệu chứng, nguyên nhân thường gặp, các bước kiểm tra theo thứ tự, cách xử lý tạm và cách xử lý gốc.

Đây cũng là chỗ [nhật ký sự cố](../devops-training/NHAT-KY-mau.md) phát huy tác dụng: mỗi lần xử lý xong một sự cố, viết luôn runbook cho nó.
</details>

**5.** Bro có alert `up{job="myapp"} == 0`. Nó **không** bắt được trường hợp nào?

<details>
<summary>Đáp án</summary>

Nhiều trường hợp — vì `up` chỉ nói *"Prometheus scrape được endpoint metric hay không"*:

- **App sống nhưng không xử lý được request.** DB chết, connection pool cạn, deadlock — endpoint `/actuator/prometheus` vẫn trả lời nên `up=1`.
- **App khoẻ nhưng người dùng không vào được.** Nginx chết, DNS sai, cert hết hạn, firewall chặn nhầm — `up` không hề biết vì Prometheus gọi qua mạng nội bộ.
- **Chỉ một instance chết trong nhiều instance.** `up == 0` cho từng target, nhưng nếu bro dùng `sum(up) == 0` thì phải mất hết mới nổ.

Đó là lý do cần **cả ba tầng**: `up` (process sống không), error rate (xử lý được không), và uptime check ngoài (người dùng vào được không).
</details>

---

## Hết bộ Observability

Bro đã đi từ *"không nhìn thấy gì"* tới:

```
metric của app thật  →  log truy được theo request  →  dashboard 4 signal  →  alert rung điện thoại
```

Và quan trọng hơn: mọi alert đều **đã được test thật**, và bro biết cái nào **không** bắt được gì.

### Đi tiếp

| Tiếp theo | Vì sao |
|---|---|
| [devops-training M12](../devops-training/12-logging/) · [M15](../devops-training/15-monitoring/) | Áp lên app thật của bro |
| [Bộ CI/CD bài 04](../cicd/04-rollback-va-chien-luoc.md) | Giờ đã có đo lường → canary deploy mới có nghĩa |
| Distributed tracing | Khi chuỗi service dài, log và metric không đủ để biết chặng nào chậm |
| SLO / SLI | Từ *"có lỗi không"* sang *"được phép lỗi bao nhiêu"* — nền tảng của on-call bền vững |

---

⬅️ [Bài 02](./02-bon-golden-signals.md) · [Mục lục](./README.md)
