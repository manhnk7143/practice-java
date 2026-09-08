# Bài 03 — Deploy tự động

> **Bộ**: [CI/CD](./README.md) · **Thời lượng**: ~40 phút · **Bài trước**: [02](./02-secret-va-quyen.md) · **Bài tiếp**: [04 — Rollback và chiến lược](./04-rollback-va-chien-luoc.md)

---

## 🎯 Kết quả sau 40 phút

Bro sửa một dòng code, push lên nhánh `dev`. Đi pha cà phê. Quay lại, site đã chạy bản mới.

Và bro **đo được** deploy đó làm rơi bao nhiêu request:

```
Đang đo... push lúc 14:22:31
14:22:58  200 200 200 200 200
14:23:04  200 200 000 000 200      ← 2 request rơi
14:23:11  200 200 200 200 200

Downtime: ~3 giây · 2/847 request lỗi (0.24%)
```

Con số đó là điểm xuất phát. Bài này sẽ kéo nó xuống 0.

---

## 🔨 Làm cho nó chạy

### Bước 1 — Viết script deploy trước

**Đừng viết logic deploy trong file CI.** Viết `deploy.sh` trên server, CI chỉ gọi nó:

```bash
#!/usr/bin/env bash
set -euo pipefail          # ← lỗi là dừng, biến chưa set là dừng

APP=/opt/myapp
NEW=$APP/releases/$(date +%Y%m%d-%H%M%S)

mkdir -p "$NEW"
mv /tmp/app.jar "$NEW/app.jar"        # jar do CI vừa upload lên

ln -sfn "$NEW" "$APP/current"          # đổi symlink — thao tác NHANH
sudo systemctl restart myapp

# giữ 5 bản gần nhất, xoá phần còn lại
ls -1dt "$APP"/releases/* | tail -n +6 | xargs -r rm -rf
```

Chạy tay một lần cho chắc, rồi mới bọc CI.

### Bước 2 — CI gọi script

```yaml
  deploy:
    runs-on: ubuntu-latest
    needs: build
    if: github.ref == 'refs/heads/dev'      # ← chỉ nhánh dev
    steps:
      - uses: actions/download-artifact@v4
        with: { name: app-jar, path: . }

      - name: Setup SSH
        run: |
          mkdir -p ~/.ssh
          echo "${{ secrets.SSH_PRIVATE_KEY }}" > ~/.ssh/id_ed25519
          chmod 600 ~/.ssh/id_ed25519
          ssh-keyscan -H "${{ secrets.SSH_HOST }}" >> ~/.ssh/known_hosts

      - name: Ship jar
        run: scp *.jar ${{ secrets.SSH_USER }}@${{ secrets.SSH_HOST }}:/tmp/app.jar

      - name: Deploy
        run: ssh ${{ secrets.SSH_USER }}@${{ secrets.SSH_HOST }} '/opt/myapp/deploy.sh'
```

### Bước 3 — Đo downtime

Mở terminal khác **trước khi** push, chạy:

```bash
while true; do
  printf "%s " "$(curl -s -o /dev/null -w '%{http_code}' --max-time 2 https://<domain>/actuator/health)"
  sleep 0.5
done
```

Push lên `dev`, nhìn số `000` hoặc `502` xuất hiện. Đó là downtime của bro.

### Bước 4 — Kéo downtime xuống

Ba thứ phải có cùng lúc:

| Việc | Ở đâu |
|---|---|
| App tắt êm — nhận SIGTERM thì xử nốt request đang chạy rồi mới thoát | `application.yml`: `server.shutdown: graceful` |
| systemd đợi đủ lâu | Unit file: `TimeoutStopSec=45` |
| Nginx thử backend khác khi cái này đang tắt | Xem [networking Bài 12](../networking/12-chia-tai-load-balancer.md) |

Đo lại. Với một instance, downtime tối thiểu là **thời gian JVM khởi động** — thường 5–15 giây. Muốn về 0 thật thì cần **hai instance**, và đó là lý do [module 11 (Swarm)](../devops-training/11-deploy-bang-swarm/) tồn tại.

---

## 🔍 Chuyện gì vừa xảy ra

**Script trước, CI sau** — nguyên tắc từ [devops-training module 09](../devops-training/09-cicd-co-ban/). Lợi ích: script chạy tay được khi CI hỏng, và bro debug được mà không phải push 10 lần chờ pipeline.

**Symlink là mẹo cũ mà vẫn tốt nhất.** Mọi thứ nặng (upload, giải nén) làm vào thư mục mới; việc chuyển sang bản mới chỉ là đổi một symlink — mất vài mili giây. Rollback cũng chỉ là trỏ symlink về thư mục cũ.

**`if: github.ref` là cách phân biệt môi trường.** `dev` tự động, `main` thì thêm `environment: production` để bắt duyệt tay ([bài 02](./02-secret-va-quyen.md)).

**Downtime không tự biến mất.** Nó là kết quả của ba thứ khớp nhau: app tắt êm, process manager đợi đủ, và có ai đó nhận traffic trong lúc chờ. Thiếu một là còn rơi request.

---

## ⚠️ Bẫy

> **1. `deploy.sh` không có `set -euo pipefail`.**
> Một lệnh fail giữa chừng nhưng script chạy tiếp và **báo thành công**. Bro tưởng deploy xong, thực ra app vẫn đang chạy bản cũ.

> **2. Restart trước khi jar mới nằm đúng chỗ.**
> Thứ tự trong script rất quan trọng: chuẩn bị xong hết → đổi symlink → mới restart.

> **3. Không giới hạn số bản cũ.**
> Mỗi bản là một jar ~40MB. Deploy 3 lần/ngày là 4GB/tháng, đầy disk lúc nào không biết. Dòng `ls -1dt | tail -n +6 | xargs rm -rf` xử lý việc đó.

> **4. Deploy xong không kiểm tra app có sống không.**
> Script nên kết thúc bằng vòng chờ health check, fail nếu app không lên. Không có bước này thì pipeline xanh trong khi site đang 502.

> **5. Chạy migration database trong deploy script mà không nghĩ.**
> Migration là thứ **khó rollback nhất**. Bài 04 nói kỹ.

---

## ✅ Tự kiểm tra

**1.** Vì sao viết `deploy.sh` trên server rồi mới bọc CI, thay vì viết thẳng các lệnh vào file YAML?

<details>
<summary>Đáp án</summary>

Ba lý do:

1. **Debug được.** Sửa script rồi chạy tay ngay, thay vì push → chờ pipeline 3 phút → xem log → lặp lại.
2. **Chạy tay được khi CI hỏng.** GitHub down, runner hết quota — bro vẫn deploy được.
3. **CI trở nên đơn giản** và dễ thay. Đổi từ GitHub Actions sang GitLab CI chỉ là viết lại phần gọi, không phải viết lại logic deploy.

Đây là nguyên tắc của tác giả: *CI chỉ là cái máy gõ hộ những lệnh bro đã biết.*
</details>

**2.** Vì sao dùng symlink thay vì ghi đè trực tiếp lên jar cũ?

<details>
<summary>Đáp án</summary>

Vì nó tách **việc chậm** khỏi **việc chuyển đổi**.

Upload 40MB và giải nén mất vài giây — làm vào thư mục mới, app cũ vẫn chạy bình thường. Việc chuyển sang bản mới chỉ là `ln -sfn`, mất vài mili giây.

Ghi đè trực tiếp thì app đang chạy với file bị thay giữa chừng — có thể crash, và nếu upload fail giữa chừng thì bro mất luôn bản cũ.

Bonus: rollback chỉ là trỏ symlink về thư mục trước đó.
</details>

**3.** App đã bật `graceful shutdown` nhưng vẫn rơi request khi deploy. Còn thiếu gì?

<details>
<summary>Đáp án</summary>

Ít nhất một trong ba:

1. **`TimeoutStopSec` quá ngắn** — systemd giết cứng app trước khi nó xử xong.
2. **Không có ai nhận traffic trong lúc app tắt.** Một instance thì lúc nó tắt là không còn gì cả — graceful chỉ giúp *request đang chạy* hoàn tất, không giúp *request mới đến*.
3. **Nginx vẫn gửi request tới instance đang tắt** vì chưa được báo. Cần `proxy_next_upstream` hoặc rút nó khỏi upstream trước ([networking Bài 12](../networking/12-chia-tai-load-balancer.md)).

Với **một** instance, downtime tối thiểu = thời gian JVM khởi động. Về 0 thật thì phải có instance thứ hai.
</details>

**4.** Deploy script chạy xong, pipeline xanh, nhưng site trả 502. Sai ở đâu trong quy trình?

<details>
<summary>Đáp án</summary>

**Script thiếu bước kiểm tra sức khoẻ sau khi restart.**

`systemctl restart` trả về ngay khi systemd nhận lệnh, **không đợi** app khởi động xong — và cũng không biết app có khởi động thành công hay không. Jar hỏng, config sai, port bị chiếm — script vẫn báo thành công.

Sửa: thêm vòng chờ ở cuối script.
```bash
for i in {1..30}; do
  curl -sf localhost:8080/actuator/health && exit 0
  sleep 2
done
echo "App không lên sau 60s"; exit 1
```
Giờ pipeline đỏ khi app không lên — đúng như nó phải thế.
</details>

---

⬅️ [Bài 02](./02-secret-va-quyen.md) · [Mục lục](./README.md) · [Bài 04 — Rollback và chiến lược](./04-rollback-va-chien-luoc.md) ➡️
