# Bài 13 — Container và Kubernetes — bước chuyển sang DevOps

> **Bộ tài liệu**: Phase 0 → [Networking](./README.md) · **Thời lượng**: ~60 phút
> **Bài trước**: [Bài 12](./12-load-balancer.md) · **Bài tiếp**: [Bài 14](./14-quy-trinh-debug-va-cong-cu.md)

Bài này **không có kiến thức mạng mới**. Nó chỉ đổi tên và tự động hoá những thứ bạn đã học ở 13 bài trước. Đọc xong sẽ thấy Kubernetes bớt huyền bí đi rất nhiều.

## Học xong bài này bạn sẽ

- Hiểu vì sao `localhost` trong container không phải là host
- Ánh xạ mọi khái niệm đã học sang Service / Ingress / NetworkPolicy / probe
- Biết lệnh đầu tiên phải gõ khi Service trong K8s không hoạt động

---

**Vấn đề bạn sẽ gặp**: Mọi thứ ở trên bạn đã nắm trên server thật. Nhưng khi lên container và Kubernetes, cùng những lệnh đó lại cho kết quả khác, và bạn không biết mình đang đứng ở đâu trong mạng nữa.

> **Hình dung**: Phần này không có kiến thức mới về mạng. Nó chỉ **đổi tên và tự động hoá** những thứ bạn đã học: bridge network vẫn là subnet, Service vẫn là load balancer, Ingress vẫn là nginx, NetworkPolicy vẫn là firewall.

## Docker networking — ba điều phải biết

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

> Nhắc lại [Bài 01](./01-ip-cidr-va-dinh-tuyen.md): app trong container mà bind `127.0.0.1` thì **publish port cũng vô ích** — traffic từ ngoài vào không tới được. Trong container gần như luôn phải bind `0.0.0.0`.

## Kubernetes networking — bản đồ khái niệm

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

> `kubectl get endpoints` trả về `<none>` là triệu chứng cần thuộc lòng. Service trong Kubernetes gom pod bằng **label selector**; selector sai một ký tự thì Service vẫn tồn tại, vẫn có ClusterIP, vẫn resolve DNS được — nhưng không có backend nào phía sau. Triệu chứng bên ngoài giống hệt "app chết".

## Bảng ánh xạ — thứ đã học ↔ thứ tương ứng trong K8s

```
Server truyền thống              Kubernetes
─────────────────────────────────────────────────────────────
IP tĩnh của server           →   Service ClusterIP (Pod IP thì đổi liên tục)
/etc/hosts, DNS record       →   CoreDNS + tên Service
nginx upstream               →   Service + Endpoints
nginx reverse proxy          →   Ingress Controller
ufw / Security Group         →   NetworkPolicy
health check của LB          →   readinessProbe
"app còn sống không"         →   livenessProbe
rolling deploy thủ công      →   Deployment (rolling update sẵn có)
SSH vào server xem log       →   kubectl logs / kubectl exec
```

> Điểm mấu chốt cần nhớ khi chuyển sang DevOps: **các khái niệm mạng không đổi, chỉ có cách khai báo là đổi** — từ gõ lệnh trên từng máy sang mô tả trạng thái mong muốn bằng YAML. Ai nắm chắc [Bài 01](./01-ip-cidr-va-dinh-tuyen.md)–[Bài 12](./12-load-balancer.md) sẽ thấy Kubernetes chỉ là lớp tự động hoá; ai bỏ qua sẽ mãi debug bằng cách đoán.

---

## Checklist bài 13

- [ ] Giải thích được vì sao `localhost` trong container không phải host
- [ ] Biết vì sao app trong container gần như luôn phải bind `0.0.0.0`
- [ ] Ánh xạ được các khái niệm đã học sang Service / Ingress / NetworkPolicy / probe
- [ ] Dùng `kubectl get endpoints` để phát hiện Service không khớp pod nào

---

⬅️ [Bài 12 — Load Balancer — phân tải và health check](./12-load-balancer.md) · [📚 Mục lục](./README.md) · [Bài 14 — Quy trình debug và bộ công cụ](./14-quy-trinh-debug-va-cong-cu.md) ➡️
