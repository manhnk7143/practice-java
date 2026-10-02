# practice-java

Repo luyện tập nhiều tech stack (MySQL, PostgreSQL, Redis, Zookeeper, Resilience4j, Kafka, Prometheus/Grafana...) trong **một** Spring Boot app.
Mỗi công nghệ / kịch bản là một **lab** bật–tắt bằng Spring profile, nên chỉ cần chạy đúng những container mà bài đang luyện cần.

- Java 21, Spring Boot 4.0.1, Maven
- Docker Compose v2.20+ (dùng `profiles` và `depends_on.required`)

---

## 1. Kiến trúc

```
src/main/java/com/dev/practicejava/
├── PracticeJavaApplication.java     ← chỉ scan package core, @Import các lab
├── core/                            ← LUÔN bật: không phụ thuộc hạ tầng nào
│   ├── common/                        ResponseApi, MessageEnum, Constant...
│   ├── config/                        RestTemplate, Spring Security
│   └── CustomSpringApplicationRunListener.java
└── lab/                             ← mỗi package = 1 lab, chỉ bật khi profile cùng tên active
    ├── mysql/        MysqlLab        DataSource + JPA MySQL, entity/, repository/
    ├── postgres/     PostgresLab     DataSource + JPA Postgres, entity/, repository/
    ├── redis/        RedisLab        RedissonClient
    ├── zookeeper/    ZookeeperLab    Curator: distributed lock, leader election, discovery
    ├── resilience/   ResilienceLab   Resilience4j + PaymentClient
    ├── multithread/  MultithreadLab  @Async, thread pool
    └── scenario/                     kịch bản kết hợp nhiều công nghệ
        ├── idempotency/  IdempotencyLab   (cần mysql)
        └── voucherrace/  VoucherRaceLab   (cần postgres + redis)

src/main/resources/
├── application.yml                  ← cấu hình chung + profile group, KHÔNG có kết nối nào
├── application-node1.yml / -node2   ← tên instance + port (1001 / 1002)
└── application-<lab>.yml            ← địa chỉ, user, password của từng hạ tầng (prefix lab.<tên>.*)

docker-compose.yml                   ← mỗi service gắn profile trùng tên Spring profile
```

### Nguyên tắc

1. **Mỗi lab có đúng 1 class "công tắc"** `XxxLab`:
   ```java
   @Configuration
   @Profile("redis")
   @ComponentScan          // scan toàn bộ package của lab
   public class RedisLab { ... }
   ```
   App chính không scan `lab/`, chỉ `@Import` các class này. Profile tắt → **toàn bộ** bean, service, controller của lab biến mất cùng lúc.
2. **Kịch bản khai báo hạ tầng nó cần** bằng profile group trong `application.yml`:
   ```yaml
   spring:
     profiles:
       group:
         idempotency: mysql
         voucher-race: postgres, redis
   ```
3. **Docker Compose dùng cùng tên profile** → `docker compose --profile voucher-race up -d` chỉ chạy postgresql + redis.
4. **Không lab nào được bật mặc định.** Chỉ `node1` → app khởi động được mà không cần container nào.
5. Auto-config DataSource / Hibernate / JPA của Spring Boot bị `exclude` trong `application.yml`; mỗi lab DB tự tạo DataSource, EntityManagerFactory, TransactionManager riêng (`mysqlTransactionManager`, `postgresTransactionManager`).

---

## 2. Danh sách profile

| Profile | Bật trong app | Container (`docker compose --profile ...`) |
|---|---|---|
| `node1` / `node2` | tên instance, port 1001 / 1002 | — |
| `mysql` | `lab/mysql` | mysql |
| `postgres` | `lab/postgres` | postgresql |
| `redis` | `lab/redis` | redis |
| `zookeeper` | `lab/zookeeper` | zookeeper |
| `resilience` | `lab/resilience` | — |
| `multithread` | `lab/multithread` | — |
| `idempotency` | `lab/scenario/idempotency` + tự bật `mysql` | mysql |
| `voucher-race` | `lab/scenario/voucherrace` + tự bật `postgres`, `redis` | postgresql, redis |
| `kafka` | `lab/kafka`: ProducerFactory, KafkaTemplate, ConsumerFactory, topic `practice-topic` (3 partition) | kafka, kafka-ui |
| `practice-kafka` | `lab/scenario/practicekafka` (API produce/consume) + tự bật `kafka` | kafka, kafka-ui |
| `monitoring` | — | prometheus, grafana, các exporter |
| `all` | — | toàn bộ container |

### Port

| Service | Port trên máy | Ghi chú |
|---|---|---|
| App node1 / node2 | 1001 / 1002 | Prometheus scrape `host.docker.internal:1001` |
| MySQL | 13306 | root / admin |
| PostgreSQL | 15432 | postgres / admin |
| Redis | 16379 | password: admin |
| Zookeeper | 12181 | |
| Kafka | 9092 | từ container khác: `kafka:29092` |
| Kafka UI | 8088 | |
| Prometheus | 19090 | |
| Grafana | 13000 | admin / admin |

---

## 3. Cách chạy

### Bước 1 — Bật container cho bài cần luyện

```bash
docker compose --profile voucher-race up -d
docker compose --profile voucher-race --profile monitoring up -d   # nhiều profile
docker compose --profile all up -d                                 # tất cả
docker compose --profile voucher-race down                         # tắt: phải truyền lại đúng profile
```

### Bước 2 — Chạy app

App **bắt buộc** chạy với `-Duser.timezone=UTC` (xem [mục 4](#4-timezone-utc)).

**IntelliJ**

1. Run → Edit Configurations → `PracticeJavaApplication`
2. **Active profiles**: `node1,voucher-race` (luôn để `node1` / `node2` đầu tiên)
3. Modify options → **Add VM options** → `-Duser.timezone=UTC`
4. (Nên) tích **Store as project file** để lưu cấu hình vào `.run/` và commit được

Muốn thử leader election 2 node: tạo thêm config `node2,zookeeper` và chạy song song với `node1,zookeeper`.

**Maven**

```bash
mvn spring-boot:run \
  -Dspring-boot.run.profiles=node1,voucher-race \
  -Dspring-boot.run.jvmArguments="-Duser.timezone=UTC"

mvn test -DargLine="-Duser.timezone=UTC"
```

**Jar**

```bash
mvn -DskipTests package
java -Duser.timezone=UTC -Dspring.profiles.active=node1,voucher-race -jar target/practice-java-0.0.1-SNAPSHOT.jar
```

Trong Docker: `ENV JAVA_TOOL_OPTIONS="-Duser.timezone=UTC"`.

### Bước 3 — Gọi API

```
POST localhost:1001/test/ms-partten/voucher/pessimistic/{code}    voucher-race
POST localhost:1001/test/ms-partten/idempotent                    idempotency  (header Idempotent-Key)
GET  localhost:1001/test                                          zookeeper    (@IsLeader)
GET  localhost:1001/test/payment-client?type=ok                   resilience
POST localhost:1001/test/practice-thread/async                    multithread
POST localhost:1001/test/kafka/produce                            practice-kafka  body {"key":"a","value":"hello"}
GET  localhost:1001/test/kafka/consume?maxRecords=10&timeoutMs=10000   practice-kafka  (1 lần poll + commitSync)
GET  localhost:1001/actuator/health
```

Gọi API của lab chưa bật → **404** (controller không được tạo) — đúng thiết kế.

---

## 4. Timezone UTC

Toàn bộ hệ thống chạy UTC:

| Thành phần | Cấu hình |
|---|---|
| MySQL | `TZ: UTC`, `--default-time-zone=+00:00` |
| PostgreSQL | `TZ: UTC`, `-c timezone=UTC -c log_timezone=UTC` |
| Redis | `TZ: UTC` |
| App (JVM) | `-Duser.timezone=UTC` |

**Vì sao JVM bắt buộc phải UTC:** Windows múi giờ `SE Asia Standard Time` được Java map thành `Asia/Saigon`.
Driver PostgreSQL gửi timezone của JVM lên server làm `TimeZone` của session, nhưng image `postgres:17.10` (tzdata 2026b, Debian 13) không còn tên cũ `Asia/Saigon` → app không mở được connection:

```
FATAL: invalid value for parameter "TimeZone": "Asia/Saigon"
```

Ngoài ra, nếu JVM để +07 thì `LocalDateTime.now()` và session DB vẫn là giờ +07 dù server đã đặt UTC.

---

## 5. Thêm lab mới

Ví dụ thêm lab RabbitMQ:

1. Thêm dependency vào `pom.xml`; nếu Spring Boot có auto-config cho nó thì `exclude` trong `application.yml` (lab tự cấu hình bằng Java config, xem `KafkaLab` / `MysqlLab`).
2. Tạo package `lab/rabbitmq/` + class công tắc:
   ```java
   @Configuration
   @Profile("rabbitmq")
   @ComponentScan
   public class RabbitmqLab { }
   ```
3. Thêm `RabbitmqLab.class` vào `@Import` trong `PracticeJavaApplication`.
4. Cấu hình kết nối vào `application-rabbitmq.yml` (prefix `lab.rabbitmq.*`).
5. Service trong `docker-compose.yml` thêm `profiles: [rabbitmq, all]`.
6. Nếu là kịch bản dùng nhiều công nghệ (vd. outbox = postgres + kafka):
   - thêm `outbox: postgres, kafka` vào `spring.profiles.group`
   - thêm `outbox` vào `profiles` của các service tương ứng trong compose.

---

## 6. Lỗi thường gặp

| Triệu chứng | Nguyên nhân / cách xử lý |
|---|---|
| `invalid value for parameter "TimeZone": "Asia/Saigon"` | Thiếu `-Duser.timezone=UTC` (mục 4) |
| `Failed to initialize pool` / `Connection refused` | Bật Spring profile nhưng chưa `docker compose --profile ... up` |
| `Could not resolve placeholder 'lab.xxx...'` | Thiếu file `application-<lab>.yml` cho lab mới |
| API trả 404 | Lab chứa controller đó chưa được bật profile |
| App chạy port 1998 | Quên `node1` / `node2` trong danh sách profile |
| Prometheus không thấy app | App phải chạy port 1001 (`node1`) |
