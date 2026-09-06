# Module 10 — Deploy bằng Docker

> **Module trước**: [09 — CI/CD cơ bản](../09-cicd-co-ban/) · **Module tiếp**: [11 — Deploy bằng Swarm](../11-deploy-bang-swarm/) · [📚 Mục lục](../README.md)
>
> ℹ️ Repo gốc mới có module 1–9. Từ đây là **đề xuất viết theo tinh thần và format của tác giả**.

---

## Mục tiêu

App chạy trong container, image **gọn và build nhanh**, và bạn **giải thích được** Docker giải quyết nỗi đau nào của 9 module trước — cũng như tạo ra nỗi đau mới nào.

---

## Yêu cầu

- [ ] `Dockerfile` **multi-stage** cho backend: stage build và stage run tách nhau
- [ ] Image chạy bằng **user không phải root**
- [ ] `.dockerignore` loại bỏ mọi thứ không cần
- [ ] Image backend **dưới 300MB** (gợi ý: JRE chứ không phải JDK)
- [ ] `Dockerfile` cho frontend
- [ ] `docker compose` chạy được **toàn bộ stack**: BE + FE + DB
- [ ] Config đưa vào qua **biến môi trường**, không build cứng vào image
- [ ] Dữ liệu DB nằm trong **volume** — xoá container không mất data
- [ ] Deploy lên server bằng Docker, thay cho systemd

---

## Gợi ý

**Về multi-stage**: stage đầu có Maven/JDK để build, stage sau chỉ có JRE và file `.jar`. Toàn bộ Maven, source code, `.m2` cache **không đi vào image cuối**.

**Về layer caching**: Docker cache theo từng lệnh trong Dockerfile. Nếu bạn `COPY` toàn bộ source rồi mới `mvn package`, thì sửa một dòng code là tải lại **toàn bộ** dependency. Có cách sắp xếp để dependency được cache riêng — tìm nó, đây là khác biệt giữa build 30 giây và build 5 phút.

**Về Spring Boot layered jar**: Spring Boot có tính năng tách `.jar` thành nhiều layer (dependencies / snapshot / application) để Docker cache hiệu quả hơn nữa. Tìm hiểu `layertools`.

**Về việc so sánh**: sau khi chạy được, tự trả lời:
- Docker giải quyết được gì mà systemd không làm được?
- Docker làm khó thêm chỗ nào? (gợi ý: log ở đâu, vào xem file thế nào, debug ra sao)

**Bro đã có sẵn**: [`docker-compose.yml`](../../../docker-compose.yml) với MySQL, Redis, Postgres, Kafka. Dùng lại được ngay — việc cần làm là **thêm service cho app của bạn** vào đó.

---

## Bẫy riêng của Java trong container

- **JVM cũ không biết giới hạn của container.** Nó nhìn RAM của cả máy host và tự đặt heap theo đó → container bị kill vì vượt memory limit. JDK hiện đại có cờ để JVM đọc đúng giới hạn cgroup. Tìm nó.
- **Đừng dùng tag `latest`.** Vừa không tái lập được, vừa khiến rollback bất khả thi.
- **App phải bind `0.0.0.0` trong container**, không phải `127.0.0.1` — loopback trong container là của chính container đó.
- **Log phải ra stdout.** Nếu app ghi ra file trong container, log biến mất khi container chết.
- Image `openjdk` đã deprecated. Tìm image chính thức hiện tại (gợi ý: `eclipse-temurin`).

---

## Đọc trước nếu cần

- [Bài 16 — Container và Kubernetes](../../operation-system/phase-0/networking-tu-zero/16-container-va-kubernetes.md) — mục 1: network namespace riêng, ba nghĩa của `localhost`, publish port là DNAT
- [Bài 05 — Port và bind](../../operation-system/phase-0/networking-tu-zero/05-so-phong-port-va-bind.md)

---

## Tài liệu tự đọc

- [Docker — Multi-stage builds](https://docs.docker.com/build/building/multi-stage/)
- [Spring Boot — Container images](https://docs.spring.io/spring-boot/reference/packaging/container-images/index.html) — layered jar, buildpacks
- [Docker — Best practices for Dockerfile](https://docs.docker.com/develop/develop-images/dockerfile_best-practices/)
- [Java in containers — memory](https://developers.redhat.com/articles/2022/04/19/java-17-whats-new-openjdks-container-awareness)

---

## Tự đánh giá

- [ ] `docker images` — image backend dưới 300MB
- [ ] Sửa một dòng code, build lại **dưới 1 phút** (cache hoạt động)
- [ ] `docker exec <container> whoami` — **không phải** `root`
- [ ] `docker compose down && docker compose up -d` — dữ liệu DB **vẫn còn**
- [ ] Đổi biến môi trường và restart → app dùng config mới, **không build lại**
- [ ] `docker logs <container>` thấy log app
- [ ] Bạn viết được 3 dòng: Docker giải quyết gì, làm khó gì, và bạn thích cách nào hơn

---

## Nhật ký

`NHAT-KY.md`
