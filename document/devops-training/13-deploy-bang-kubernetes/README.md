# Module 13 — Deploy bằng Kubernetes

> **Module trước**: [12 — Logging](../12-logging/) · **Module tiếp**: [14 — CI/CD nâng cao](../14-cicd-nang-cao/) · [📚 Mục lục](../README.md)
>
> ⏱ Module dài nhất — dành 2–3 tuần. Đừng vội.

---

## Mục tiêu

App chạy trên Kubernetes với đầy đủ probe, resource limit, Ingress. Và quan trọng hơn: bạn **ánh xạ được** mọi khái niệm K8s về thứ bạn đã tự tay làm ở 12 module trước.

---

## Yêu cầu

- [ ] Cluster chạy được (k3s hoặc kind trước, managed cluster sau nếu có điều kiện)
- [ ] Backend deploy bằng **Deployment**, 3 replica
- [ ] **Service** cho backend và frontend
- [ ] **Ingress** định tuyến: `/` → FE, `/api` → BE (đúng như nginx ở module 7)
- [ ] **ConfigMap** cho config, **Secret** cho credentials
- [ ] **livenessProbe và readinessProbe tách riêng**, dùng đúng endpoint khác nhau
- [ ] **Resource requests và limits** cho mọi container
- [ ] Rolling update không downtime — đo được
- [ ] Giết một pod → tự lên lại; scale lên/xuống được
- [ ] **Bonus**: HPA tự scale theo CPU

---

## Gợi ý

**Trước khi viết YAML đầu tiên**, làm bảng ánh xạ này — nó biến K8s từ "hệ thống mới phải học" thành "tên gọi mới cho thứ đã biết":

| Bạn đã làm ở module | Trong K8s là |
|---|---|
| systemd service (M4) | Deployment |
| nginx upstream (M7) | Service + Endpoints |
| nginx reverse proxy (M7) | Ingress |
| ufw (M2) | NetworkPolicy |
| biến môi trường (M4) | ConfigMap |
| Swarm secret (M11) | Secret |
| healthcheck (M11) | readinessProbe |
| "app còn sống không" (M11) | livenessProbe |
| rolling update (M11) | Deployment strategy |

**Về probe — sai lầm phổ biến nhất**: dùng **chung một endpoint** cho cả liveness và readiness. Hậu quả: DB chậm 30 giây → tất cả pod trượt liveness → K8s **giết sạch** → khởi động lại đồng loạt đè lên DB đang yếu → vòng lặp crash không thoát ra. Nếu là readiness thì chỉ ngừng nhận traffic rồi tự hồi phục.

**Về Spring Boot probes**: Actuator có sẵn hai endpoint riêng biệt cho đúng hai mục đích này (từ 2.3). Tìm và dùng đúng chúng, đừng tự viết.

**Về `initialDelaySeconds`**: JVM khởi động lâu hơn Node.js nhiều. Đặt quá ngắn thì pod bị giết ngay khi đang khởi động, lặp vô hạn. Cân nhắc dùng `startupProbe` thay vì tăng `initialDelaySeconds`.

**Lệnh đầu tiên khi Service không hoạt động**: có một lệnh cho bạn biết ngay Service đã tìm thấy pod nào chưa. Nếu nó trả về rỗng thì app hoàn toàn khoẻ — vấn đề ở label selector hoặc readinessProbe. Tìm lệnh đó, nó tiết kiệm cho bạn hàng giờ đọc log vô ích.

---

## Bẫy riêng của Java trên K8s

- **Resource limit và JVM heap phải khớp nhau.** Đặt limit 512Mi mà JVM tự chọn heap 512Mi là container bị OOMKilled — JVM còn cần metaspace, thread stack, native memory ngoài heap. Dùng cờ theo **phần trăm** thay vì con số cứng.
- **`terminationGracePeriodSeconds` phải đủ** cho graceful shutdown của Spring hoàn tất. Mặc định 30 giây thường đủ, nhưng phải kiểm tra.
- **MTU của overlay network là 1450, không phải 1500.** Nếu node cấu hình sai, bạn gặp lỗi "request nhỏ chạy, request lớn treo" **giữa các pod** — và đi tìm nguyên nhân trong code thì không bao giờ ra.
- Startup chậm × 3 replica × rolling update = thời gian deploy dài. Đây là cái giá của Java, chấp nhận và tính vào.

---

## Đọc trước nếu cần

- [Bài 16 — Container và Kubernetes](../../operation-system/phase-0/networking-tu-zero/16-container-va-kubernetes.md) — bản đồ khái niệm, `kubectl get endpoints`, DNS trong cluster, bảng ánh xạ đầy đủ
- [Bài 12 — Load balancer](../../operation-system/phase-0/networking-tu-zero/12-chia-tai-load-balancer.md) — mục 7: liveness vs readiness, giải thích kỹ vì sao tách hai cái là sống còn
- [Bài 14 — TCP khi scale](../../operation-system/phase-0/networking-tu-zero/14-tcp-khi-scale.md) — mục 4: MTU 1450 của overlay

---

## Tài liệu tự đọc

- [Kubernetes — Concepts](https://kubernetes.io/docs/concepts/) — đọc phần Workloads và Services
- [k3s](https://docs.k3s.io/) — cluster nhẹ, chạy được trên VPS nhỏ
- [Spring Boot — Kubernetes probes](https://docs.spring.io/spring-boot/reference/actuator/endpoints.html#actuator.endpoints.kubernetes-probes)
- [Configure Liveness, Readiness and Startup Probes](https://kubernetes.io/docs/tasks/configure-pod-container/configure-liveness-readiness-startup-probes/)
- [Managing Resources for Containers](https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/)

---

## Tự đánh giá

- [ ] `kubectl get pods` — tất cả `Running` và `READY 1/1`
- [ ] `kubectl get endpoints <service>` — có địa chỉ pod, **không phải** `<none>`
- [ ] `kubectl delete pod <tên>` → pod mới tự lên trong vài giây
- [ ] Vòng lặp curl trong lúc `kubectl rollout restart` → **0 request lỗi**
- [ ] `kubectl describe pod` — **không** thấy `OOMKilled` trong lịch sử
- [ ] Bạn giải thích được vì sao liveness và readiness phải dùng **hai endpoint khác nhau**
- [ ] Bạn viết được bảng ánh xạ 9 dòng ở trên **mà không nhìn tài liệu**

---

## Nhật ký

`NHAT-KY.md` — module này sinh nhiều sự cố nhất cả lộ trình. Ghi thật kỹ.
