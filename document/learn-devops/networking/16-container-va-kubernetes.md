# Bài 16 — Container và Kubernetes

> **Bộ tài liệu**: [Networking document](./README.md) · **Thời lượng**: ~60 phút
> **Bài trước**: [Bài 15 — HTTP khi vận hành](./15-http-khi-van-hanh.md) · **Bài tiếp**: [Bài 17 — Ráp lại: 15 bước](./17-rap-lai-15-buoc.md)
>
> **Lab**: 💻 chạy trên máy bạn nếu có Docker. Không có cũng đọc hiểu được.

---

## Câu hỏi mở đầu

App của bạn chạy trong container. Nó cần gọi database chạy trên chính máy host. Bạn cấu hình `localhost:5432` — vì database rõ ràng đang ở đó.

**Connection refused. Database đang chạy, port đang mở. Vì sao?**

Câu hỏi thứ hai: trong Kubernetes, một Service có ClusterIP đàng hoàng, DNS resolve ra đúng địa chỉ, nhưng gọi vào thì không ai trả lời.

**Service tồn tại, DNS đúng, mà không có gì phía sau. Lệnh nào cho bạn biết ngay?**

---

## Chỗ này nằm đâu trong hệ thống bưu chính

> **Bài này không có kiến thức mạng mới.** Nó chỉ **đổi tên và tự động hoá** những thứ bạn đã học ở 15 bài trước:
>
> bridge network vẫn là subnet · Service vẫn là load balancer · Ingress vẫn là nginx · NetworkPolicy vẫn là firewall · readinessProbe vẫn là health check.
>
> Đọc xong bài này Kubernetes sẽ bớt huyền bí đi rất nhiều.

---

## Học xong bài này bạn sẽ

- Hiểu vì sao `localhost` trong container không phải là host
- Ánh xạ được mọi khái niệm đã học sang Service / Ingress / NetworkPolicy / probe
- Biết **lệnh đầu tiên** phải gõ khi Service trong K8s không hoạt động

---

## 1. Docker networking — ba điều phải biết

```
1. Mỗi container có network namespace RIÊNG
   → "localhost" TRONG container là chính container đó, KHÔNG phải host
   → Đây là nguyên nhân số một của "connection refused" khi mới dùng Docker

2. Mặc định container nằm trên bridge network (thường là 172.17.0.0/16)
   → Container cùng bridge do bạn tạo gọi nhau ĐƯỢC bằng TÊN container
   → Bridge mặc định của Docker thì KHÔNG có DNS theo tên

3. Publish port là DNAT
   docker run -p 8080:80
                 ↑    ↑
            host:8080 → container:80
   Không publish thì từ ngoài host không vào được, dù app trong container vẫn chạy
```

**💡 Điều 1 là câu trả lời cho câu hỏi mở đầu thứ nhất.** Container có **network namespace riêng** — nó có `lo` riêng, có `127.0.0.1` riêng. Khi app trong container gọi `localhost:5432`, nó đang gọi vào chính container đó, nơi không có database nào cả.

```bash
# App trong container muốn gọi service chạy trên HOST:
# ✗ localhost:5432        → tìm trong chính container, không thấy
# ✓ host.docker.internal:5432   (Docker Desktop Mac/Windows)
# ✓ IP của docker0 bridge, thường 172.17.0.1  (Linux)

# Lệnh debug
docker network ls
docker network inspect bridge
docker exec -it <container> ss -tlnp     # app trong container bind ở đâu?
docker port <container>                  # port nào đang được publish?
```

> Nhắc lại [Bài 05](./05-so-phong-port-va-bind.md): app trong container mà bind `127.0.0.1` thì **publish port cũng vô ích** — traffic từ ngoài vào không tới được. Trong container gần như luôn phải bind `0.0.0.0`.

**Ba nghĩa của `localhost`** — bảng đáng thuộc:

| Bạn gõ `localhost` ở đâu | Nó trỏ tới |
|---|---|
| Terminal máy bạn | Máy bạn |
| Bên trong container A | **Container A** |
| Bên trong Pod Kubernetes | **Pod đó** (tất cả container trong pod dùng chung) |

---

## 2. Kubernetes networking — bản đồ khái niệm

```
Mỗi Pod có IP riêng, các Pod gọi thẳng nhau được không cần NAT.
NHƯNG Pod IP THAY ĐỔI mỗi lần pod được tạo lại → đừng bao giờ hard-code.

Service = tên ổn định + load balancer đứng trước một nhóm pod
  ClusterIP     → chỉ gọi được từ trong cluster (mặc định)
  NodePort      → mở một port trên MỌI node (30000-32767)
  LoadBalancer  → xin LB thật từ cloud (ALB/NLB) — mỗi service một LB, tốn tiền
  Ingress       → MỘT LB dùng chung, định tuyến theo hostname/path
                  → chính là nginx ở Bài 12, được quản lý bằng khai báo YAML
```

**DNS trong cluster** — CoreDNS, tuân theo quy tắc đặt tên cố định:

```
<service>.<namespace>.svc.cluster.local

Trong cùng namespace:     http://payment-api:8080
Khác namespace:           http://payment-api.billing:8080
Tên đầy đủ:               http://payment-api.billing.svc.cluster.local:8080
```

```bash
# Debug DNS trong cluster
kubectl run tmp --rm -it --image=nicolaka/netshoot -- bash
# Trong shell đó:
nslookup payment-api.billing
curl -v http://payment-api.billing:8080/health

# Xem Service đã tìm thấy pod nào chưa — LỆNH QUAN TRỌNG NHẤT
kubectl get endpoints payment-api
# ENDPOINTS <none>  → Service không khớp pod nào!
#                     99% là do label selector sai, hoặc pod chưa READY
```

> **💡 Đây là câu trả lời cho câu hỏi mở đầu thứ hai.** `kubectl get endpoints` trả về `<none>` là triệu chứng cần thuộc lòng. Service trong Kubernetes gom pod bằng **label selector**; selector sai một ký tự thì Service vẫn tồn tại, vẫn có ClusterIP, vẫn resolve DNS được — nhưng **không có backend nào phía sau**. Triệu chứng bên ngoài giống hệt "app chết".
>
> Nhớ lại [Bài 12](./12-chia-tai-load-balancer.md): `Endpoints` chính là danh sách `upstream` của nginx, chỉ khác là nó được cập nhật tự động. Rỗng nghĩa là `upstream {}` không có server nào.

---

## 3. Bảng ánh xạ — thứ đã học ↔ thứ tương ứng trong K8s

```
Server truyền thống              Kubernetes                        Học ở bài
──────────────────────────────────────────────────────────────────────────
IP tĩnh của server           →   Service ClusterIP                 01
/etc/hosts, DNS record       →   CoreDNS + tên Service             04
nginx upstream               →   Service + Endpoints               12
nginx reverse proxy          →   Ingress Controller                12
ufw / Security Group         →   NetworkPolicy                     09
bảng conntrack               →   vẫn là conntrack, trên mỗi node   09
health check của LB          →   readinessProbe                    12
"app còn sống không"         →   livenessProbe                     12
rolling deploy thủ công      →   Deployment (rolling update sẵn có) 12
MTU 1500                     →   MTU 1450 (overlay bọc thêm)       14
SSH vào server xem log       →   kubectl logs / kubectl exec       10
```

> **Điểm mấu chốt cần nhớ khi chuyển sang DevOps**: **các khái niệm mạng không đổi, chỉ có cách khai báo là đổi** — từ gõ lệnh trên từng máy sang mô tả trạng thái mong muốn bằng YAML. Ai nắm chắc [Bài 01](./01-dia-chi-ip-va-cidr.md)–[Bài 15](./15-http-khi-van-hanh.md) sẽ thấy Kubernetes chỉ là lớp tự động hoá; ai bỏ qua sẽ mãi debug bằng cách đoán.

---

## 🔬 LAB — Chứng minh `localhost` trong container không phải host

💻 *Cần Docker. Không có Docker thì đọc output mẫu cũng đủ hiểu.*

### Bước 1 — Chạy một service trên host

```bash
python3 -m http.server 9999 --bind 0.0.0.0 &
sleep 1
curl -s -o /dev/null -w "Từ host: %{http_code}\n" http://localhost:9999/
# → 200
```

### Bước 2 — Gọi `localhost` từ trong container

```bash
docker run --rm alpine sh -c "apk add -q curl && curl -s -m 3 -o /dev/null \
  -w 'Trong container, localhost: %{http_code}\n' http://localhost:9999/ \
  || echo 'Trong container, localhost: THẤT BẠI'"
```

**💡 Thất bại.** Container có `127.0.0.1` **của riêng nó**, và ở đó không có gì lắng nghe cổng 9999.

### Bước 3 — Gọi đúng cách

```bash
# Trên Linux: dùng IP của docker0 bridge
DOCKER_GW=$(ip -4 addr show docker0 | awk '/inet /{print $2}' | cut -d/ -f1)
echo "docker0 gateway: $DOCKER_GW"

docker run --rm alpine sh -c "apk add -q curl && curl -s -m 3 -o /dev/null \
  -w 'Qua docker0: %{http_code}\n' http://$DOCKER_GW:9999/"
# → 200

# Trên Docker Desktop (Mac/Windows) thì dùng:
# http://host.docker.internal:9999/
```

**💡 Nhận ra điều gì chưa?** `docker0` chính là **default gateway** của container — đúng khái niệm ở [Bài 03](./03-ra-khoi-nha-routing-nat.md). Container coi host như một máy hàng xóm, phải gọi bằng địa chỉ mạng chứ không phải loopback.

### Bước 4 — Nhìn vào network namespace riêng

```bash
docker run --rm alpine sh -c "ip addr; echo '--- route ---'; ip route"
```

**💡 Container có interface riêng, IP riêng (`172.17.x.x`), route riêng.** Nó là một máy độc lập về mặt mạng — mọi thứ bạn học từ Bài 01 đến 05 đều áp dụng nguyên vẹn ở đây.

**Dọn dẹp**: `kill $(lsof -ti :9999)`

---

## Sai lầm kinh điển

> **1. Dùng `localhost` trong config của container để gọi service khác.**
> Trong Docker Compose và Kubernetes, phải dùng **tên service**:
> ```
> ✗ DB_URL=jdbc:postgresql://localhost:5432/db
> ✓ DB_URL=jdbc:postgresql://db:5432/db
> ```

> **2. Hard-code Pod IP.**
> Pod IP đổi mỗi lần pod được tạo lại — mà pod bị tạo lại liên tục (deploy, scale, node chết). Luôn dùng tên Service, thứ ổn định suốt vòng đời.

> **3. Thấy Service không hoạt động là đi xem log app.**
> Lệnh **đầu tiên** phải là `kubectl get endpoints <service>`. Nếu nó rỗng thì app hoàn toàn khoẻ mạnh — vấn đề nằm ở label selector hoặc readinessProbe, và bạn vừa tiết kiệm được nửa giờ đọc log vô ích.

---

## Tự kiểm tra

> Tự trả lời **trước** khi mở đáp án. Cuối mỗi đáp án có ghi mục để bạn quay lại đọc nếu chưa chắc.

**1.** App trong container gọi `localhost:5432` để tới database trên host. Vì sao thất bại?

<details>
<summary>Đáp án</summary>

Vì container có **network namespace riêng** — nó có interface `lo` riêng và `127.0.0.1` riêng, hoàn toàn tách biệt với host.

Khi app gọi `localhost:5432`, nó đang gọi vào **chính container đó**, nơi không có database nào cả → `Connection refused`.

Cách đúng:
- Docker Desktop (Mac/Windows): `host.docker.internal:5432`
- Linux: IP của `docker0` bridge, thường `172.17.0.1`
- Trong Compose/K8s: dùng **tên service**, không dùng localhost *(Mục 1)*
</details>

**2.** Chữ `localhost` có **ba** nghĩa khác nhau tuỳ chỗ bạn gõ nó. Kể ra.

<details>
<summary>Đáp án</summary>

| Bạn gõ `localhost` ở đâu | Nó trỏ tới |
|---|---|
| Terminal máy bạn | **Máy bạn** |
| Bên trong container A | **Container A** |
| Bên trong Pod Kubernetes | **Pod đó** — tất cả container trong pod dùng chung |

Nghĩa thứ ba có một hệ quả hữu ích: các container **trong cùng một pod** gọi nhau **được** bằng `localhost`, vì chúng chia sẻ network namespace. Đó là cách sidecar pattern hoạt động. *(Mục 1)*
</details>

**3.** Docker bridge mặc định và bridge do bạn tạo khác nhau ở điểm nào?

<details>
<summary>Đáp án</summary>

**Container cùng bridge do bạn tạo gọi nhau ĐƯỢC bằng TÊN container.** Bridge **mặc định** của Docker thì **KHÔNG có DNS theo tên**.

Đó là lý do trong Docker Compose (tự tạo network riêng) bạn gọi được `http://db:5432`, còn khi `docker run` thủ công trên bridge mặc định thì phải dùng IP.

Bridge mặc định thường là `172.17.0.0/16` — nhớ tránh dải này khi quy hoạch VPC ([Bài 13](./13-mang-tren-cloud.md)). *(Mục 1)*
</details>

**4.** `docker run -p 8080:80` thực chất là cơ chế gì? Không publish thì sao?

<details>
<summary>Đáp án</summary>

Đó là **DNAT** — Destination NAT.

```
docker run -p 8080:80
              ↑    ↑
         host:8080 → container:80
```

Docker thêm rule iptables để chuyển hướng gói tới `host:8080` sang `container:80`.

**Không publish** thì từ ngoài host **không vào được**, dù app trong container vẫn chạy hoàn toàn bình thường. Container vẫn gọi ra ngoài được (qua NAT), chỉ là chiều vào không có đường — đúng đặc tính NAT không đối xứng ở [Bài 03](./03-ra-khoi-nha-routing-nat.md). *(Mục 1)*
</details>

**5.** Vì sao app trong container **gần như luôn** phải bind `0.0.0.0`?

<details>
<summary>Đáp án</summary>

Vì bind `127.0.0.1` trong container nghĩa là **chỉ loopback của container đó** nghe được — và publish port cũng **vô ích**.

Traffic từ ngoài vào đi qua interface mạng của container (`eth0` bên trong, `172.17.x.x`), không đi qua loopback. App không nghe ở đó thì không nhận được gì.

Triệu chứng: `docker ps` thấy port đã publish, nhưng `curl localhost:8080` từ host vẫn refused.

Kiểm tra: `docker exec -it <container> ss -tlnp` — xem app bind ở đâu. Đây chính là [Bài 05](./05-so-phong-port-va-bind.md) áp dụng vào container. *(Mục 1)*
</details>

**6.** Kể bốn lệnh debug network của Docker và mỗi lệnh trả lời câu hỏi gì.

<details>
<summary>Đáp án</summary>

```bash
docker network ls                        # có những network nào
docker network inspect bridge            # dải IP, container nào trong đó
docker exec -it <container> ss -tlnp     # app TRONG container bind ở đâu
docker port <container>                  # port nào đang được publish
```

Lệnh thứ ba quan trọng nhất — nó phân biệt được *"app không chạy"* với *"app chạy nhưng bind sai"*, hai nguyên nhân rất hay bị nhầm. *(Mục 1)*
</details>

**7.** Pod IP có ổn định không? Hệ quả với cách bạn viết config là gì?

<details>
<summary>Đáp án</summary>

**Không.** Pod IP **thay đổi mỗi lần pod được tạo lại** — mà pod bị tạo lại liên tục: deploy, scale, node chết, OOM.

**Hệ quả**: đừng bao giờ **hard-code Pod IP**. Luôn dùng **tên Service** — thứ ổn định suốt vòng đời.

Service = **tên ổn định + load balancer** đứng trước một nhóm pod. Đó chính là lý do nó tồn tại. *(Mục 2)*
</details>

**8.** Phân biệt bốn cách expose service trong K8s: ClusterIP · NodePort · LoadBalancer · Ingress. Cái nào tốn tiền nhất?

<details>
<summary>Đáp án</summary>

```
ClusterIP     → chỉ gọi được từ TRONG cluster (mặc định)
NodePort      → mở một port trên MỌI node (30000-32767)
LoadBalancer  → xin LB thật từ cloud (ALB/NLB)
                → MỖI SERVICE MỘT LB → TỐN TIỀN NHẤT
Ingress       → MỘT LB dùng chung, định tuyến theo hostname/path
                → chính là nginx ở Bài 12, quản lý bằng YAML
```

**`LoadBalancer` tốn tiền nhất** — 10 service là 10 load balancer trên cloud.

Đó là lý do **Ingress** ra đời: một LB dùng chung, định tuyến theo path và hostname — đúng như L7 LB ở [Bài 12](./12-chia-tai-load-balancer.md). *(Mục 2)*
</details>

**9.** Viết quy tắc đặt tên DNS trong cluster. Ba cách gọi một service ở namespace khác?

<details>
<summary>Đáp án</summary>

```
<service>.<namespace>.svc.cluster.local

Trong cùng namespace:  http://payment-api:8080
Khác namespace:        http://payment-api.billing:8080
Tên đầy đủ:            http://payment-api.billing.svc.cluster.local:8080
```

CoreDNS xử lý những tên này. Ba cách viết đều dẫn tới cùng một nơi — cách ngắn hoạt động được nhờ `search` domain trong `/etc/resolv.conf` của pod, do kubelet ghi vào. *(Mục 2)*
</details>

**10.** Service có ClusterIP, DNS resolve đúng, nhưng không ai trả lời. Gõ lệnh gì **đầu tiên**?

<details>
<summary>Đáp án</summary>

```bash
kubectl get endpoints <service-name>
```

Nếu ra `<none>` thì Service **không khớp pod nào** — 99% là **label selector sai** hoặc **pod chưa READY** (readinessProbe đang fail).

**Điểm đánh lừa**: Service vẫn tồn tại, vẫn có ClusterIP, DNS vẫn resolve bình thường. Mọi thứ *trông như* đang chạy. Nhưng phía sau nó rỗng — giống hệt một `upstream {}` không có server nào trong nginx.

Triệu chứng bên ngoài giống hệt "app chết", nên rất nhiều người đi đọc log app trước — và log app thì hoàn toàn sạch. *(Mục 2)*
</details>

**11.** Bạn cần debug DNS bên trong cluster nhưng pod không có `dig`. Làm thế nào?

<details>
<summary>Đáp án</summary>

Bật một pod tạm có sẵn đủ công cụ:

```bash
kubectl run tmp --rm -it --image=nicolaka/netshoot -- bash
# Trong shell đó:
nslookup payment-api.billing
curl -v http://payment-api.billing:8080/health
```

`--rm` để pod tự xoá khi thoát. Image `netshoot` có sẵn `dig`, `curl`, `tcpdump`, `ss`, `mtr` — gần như toàn bộ bộ công cụ ở [Bài 18](./18-quy-trinh-debug-va-cong-cu.md).

Đây là cách chuẩn để debug mạng trong cluster mà không phải cài gì vào image production. *(Mục 2)*
</details>

**12.** Ánh xạ 6 khái niệm sau sang Kubernetes: nginx upstream · nginx reverse proxy · ufw · health check của LB · "app còn sống không" · rolling deploy thủ công.

<details>
<summary>Đáp án</summary>

```
nginx upstream          →  Service + Endpoints
nginx reverse proxy     →  Ingress Controller
ufw / Security Group    →  NetworkPolicy
health check của LB     →  readinessProbe
"app còn sống không"    →  livenessProbe
rolling deploy thủ công →  Deployment (rolling update sẵn có)
```

Điểm mấu chốt: **các khái niệm mạng không đổi, chỉ có cách khai báo là đổi** — từ gõ lệnh trên từng máy sang mô tả trạng thái mong muốn bằng YAML.

Ai nắm chắc Bài 01–15 sẽ thấy Kubernetes chỉ là **lớp tự động hoá**; ai bỏ qua sẽ mãi debug bằng cách đoán. *(Mục 3)*
</details>

**13.** Vì sao MTU trong cluster Kubernetes thường là 1450 chứ không phải 1500?

<details>
<summary>Đáp án</summary>

Vì hầu hết CNI plugin dùng **overlay network** (VXLAN chẳng hạn), tức là **bọc thêm một lớp phong bì nữa** quanh gói tin của bạn.

Lớp bọc đó tốn khoảng 50 byte, nên phần dữ liệu thật chỉ còn `1500 − 50 = 1450`.

Đây chính là bài học đóng gói ở [Bài 00](./00-cau-hoi-mo-dau-va-ban-do.md) áp dụng vào thực tế. Và nếu MTU của node bị cấu hình sai, bạn gặp đúng triệu chứng PMTUD blackhole ở [Bài 14](./14-tcp-khi-scale.md) — nhưng **giữa các pod với nhau**, và đi tìm nguyên nhân trong code ứng dụng thì không bao giờ ra. *(Mục 3)*
</details>

**14.** Trong Docker Compose, vì sao `DB_URL=jdbc:postgresql://localhost:5432/db` sai và `//db:5432` đúng?

<details>
<summary>Đáp án</summary>

Vì `localhost` bên trong container app trỏ về **chính container app**, nơi không có database.

`db` là **tên service** trong Compose file. Compose tự tạo một network riêng có DNS, nên tên đó phân giải ra IP của container database.

Cùng nguyên tắc áp dụng cho Kubernetes — chỉ khác là tên service ở đó tuân theo quy tắc `<service>.<namespace>.svc.cluster.local`.

Nguyên tắc chung: **trong container, không bao giờ dùng `localhost` để gọi một tiến trình khác** (trừ khi cùng pod). *(Mục 1)*
</details>

## Checklist bài 16

- [ ] Giải thích được vì sao `localhost` trong container không phải host
- [ ] Biết ba nghĩa khác nhau của `localhost` tuỳ chỗ bạn gõ nó
- [ ] Biết vì sao app trong container gần như luôn phải bind `0.0.0.0`
- [ ] Hiểu publish port (`-p 8080:80`) thực chất là DNAT
- [ ] Ánh xạ được các khái niệm đã học sang Service / Ingress / NetworkPolicy / probe
- [ ] Biết quy tắc đặt tên DNS trong cluster: `<service>.<namespace>.svc.cluster.local`
- [ ] Dùng `kubectl get endpoints` để phát hiện Service không khớp pod nào
- [ ] Biết vì sao MTU trong cluster thường là 1450
- [ ] **Lab**: tự chứng minh container có network namespace riêng

---

⬅️ [Bài 15 — HTTP khi vận hành](./15-http-khi-van-hanh.md) · [📚 Mục lục](./README.md) · [Bài 17 — Ráp lại: 15 bước](./17-rap-lai-15-buoc.md) ➡️
