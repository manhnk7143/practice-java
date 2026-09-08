# Bài 01 — Chuyện gì vừa xảy ra

> **Bộ**: [CI/CD](./README.md) · **Thời lượng**: ~30 phút · **Bài trước**: [00](./00-pipeline-dau-tien.md) · **Bài tiếp**: [02 — Secret và quyền](./02-secret-va-quyen.md)

---

## 🎯 Kết quả sau 30 phút

Bro đọc được **bất kỳ** file CI nào — của mình, của đồng nghiệp, của dự án open source — và chỉ ra ngay: cái gì chạy ở đâu, cái gì chạy song song, cái gì chờ cái gì.

Và pipeline của bro có **2 stage**, với test chạy song song build:

```
push
 ├─ test   ▶ 45s  ✓
 └─ build  ▶ 1m10s ✓  → app.jar
```

---

## 🔨 Làm cho nó chạy

Sửa `.github/workflows/build.yml` thành:

```yaml
name: build

on:
  push:
    branches: [ main, dev ]

jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-java@v4
        with: { java-version: '17', distribution: 'temurin', cache: maven }
      - run: mvn -B test

  build:
    runs-on: ubuntu-latest
    needs: test                      # ← chỉ build khi test đã pass
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-java@v4
        with: { java-version: '17', distribution: 'temurin', cache: maven }
      - run: mvn -B package -DskipTests    # test chạy ở job trên rồi
      - uses: actions/upload-artifact@v4
        with: { name: app-jar, path: target/*.jar }
```

Push lên. Giờ tab Actions hiện **hai ô** thay vì một, nối bằng mũi tên.

**Thử bỏ dòng `needs: test`** rồi push lại — hai job chạy **song song**. Thêm vào — chúng chạy **tuần tự**.

---

## 🔍 Chuyện gì vừa xảy ra

Bốn khái niệm, chỉ cần nhớ đúng bốn cái này là đọc được mọi file CI:

| Khái niệm | Là gì | Trong file trên |
|---|---|---|
| **Trigger** | Cái gì kích hoạt pipeline | `on: push` |
| **Job** | Một đơn vị chạy trên **một máy riêng** | `test` và `build` |
| **Step** | Một lệnh trong job, chạy tuần tự | `- run: mvn -B test` |
| **Artifact** | File được giữ lại sau khi máy bị huỷ | `app.jar` |

**Điểm quan trọng nhất mà nhiều người hiểu sai**: mỗi job chạy trên **một máy hoàn toàn khác nhau**.

```
job: test              job: build
┌──────────────┐       ┌──────────────┐
│ máy ảo A     │       │ máy ảo B     │   ← KHÁC MÁY
│ checkout     │       │ checkout     │   ← phải checkout LẠI
│ mvn test     │       │ mvn package  │
└──────────────┘       └──────────────┘
   bị huỷ                 bị huỷ
```

Nên `build` phải `checkout` lại từ đầu — nó **không thấy** gì từ job `test`. Muốn truyền dữ liệu giữa job thì phải qua **artifact**.

**`needs:` là thứ duy nhất tạo ra thứ tự.** Không có nó, mọi job chạy song song.

**Runner** là cái máy ảo đó. `runs-on: ubuntu-latest` = "cho tôi mượn máy Ubuntu của GitHub". Công ty thường tự dựng runner riêng để build nhanh hơn và truy cập được mạng nội bộ.

---

## ⚠️ Bẫy

> **1. Tưởng job sau thấy được file của job trước.**
> Bẫy phổ biến nhất. `build` không thấy `target/` mà `test` tạo ra. Muốn truyền thì `upload-artifact` ở job này, `download-artifact` ở job kia.

> **2. Chạy test hai lần.**
> Trong file trên, `build` dùng `-DskipTests` vì test đã chạy ở job riêng. Quên cờ đó là pipeline dài gấp đôi mà chẳng thêm gì.

> **3. Nhồi tất cả vào một job cho gọn.**
> Nghe hợp lý, nhưng khi pipeline đỏ bro không biết nó đỏ ở khâu nào nếu không đọc hết log. Tách job = tách nguyên nhân.

> **4. Pipeline dài quá 10 phút.**
> Vượt ngưỡng đó là người ta bắt đầu push rồi bỏ đi làm việc khác, không chờ kết quả — và CI mất tác dụng. Cache dependency, chạy song song, tách test chậm ra pipeline riêng.

---

## ✅ Tự kiểm tra

**1.** Job `test` tạo file `target/report.html`. Job `build` có đọc được file đó không?

<details>
<summary>Đáp án</summary>

**Không.** Hai job chạy trên hai máy ảo hoàn toàn khác nhau, và máy của `test` bị huỷ sau khi xong.

Muốn truyền: `upload-artifact` ở job `test`, `download-artifact` ở job `build`.

Đây là bẫy số một với người mới dùng CI, vì trên máy local mọi thứ dùng chung một filesystem nên trực giác đi ngược lại.
</details>

**2.** Bỏ `needs: test` đi thì chuyện gì xảy ra?

<details>
<summary>Đáp án</summary>

Hai job chạy **song song**. Pipeline nhanh hơn, nhưng `build` vẫn chạy kể cả khi `test` fail — và bro có thể sinh ra một artifact từ code hỏng.

`needs:` là **thứ duy nhất** tạo ra thứ tự trong pipeline. Không khai thì mọi job độc lập.

Khi nào nên bỏ: khi hai job thật sự không liên quan, ví dụ `lint` và `test` — cả hai đều chỉ kiểm tra, không sinh artifact.
</details>

**3.** Pipeline của bro mất 14 phút. Vì sao đó là vấn đề nghiêm trọng hơn "hơi chậm"?

<details>
<summary>Đáp án</summary>

Vì **người ta ngừng chờ**. Push xong rồi chuyển sang việc khác, quên mất kết quả. Đến khi phát hiện đỏ thì đã có 3 commit chồng lên, không biết cái nào gây lỗi.

CI chỉ có tác dụng khi vòng phản hồi đủ ngắn để người ta **đứng đợi** — thực tế là dưới 10 phút, lý tưởng là dưới 5.

Cách rút: cache dependency, chạy job song song, tách test chậm (integration, e2e) sang pipeline chạy theo lịch thay vì mỗi push.
</details>

**4.** Vì sao nên tách `test` và `build` thành hai job thay vì hai step trong cùng một job?

<details>
<summary>Đáp án</summary>

Hai lý do:

1. **Chẩn đoán nhanh** — nhìn tab Actions là thấy ô nào đỏ, không phải mở log đọc.
2. **Chạy song song được** khi bỏ `needs:` — hoặc chạy nhiều biến thể cùng lúc (test trên JDK 17 và 21).

Đánh đổi: mỗi job phải `checkout` và cài JDK lại, tốn thêm ~20 giây. Với pipeline nhỏ thì gộp cũng được; khi bắt đầu có nhiều loại kiểm tra thì tách.
</details>

---

⬅️ [Bài 00](./00-pipeline-dau-tien.md) · [Mục lục](./README.md) · [Bài 02 — Secret và quyền](./02-secret-va-quyen.md) ➡️
