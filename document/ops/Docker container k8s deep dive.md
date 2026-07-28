# Docker, Container & Kubernetes — Tài liệu học chuyên sâu

> Tài liệu này đi từ nền móng Linux → Docker → những giới hạn của Docker khi chạy production → Kubernetes ra đời để giải quyết như thế nào. Mục tiêu là hiểu **tại sao** chứ không chỉ **cách dùng**.

---

## Mục lục

1. [Container: Vấn đề gốc và ý tưởng](#1-container-vấn-đề-gốc-và-ý-tưởng)
2. [Linux primitives — Nền móng thật sự của container](#2-linux-primitives--nền-móng-thật-sự-của-container)
3. [Kiến trúc Docker](#3-kiến-trúc-docker)
4. [Docker Image, Layer & Dockerfile chuyên sâu](#4-docker-image-layer--dockerfile-chuyên-sâu)
5. [Docker Networking](#5-docker-networking)
6. [Docker Storage & Volume](#6-docker-storage--volume)
7. [Docker Compose — Multi-container trên một host](#7-docker-compose--multi-container-trên-một-host)
8. [Bảo mật container](#8-bảo-mật-container)
9. [Best practices & anti-patterns](#9-best-practices--anti-patterns)
10. [Những vấn đề còn tồn đọng khi chỉ có Docker](#10-những-vấn-đề-còn-tồn-đọng-khi-chỉ-có-docker)
11. [Kubernetes giải quyết như thế nào](#11-kubernetes-giải-quyết-như-thế-nào)
12. [Ánh xạ Docker ↔ Kubernetes](#12-ánh-xạ-docker--kubernetes)

---

## 1. Container: Vấn đề gốc và ý tưởng

### 1.1. Nỗi đau trước container

Quay lại thời chỉ có server vật lý hoặc VM (đúng module 1 của curriculum bạn đang học):

- **"Chạy được trên máy tao mà"**: dev dùng JDK 17, prod chạy JDK 11; dev dùng Ubuntu 22.04, prod chạy CentOS 7 → binary/lib khác, hành vi khác.
- **Dependency hell**: hai app trên cùng server cần hai version khác nhau của cùng một thư viện (glibc, openssl, python…). Cài cái này hỏng cái kia.
- **Provisioning chậm**: cài đặt env cho một service mới cần checklist dài — cài JDK, cấu hình user, mở port, set ENV, deploy jar… Nếu server chết, làm lại từ đầu.
- **Isolation yếu**: một app rò rỉ file descriptor, ăn hết RAM, hoặc fork bomb → cả server sập theo. Chia VM ra thì đỡ, nhưng mỗi VM tốn cả GB RAM chỉ để chạy kernel + OS riêng.

VM giải quyết được isolation nhưng **quá nặng**: mỗi VM có cả một kernel riêng, boot mất phút, image nhiều GB.

### 1.2. Ý tưởng container

Câu hỏi: **Có cách nào isolate như VM nhưng không cần kernel riêng không?**

Trả lời: có, nếu tất cả các process cùng share **một** kernel Linux nhưng bị "đánh lừa" rằng chúng đang chạy trong một hệ thống riêng biệt — riêng process tree, riêng network stack, riêng filesystem view, riêng hostname… Đây chính là container.

| Đặc điểm | VM | Container |
|---|---|---|
| Kernel | Riêng cho mỗi VM | Share kernel host |
| Kích thước | GB | MB |
| Thời gian khởi động | Phút | Giây / milliseconds |
| Overhead | Cao (hypervisor + guest OS) | Rất thấp |
| Mức isolation | Rất mạnh (phần cứng ảo) | Yếu hơn VM (share kernel) |
| Chạy khác OS | Có (Linux trên host Windows…) | Không thực sự (Linux container cần Linux kernel) |

Điểm mấu chốt: container **không phải công nghệ mới hoàn toàn**. Nó là sự kết hợp khéo léo các tính năng có sẵn trong Linux kernel từ nhiều năm trước. Docker chỉ là công cụ đóng gói lại cho dễ dùng.

---

## 2. Linux primitives — Nền móng thật sự của container

Đây là phần thường bị bỏ qua nhưng **cực kỳ quan trọng**. Hiểu được đây, bạn hiểu tại sao container không phải "phép màu".

### 2.1. Namespaces — Ảo hoá tài nguyên kernel

Namespace là cơ chế của Linux cho phép **cô lập** các loại tài nguyên cụ thể. Mỗi container về bản chất là một tập hợp các namespaces.

| Namespace | Cô lập cái gì |
|---|---|
| `pid` | Process ID — trong container, `PID 1` là process chính, không thấy process host |
| `net` | Network stack — interface, routing table, iptables, port riêng |
| `mnt` | Mount points — filesystem view riêng |
| `uts` | Hostname & domain name |
| `ipc` | Inter-process communication (shared memory, semaphores) |
| `user` | User & group ID — root trong container có thể là user thường ở host |
| `cgroup` | View của cgroup hierarchy |
| `time` (mới) | System clock |

Thử ngay: `unshare --pid --fork --mount-proc bash` rồi chạy `ps aux` — bạn sẽ thấy chỉ có process của bash bên trong, không thấy process host. Đó là namespace `pid` hoạt động.

### 2.2. Cgroups — Giới hạn tài nguyên

Namespace lo **cô lập** (không thấy nhau), còn **cgroups (control groups)** lo **giới hạn** (không ăn quá phần):

- Giới hạn CPU (share, quota, period)
- Giới hạn RAM (memory limit, swap limit)
- Giới hạn I/O disk (block io weight)
- Giới hạn số PID (chống fork bomb)
- Giới hạn băng thông network (kết hợp với `tc`)

Không có cgroups → một container ăn hết RAM → OOM killer giết cả host. Đây là lý do bạn **phải** set `--memory` và `--cpus` khi chạy container production.

### 2.3. Union Filesystem (OverlayFS)

Đây là câu trả lời cho câu hỏi: "Làm sao image Docker vài trăm MB nhưng có thể chứa cả một Ubuntu?"

OverlayFS xếp chồng nhiều "lớp" filesystem read-only, và thêm một lớp read-write trên cùng (container layer). Khi container ghi file, chỉ lớp trên bị thay đổi (copy-on-write). Nhiều container cùng dùng chung image sẽ share các lớp bên dưới → tiết kiệm disk khủng khiếp.

```
┌───────────────────────────┐  ← Container layer (RW)
├───────────────────────────┤
│ Layer N (app code)        │  ← Image layers (RO)
├───────────────────────────┤
│ Layer 2 (dependencies)    │
├───────────────────────────┤
│ Layer 1 (base OS)         │
└───────────────────────────┘
```

### 2.4. Capabilities, Seccomp, AppArmor/SELinux

Các cơ chế bảo mật bổ sung, giới hạn khả năng của process ngay cả khi nó chạy với UID 0:

- **Capabilities**: chia nhỏ quyền root thành ~40 capability (CAP_NET_ADMIN, CAP_SYS_ADMIN…). Container mặc định chỉ được cấp một subset an toàn.
- **Seccomp**: filter system calls container được phép gọi. Docker mặc định block ~44 syscalls nguy hiểm.
- **AppArmor / SELinux**: MAC (Mandatory Access Control) — profile chi tiết cho từng process.

### 2.5. Container runtime là gì?

Tổng hợp lại, một "container runtime" (như `runc`) là chương trình:

1. Đọc config (image + params)
2. Tạo namespaces mới
3. Set cgroup limits
4. Mount OverlayFS
5. Áp capabilities, seccomp profile
6. `exec` process của app trong sandbox đó

Đó là tất cả. Không có magic. Docker chỉ là orchestrator các bước này + build image + push/pull registry + expose CLI thân thiện.

---

## 3. Kiến trúc Docker

### 3.1. Các thành phần

```
┌──────────────┐   REST API    ┌──────────────────────────────────┐
│  docker CLI  │ ────────────▶ │         dockerd (daemon)          │
└──────────────┘               │  ┌────────────────────────────┐  │
                               │  │      containerd            │  │
                               │  │  ┌─────────┐  ┌─────────┐  │  │
                               │  │  │  runc   │  │  runc   │  │  │
                               │  │  │(shim)   │  │(shim)   │  │  │
                               │  │  └────┬────┘  └────┬────┘  │  │
                               │  └───────┼───────────┼───────┘  │
                               └──────────┼───────────┼──────────┘
                                          ▼           ▼
                                    ┌─────────┐ ┌─────────┐
                                    │ cont. A │ │ cont. B │
                                    └─────────┘ └─────────┘
```

- **docker CLI**: chỉ là client, gửi HTTP request tới daemon qua Unix socket `/var/run/docker.sock`.
- **dockerd**: daemon quản lý image, network, volume, gọi xuống `containerd`.
- **containerd**: chuẩn CNCF, quản lý vòng đời container ở mức thấp hơn.
- **runc**: reference implementation của OCI runtime spec — chính là thứ tạo namespaces, cgroups, gọi `execve()`.
- **shim**: process trung gian giữ container sống ngay cả khi containerd/dockerd restart.

Chi tiết này quan trọng vì: Kubernetes **không cần Docker**. Nó chỉ cần một CRI (Container Runtime Interface) — thường là containerd hoặc CRI-O. Docker chỉ là một cách dùng containerd. Từ K8s 1.24, Docker Shim đã bị xoá.

### 3.2. OCI — Open Container Initiative

Vì thị trường có nhiều runtime (Docker, Podman, rkt...), CNCF ra bộ chuẩn OCI gồm:

- **Image spec**: cấu trúc image (manifest, config, layers)
- **Runtime spec**: cách runtime khởi tạo container từ bundle
- **Distribution spec**: cách push/pull registry

Nhờ OCI, image Docker build có thể chạy bởi Podman, containerd của K8s, hay bất kỳ runtime OCI-compliant nào. Đây là nền tảng cho tính portable.

---

## 4. Docker Image, Layer & Dockerfile chuyên sâu

### 4.1. Image không phải "một file"

Image = manifest + config + N layers. Mỗi layer là một tarball chứa **diff** so với layer trước. Khi bạn `docker pull nginx`, Docker tải song song các layer bạn chưa có, share các layer chung với image khác.

Đây là lý do vì sao **thứ tự lệnh trong Dockerfile cực kỳ quan trọng**.

### 4.2. Build cache — hiểu để không phá

Docker cache layer dựa trên checksum lệnh + context. Layer đầu tiên bị "invalidate" sẽ khiến **tất cả** layer sau đó phải rebuild.

Ví dụ Dockerfile tệ với Spring Boot:

```dockerfile
FROM eclipse-temurin:17-jdk
WORKDIR /app
COPY . .              # ← copy hết → mỗi lần đổi code là invalidate
RUN ./mvnw package
CMD ["java","-jar","target/app.jar"]
```

Vấn đề: mỗi lần bạn sửa 1 dòng code Java, layer `COPY . .` invalidate → phải `mvn package` lại từ đầu, tải lại toàn bộ dependency Maven.

Cách đúng, tận dụng cache dependency:

```dockerfile
FROM eclipse-temurin:17-jdk AS build
WORKDIR /app
COPY pom.xml mvnw ./
COPY .mvn .mvn
RUN ./mvnw dependency:go-offline   # ← chỉ chạy lại khi pom.xml đổi
COPY src src
RUN ./mvnw package -DskipTests

FROM eclipse-temurin:17-jre        # ← multi-stage: image cuối chỉ có JRE
WORKDIR /app
COPY --from=build /app/target/*.jar app.jar
EXPOSE 8080
ENTRYPOINT ["java","-jar","/app/app.jar"]
```

Kỹ thuật ở đây:
- **Copy pom.xml trước**: chỉ khi dependency đổi mới download lại.
- **Multi-stage build**: image cuối không chứa Maven, JDK, source code → chỉ có JRE + jar. Có thể giảm từ 800MB xuống 200MB.
- **JRE thay vì JDK**: production không cần compile.

### 4.3. Các base image và trade-off

| Base | Size | Ưu | Nhược |
|---|---|---|---|
| `ubuntu:22.04` | ~70MB | Đầy đủ tool, quen thuộc | To, nhiều CVE |
| `debian:slim` | ~30MB | Cân bằng | — |
| `alpine` | ~5MB | Cực nhỏ | Dùng musl libc, đôi khi lỗi với native lib (JVM cần image riêng) |
| `distroless` (Google) | ~20MB | Không có shell, không package manager → attack surface cực thấp | Khó debug (không có `sh`) |
| `scratch` | 0MB | Chỉ chứa binary của bạn | Chỉ hợp với Go static binary |

Với Spring Boot, `eclipse-temurin:17-jre-alpine` hoặc `distroless/java17` là lựa chọn phổ biến cho production.

### 4.4. Layer & `.dockerignore`

`.dockerignore` giống `.gitignore`: nó lọc file gửi vào Docker daemon khi build. Không có nó → `target/`, `.git/`, `node_modules/` bị copy vào context → cache bị invalidate liên tục và image phồng lên.

Ví dụ chuẩn cho Spring Boot:
```
target/
.git/
.idea/
*.iml
.mvn/wrapper/maven-wrapper.jar
```

### 4.5. ENTRYPOINT vs CMD, exec vs shell form

- **exec form**: `CMD ["java","-jar","app.jar"]` — PID 1 là chính process → nhận signal đúng.
- **shell form**: `CMD java -jar app.jar` — PID 1 là `/bin/sh -c "..."` → không forward SIGTERM → container mất 10s mới chết vì `docker stop` timeout.

**Luôn dùng exec form cho production.** Đây là bug phổ biến gây "graceful shutdown không hoạt động".

---

## 5. Docker Networking

### 5.1. Network drivers

| Driver | Dùng khi |
|---|---|
| `bridge` (mặc định) | Container trên cùng host cần giao tiếp |
| `host` | Container dùng chung network stack với host (không có isolation network) |
| `none` | Container không có network |
| `overlay` | Nhiều container trên nhiều host giao tiếp (Swarm) |
| `macvlan` | Container có MAC address riêng, xuất hiện như thiết bị vật lý trên LAN |

### 5.2. Cách bridge network hoạt động

Khi bạn `docker network create mynet` rồi chạy 2 container trong đó:

1. Docker tạo bridge `mynet-br` trong host namespace.
2. Với mỗi container, tạo cặp `veth` (virtual ethernet) — một đầu ở host cắm vào bridge, một đầu ở container namespace là `eth0`.
3. Docker chạy DNS resolver nội bộ (127.0.0.11) trong container → `ping backend` từ container `frontend` tự động resolve.
4. iptables NAT masquerade traffic ra ngoài, DNAT khi bạn `-p 8080:80`.

Đây là lý do container **cùng network** giao tiếp qua **tên service**, không qua IP.

### 5.3. Port publishing hoạt động thế nào

`docker run -p 8080:80 nginx`:
- Docker thêm rule iptables: `DNAT host:8080 → container:80`.
- Bên ngoài truy cập `host_ip:8080` sẽ bị NAT về container.

Vấn đề khi lên nhiều host: NAT chỉ trên host đó. Host khác không biết container này ở đâu. Đây là nỗi đau mà overlay network (Swarm/K8s) giải quyết.

---

## 6. Docker Storage & Volume

Container mặc định **ephemeral** — xoá container là mất data. Có 3 cách persist:

### 6.1. Volumes (khuyến nghị)

Docker quản lý hoàn toàn ở `/var/lib/docker/volumes/`. Ưu:
- Portable, không phụ thuộc path host.
- Có driver plugin (NFS, cloud storage).
- Backup/restore bằng lệnh Docker.

```bash
docker volume create pgdata
docker run -v pgdata:/var/lib/postgresql/data postgres:16
```

### 6.2. Bind mounts

Map thẳng path host vào container: `-v /home/manh/data:/data`. Phù hợp dev (hot reload code), nhưng production nên tránh vì phụ thuộc structure host.

### 6.3. tmpfs

`--tmpfs /tmp` → mount RAM. Cho data tạm, secret không muốn ghi disk.

### 6.4. Vấn đề storage khi nhiều host

Volume gắn với **host cụ thể**. Container di chuyển sang host khác → mất data. Đây là lý do production cần **network-attached storage** (NFS, EBS, Ceph) và K8s cần khái niệm `PersistentVolume`.

---

## 7. Docker Compose — Multi-container trên một host

Compose là công cụ **declarative** cho môi trường nhiều container. Một file `docker-compose.yml`:

```yaml
services:
  backend:
    build: ./backend
    environment:
      DB_URL: jdbc:postgresql://db:5432/app
      DB_PASSWORD: ${DB_PASSWORD}   # ← từ .env
    depends_on:
      db:
        condition: service_healthy
    ports:
      - "8080:8080"

  db:
    image: postgres:16
    volumes:
      - pgdata:/var/lib/postgresql/data
    environment:
      POSTGRES_PASSWORD: ${DB_PASSWORD}
    healthcheck:
      test: ["CMD", "pg_isready", "-U", "postgres"]
      interval: 5s
      timeout: 3s
      retries: 5

volumes:
  pgdata:
```

Compose tự tạo:
- Một bridge network riêng cho project → container gọi nhau qua tên service (`db`, `backend`).
- Volume named.
- Thứ tự khởi động theo `depends_on` + healthcheck.

**Giới hạn cốt lõi của Compose**: nó chỉ chạy trên **một host**. Không có khái niệm cluster, không failover, không auto-scaling. Đây là ranh giới nơi bạn cần Swarm hoặc K8s.

---

## 8. Bảo mật container

### 8.1. Container KHÔNG phải sandbox tuyệt đối

Vì share kernel host, một kernel exploit trong container → escape sang host. Các nguyên tắc:

- **Không chạy container as root**: `USER 1000` trong Dockerfile. Container escape với UID 1000 khác hoàn toàn với UID 0.
- **Bỏ capabilities không cần**: `--cap-drop=ALL --cap-add=NET_BIND_SERVICE`.
- **Read-only root filesystem**: `--read-only` + `--tmpfs /tmp`.
- **No new privileges**: `--security-opt=no-new-privileges`.
- **Không mount `/var/run/docker.sock`**: đưa socket này vào container = cho container quyền root trên host.

### 8.2. Rootless Docker

Chạy `dockerd` bằng user thường thay vì root, dùng user namespaces. Giảm rủi ro drastically. Podman rootless-by-default.

### 8.3. Image scanning & supply chain

- **Trivy / Grype / Clair**: scan image tìm CVE trong package.
- **Distroless / minimal base**: ít package → ít CVE.
- **Sign image**: cosign, Notary v2.
- **SBOM**: Software Bill of Materials — liệt kê thành phần image.
- **Không hard-code secret vào image**: dùng runtime env, secret manager.

### 8.4. Secret không thuộc về Dockerfile

`ENV DB_PASSWORD=xxx` trong Dockerfile → password nằm trong image layer **vĩnh viễn**, ai pull image cũng đọc được. Đúng cách: inject qua env lúc run, hoặc dùng Docker secrets (Swarm) / Kubernetes Secrets.

---

## 9. Best practices & anti-patterns

**Nên**:
- Một container = một process chính (single responsibility).
- Log ra `stdout`/`stderr`, không ghi file trong container.
- Cấu hình qua env variable (đúng 12-factor).
- Set healthcheck.
- Set resource limits.
- Pin version image (`nginx:1.25.3` chứ không `nginx:latest`).
- Tag image theo commit SHA hoặc semver, không dùng `latest` cho production.

**Tránh**:
- SSH vào container để debug (dùng `docker exec`).
- Chạy systemd hoặc supervisor trong container để chạy nhiều service.
- Lưu state trong container (dùng volume hoặc external service).
- `docker run` production trực tiếp không có orchestrator.
- Update image bằng cách `exec` vào sửa (mất khi container chết).

---

## 10. Những vấn đề còn tồn đọng khi chỉ có Docker

Đây là phần bản lề. Sau khi bạn thành thục Docker + Compose, giả sử bạn có 20 microservice, 3 môi trường, traffic lên xuống theo giờ, cần zero-downtime deploy. Docker một mình sẽ đâm phải:

### 10.1. Single host — không scale ngang

Compose chỉ chạy trên một máy. Máy đó chết → toàn bộ hệ thống chết. RAM 128GB đầy → phải upgrade máy chứ không thêm được máy thứ hai.

### 10.2. Không tự phục hồi

Container crash → phải có ai đó (script, cron, human) restart. `restart: always` giúp restart cùng host, nhưng nếu **host** chết thì hết cách.

### 10.3. Không auto-scaling

Traffic tăng 10× → phải SSH vào chạy `docker-compose up --scale backend=10`. Traffic giảm → phải nhớ scale down. Không có metric-based scaling.

### 10.4. Load balancing thô sơ

Compose có DNS round-robin cơ bản, nhưng không health-check thực sự, không session affinity, không rate limit, không traffic shifting.

### 10.5. Rolling update, canary, blue-green — khó

Compose có `--no-deps --build backend` nhưng không có:
- Rolling update với maxSurge/maxUnavailable.
- Rollback tự động khi healthcheck fail.
- Canary (10% traffic sang version mới).
- Blue-green (switch instant giữa 2 stack).

### 10.6. Service discovery cross-host

Compose DNS chỉ trong một network trên một host. Khi có nhiều host, làm sao `orders-service` ở host A tìm `payments-service` ở host B? Cần Consul, etcd, hoặc overlay network của orchestrator.

### 10.7. Storage orchestration

Volume gắn host. Container di chuyển sang host khác → không thấy volume. Không có khái niệm "dynamic provisioning" — bạn phải tự tạo volume, tự mount NFS.

### 10.8. Secret & config management

Docker Compose đọc `.env` từ file trên host. Không có central store, không có versioning, không có RBAC ai được đọc secret nào, không rotation.

### 10.9. Multi-tenancy & isolation

Chạy nhiều team, nhiều app trên cùng cluster? Compose không có namespace, không có quota, không có network policy.

### 10.10. Observability rời rạc

Bạn phải tự dựng ELK, Prometheus, gắn agent, cấu hình target. Container ephemeral → target đến rồi đi, service discovery cho Prometheus thành vấn đề.

### 10.11. Node failure = mất tất cả

Không có khái niệm "nếu host chết, restart container ở host khác". Đây là **thiếu vắng chính** khiến Docker + Compose không phải production-grade cho hệ thống nghiêm túc.

### 10.12. Docker Swarm — người anh yểu mệnh

Docker Swarm là câu trả lời của Docker Inc. cho các vấn đề trên. Nó giải quyết được kha khá: multi-host, overlay network, service replicas, rolling update, secret management. Nhưng Swarm thua Kubernetes ở:
- Hệ sinh thái nhỏ hơn nhiều (không có Helm, Operator, service mesh…).
- Ít flexibility cho custom workflow.
- Cloud provider và ecosystem chọn đứng về K8s.

Kết quả: Swarm dần bị bỏ rơi, K8s trở thành de-facto standard. Curriculum của bạn có cả Swarm trước K8s là chủ ý — để hiểu vấn đề trước khi chạm K8s.

---

## 11. Kubernetes giải quyết như thế nào

K8s là **orchestrator container** — thuê một cluster nhiều máy, K8s lo phân phối container lên các máy đó theo declarative spec bạn viết.

### 11.1. Kiến trúc cluster

```
┌────────────────────────────────────────────────────┐
│                  Control Plane                      │
│  ┌──────────┐  ┌──────────┐  ┌──────────────────┐  │
│  │ API      │  │ Scheduler│  │ Controller Mgr    │  │
│  │ Server   │  │          │  │ (Deployment,      │  │
│  └────┬─────┘  └──────────┘  │  ReplicaSet, ...) │  │
│       │        ┌──────────┐  └──────────────────┘  │
│       │        │  etcd    │  ┌──────────────────┐  │
│       │        │ (state)  │  │ Cloud Controller │  │
│       │        └──────────┘  └──────────────────┘  │
└───────┼────────────────────────────────────────────┘
        │
   ┌────┴──────────────────┬─────────────────────┐
   ▼                       ▼                     ▼
┌──────────────┐      ┌──────────────┐      ┌──────────────┐
│  Node 1      │      │  Node 2      │      │  Node 3      │
│ ┌──────────┐ │      │ ┌──────────┐ │      │ ┌──────────┐ │
│ │ kubelet  │ │      │ │ kubelet  │ │      │ │ kubelet  │ │
│ │ kube-proxy│ │      │ │ kube-proxy│ │      │ │ kube-proxy│ │
│ │containerd│ │      │ │containerd│ │      │ │containerd│ │
│ └──────────┘ │      │ └──────────┘ │      │ └──────────┘ │
│   Pods...    │      │   Pods...    │      │   Pods...    │
└──────────────┘      └──────────────┘      └──────────────┘
```

- **API Server**: cổng vào duy nhất, RESTful. Mọi thứ (kubectl, controller, scheduler) đều nói chuyện qua đây.
- **etcd**: KV store chứa toàn bộ state cluster. Nguồn sự thật duy nhất.
- **Scheduler**: quyết định pod nào chạy node nào.
- **Controller Manager**: chạy các "control loop" — liên tục so state mong muốn (bạn khai báo) với state thực tế, tự động điều chỉnh.
- **kubelet**: agent trên mỗi node, nhận lệnh từ API server, gọi containerd/CRI-O chạy container.
- **kube-proxy**: quản lý iptables/IPVS để route traffic vào pod.

### 11.2. Đối chiếu từng vấn đề của Docker

#### Vấn đề 1: Single host → K8s: Cluster n node

K8s coi cluster là **một máy tính logic khổng lồ**. Bạn khai báo "tôi cần 10 replica của backend", K8s tự phân phối 10 pod đó lên các node có tài nguyên trống. Thêm/bớt node là in/out cluster, không đụng đến workload.

#### Vấn đề 2: Không tự phục hồi → K8s: Control loop + Controllers

Đây là **triết lý cốt lõi** của K8s: **declarative + reconciliation loop**.

Bạn khai báo Deployment: "backend, 3 replica". Controller Manager liên tục kiểm tra:
- Có đủ 3 pod không? Thiếu → tạo thêm.
- Pod nào crash? → tạo pod mới.
- Node nào chết? → move pod đó sang node khác.
- Container fail healthcheck? → restart.

Bạn không "ra lệnh làm gì", bạn "khai báo muốn gì". Đây là khác biệt tư duy cốt lõi với Docker/Compose.

#### Vấn đề 3: Không auto-scaling → K8s: HPA, VPA, Cluster Autoscaler

- **HPA (Horizontal Pod Autoscaler)**: scale số lượng pod theo CPU/memory/custom metric.
- **VPA (Vertical Pod Autoscaler)**: điều chỉnh request/limit của pod.
- **Cluster Autoscaler**: khi pod pending vì hết tài nguyên → tự thêm node vào cluster.

```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata: {name: backend-hpa}
spec:
  scaleTargetRef: {kind: Deployment, name: backend}
  minReplicas: 3
  maxReplicas: 50
  metrics:
    - type: Resource
      resource:
        name: cpu
        target: {type: Utilization, averageUtilization: 70}
```

#### Vấn đề 4: Load balancing thô → K8s: Service + Ingress

- **Service (ClusterIP)**: virtual IP + DNS ổn định cho một tập pod (chọn qua label selector). Traffic được kube-proxy load balance đến các pod thực tế.
- **Service (NodePort)**: expose port trên mọi node.
- **Service (LoadBalancer)**: tích hợp với cloud LB (ELB, GCLB…).
- **Ingress**: reverse proxy layer 7 (Nginx, Traefik) — routing theo host/path, TLS termination, rate limit, canary weight.
- **Service Mesh (Istio, Linkerd)**: mTLS, circuit breaker, retry, observability tự động cho mọi service.

#### Vấn đề 5: Rolling update, canary → K8s: Deployment strategy

Deployment tự làm rolling update:
```yaml
strategy:
  type: RollingUpdate
  rollingUpdate:
    maxSurge: 1        # tối đa thêm 1 pod
    maxUnavailable: 0  # không được có pod nào down
```

K8s tạo pod version mới, đợi readiness probe pass, mới giết pod cũ. Fail readiness → dừng rollout. `kubectl rollout undo` để rollback.

Canary/blue-green: dùng Argo Rollouts hoặc Flagger + Istio để split traffic theo phần trăm.

#### Vấn đề 6: Service discovery → K8s: CoreDNS + Service

Mỗi Service được đăng ký DNS: `backend.default.svc.cluster.local`. Pod ở bất kỳ node nào cũng resolve được. Overlay network (Calico, Cilium, Flannel) đảm bảo pod-to-pod communication cross-node.

#### Vấn đề 7: Storage → K8s: PV, PVC, StorageClass, CSI

- **PersistentVolume (PV)**: đại diện disk vật lý/cloud (EBS, GCE PD, Ceph, NFS).
- **PersistentVolumeClaim (PVC)**: đơn "xin cấp" storage của pod.
- **StorageClass**: template để **dynamic provisioning** — pod xin, K8s tự tạo disk cloud tương ứng.
- **CSI (Container Storage Interface)**: chuẩn plugin cho mọi storage provider.

Pod bị move sang node khác → K8s tự attach/detach disk theo. Với StatefulSet, mỗi replica có PVC riêng ổn định.

#### Vấn đề 8: Secret & Config → K8s: ConfigMap, Secret

- **ConfigMap**: config non-sensitive, inject qua env hoặc mount file.
- **Secret**: base64-encoded (không phải encrypted mặc định, cần enable encryption at rest hoặc dùng External Secrets Operator với Vault/AWS SM).
- **RBAC**: giới hạn ai đọc secret nào.

Kết hợp Sealed Secrets, External Secrets Operator, Vault để có GitOps + secret an toàn.

#### Vấn đề 9: Multi-tenancy → K8s: Namespace, Quota, NetworkPolicy, RBAC

- **Namespace**: chia cluster logic (dev, staging, team-a, team-b).
- **ResourceQuota**: giới hạn tổng CPU/RAM/số pod cho namespace.
- **LimitRange**: default request/limit cho pod.
- **NetworkPolicy**: firewall layer 3/4 giữa pod (deny by default, chỉ cho phép cụ thể).
- **RBAC**: role-based access control chi tiết.

#### Vấn đề 10: Observability → K8s ecosystem

- **Metrics**: Prometheus + kube-state-metrics + node-exporter, service discovery tự động qua K8s API.
- **Logs**: Fluent Bit/Vector → Loki/Elastic.
- **Traces**: OpenTelemetry Operator.
- **Dashboards**: Grafana.

K8s API là "self-describing" — mọi tool chỉ cần watch API là biết toàn bộ workload đang chạy đâu, dán label gì.

#### Vấn đề 11: Node failure → K8s: Node controller

Node không heartbeat quá `node-monitor-grace-period` → K8s đánh dấu `NotReady`, pod trên đó được reschedule sang node khác. Kết hợp với PodDisruptionBudget để đảm bảo minimum available.

---

## 12. Ánh xạ Docker ↔ Kubernetes

Bảng này giúp bạn "translate" tư duy Docker sang K8s:

| Docker / Compose | Kubernetes | Ghi chú |
|---|---|---|
| `docker run` | Pod (thường qua Deployment) | Pod là đơn vị nhỏ nhất, chứa 1+ container share network/storage |
| `docker-compose up` | `kubectl apply -f` | Declarative, GitOps-friendly |
| `docker-compose.yml service` | Deployment / StatefulSet / DaemonSet | 3 loại tuỳ workload |
| `restart: always` | Pod restart policy + Deployment controller | Tự động, cross-node |
| `depends_on` | initContainers, readiness probe | Compose có limit thật sự, K8s mạnh hơn |
| `ports:` | Service (ClusterIP/NodePort/LoadBalancer) + Ingress | Nhiều layer |
| Bridge network | Pod network + CNI (Calico/Cilium) | Flat network cross-node |
| Named volume | PVC + PV + StorageClass | Dynamic provisioning |
| `.env` | ConfigMap + Secret | Central, versioned |
| `--memory`, `--cpus` | resources.requests / limits | Scheduler dùng requests để chọn node |
| Healthcheck | livenessProbe / readinessProbe / startupProbe | 3 loại cho 3 mục đích |
| `docker-compose scale` | `kubectl scale` / HPA | HPA tự động theo metric |
| Docker Swarm secret | Kubernetes Secret + Vault/SOPS | Ecosystem giàu hơn |
| Overlay network Swarm | CNI plugin | Chuẩn hoá bởi K8s |

---

## Đường đi tiếp theo (khớp curriculum)

Sau khi thấm tài liệu này, các module tới bạn sẽ:

1. **Đóng gói app Spring Boot** thành Docker image (multi-stage, non-root, distroless).
2. **Chạy stack bằng Docker Compose**: backend + DB + Redis + Nginx.
3. **Đâm vào giới hạn Compose** (single host, không auto-scale, node fail).
4. **Chuyển qua Docker Swarm** để thấy vị của orchestration nhẹ.
5. **Nhảy sang Kubernetes**: Deployment → Service → Ingress → ConfigMap/Secret → PV/PVC → HPA → Helm → GitOps.

Tinh thần Minh Monmen: **chịu đau ở giai đoạn đầu để hiểu tại sao có giai đoạn sau**. Đừng bỏ qua Compose/Swarm để nhảy thẳng K8s — bạn sẽ mất cảm giác vì sao K8s phức tạp đến vậy.

---

## Tham khảo mở rộng

- **Sách**: *Docker Deep Dive* (Nigel Poulton), *Kubernetes Up & Running* (Kelsey Hightower), *Kubernetes in Action* (Marko Lukša)
- **Chuẩn**: OCI (opencontainers.org), CRI, CNI, CSI specs
- **Hands-on**: Katacoda / KillerCoda, Play with Docker, Play with Kubernetes, Kind, Minikube, k3d
- **Tự dựng K8s from scratch**: *Kubernetes The Hard Way* (Kelsey Hightower) — chỉ nên làm sau khi đã dùng K8s vài tháng