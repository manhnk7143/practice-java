# Bài 00 — Pipeline đầu tiên

> **Bộ**: [CI/CD](./README.md) · **Thời lượng**: ~30 phút · **Bài tiếp**: [01 — Chuyện gì vừa xảy ra](./01-chuyen-gi-vua-xay-ra.md)

---

## 🎯 Kết quả sau 30 phút

Bro push một commit lên GitHub. Vài giây sau, trên tab **Actions** xuất hiện một job đang chạy, rồi chuyển xanh:

```
✓ build          1m 24s
  ✓ Checkout
  ✓ Set up JDK 17
  ✓ Build with Maven
  ✓ Upload artifact          app.jar  38.2 MB
```

Và bro tải được file `app.jar` đó về từ trang Actions — cái jar này được build bởi **máy của GitHub**, không phải máy bro.

---

## 🔨 Làm cho nó chạy

### Bước 1 — Tạo file workflow

Trong repo Spring Boot của bro, tạo `.github/workflows/build.yml`:

```yaml
name: build

on:
  push:
    branches: [ main, dev ]
  pull_request:

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Set up JDK 17
        uses: actions/setup-java@v4
        with:
          java-version: '17'
          distribution: 'temurin'
          cache: maven          # ← nhớ dòng này, xem Bẫy #1

      - name: Build with Maven
        run: mvn -B package --file pom.xml

      - name: Upload artifact
        uses: actions/upload-artifact@v4
        with:
          name: app-jar
          path: target/*.jar
```

### Bước 2 — Push và xem

```bash
git add .github/workflows/build.yml
git commit -m "ci: pipeline đầu tiên"
git push
```

Mở repo trên GitHub → tab **Actions**. Job đang chạy.

### Bước 3 — Cố tình làm nó đỏ

Sửa một file Java cho lỗi cú pháp, push lên. Job chuyển đỏ, và log chỉ đúng dòng lỗi.

**Đây mới là điểm chính của bài**: từ giờ, code hỏng bị chặn **trước khi** ai đó pull về.

> **Dùng GitLab?** File là `.gitlab-ci.yml` ở gốc repo, cú pháp khác nhưng khái niệm y hệt:
> ```yaml
> build:
>   image: maven:3.9-eclipse-temurin-17
>   script: mvn -B package
>   artifacts:
>     paths: [ target/*.jar ]
> ```

---

## 🔍 Chuyện gì vừa xảy ra

Bro vừa nói với GitHub: *"mỗi khi có push lên `main` hoặc `dev`, hãy thuê một máy Ubuntu sạch, cài JDK 17, chạy `mvn package`, rồi giữ lại file jar."*

Ba điều đáng chú ý:

**Máy đó hoàn toàn sạch.** Không có `~/.m2` của bro, không có biến môi trường của bro, không có "à cái đó máy tao có sẵn". Nếu build chạy được ở đó thì nó chạy được ở mọi nơi — đây là giá trị lớn nhất của CI, lớn hơn cả việc tự động.

**`mvn package` là lệnh bro vẫn gõ tay.** CI không phát minh gì mới, nó chỉ gõ hộ. Nhớ nguyên tắc từ [devops-training module 09](../devops-training/09-cicd-co-ban/): *viết script trước, bọc CI sau*.

**Artifact là kết quả bất biến.** File jar đó gắn với đúng một commit. Bài 04 sẽ dùng tính chất này để rollback.

---

## ⚠️ Bẫy

> **1. Quên `cache: maven` → build 5 phút thay vì 1 phút.**
> Máy sạch nghĩa là `~/.m2` trống, Maven tải lại **toàn bộ** dependency mỗi lần. Dòng cache đó bảo GitHub giữ lại giữa các lần chạy.

> **2. `mvn package` không có `-B`.**
> Thiếu nó Maven in ra progress bar dạng animation, làm log CI đầy ký tự rác. `-B` = batch mode.

> **3. Pipeline xanh nhưng test không chạy.**
> `mvn package` có chạy test — trừ khi ai đó đã thêm `-DskipTests` vào `pom.xml` hoặc CI. Kiểm tra log xem có dòng `Tests run:` không. Pipeline xanh mà không chạy test là **tệ hơn** không có pipeline, vì nó cho cảm giác an toàn giả.

> **4. Bật CI trên repo private mà không để ý phút miễn phí.**
> GitHub Actions miễn phí cho repo public, repo private có hạn mức. Build Java tốn phút nhanh hơn Node.js.

---

## ✅ Tự kiểm tra

**1.** Vì sao "máy CI hoàn toàn sạch" lại là giá trị lớn nhất, lớn hơn cả việc tự động hoá?

<details>
<summary>Đáp án</summary>

Vì nó giết chết câu *"chạy được trên máy tao"*.

Máy bro có JDK cài từ 2 năm trước, có `~/.m2` tích luỹ hàng trăm thư viện, có biến môi trường bro quên mất là mình đã set. Build chạy được ở đó **không chứng minh** được gì.

Máy CI dựng lại từ đầu mỗi lần. Nó chạy được nghĩa là **mọi thứ cần thiết đều đã nằm trong repo** — đúng nguyên tắc của [12-Factor](https://12factor.net/).

Tự động hoá là lợi ích đi kèm; **tính tái lập** mới là thứ chính.
</details>

**2.** Bro thêm một dependency vào `pom.xml`, build local chạy ngon, nhưng CI đỏ. Nghi gì đầu tiên?

<details>
<summary>Đáp án</summary>

**Dependency đó có ở `~/.m2` của bro nhưng không tải được trên CI.** Vài khả năng:

- Thư viện nội bộ công ty, nằm ở private registry mà CI chưa có credential
- Bro từng `mvn install` một module local, nên máy bro có mà nơi khác không
- Repository khai trong `~/.m2/settings.xml` của bro, không khai trong `pom.xml`

Đây chính là loại lỗi mà CI sinh ra để bắt. Nếu không có CI, nó sẽ nổ ở máy đồng nghiệp hoặc trên production.
</details>

**3.** Pipeline xanh. Điều đó có nghĩa là code chạy đúng không?

<details>
<summary>Đáp án</summary>

**Không.** Nó chỉ nghĩa là: code **biên dịch được**, và **những test đã viết** đều pass.

Nếu bro không viết test nào, pipeline xanh chỉ chứng minh code compile. Nếu ai đó thêm `-DskipTests`, nó còn không chứng minh được điều đó.

Kiểm tra bằng cách tìm dòng `Tests run: N` trong log. `N = 0` là dấu hiệu xấu.
</details>

**4.** Vì sao artifact được gắn với một commit cụ thể lại quan trọng cho việc rollback?

<details>
<summary>Đáp án</summary>

Vì rollback nghĩa là **quay về một thứ đã tồn tại**, không phải build lại.

Build lại từ commit cũ có thể ra kết quả khác — dependency đã cập nhật, base image đã đổi, thư viện bị xoá khỏi registry. Artifact đã build xong là **bất biến**: nó đúng là thứ đã từng chạy được.

Bài 04 khai thác trực tiếp điều này.
</details>

---

⬅️ [Mục lục](./README.md) · [Bài 01 — Chuyện gì vừa xảy ra](./01-chuyen-gi-vua-xay-ra.md) ➡️
