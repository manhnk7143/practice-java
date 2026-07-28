# Từ Container đến Kubernetes — Hành trình thực hành

> **Tài liệu song hành với "Docker, Container & Kubernetes — Tài liệu học chuyên sâu".**
>
> Cách đọc: **KHÔNG đọc trước phần "Plot twist"**. Mỗi lab đều được thiết kế để bạn tự tay gây ra sự cố, tự quan sát, tự đoán. Đọc đáp án trước sẽ giết chết 80% giá trị của tài liệu.
>
> Cách làm: gõ từng lệnh bằng tay, không copy-paste cả block. Chậm hơn nhưng vào đầu gấp mấy lần.

---

## Bản đồ hành trình

```
MÀN 0  Chuẩn bị chiến trường
   │
MÀN 1  "Chạy được trên máy tao"      → chroot? namespaces? cgroups?
   │        ↓ plot twist: bạn vừa tự tay build một container
MÀN 2  Container thủ công quá cực     → Docker
   │        ↓ plot twist: image 900MB và build 4 phút mỗi lần
MÀN 3  Image béo, build chậm          → layer cache + multi-stage
   │        ↓ plot twist: docker stop mất đúng 10 giây
MÀN 4  App cần Database               → network
   │        ↓ plot twist: container này ping không thấy container kia
MÀN 5  Restart mất sạch data          → volume
   │        ↓ plot twist: volume nằm ở host, không đi theo container
MÀN 6  30 flag docker run             → Compose
   │        ↓ plot twist: scale=3 thì port bị chiếm
MÀN 7  Load balancer thủ công         → nginx upstream
   │        ↓ plot twist: scale xong nginx không biết
MÀN 8  Deploy = downtime              → rolling update thủ công
   │        ↓ plot twist: host chết = tất cả chết
MÀN 9  Cần nhiều host                 → Swarm
   │        ↓ plot twist: Swarm giải quyết 70%, còn 30% thì...
MÀN 10 Kubernetes                     → và những nỗi đau MỚI của K8s
```

---

# MÀN 0 — Chuẩn bị chiến trường

Bạn cần một máy Linux (Ubuntu 22.04+ khuyến nghị). WSL2 hoặc VM đều được. macOS làm được phần Docker nhưng **không làm được Màn 1** (vì không có Linux kernel thật) — nếu dùng macOS, hãy dựng một VM Ubuntu để làm Màn 1.

```bash
# Kiểm tra kernel version
uname -r

# Kiểm tra cgroup version (cần v2 cho lab sau)
stat -fc %T /sys/fs/cgroup/
# Kỳ vọng: cgroup2fs   ← nếu ra "tmpfs" là cgroup v1, một số lab cần chỉnh

# Cài công cụ
sudo apt update && sudo apt install -y \
  docker.io docker-compose-v2 curl jq net-tools debootstrap stress-ng

sudo usermod -aG docker $USER && newgrp docker
docker version
```

App dùng xuyên suốt: chính project Spring Boot của bạn ở Module 1. Nếu chưa sẵn sàng, tạm dùng app tối giản này:

```bash
mkdir -p ~/lab/app && cd ~/lab/app
```

```java
// src/main/java/com/lab/App.java — hoặc dùng project Module 1 của bạn
```

Nếu muốn nhanh, mình sẽ dùng một app Node/Go siêu nhỏ ở một số lab để khỏi chờ build Java. Nguyên lý giống hệt.

---

# MÀN 1 — "Chạy được trên máy tao"

## Lab 1.1 — Cảm nhận nỗi đau gốc

**Nỗi đau**: Bạn build jar bằng JDK 17. Server production có JDK 11.

**Thực hành**:

```bash
# Giả lập: viết một file dùng syntax Java mới
mkdir -p ~/lab/pain && cd ~/lab/pain
cat > Hello.java <<'EOF'
public class Hello {
    public static void main(String[] a) {
        var msg = """
            Xin chao tu text block Java 15+
            """;
        System.out.println(msg);
    }
}
EOF
```

Nếu máy bạn có nhiều JDK, thử compile bằng JDK mới rồi chạy bằng JRE cũ. Bạn sẽ gặp:

```
UnsupportedClassVersionError: Hello has been compiled by a more recent version
of the Java Runtime (class file version 61.0), this version of the Java Runtime
only recognizes class file versions up to 55.0
```

**Quan sát**: Cùng một file `.class`, chạy được ở máy này, chết ở máy kia. Nhân đôi vấn đề này lên: glibc version, openssl version, timezone, locale, biến môi trường, package hệ thống… Đây là **dependency hell**.

**Câu hỏi tự vấn**: Nếu ta đóng gói *cả runtime* đi kèm app thì sao? Nhưng đóng gói kiểu gì để nó không đụng vào JDK sẵn có trên server?

---

## Lab 1.2 — Ý tưởng đầu tiên: chroot

**Ý tưởng**: "Cho app một thư mục gốc `/` riêng, nó sẽ chỉ thấy file trong đó."

**Thực hành**:

```bash
sudo mkdir -p /tmp/jail
sudo debootstrap --variant=minbase jammy /tmp/jail http://archive.ubuntu.com/ubuntu/
# (mất vài phút, tải ~150MB)

sudo chroot /tmp/jail /bin/bash
```

Bên trong:

```bash
ls /          # thấy filesystem riêng
cat /etc/os-release
ls /home      # trống — không thấy home của host
```

**Có vẻ ổn!** Nhưng...

**Thực hành tiếp — vẫn đang bên trong chroot**:

```bash
mount -t proc proc /proc    # cần mount proc để ps hoạt động
ps aux
```

**💡 PLOT TWIST 1**:

Bạn thấy **toàn bộ process của host**. Nginx của host, sshd của host, mọi thứ. Và tệ hơn:

```bash
# Vẫn trong chroot
kill -9 <PID_của_một_process_host>   # ← ĐỪNG THỬ TRÊN MÁY THẬT
```

Nó **giết được thật**. chroot chỉ cô lập **filesystem view**, không cô lập gì khác:
- Vẫn chung process tree
- Vẫn chung network stack (`ip addr` thấy interface host)
- Vẫn chung hostname
- Không giới hạn RAM/CPU

**Kết luận**: chroot không phải isolation. Nó là "đổi thư mục gốc", vậy thôi. Ta cần cô lập **nhiều loại tài nguyên hơn**.

```bash
exit  # thoát chroot
```

---

## Lab 1.3 — Namespaces: cô lập thật sự

**Thực hành — PID namespace**:

```bash
# Terminal 1: đếm process trên host
ps aux | wc -l
# Ví dụ: 187

# Tạo PID namespace mới
sudo unshare --pid --fork --mount-proc bash

# Bên trong:
ps aux
```

**Quan sát**:

```
USER  PID  %CPU %MEM ... COMMAND
root    1  0.0  0.0 ... bash      ← bash của bạn là PID 1!
root    8  0.0  0.0 ... ps aux
```

Chỉ 2 process. Bạn không thấy — và **không giết được** — process của host nữa.

**Thực hành — UTS namespace (hostname)**:

```bash
hostname                      # tên host thật
sudo unshare --uts bash
hostname container-cua-toi    # đổi hostname
hostname                      # → container-cua-toi
exit
hostname                      # → tên host thật, không đổi!
```

**Thực hành — Network namespace**:

```bash
ip addr    # thấy eth0, docker0, ...

sudo unshare --net bash
ip addr
```

**Quan sát**: Chỉ có `lo` và nó `DOWN`. Không có internet, không có gì. Đây là một network stack hoàn toàn trống.

```bash
ip link set lo up
ping -c1 127.0.0.1   # OK
ping -c1 8.8.8.8     # Network is unreachable
exit
```

**💡 PLOT TWIST 2**:

Container **mặc định không có mạng**. Cái mạng mà container Docker của bạn có được là do Docker **tự tay dựng lên**: tạo cặp veth, cắm vào bridge, cấp IP, set route, viết iptables. Không có magic — chỉ là networking Linux thuần tuý mà ai đó đã làm hộ.

**Thực hành — Ghép nhiều namespace**:

```bash
sudo unshare --pid --net --uts --ipc --mount --fork --mount-proc bash
hostname my-container
ps aux      # chỉ thấy process của mình
ip addr     # chỉ có lo
```

**Bạn vừa tạo ra thứ gần như là một container.** Còn thiếu 2 mảnh: filesystem riêng và giới hạn tài nguyên.

---

## Lab 1.4 — Cgroups: chặn kẻ tham ăn

**Nỗi đau**: Namespace cô lập được *tầm nhìn*, nhưng không chặn được *lòng tham*.

**Thực hành — chứng minh nỗi đau**:

```bash
# CẢNH BÁO: chỉ chạy trên VM/máy test. Có thể làm treo máy.
sudo unshare --pid --fork --mount-proc bash
# Bên trong:
stress-ng --vm 4 --vm-bytes 90% --timeout 20s
```

**Quan sát**: Mở terminal khác chạy `htop`. RAM host bị ăn sạch. Namespace **không hề bảo vệ** host. Nếu nặng hơn, OOM killer sẽ giết process ngẫu nhiên **của host**.

**Thực hành — cgroup v2 chặn lại**:

```bash
# Tạo cgroup
sudo mkdir -p /sys/fs/cgroup/lab-demo

# Giới hạn RAM 100MB
echo "100M" | sudo tee /sys/fs/cgroup/lab-demo/memory.max

# Giới hạn CPU: 20% của 1 core (20000 microsec mỗi 100000 microsec)
echo "20000 100000" | sudo tee /sys/fs/cgroup/lab-demo/cpu.max

# Đưa shell hiện tại vào cgroup
echo $$ | sudo tee /sys/fs/cgroup/lab-demo/cgroup.procs

# Bây giờ thử ăn RAM
stress-ng --vm 1 --vm-bytes 500M --timeout 10s
```

**Quan sát**:

```
stress-ng: FAIL: [xxx] vm: killed by signal 9 'SIGKILL'
```

Process bị OOM kill **bên trong cgroup**, host hoàn toàn bình an. Kiểm tra:

```bash
cat /sys/fs/cgroup/lab-demo/memory.events
# oom_kill 1     ← đúng, đã có 1 lần kill
```

Test CPU limit:

```bash
stress-ng --cpu 4 --timeout 10s &
htop   # quan sát: tổng CPU của các process này bị ghìm ở ~20%
```

**Dọn dẹp**:

```bash
exit   # thoát shell đang trong cgroup
sudo rmdir /sys/fs/cgroup/lab-demo
```

**💡 PLOT TWIST 3**:

Bạn có nhận ra không? **Đây chính xác là cái `docker run --memory=100m --cpus=0.2` làm.** Docker chỉ viết vào đúng những file này. Kiểm chứng:

```bash
docker run -d --name limited --memory=100m --cpus=0.2 nginx
# Tìm cgroup của container
cat /sys/fs/cgroup/system.slice/docker-$(docker inspect -f '{{.Id}}' limited).scope/memory.max
# → 104857600  (= 100MB)
docker rm -f limited
```

---

## Lab 1.5 — OverlayFS: bí mật của image nhỏ

**Câu hỏi**: Tại sao 10 container cùng chạy `nginx` không tốn 10× disk?

**Thực hành**:

```bash
mkdir -p /tmp/ovl/{lower1,lower2,upper,work,merged}

echo "toi den tu lower1" > /tmp/ovl/lower1/a.txt
echo "toi den tu lower1" > /tmp/ovl/lower1/only-in-1.txt
echo "toi den tu lower2" > /tmp/ovl/lower2/a.txt

sudo mount -t overlay overlay \
  -o lowerdir=/tmp/ovl/lower2:/tmp/ovl/lower1,upperdir=/tmp/ovl/upper,workdir=/tmp/ovl/work \
  /tmp/ovl/merged

ls /tmp/ovl/merged
cat /tmp/ovl/merged/a.txt
```

**Quan sát**: `merged` thấy cả `a.txt` và `only-in-1.txt`. Nội dung `a.txt` là **"toi den tu lower2"** — lowerdir đứng trước thắng, giống layer trên đè layer dưới.

**Thực hành — copy-on-write**:

```bash
# Trước khi ghi: upper trống
ls -la /tmp/ovl/upper     # trống

# Ghi vào merged
echo "toi vua bi sua" > /tmp/ovl/merged/a.txt

# Sau khi ghi:
ls -la /tmp/ovl/upper     # → a.txt xuất hiện!
cat /tmp/ovl/lower2/a.txt # → "toi den tu lower2" — KHÔNG ĐỔI
cat /tmp/ovl/merged/a.txt # → "toi vua bi sua"
```

**💡 PLOT TWIST 4**:

Lower layer **không bao giờ bị sửa**. Mọi thay đổi rơi vào upper layer. Đây là lý do:
- 10 container chạy chung image → share hết lower layers, mỗi container chỉ tốn dung lượng cho phần nó ghi.
- `docker rm` container = xoá upper layer = **mất sạch data đã ghi**. (Ghi nhớ điều này, Màn 5 sẽ quay lại.)
- Image "immutable" không phải triết lý suông, nó là **tính chất vật lý** của OverlayFS.

**Thực hành — xoá file ở lower thì sao?**

```bash
rm /tmp/ovl/merged/only-in-1.txt
ls /tmp/ovl/merged           # không còn
ls /tmp/ovl/lower1           # VẪN CÒN!
ls -la /tmp/ovl/upper        # xuất hiện file "only-in-1.txt" kiểu character device 0:0
```

Đó gọi là **whiteout file** — một marker báo "file này coi như đã xoá". File thật vẫn nằm ở lower.

**💡 HỆ QUẢ BẢO MẬT**: Nếu bạn `COPY secret.txt` ở layer 3 rồi `RUN rm secret.txt` ở layer 4, secret **vẫn nằm trong image** ở layer 3. Ai `docker save` image ra và giải nén đều đọc được. Đây là lỗi bảo mật kinh điển.

```bash
sudo umount /tmp/ovl/merged && rm -rf /tmp/ovl
```

---

## Lab 1.6 — Ráp lại: container thủ công

Bạn đã có đủ 4 mảnh ghép. Ráp lại:

```bash
sudo bash <<'SCRIPT'
# 1. cgroup — giới hạn tài nguyên
mkdir -p /sys/fs/cgroup/my-container
echo "200M" > /sys/fs/cgroup/my-container/memory.max
echo "50000 100000" > /sys/fs/cgroup/my-container/cpu.max
echo $$ > /sys/fs/cgroup/my-container/cgroup.procs

# 2. namespaces + 3. chroot (filesystem)
unshare --pid --uts --ipc --mount --fork --mount-proc \
  chroot /tmp/jail /bin/bash -c '
    hostname handmade-container 2>/dev/null
    echo "=== Toi dang o trong container tu che ==="
    echo "Hostname: $(hostname)"
    echo "Processes:"; ps aux
    echo "Filesystem:"; ls /
'
SCRIPT
```

**💡 PLOT TWIST 5 — cú twist lớn nhất của Màn 1**:

**Bạn vừa tự tay tạo ra một container. Không dùng Docker.**

Docker không phát minh ra container. Docker chỉ:
1. Gói 4 bước trên vào một lệnh `docker run`
2. Thêm cơ chế **đóng gói/phân phối** filesystem (image + registry)
3. Thêm networking tự động
4. Cho một CLI dễ chịu

Điều này giải thích tại sao Kubernetes **không cần Docker** — nó chỉ cần một thứ biết làm 4 bước trên (containerd, CRI-O). Và cũng giải thích tại sao Podman, LXC, gVisor tồn tại được.

**Câu hỏi tự vấn**: Bạn có muốn viết cái script trên mỗi lần deploy không? Làm sao đóng gói `/tmp/jail` để gửi cho đồng nghiệp? Làm sao version nó?

→ Đó chính là lý do Docker ra đời.

---

# MÀN 2 — Docker vào cuộc

## Lab 2.1 — Từ script thủ công sang một dòng lệnh

```bash
time docker run --rm --memory=200m --cpus=0.5 --hostname docker-container ubuntu:22.04 bash -c 'hostname; ps aux; ls /'
```

Một dòng. Chưa tới một giây (sau lần pull đầu). Toàn bộ Lab 1.6 gói gọn ở đây.

**Chứng minh Docker chỉ dùng đúng những primitive bạn vừa học**:

```bash
docker run -d --name inspect-me nginx
PID=$(docker inspect -f '{{.State.Pid}}' inspect-me)

# Xem container này dùng những namespace nào
sudo ls -l /proc/$PID/ns/
# → cgroup, ipc, mnt, net, pid, user, uts  — đúng danh sách bạn đã học

# So sánh với namespace của shell hiện tại
ls -l /proc/self/ns/
# → các inode number KHÁC nhau = khác namespace

docker rm -f inspect-me
```

---

## Lab 2.2 — Dockerize app Spring Boot đầu tiên (bản NGÂY THƠ)

Dùng project Module 1 của bạn. Viết Dockerfile theo bản năng:

```dockerfile
# Dockerfile.naive
FROM eclipse-temurin:17-jdk
WORKDIR /app
COPY . .
RUN ./mvnw package -DskipTests
CMD java -jar target/app.jar
```

```bash
time docker build -f Dockerfile.naive -t myapp:naive .
docker images myapp:naive
```

**Quan sát**:

```
REPOSITORY   TAG     SIZE
myapp        naive   912MB      ← gần 1GB cho một app vài MB!
```

Và build mất 3–5 phút.

**Thực hành — sửa MỘT dòng code rồi build lại**:

```bash
echo "// comment vo hai" >> src/main/java/.../SomeClass.java
time docker build -f Dockerfile.naive -t myapp:naive .
```

**Quan sát**: **Vẫn mất 3–5 phút.** Maven tải lại toàn bộ dependency từ đầu.

**💡 PLOT TWIST 6**:

Tại sao? Vì `COPY . .` đứng **trước** `RUN ./mvnw package`. Bạn sửa 1 byte trong `src/` → checksum của layer `COPY . .` đổi → layer đó invalidate → **mọi layer sau nó** phải build lại, kể cả việc tải 200MB dependency.

Docker cache theo **thứ tự tuyến tính**. Một layer hỏng, tất cả layer sau hỏng theo. Đây là điều khác biệt căn bản so với build tool thông thường.

---

# MÀN 3 — Chữa image béo và build chậm

## Lab 3.1 — Sắp xếp lại layer theo tần suất thay đổi

**Nguyên tắc**: *Thứ ít thay đổi để trên, thứ hay thay đổi để dưới.*

Với Spring Boot:
- `pom.xml` — thay đổi hiếm (vài tuần/lần)
- `src/` — thay đổi liên tục (vài phút/lần)

```dockerfile
# Dockerfile.cached
FROM eclipse-temurin:17-jdk
WORKDIR /app

COPY .mvn .mvn
COPY mvnw pom.xml ./
RUN ./mvnw dependency:go-offline -B      # ← layer này chỉ rebuild khi pom.xml đổi

COPY src src                              # ← layer này rebuild mỗi lần sửa code
RUN ./mvnw package -DskipTests -o

CMD java -jar target/app.jar
```

```bash
time docker build -f Dockerfile.cached -t myapp:cached .   # lần đầu vẫn lâu
echo "// them comment" >> src/main/java/.../SomeClass.java
time docker build -f Dockerfile.cached -t myapp:cached .   # lần 2
```

**Quan sát**: Lần 2 xuống còn ~20–40 giây. Log hiện `CACHED` ở bước `dependency:go-offline`.

**Câu hỏi tự vấn**: Vậy còn 900MB kia thì sao? Image production có cần Maven không? Có cần source code không? Có cần cả JDK không?

---

## Lab 3.2 — Multi-stage build

```dockerfile
# Dockerfile
FROM eclipse-temurin:17-jdk AS build
WORKDIR /app
COPY .mvn .mvn
COPY mvnw pom.xml ./
RUN ./mvnw dependency:go-offline -B
COPY src src
RUN ./mvnw package -DskipTests -o

FROM eclipse-temurin:17-jre AS runtime
WORKDIR /app
COPY --from=build /app/target/*.jar app.jar
EXPOSE 8080
ENTRYPOINT ["java","-jar","/app/app.jar"]
```

```bash
docker build -t myapp:multi .
docker images myapp
```

**Quan sát**:

```
myapp   naive    912MB
myapp   cached   912MB
myapp   multi    287MB     ← giảm 68%
```

**Kiểm chứng stage build đã biến mất**:

```bash
docker run --rm myapp:multi which mvn      # → không tìm thấy
docker run --rm myapp:multi ls /app        # → chỉ có app.jar, không có src/
```

**💡 PLOT TWIST 7 — dồn tiếp**:

Vẫn còn 287MB. Trong đó có gì? Cả một Ubuntu + shell + package manager + curl + wget...

```bash
docker run --rm myapp:multi bash -c "ls /bin | wc -l"    # ~150 binary bạn không cần
```

Mỗi binary là một **attack surface**. Nếu attacker RCE được vào app, họ có sẵn `curl`, `wget`, `sh` để tải payload về. Thử distroless:

```dockerfile
FROM gcr.io/distroless/java17-debian12
COPY --from=build /app/target/*.jar /app.jar
ENTRYPOINT ["/app.jar"]
```

```bash
docker run --rm myapp:distroless sh    # → không có shell, không exec được
```

Attacker vào được cũng không có gì để dùng. Đánh đổi: bạn cũng không debug bằng `docker exec` được (phải dùng ephemeral debug container).

---

## Lab 3.3 — Cú twist về signal

**Thực hành**:

```bash
# Cách A: shell form
docker run -d --name shell-form alpine sh -c "sleep 1000; echo xong"
time docker stop shell-form

# Cách B: exec form
docker run -d --name exec-form alpine sleep 1000
time docker stop exec-form
```

**Quan sát**:

```
# Cách A
real    0m10.4s      ← MƯỜI GIÂY
# Cách B
real    0m0.5s
```

**💡 PLOT TWIST 8**:

Với shell form, PID 1 trong container là `/bin/sh`, không phải `sleep`. `docker stop` gửi `SIGTERM` tới PID 1 → `sh` nhận nhưng **không forward** cho con → không ai chết → Docker đợi 10 giây timeout → `SIGKILL`.

**Hệ quả thật sự trong production**:
- App Spring Boot của bạn **không chạy được graceful shutdown**.
- Request đang xử lý bị cắt giữa chừng.
- Connection pool không đóng sạch → DB giữ connection zombie.
- Mỗi lần deploy, mỗi pod mất 10 giây → deploy 50 pod = 8 phút chờ vô ích.

**Kiểm chứng**:

```bash
docker run -d --name pid1-test alpine sh -c "sleep 1000; echo xong"
docker exec pid1-test ps aux
```

```
PID   USER   COMMAND
1     root   sh -c sleep 1000; echo xong    ← PID 1 là sh
7     root   sleep 1000                      ← app thật là con
```

**Quy tắc vàng**: `ENTRYPOINT ["java","-jar","app.jar"]` — luôn dùng **exec form** (dạng JSON array).

```bash
docker rm -f shell-form exec-form pid1-test
```

---

## Lab 3.4 — Secret bị chôn trong layer

**Thực hành — làm sai có chủ đích**:

```dockerfile
# Dockerfile.leak
FROM alpine
RUN echo "DB_PASSWORD=SieuMatKhau123" > /secret.env
RUN rm /secret.env         # "xoá rồi, an toàn nhé?"
CMD ["sleep","1000"]
```

```bash
docker build -f Dockerfile.leak -t leaky .
docker run --rm leaky ls /secret.env     # → No such file. Có vẻ ổn?
```

**Bây giờ đào layer**:

```bash
mkdir -p /tmp/dig && cd /tmp/dig
docker save leaky -o leaky.tar
tar -xf leaky.tar
# Tìm trong mọi layer
for f in blobs/sha256/*; do
  tar -tf "$f" 2>/dev/null | grep -q "secret.env" && echo "TÌM THẤY trong: $f" && tar -xOf "$f" secret.env 2>/dev/null
done
```

**Quan sát**:

```
TÌM THẤY trong: blobs/sha256/abc123...
DB_PASSWORD=SieuMatKhau123
```

**💡 PLOT TWIST 9**:

`RUN rm` chỉ tạo **whiteout file** ở layer trên (nhớ Lab 1.5?). Dữ liệu gốc vẫn nằm nguyên ở layer dưới. **Bất kỳ ai pull được image đều đọc được secret.**

Đây là cách hàng loạt AWS key bị lộ qua Docker Hub. Kiểm tra image công ty bạn ngay hôm nay.

**Cách đúng**:
1. Không bao giờ đưa secret vào build stage
2. Nếu bắt buộc (VD: private Maven repo): dùng BuildKit secret mount

```dockerfile
# syntax=docker/dockerfile:1
RUN --mount=type=secret,id=mvnsettings \
    ./mvnw -s /run/secrets/mvnsettings package
```
```bash
DOCKER_BUILDKIT=1 docker build --secret id=mvnsettings,src=$HOME/.m2/settings.xml .
```
Secret được mount tạm, **không tạo layer**.

3. Runtime secret: inject qua env (`-e`), không bao giờ `ENV` trong Dockerfile.

```bash
cd ~ && rm -rf /tmp/dig && docker rmi leaky
```

---

# MÀN 4 — App cần Database

## Lab 4.1 — Nỗi đau: localhost không phải localhost

```bash
docker run -d --name db \
  -e POSTGRES_PASSWORD=secret \
  -e POSTGRES_DB=appdb \
  postgres:16

docker run -d --name backend \
  -e DB_URL="jdbc:postgresql://localhost:5432/appdb" \
  myapp:multi

docker logs backend
```

**Quan sát**:

```
Connection to localhost:5432 refused
```

**💡 PLOT TWIST 10**:

`localhost` **bên trong container** là chính container đó, không phải host, không phải container khác. Mỗi container có **network namespace riêng** (Lab 1.3!) → có `lo` riêng.

**Thử dùng IP**:

```bash
docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' db
# → 172.17.0.2

docker rm -f backend
docker run -d --name backend -e DB_URL="jdbc:postgresql://172.17.0.2:5432/appdb" myapp:multi
docker logs backend    # → kết nối được!
```

**Nhưng đây là giải pháp tồi**. Chứng minh:

```bash
docker restart db
docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' db
# → có thể đổi thành 172.17.0.4
```

IP container **không ổn định**. Hardcode IP = quả bom hẹn giờ.

---

## Lab 4.2 — Twist về DNS: default bridge lừa bạn

**Thử dùng tên container**:

```bash
docker rm -f backend
docker run --rm alpine ping -c1 db
```

**Quan sát**:

```
ping: bad address 'db'
```

**Ơ? Ai cũng bảo container gọi nhau bằng tên mà?**

**💡 PLOT TWIST 11 — cú twist khiến rất nhiều người mất cả buổi debug**:

**Default bridge network (`docker0`) KHÔNG có DNS resolution.** Chỉ **user-defined bridge** mới có.

**Chứng minh**:

```bash
docker network create appnet

docker rm -f db
docker run -d --name db --network appnet \
  -e POSTGRES_PASSWORD=secret -e POSTGRES_DB=appdb postgres:16

docker run --rm --network appnet alpine ping -c1 db
```

```
PING db (172.18.0.2): 56 data bytes
64 bytes from 172.18.0.2: seq=0 ttl=64 time=0.089 ms    ← HOẠT ĐỘNG
```

**Tại sao?** Xem DNS server bên trong:

```bash
docker run --rm --network appnet alpine cat /etc/resolv.conf
# nameserver 127.0.0.11        ← DNS embedded của Docker
```

Docker chạy một DNS server nhỏ ở `127.0.0.11` trong mỗi container thuộc user-defined network, tự động map tên container/alias → IP hiện tại. IP đổi thì DNS tự cập nhật.

**Quy tắc**: **Luôn tạo user-defined network.** Đừng bao giờ dùng default bridge cho app thật.

---

## Lab 4.3 — Mổ xẻ đường mạng

Nhìn tận mắt cặp veth mà Docker tạo:

```bash
docker run -d --name web --network appnet nginx

# Trên host: xem bridge
ip link show type bridge
brctl show 2>/dev/null || bridge link

# Tìm veth của container
PID=$(docker inspect -f '{{.State.Pid}}' web)
sudo nsenter -t $PID -n ip addr
# → eth0@if12   ← số 12 là index của đầu veth bên host

ip link | grep -A1 "^12:"
# → veth_xxx@if11, master br-xxxxx   ← cắm vào bridge của appnet
```

**Xem iptables khi publish port**:

```bash
docker run -d --name web2 --network appnet -p 8080:80 nginx
sudo iptables -t nat -L DOCKER -n | grep 8080
# → DNAT tcp dpt:8080 to:172.18.0.3:80
```

**💡 PLOT TWIST 12**:

Port publishing = **một rule iptables DNAT**. Không hơn. Điều này có hệ quả:
- Rule này chỉ tồn tại **trên host đó**. Host khác không biết gì.
- Một port host chỉ map được cho **một** container. (Ghi nhớ — Màn 6 sẽ nổ vì điều này.)
- Docker tự viết iptables → có thể **bypass UFW firewall của bạn**. Bạn `ufw deny 8080` nhưng `-p 8080:80` vẫn mở toang ra internet. Đây là lỗi bảo mật rất phổ biến.

**Kiểm chứng bypass UFW** (nếu có ufw):

```bash
sudo ufw deny 8080
curl http://<IP_public_cua_ban>:8080     # → vẫn truy cập được!
```

Fix: publish bind vào localhost `-p 127.0.0.1:8080:80`, hoặc dùng `DOCKER_OPTS="--iptables=false"` + tự quản lý (phức tạp).

```bash
docker rm -f web web2
```

---

# MÀN 5 — Data biến mất

## Lab 5.1 — Nỗi đau

```bash
docker exec -it db psql -U postgres -d appdb -c \
  "CREATE TABLE users(id serial, name text); INSERT INTO users(name) VALUES ('ManhNK');"

docker exec -it db psql -U postgres -d appdb -c "SELECT * FROM users;"
# → 1 | ManhNK

# Container crash / cần update image / restart host
docker rm -f db
docker run -d --name db --network appnet -e POSTGRES_PASSWORD=secret -e POSTGRES_DB=appdb postgres:16
sleep 5
docker exec -it db psql -U postgres -d appdb -c "SELECT * FROM users;"
```

**Quan sát**:

```
ERROR: relation "users" does not exist
```

**Data bốc hơi.** Bạn đã biết tại sao từ Lab 1.5: `docker rm` xoá **upper layer** của OverlayFS.

---

## Lab 5.2 — Volume

```bash
docker volume create pgdata
docker rm -f db
docker run -d --name db --network appnet \
  -v pgdata:/var/lib/postgresql/data \
  -e POSTGRES_PASSWORD=secret -e POSTGRES_DB=appdb postgres:16
sleep 5

docker exec -it db psql -U postgres -d appdb -c \
  "CREATE TABLE users(id serial, name text); INSERT INTO users(name) VALUES ('ManhNK');"

# Bây giờ xoá container hoàn toàn
docker rm -f db

# Tạo lại, gắn cùng volume
docker run -d --name db --network appnet -v pgdata:/var/lib/postgresql/data \
  -e POSTGRES_PASSWORD=secret -e POSTGRES_DB=appdb postgres:16
sleep 5
docker exec -it db psql -U postgres -d appdb -c "SELECT * FROM users;"
# → 1 | ManhNK    ← SỐNG SÓT
```

**Nhìn tận mắt volume**:

```bash
docker volume inspect pgdata
sudo ls /var/lib/docker/volumes/pgdata/_data
```

**💡 PLOT TWIST 13 — cú twist định mệnh cho toàn bộ hành trình còn lại**:

Nhìn kỹ đường dẫn: `/var/lib/docker/volumes/pgdata/_data`

Nó nằm **trên ổ đĩa của host này**.

Nghĩa là: nếu bạn có 3 server và container `db` chạy trên server-1, thì:
- Nó **không thể** chuyển sang server-2 mà vẫn giữ data.
- Server-1 chết → data chết theo (trừ khi có backup).
- Không có khái niệm "storage đi theo container".

Đây chính là bài toán mà Kubernetes phải phát minh ra cả một hệ thống (`PersistentVolume`, `StorageClass`, `CSI`) để giải quyết. Hãy ghi nhớ nỗi đau này — Màn 10 sẽ quay lại.

---

# MÀN 6 — Compose và cú sốc scale

## Lab 6.1 — Từ 30 flag xuống 1 file

Lệnh chạy stack hiện tại của bạn:

```bash
docker network create appnet
docker volume create pgdata
docker run -d --name db --network appnet -v pgdata:/var/lib/postgresql/data \
  -e POSTGRES_PASSWORD=... -e POSTGRES_DB=... --memory=512m --restart=always postgres:16
docker run -d --name backend --network appnet -p 8080:8080 \
  -e DB_URL=... -e DB_PASSWORD=... --memory=512m --restart=always myapp:multi
```

Khó nhớ, khó version, khó chia sẻ. Chuyển sang declarative:

```yaml
# compose.yml
services:
  db:
    image: postgres:16
    environment:
      POSTGRES_PASSWORD: ${DB_PASSWORD}
      POSTGRES_DB: appdb
    volumes:
      - pgdata:/var/lib/postgresql/data
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U postgres"]
      interval: 5s
      timeout: 3s
      retries: 5
    deploy:
      resources:
        limits: {memory: 512M}

  backend:
    build: .
    environment:
      DB_URL: jdbc:postgresql://db:5432/appdb
      DB_PASSWORD: ${DB_PASSWORD}
    depends_on:
      db:
        condition: service_healthy
    ports:
      - "8080:8080"
    healthcheck:
      test: ["CMD","curl","-f","http://localhost:8080/actuator/health"]
      interval: 10s

volumes:
  pgdata:
```

```bash
echo "DB_PASSWORD=SieuMatKhau" > .env
echo ".env" >> .gitignore          # ← QUAN TRỌNG
docker compose up -d
docker compose ps
```

**Thực hành — thấy giá trị của healthcheck + depends_on**:

```bash
docker compose down
docker compose up   # để ở foreground, quan sát log
```

Backend **đợi** đến khi `pg_isready` pass mới khởi động. So sánh với việc bỏ healthcheck: backend start trước, kết nối DB fail, crash, restart loop.

---

## Lab 6.2 — Cú sốc

Traffic tăng. Scale backend lên 3:

```bash
docker compose up -d --scale backend=3
```

**Quan sát**:

```
Error response from daemon: driver failed programming external connectivity on
endpoint lab-backend-2: Bind for 0.0.0.0:8080 failed: port is already allocated
```

**💡 PLOT TWIST 14**:

Bạn đã biết lý do từ Lab 4.3: **port publishing là một rule iptables DNAT, và một port host chỉ trỏ được tới một container.**

Không phải bug. Đây là **giới hạn kiến trúc**.

**Thử bỏ `ports:` đi**:

```yaml
  backend:
    build: .
    # ports:              ← xoá đi
    expose:
      - "8080"
```

```bash
docker compose up -d --scale backend=3
docker compose ps
# → 3 container chạy ngon lành
```

**Nhưng bây giờ**:

```bash
curl http://localhost:8080
# → Connection refused
```

**Bạn có 3 instance nhưng không ai vào được.** Bạn vừa đánh đổi khả năng scale lấy khả năng truy cập.

**Câu hỏi tự vấn**: Cần một thứ đứng trước, nhận traffic từ ngoài, phân phối vào 3 backend. Thứ đó tên là gì?

---

# MÀN 7 — Load balancer, và bi kịch của nó

## Lab 7.1 — Dựng nginx làm LB

```nginx
# nginx.conf
events {}
http {
  upstream backend_pool {
    server backend:8080;      # Docker DNS trả về nhiều IP → round-robin
  }
  server {
    listen 80;
    location / {
      proxy_pass http://backend_pool;
      proxy_set_header Host $host;
    }
  }
}
```

```yaml
  lb:
    image: nginx:1.25-alpine
    volumes:
      - ./nginx.conf:/etc/nginx/nginx.conf:ro
    ports:
      - "80:80"
    depends_on:
      - backend
```

```bash
docker compose up -d --scale backend=3
for i in $(seq 1 9); do curl -s localhost/whoami; done
```

Nếu app trả về hostname, bạn sẽ thấy request được chia đều 3 container. **Hoạt động!**

---

## Lab 7.2 — Bi kịch

Traffic tăng nữa, scale lên 6:

```bash
docker compose up -d --scale backend=6
for i in $(seq 1 12); do curl -s localhost/whoami; done
```

**Quan sát**: Vẫn chỉ thấy **3 hostname cũ**. 3 container mới **không nhận được request nào**.

**💡 PLOT TWIST 15**:

Nginx **resolve DNS một lần lúc khởi động** và cache vĩnh viễn với cú pháp `upstream` mặc định. Container mới sinh ra sau đó, nginx không biết.

**Tệ hơn — thử giết một container**:

```bash
docker kill $(docker compose ps -q backend | head -1)
for i in $(seq 1 9); do curl -s -o /dev/null -w "%{http_code}\n" localhost/; done
```

**Quan sát**: Cứ 3 request thì 1 request trả `502 Bad Gateway`. Nginx vẫn gửi traffic tới container đã chết.

**Bạn có 3 lựa chọn, cả 3 đều tệ**:

1. **Reload nginx mỗi lần scale**: `docker compose exec lb nginx -s reload` — thủ công, dễ quên, không tự động khi container crash.
2. **Dùng `resolver` + biến** (nginx re-resolve DNS):
   ```nginx
   resolver 127.0.0.11 valid=10s;
   set $upstream backend;
   proxy_pass http://$upstream:8080;
   ```
   Đỡ hơn, nhưng vẫn có cửa sổ 10 giây gửi traffic vào container chết. Và không có health check chủ động.
3. **Dựng service discovery riêng** (Consul + consul-template, hoặc Traefik với Docker provider) — thêm một hệ thống nữa phải vận hành.

**Nhận ra vấn đề cốt lõi chưa?**

Bạn đang cần một thứ **liên tục theo dõi**: container nào đang sống, container nào healthy, và **tự động cập nhật** bảng định tuyến. Bạn đang cần một **control loop**.

Ghi nhớ từ khoá này. Nó là trái tim của Kubernetes.

---

# MÀN 8 — Deploy không downtime, và giới hạn cuối cùng của một host

## Lab 8.1 — Đo downtime khi deploy

```bash
# Terminal 1: bắn request liên tục
while true; do
  curl -s -o /dev/null -w "%{http_code} " localhost/
  sleep 0.2
done

# Terminal 2: deploy version mới
docker compose up -d --build backend
```

**Quan sát ở Terminal 1**:

```
200 200 200 502 502 502 502 502 502 502 502 200 200 200
                    ↑ ~15-30 giây downtime
```

Compose kill hết container cũ rồi mới start container mới. Với Spring Boot khởi động 20 giây → 20 giây khách hàng thấy lỗi.

---

## Lab 8.2 — Rolling update thủ công

Bạn tự viết script:

```bash
#!/bin/bash
# rolling-deploy.sh
docker compose build backend
OLD_IDS=$(docker compose ps -q backend)

# Scale gấp đôi (container mới dùng image mới)
docker compose up -d --scale backend=6 --no-recreate

# Đợi container mới healthy
echo "Đợi container mới sẵn sàng..."
sleep 30      # ← đoán mò, không biết chính xác khi nào xong

# Giết container cũ
for id in $OLD_IDS; do
  docker stop $id && docker rm $id
  docker compose exec lb nginx -s reload   # nhớ reload LB
  sleep 5
done
```

**Chạy thử và quan sát Terminal 1**. Downtime giảm nhưng:

**💡 PLOT TWIST 16 — những thứ script này KHÔNG làm được**:

- `sleep 30` là **đoán mò**. App khởi động chậm hơn → vẫn downtime. Nhanh hơn → lãng phí thời gian.
- Nếu version mới **crash lúc khởi động**, script vẫn hồn nhiên giết hết container cũ → **sập toàn bộ production**.
- Không có rollback tự động.
- Không biết phân biệt "container đã start" và "app đã sẵn sàng nhận traffic" (JVM warmup, connection pool, cache).
- Không kiểm soát được "tối đa bao nhiêu instance được down cùng lúc".
- Reload nginx mỗi bước → race condition.

Bạn đang tự viết lại — một cách tồi hơn — thứ mà Kubernetes gọi là **Deployment với readinessProbe, maxSurge, maxUnavailable và tự động rollback**.

---

## Lab 8.3 — Giới hạn tuyệt đối

**Thực hành — mô phỏng host chết**:

```bash
# Cách an toàn: dừng docker daemon
sudo systemctl stop docker

# Terminal 1 (đang bắn request):
curl: (7) Failed to connect to localhost port 80: Connection refused
```

**Mọi thứ chết. 100%.**

```bash
sudo systemctl start docker
docker compose up -d
```

**💡 PLOT TWIST 17 — cú twist kết thúc kỷ nguyên single-host**:

Không có bất kỳ cấu hình Compose nào cứu được điều này. `restart: always` chỉ restart container **trên chính host đó**. Host chết là hết.

Và những giới hạn khác, tất cả đều quy về **một host**:

| Bạn muốn | Thực tế trên 1 host |
|---|---|
| Scale lên 100 instance | Hết RAM/CPU của host |
| Host chết vẫn phục vụ | Không thể |
| Rolling update an toàn | Tự viết script mong manh |
| LB tự biết instance mới | Tự dựng Consul/Traefik |
| Update kernel không downtime | Không thể |
| Nhiều team dùng chung, cách ly | Không có namespace/quota |
| Storage đi theo container | Volume dính chặt host |

**Kết luận Màn 8**: Bạn cần **nhiều host được điều phối như một**. Bạn cần orchestrator.

---

# MÀN 9 — Swarm: nếm thử orchestration

Trước khi vào K8s, hãy nếm Swarm — nó nhẹ, cú pháp gần Compose, và cho bạn thấy chính xác orchestration giải quyết gì.

## Lab 9.1 — Cluster 3 node bằng Docker-in-Docker

```bash
# Tạo 3 "máy ảo" bằng chính docker
for i in 1 2 3; do
  docker run -d --privileged --name node$i --hostname node$i \
    -v /lib/modules:/lib/modules docker:24-dind
done
sleep 10

# Init swarm trên node1
docker exec node1 docker swarm init --advertise-addr $(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' node1)

# Lấy token và join
TOKEN=$(docker exec node1 docker swarm join-token -q worker)
IP1=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' node1)
for i in 2 3; do
  docker exec node$i docker swarm join --token $TOKEN $IP1:2377
done

docker exec node1 docker node ls
```

**Quan sát**: 3 node trong một cluster.

## Lab 9.2 — Những nỗi đau vừa được chữa

```bash
docker exec node1 docker service create --name web --replicas 6 -p 80:80 nginx
docker exec node1 docker service ps web
```

**Quan sát**: 6 replica **tự phân bổ** lên 3 node. Và:

```bash
# Truy cập qua BẤT KỲ node nào cũng được — routing mesh
docker exec node2 wget -qO- localhost | head -3
docker exec node3 wget -qO- localhost | head -3
```

**Self-healing**:

```bash
# Giết 2 container thủ công trên node2
docker exec node2 docker kill $(docker exec node2 docker ps -q | head -2)
sleep 5
docker exec node1 docker service ps web | grep Running | wc -l
# → vẫn 6. Swarm tự tạo lại.
```

**Node chết**:

```bash
docker stop node3
sleep 30
docker exec node1 docker service ps web
```

**Quan sát**: Các task trên node3 chuyển sang `Shutdown`, và **task mới được tạo trên node1/node2**. Vẫn đủ 6 replica.

**Rolling update thật sự**:

```bash
docker exec node1 docker service update --image nginx:1.26-alpine \
  --update-parallelism 2 --update-delay 10s web
docker exec node1 docker service ps web
```

Cập nhật 2 replica một lúc, chờ 10 giây, tiếp tục. Không downtime.

**Bạn vừa thấy 5 nỗi đau lớn nhất của Màn 6-8 tan biến.**

---

## Lab 9.3 — Vậy tại sao thế giới chọn K8s?

**💡 PLOT TWIST 18**:

Swarm giải quyết được ~70% vấn đề, đơn giản hơn K8s rất nhiều. Nhưng nó thiếu **khả năng mở rộng của chính hệ thống**:

| Nhu cầu thật trong production | Swarm | K8s |
|---|---|---|
| Auto-scale theo CPU/metric | Không có HPA | HPA, VPA, KEDA |
| Dynamic storage provisioning | Rất hạn chế | StorageClass + CSI |
| Định nghĩa resource type riêng | Không | CRD + Operator |
| Cron job | Không native | CronJob |
| Batch job có retry | Không | Job |
| Network policy (firewall giữa service) | Không | NetworkPolicy |
| RBAC chi tiết | Rất cơ bản | RBAC đầy đủ |
| Ecosystem (Helm, ArgoCD, Istio, Prometheus Operator) | Gần như không | Khổng lồ |
| Cloud managed | Không | EKS/GKE/AKS |

Điểm chí mạng: **CRD (Custom Resource Definition)**. K8s cho phép bạn *mở rộng chính API của nó*. Muốn quản lý Postgres như một resource K8s? Cài Postgres Operator. Muốn quản lý certificate? cert-manager. Muốn GitOps? ArgoCD.

Swarm là một sản phẩm đóng. K8s là một **nền tảng để xây nền tảng**. Đó là lý do ecosystem đổ về K8s và Swarm dần bị bỏ rơi.

```bash
docker rm -f node1 node2 node3
```

---

# MÀN 10 — Kubernetes

## Lab 10.1 — Dựng cluster local

```bash
# Cài kind
curl -Lo ./kind https://kind.sigs.k8s.io/dl/latest/kind-linux-amd64
chmod +x ./kind && sudo mv ./kind /usr/local/bin/

# Cài kubectl
curl -LO "https://dl.k8s.io/release/$(curl -Ls https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
chmod +x kubectl && sudo mv kubectl /usr/local/bin/
```

```yaml
# kind-config.yaml
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
nodes:
  - role: control-plane
    extraPortMappings:
      - containerPort: 30080
        hostPort: 8080
  - role: worker
  - role: worker
```

```bash
kind create cluster --name lab --config kind-config.yaml
kubectl get nodes
```

**Nhìn "dưới nắp"**:

```bash
docker ps    # → mỗi K8s node chính là một container Docker!
kubectl get pods -n kube-system
```

Bạn sẽ thấy `etcd`, `kube-apiserver`, `kube-scheduler`, `kube-controller-manager`, `coredns`, `kindnet` — đúng kiến trúc trong tài liệu lý thuyết.

---

## Lab 10.2 — Nỗi đau "self-healing" được chữa

```bash
# Load image local vào cluster
kind load docker-image myapp:multi --name lab
```

```yaml
# deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: backend
spec:
  replicas: 3
  selector:
    matchLabels: {app: backend}
  template:
    metadata:
      labels: {app: backend}
    spec:
      containers:
        - name: backend
          image: myapp:multi
          imagePullPolicy: IfNotPresent
          ports: [{containerPort: 8080}]
          resources:
            requests: {memory: "256Mi", cpu: "200m"}
            limits:   {memory: "512Mi", cpu: "500m"}
```

```bash
kubectl apply -f deployment.yaml
kubectl get pods -o wide -w
```

**Quan sát**: 3 pod, **phân bổ tự động lên các worker node**.

**Thử phá hoại**:

```bash
kubectl delete pod $(kubectl get pods -l app=backend -o name | head -1)
kubectl get pods -w
```

**Quan sát**: Pod bị xoá → **pod mới xuất hiện ngay lập tức**. Bạn không ra lệnh tạo. Controller tự làm.

**💡 PLOT TWIST 19 — điểm khác biệt tư duy lớn nhất**:

Bạn không nói "hãy tạo container". Bạn nói **"tôi muốn luôn có 3 pod"**. Có một vòng lặp chạy không ngừng, so sánh *mong muốn* với *thực tế*, và tự động điều chỉnh.

Đây chính là **control loop** mà bạn đã nhận ra mình cần ở cuối Lab 7.2 — nhưng ở đây nó là nguyên lý nền tảng của **toàn bộ hệ thống**, không phải một tính năng.

**Nhìn thấy control loop hoạt động**:

```bash
kubectl get events --sort-by='.lastTimestamp' | tail -10
# → ReplicaSet ... Created pod: backend-xxxxx
```

---

## Lab 10.3 — Node chết (đỉnh điểm của hành trình)

Nhớ Lab 8.3 không? Host chết = mất tất cả. Bây giờ:

```bash
# Xem pod đang ở node nào
kubectl get pods -o wide

# GIẾT MỘT NODE
docker stop lab-worker

# Quan sát
kubectl get nodes -w      # lab-worker → NotReady (mất ~40s)
kubectl get pods -o wide -w
```

**Quan sát**: Sau khoảng 5 phút (default `pod-eviction-timeout`), pod trên node chết được **tạo lại trên node còn sống**. Service vẫn phục vụ suốt.

```bash
docker start lab-worker    # node quay lại, tự join cluster
```

**Đây là thứ mà không có cấu hình Docker Compose nào làm được.**

---

## Lab 10.4 — Service: chữa nỗi đau LB ở Màn 7

```yaml
# service.yaml
apiVersion: v1
kind: Service
metadata:
  name: backend
spec:
  selector: {app: backend}
  ports:
    - port: 8080
      targetPort: 8080
```

```bash
kubectl apply -f service.yaml
kubectl get svc backend
kubectl get endpoints backend
```

**Quan sát**: `ENDPOINTS` liệt kê IP của cả 3 pod. Bây giờ scale:

```bash
kubectl scale deployment backend --replicas=6
kubectl get endpoints backend
```

**ENDPOINTS tự động có 6 IP.** Không reload gì cả.

**Giết một pod**:

```bash
kubectl delete pod <ten-pod>
kubectl get endpoints backend
```

**IP của pod chết biến mất khỏi endpoints NGAY LẬP TỨC**, không có request nào bị route vào nó.

**💡 PLOT TWIST 20**:

So sánh với Lab 7.2 (nginx cache DNS, gửi traffic vào container chết, phải reload thủ công): K8s có một controller **liên tục watch** pod nào có label `app=backend` và đang `Ready`, cập nhật endpoints, kube-proxy cập nhật iptables/IPVS.

Đây **vẫn là control loop**. Bạn bắt đầu thấy pattern chưa? K8s về bản chất là **một tập hợp các control loop**, mỗi loop lo một việc.

---

## Lab 10.5 — Probe: chữa `sleep 30` đoán mò

```yaml
        containers:
        - name: backend
          image: myapp:multi
          startupProbe:                     # Cho app khởi động chậm (JVM)
            httpGet: {path: /actuator/health, port: 8080}
            failureThreshold: 30
            periodSeconds: 5                # → tối đa 150s để khởi động
          readinessProbe:                   # "Sẵn sàng nhận traffic chưa?"
            httpGet: {path: /actuator/health/readiness, port: 8080}
            periodSeconds: 5
          livenessProbe:                    # "Còn sống không? Chết thì restart"
            httpGet: {path: /actuator/health/liveness, port: 8080}
            periodSeconds: 10
```

**Ba probe, ba mục đích khác nhau** — đây là chỗ nhiều người nhầm:

| Probe | Fail thì sao | Dùng khi |
|---|---|---|
| `startupProbe` | Kill pod, bắt đầu lại | App khởi động lâu (Spring Boot!) |
| `readinessProbe` | **Gỡ khỏi Service endpoints** (không kill) | App tạm quá tải, mất kết nối DB |
| `livenessProbe` | **Kill container**, restart | App deadlock, treo |

**💡 PLOT TWIST 21 — cái bẫy chết người**:

Nếu bạn set `livenessProbe` trỏ vào endpoint có kiểm tra kết nối DB, và DB tạm chết → **tất cả pod bị restart liên tục** → cascade failure, hệ thống không bao giờ hồi phục ngay cả khi DB đã sống lại.

Quy tắc: **liveness chỉ kiểm tra process của chính nó**, readiness mới kiểm tra dependency.

**Thực hành cái bẫy**:

```bash
kubectl apply -f deployment.yaml
# Giả lập DB chết, xem pod restart loop
kubectl get pods -w
# RESTARTS: 0 → 1 → 2 → 3 → CrashLoopBackOff
```

---

## Lab 10.6 — Rolling update thật sự (chữa Lab 8.2)

```yaml
spec:
  strategy:
    type: RollingUpdate
    rollingUpdate:
      maxSurge: 1           # thêm tối đa 1 pod
      maxUnavailable: 0     # KHÔNG được có pod nào down
```

```bash
# Terminal 1: bắn request
kubectl run curl-loop --image=curlimages/curl --restart=Never -- \
  sh -c 'while true; do curl -s -o /dev/null -w "%{http_code} " backend:8080; sleep 0.2; done'
kubectl logs -f curl-loop

# Terminal 2: deploy version mới
kubectl set image deployment/backend backend=myapp:v2
kubectl rollout status deployment/backend
```

**Quan sát Terminal 1**: `200 200 200 200 200 ...` — **không một lỗi nào**.

**Thử deploy version lỗi**:

```bash
kubectl set image deployment/backend backend=myapp:khong-ton-tai
kubectl rollout status deployment/backend --timeout=60s
kubectl get pods
```

**Quan sát**: Pod mới `ImagePullBackOff`, nhưng **pod cũ vẫn chạy nguyên vẹn**. Rollout dừng lại, production **không sập**.

```bash
kubectl rollout undo deployment/backend
kubectl rollout history deployment/backend
```

**So sánh với script `rolling-deploy.sh` ở Lab 8.2** — script đó sẽ giết hết pod cũ và làm sập production. Đây là khác biệt giữa "tự viết" và "hệ thống được thiết kế cho việc đó".

---

## Lab 10.7 — Config & Secret (chữa `.env` ở Màn 6)

```bash
kubectl create configmap app-config \
  --from-literal=SPRING_PROFILES_ACTIVE=production \
  --from-literal=LOG_LEVEL=INFO

kubectl create secret generic db-secret \
  --from-literal=DB_PASSWORD=SieuMatKhau
```

```yaml
          envFrom:
            - configMapRef: {name: app-config}
            - secretRef: {name: db-secret}
```

**💡 PLOT TWIST 22 — Secret KHÔNG được mã hoá**:

```bash
kubectl get secret db-secret -o jsonpath='{.data.DB_PASSWORD}' | base64 -d
# → SieuMatKhau
```

`Secret` chỉ là **base64**, không phải encryption. Ai có quyền `get secret` là đọc được. Mặc định etcd cũng lưu plaintext.

Cần thêm:
- Bật **encryption at rest** cho etcd
- **RBAC** giới hạn ai được đọc secret nào
- Hoặc dùng **External Secrets Operator** + Vault/AWS Secrets Manager
- Hoặc **Sealed Secrets** nếu muốn commit vào Git

Đây là ví dụ cho thấy: K8s cho bạn **primitives**, còn **security posture là việc của bạn**.

---

## Lab 10.8 — Storage (chữa PLOT TWIST 13)

Nhớ nỗi đau volume dính chặt host chứ?

```yaml
# statefulset-db.yaml
apiVersion: apps/v1
kind: StatefulSet
metadata: {name: postgres}
spec:
  serviceName: postgres
  replicas: 1
  selector: {matchLabels: {app: postgres}}
  template:
    metadata: {labels: {app: postgres}}
    spec:
      containers:
        - name: postgres
          image: postgres:16
          env:
            - name: POSTGRES_PASSWORD
              valueFrom: {secretKeyRef: {name: db-secret, key: DB_PASSWORD}}
          volumeMounts:
            - name: data
              mountPath: /var/lib/postgresql/data
              subPath: pgdata
  volumeClaimTemplates:
    - metadata: {name: data}
      spec:
        accessModes: ["ReadWriteOnce"]
        resources: {requests: {storage: 5Gi}}
```

```bash
kubectl apply -f statefulset-db.yaml
kubectl get pvc,pv
```

**Quan sát**: PVC được tạo, PV **tự động provision** (dynamic provisioning qua StorageClass). Bạn không tạo disk thủ công.

**Trên cloud thật**: `StorageClass` sẽ gọi CSI driver tạo một EBS volume/GCE PD. Pod chuyển sang node khác → K8s **tự detach khỏi node cũ, attach vào node mới**. Storage đi theo pod.

**💡 PLOT TWIST 23 — nhưng vẫn có giới hạn**:

`ReadWriteOnce` nghĩa là volume chỉ mount được vào **một node** tại một thời điểm. Muốn nhiều pod cùng ghi (VD: shared upload folder) cần `ReadWriteMany` → cần NFS/CephFS/EFS, không phải block storage.

Và câu hỏi lớn hơn: **có nên chạy database trong K8s không?** Đây là tranh cãi lớn. Nhiều team chọn dùng managed DB (RDS, Cloud SQL) và chỉ chạy stateless workload trong K8s. Trade-off: vận hành đơn giản hơn vs. vendor lock-in và chi phí.

---

## Lab 10.9 — Auto-scaling

```bash
# Cài metrics-server (kind cần --kubelet-insecure-tls)
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml
kubectl patch deployment metrics-server -n kube-system --type='json' \
  -p='[{"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--kubelet-insecure-tls"}]'
sleep 30
kubectl top nodes
```

```bash
kubectl autoscale deployment backend --cpu-percent=50 --min=2 --max=15
kubectl get hpa -w
```

**Tạo tải**:

```bash
kubectl run load --image=busybox --restart=Never -- \
  sh -c 'while true; do wget -q -O- http://backend:8080/ ; done'
```

**Quan sát**: CPU tăng → `REPLICAS` tự động tăng 2 → 4 → 8. Xoá pod load → sau ~5 phút (stabilization window) tự scale xuống.

Đây là thứ hoàn toàn không tồn tại ở Compose lẫn Swarm.

---

## Lab 10.10 — Network Policy: firewall giữa các pod

**Mặc định K8s cho phép MỌI pod nói chuyện với MỌI pod.** Kiểm chứng:

```bash
kubectl run attacker --image=busybox --restart=Never -- sleep 3600
kubectl exec attacker -- wget -qO- --timeout=3 postgres:5432
# → kết nối được tới DB!
```

Một pod bị compromise → truy cập được toàn bộ hệ thống.

```yaml
# netpol.yaml — chỉ backend được nói chuyện với postgres
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: {name: db-allow-backend-only}
spec:
  podSelector: {matchLabels: {app: postgres}}
  policyTypes: [Ingress]
  ingress:
    - from:
        - podSelector: {matchLabels: {app: backend}}
      ports:
        - {protocol: TCP, port: 5432}
```

**💡 PLOT TWIST 24**:

```bash
kubectl apply -f netpol.yaml
kubectl exec attacker -- wget -qO- --timeout=3 postgres:5432
# → trên kind với kindnet: VẪN KẾT NỐI ĐƯỢC
```

**NetworkPolicy chỉ là một khai báo — nó cần CNI plugin hỗ trợ mới có hiệu lực.** `kindnet` (mặc định của kind) và `flannel` **không** enforce NetworkPolicy. Bạn cần Calico, Cilium, hoặc Weave.

```bash
kind delete cluster --name lab
kind create cluster --name lab --config kind-config.yaml   # thêm: disableDefaultCNI: true
kubectl apply -f https://raw.githubusercontent.com/projectcalico/calico/v3.27.0/manifests/calico.yaml
# Bây giờ NetworkPolicy mới thật sự chặn
```

Bài học lớn: **Nhiều thứ trong K8s là "interface" chứ không phải "implementation".** CRI, CNI, CSI đều vậy. Bạn viết YAML đúng mà không hoạt động → kiểm tra xem plugin nào đang chạy.

---

## Lab 10.11 — Namespace, Quota: chữa vấn đề multi-tenancy

```bash
kubectl create namespace team-a
kubectl create namespace team-b

cat <<'EOF' | kubectl apply -f -
apiVersion: v1
kind: ResourceQuota
metadata: {name: quota, namespace: team-a}
spec:
  hard:
    requests.cpu: "4"
    requests.memory: 8Gi
    pods: "20"
EOF

# Thử vượt quota
kubectl -n team-a create deployment hog --image=nginx --replicas=25
kubectl -n team-a get events | grep -i quota
# → exceeded quota: pods
```

Team A không thể ăn hết cluster của Team B. Compose không có gì tương đương.

---

# MÀN 11 — Và K8s cũng có nỗi đau của nó

Đây là phần trung thực mà nhiều tài liệu bỏ qua. K8s không phải hồi kết.

## Lab 11.1 — YAML sprawl

Đếm YAML bạn vừa viết cho **một** app:

```
deployment.yaml     service.yaml      configmap.yaml
secret.yaml         hpa.yaml          ingress.yaml
netpol.yaml         pvc.yaml          servicemonitor.yaml
```

9 file. Cho **một** service. Bạn có 20 microservice × 3 môi trường = **540 file YAML**, phần lớn chỉ khác nhau ở tên và vài giá trị.

**Bạn vừa tái tạo lại vấn đề copy-paste.**

→ **Helm** (template + package manager) hoặc **Kustomize** (overlay/patch). Ví dụ Kustomize:

```
base/
  deployment.yaml
  service.yaml
overlays/
  dev/kustomization.yaml     (replicas: 1, image tag dev)
  prod/kustomization.yaml    (replicas: 10, image tag prod)
```

```bash
kubectl apply -k overlays/prod
```

## Lab 11.2 — Ai apply YAML lên cluster?

Nếu dev tự `kubectl apply` từ máy mình: không audit trail, không review, cluster drift khỏi Git.

→ **GitOps** (ArgoCD, Flux): Git là nguồn sự thật duy nhất. Agent trong cluster liên tục so sánh Git với cluster và tự đồng bộ.

**Nhận ra chưa? Lại là control loop.** Cùng một pattern, áp dụng ở tầng cao hơn.

## Lab 11.3 — Những nỗi đau còn lại của K8s

| Nỗi đau mới | Hướng giải quyết |
|---|---|
| YAML quá nhiều | Helm, Kustomize |
| Không ai biết cluster đang có gì | ArgoCD, Backstage |
| Vận hành control plane rất khó | Managed K8s: EKS, GKE, AKS |
| Upgrade K8s version = rủi ro | Blue-green cluster, kubent kiểm tra deprecated API |
| Chi phí đội lên không kiểm soát | Kubecost, right-sizing với VPA |
| Debug pod không có shell (distroless) | `kubectl debug` ephemeral container |
| mTLS, retry, circuit breaker giữa service | Service mesh: Istio, Linkerd |
| Learning curve dốc đứng cho dev | Backstage, Internal Developer Platform |
| Quản lý DB/Kafka/Redis trong cluster | Operator (CRD) |
| Cluster bị compromise qua pod | Pod Security Standards, OPA/Kyverno, Falco |

**💡 PLOT TWIST CUỐI CÙNG**:

Nhìn lại toàn bộ hành trình. Bạn thấy một pattern lặp lại **không ngừng**:

```
Công cụ giải quyết vấn đề cũ
      ↓
Cho phép làm những thứ trước đây không thể
      ↓
Quy mô tăng lên
      ↓
Sinh ra lớp vấn đề MỚI ở tầng cao hơn
      ↓
Công cụ mới ra đời
```

- chroot → giải quyết filesystem → sinh vấn đề isolation → namespaces
- namespaces → giải quyết isolation → sinh vấn đề đóng gói → Docker
- Docker → giải quyết đóng gói → sinh vấn đề multi-container → Compose
- Compose → giải quyết multi-container → sinh vấn đề multi-host → Swarm/K8s
- K8s → giải quyết multi-host → sinh vấn đề YAML/vận hành → Helm, GitOps, IDP
- IDP → giải quyết developer experience → sinh vấn đề gì tiếp theo? (serverless? WASM? eBPF-based runtime?)

**Bài học quan trọng nhất của toàn bộ tài liệu này**: Đừng học công cụ. Học **vấn đề mà công cụ đó sinh ra để giải quyết**. Công cụ sẽ lỗi thời (Swarm đã lỗi thời, Docker Shim đã bị xoá khỏi K8s), nhưng vấn đề thì tồn tại mãi — và khi bạn hiểu vấn đề, học công cụ tiếp theo chỉ mất vài ngày.

---

# Checklist tự đánh giá

Đánh dấu khi bạn **giải thích được cho người khác mà không nhìn tài liệu**:

**Nền tảng**
- [ ] Giải thích được namespace vs cgroup khác nhau thế nào
- [ ] Tự tạo được một "container" bằng `unshare` + `chroot` + cgroup
- [ ] Giải thích được tại sao `docker rm` làm mất data (OverlayFS)
- [ ] Giải thích được tại sao `RUN rm secret` không xoá được secret khỏi image

**Docker**
- [ ] Viết được Dockerfile multi-stage tận dụng layer cache tối ưu
- [ ] Giải thích được tại sao shell form làm `docker stop` mất 10 giây
- [ ] Giải thích được tại sao default bridge không có DNS
- [ ] Biết `-p 8080:80` thực chất là gì và tại sao nó bypass UFW

**Giới hạn**
- [ ] Giải thích được tại sao `--scale` với `ports:` bị lỗi port allocated
- [ ] Nêu được 5 lý do script rolling update tự viết là nguy hiểm
- [ ] Giải thích được tại sao volume không đi theo container sang host khác

**Kubernetes**
- [ ] Giải thích được "declarative + control loop" bằng ngôn ngữ của mình
- [ ] Phân biệt được startup/readiness/liveness probe và cái bẫy liveness+DB
- [ ] Giải thích được Service endpoints tự cập nhật thế nào
- [ ] Biết Secret không được mã hoá và cần làm gì thêm
- [ ] Biết NetworkPolicy cần CNI hỗ trợ mới có tác dụng

**Tư duy**
- [ ] Kể lại được chuỗi "công cụ → vấn đề mới → công cụ mới" từ chroot đến GitOps
- [ ] Nêu được 3 nỗi đau của K8s và hướng giải quyết

---

# Dọn dẹp

```bash
kind delete cluster --name lab
docker compose down -v
docker system prune -a --volumes    # ← cẩn thận, xoá hết
sudo rm -rf /tmp/jail
```