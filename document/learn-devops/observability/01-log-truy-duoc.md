# Bài 01 — Log truy được

> **Bộ**: [Observability](./README.md) · **Thời lượng**: ~40 phút · **Bài trước**: [00](./00-dashboard-dau-tien.md) · **Bài tiếp**: [02 — Bốn golden signals](./02-bon-golden-signals.md)

---

## 🎯 Kết quả sau 40 phút

Một request lỗi. Bro lấy mã từ response header, dán vào ô tìm kiếm, và thấy **toàn bộ hành trình** của đúng request đó:

```
14:22:31.104  nginx    GET /api/orders  status=500  rt=1.284  urt=1.281
14:22:31.106  myapp    Nhận request user=4821
14:22:31.109  myapp    Query orders WHERE user_id=4821
14:22:32.387  myapp    ERROR  JdbcSQLTimeoutException: statement timeout
14:22:32.388  myapp    Trả về 500
```

Năm dòng, ba hệ thống, một mã. Không phải `grep` từng file.

---

## 🔨 Làm cho nó chạy

### Bước 1 — Nginx sinh mã và truyền đi

Nginx có sẵn biến `$request_id` — một chuỗi hex ngẫu nhiên cho mỗi request:

```nginx
log_format traced '$time_iso8601 rid=$request_id '
                  '"$request" $status rt=$request_time urt=$upstream_response_time';

access_log /var/log/nginx/access.log traced;

location /api/ {
    proxy_pass http://backend;
    proxy_set_header X-Request-ID $request_id;   # truyền xuống app
    add_header X-Request-ID $request_id;         # trả về cho client
}
```

### Bước 2 — Spring Boot nhận và gắn vào mọi dòng log

Tạo một filter đưa mã vào **MDC** — vùng nhớ theo thread mà logback tự chèn vào mọi dòng log:

```java
@Component
public class RequestIdFilter extends OncePerRequestFilter {
    @Override
    protected void doFilterInternal(HttpServletRequest req, HttpServletResponse res,
                                    FilterChain chain) throws ServletException, IOException {
        String rid = req.getHeader("X-Request-ID");
        if (rid == null || rid.isBlank()) rid = UUID.randomUUID().toString();
        MDC.put("rid", rid);
        try {
            chain.doFilter(req, res);
        } finally {
            MDC.clear();          // BẮT BUỘC — xem Bẫy #1
        }
    }
}
```

### Bước 3 — Log ra JSON

Thêm dependency:

```xml
<dependency>
  <groupId>net.logstash.logback</groupId>
  <artifactId>logstash-logback-encoder</artifactId>
  <version>7.4</version>
</dependency>
```

`logback-spring.xml`:

```xml
<configuration>
  <springProfile name="prod">
    <appender name="JSON" class="ch.qos.logback.core.ConsoleAppender">
      <encoder class="net.logstash.logback.encoder.LogstashEncoder">
        <includeMdcKeyName>rid</includeMdcKeyName>
      </encoder>
    </appender>
    <root level="INFO"><appender-ref ref="JSON"/></root>
  </springProfile>
</configuration>
```

Giờ log ra dạng:

```json
{"@timestamp":"2026-09-06T14:22:31.106Z","level":"INFO","logger_name":"com.app.OrderService",
 "message":"Nhận request user=4821","rid":"a3f9c21e8b7d4a02"}
```

### Bước 4 — Gom về một chỗ

Loki nhẹ hơn ELK rất nhiều và cắm thẳng vào Grafana bro đã có:

```yaml
# thêm vào docker-compose.yml
  loki:
    image: grafana/loki:3.2.0
    ports: [ "3100:3100" ]

  promtail:
    image: grafana/promtail:3.2.0
    volumes:
      - /var/log:/var/log:ro
      - /var/lib/docker/containers:/var/lib/docker/containers:ro
      - ./promtail.yml:/etc/promtail/config.yml
```

Grafana → **Explore** → chọn Loki → truy vấn:

```logql
{job="myapp"} | json | rid="a3f9c21e8b7d4a02"
```

### Bước 5 — Thử thật

```bash
RID=$(curl -s -D - -o /dev/null https://<domain>/api/orders \
      | grep -i x-request-id | awk '{print $2}' | tr -d '\r')
echo "Mã: $RID"
```

Dán mã đó vào Grafana. Thấy đủ mọi dòng của request.

---

## 🔍 Chuyện gì vừa xảy ra

**Log ra stdout, không ghi file.** Nguyên tắc [12-Factor](https://12factor.net/logs) mà [devops-training module 01](../devops-training/01-chuan-bi-du-an/) đã yêu cầu. App không nên biết log đi đâu — đó là việc của môi trường. Ghi file trong container thì log chết cùng container.

**JSON thay vì text tự do.** `grep` trên text không scale. JSON cho phép truy vấn theo trường: *"mọi request của user 4821 có status 500 trong 10 phút qua"* — một câu, không phải regex phức tạp.

**MDC là chỗ chứa theo thread.** Đặt `rid` vào đó một lần ở filter, logback tự chèn vào **mọi** dòng log của request đó — bro không phải truyền biến qua từng hàm.

**Mã sinh ở nginx, không phải ở app.** Vì nginx là điểm đầu tiên chạm request. Nếu app tự sinh thì dòng log của nginx không có mã, và mất luôn thông tin `rt`/`urt` — thứ cho biết chậm ở nginx hay ở app ([networking Bài 15](../networking/15-http-khi-van-hanh.md)).

---

## ⚠️ Bẫy

> **1. Quên `MDC.clear()`.**
> Thread được tái sử dụng trong pool. Không xoá thì request sau **mang mã của request trước** — và bro sẽ debug một thứ hoàn toàn sai. Luôn đặt trong `finally`.

> **2. Logback in màu ANSI ở production.**
> Trong log tập trung, mã màu thành ký tự rác. Tắt màu khi chạy prod — dùng `springProfile` như ví dụ trên, hoặc đặt `spring.output.ansi.enabled: never`.

> **3. Log level DEBUG trên production.**
> Ngập ổ đĩa trong vài giờ, và chi phí lưu trữ tăng vọt. INFO là mặc định đúng; bật DEBUG cho **một logger cụ thể** khi cần, không bật toàn cục.

> **4. Vô tình log secret.**
> Log toàn bộ request body có thể chứa password. Exception của JDBC có thể chứa connection string kèm credential. Rà lại bằng `grep -iE "password|token|secret"` trên log thật.

> **5. Stack trace bị vỡ thành nhiều dòng log rời.**
> Hệ thống gom log coi mỗi dòng là một entry, làm mất ngữ cảnh. JSON encoder gói cả stack trace vào **một** trường `stack_trace` — đây là lý do lớn để dùng JSON.

---

## ✅ Tự kiểm tra

**1.** Quên `MDC.clear()` thì chuyện gì xảy ra, và vì sao nó nguy hiểm hơn "chỉ là log sai"?

<details>
<summary>Đáp án</summary>

Thread được tái sử dụng trong pool. Request A đặt `rid=aaa`, xử lý xong, thread trả về pool. Request B lấy đúng thread đó — nếu B không có header (gọi nội bộ chẳng hạn), nó **kế thừa `rid=aaa`**.

Nguy hiểm vì bro sẽ tra một mã và thấy dòng log của **hai request khác nhau trộn lẫn** — dẫn tới kết luận sai hoàn toàn về nguyên nhân sự cố. Tệ hơn cả không có correlation ID, vì nó tạo niềm tin sai.

Luôn `MDC.clear()` trong `finally`.
</details>

**2.** Vì sao sinh mã ở nginx tốt hơn để app tự sinh?

<details>
<summary>Đáp án</summary>

Vì nginx là **điểm đầu tiên** chạm request. Sinh ở đó thì:

- Dòng log của **chính nginx** cũng có mã — bro thấy được `rt` và `urt`, tức là chậm ở nginx hay ở app ([Bài 15 networking](../networking/15-http-khi-van-hanh.md)).
- Nếu request chết **trước khi** tới app (timeout, 502), bro vẫn có mã để tra.
- Client nhận được mã qua response header, báo lỗi kèm mã là bro tra được ngay.

App tự sinh thì mất toàn bộ phần trước app.
</details>

**3.** Vì sao JSON thay vì text tự do, dù text dễ đọc bằng mắt hơn?

<details>
<summary>Đáp án</summary>

Vì **truy vấn được theo trường**. Với JSON: `{job="myapp"} | json | level="ERROR" | user_id="4821"` — chính xác, nhanh.

Với text tự do, bro phải viết regex, và regex sẽ vỡ ngay khi ai đó đổi format một dòng log.

Lý do thứ hai quan trọng không kém: **stack trace nhiều dòng**. Text tự do khiến hệ thống gom log coi mỗi dòng là một entry riêng, mất ngữ cảnh. JSON gói cả stack trace vào một trường.

Còn đọc bằng mắt thì Grafana/Kibana tự render JSON ra dạng dễ đọc — bro không phải nhìn JSON thô.
</details>

**4.** Log của bro đang 500MB/ngày và chi phí lưu trữ tăng nhanh. Cắt ở đâu trước?

<details>
<summary>Đáp án</summary>

Theo thứ tự hiệu quả:

1. **Kiểm tra log level.** DEBUG ở production là thủ phạm số một. Về INFO.
2. **Bỏ log của health check.** Prometheus scrape 15s/lần, k8s probe còn dày hơn — mỗi cái một dòng log là hàng chục nghìn dòng vô nghĩa mỗi ngày. Loại trừ chúng ở nginx.
3. **Đặt retention.** Log 90 ngày hiếm khi cần. 14–30 ngày là đủ cho đa số; cần lâu hơn thì đẩy sang lưu trữ lạnh.
4. **Bỏ log dài dòng** kiểu in cả request/response body ở mức INFO.

Đừng cắt bằng cách bỏ correlation ID hay giảm chi tiết của log lỗi — đó là phần đáng giá nhất.
</details>

---

⬅️ [Bài 00](./00-dashboard-dau-tien.md) · [Mục lục](./README.md) · [Bài 02 — Bốn golden signals](./02-bon-golden-signals.md) ➡️
