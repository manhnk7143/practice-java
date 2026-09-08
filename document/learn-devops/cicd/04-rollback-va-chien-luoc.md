# Bài 04 — Rollback và chiến lược deploy

> **Bộ**: [CI/CD](./README.md) · **Thời lượng**: ~40 phút · **Bài trước**: [03](./03-deploy-tu-dong.md) · Bài cuối của bộ

---

## 🎯 Kết quả sau 40 phút

Bro deploy một bản **cố tình hỏng**, xác nhận site chết, rồi quay về bản cũ:

```bash
$ ./rollback.sh
Bản hiện tại : 20260906-142231  (a3f9c21)
Quay về      : 20260906-135512  (7b2e40f)
✓ Symlink đã đổi
✓ App đã lên   — health OK sau 11s

Tổng thời gian rollback: 14 giây
```

Và bro trả lời được câu hỏi khó nhất: *nếu bản hỏng đó đã đổi schema database thì sao?*

---

## 🔨 Làm cho nó chạy

### Bước 1 — Gắn artifact với commit

Sửa build job, đưa commit SHA vào tên file:

```yaml
      - run: mvn -B package -DskipTests
      - run: mv target/*.jar app-${{ github.sha }}.jar
      - uses: actions/upload-artifact@v4
        with: { name: app-jar, path: app-*.jar }
```

Và trong `deploy.sh`, đặt tên thư mục release kèm SHA:

```bash
NEW=$APP/releases/$(date +%Y%m%d-%H%M%S)-${GIT_SHA:0:7}
```

Giờ mỗi bản đã deploy đều **truy được về đúng dòng code**.

### Bước 2 — Viết `rollback.sh`

```bash
#!/usr/bin/env bash
set -euo pipefail
APP=/opt/myapp

CUR=$(basename "$(readlink -f $APP/current)")
PREV=$(ls -1dt $APP/releases/* | sed -n 2p)      # bản gần nhất TRƯỚC bản hiện tại

[ -z "$PREV" ] && { echo "Không có bản cũ để quay về"; exit 1; }

echo "Bản hiện tại : $CUR"
echo "Quay về      : $(basename "$PREV")"

ln -sfn "$PREV" "$APP/current"
sudo systemctl restart myapp

for i in {1..30}; do
  curl -sf localhost:8080/actuator/health >/dev/null && { echo "✓ App đã lên"; exit 0; }
  sleep 2
done
echo "✗ Rollback xong nhưng app không lên"; exit 1
```

### Bước 3 — Test nó thật

Đây là bước quan trọng nhất, và là bước hay bị bỏ:

```bash
# 1. Làm hỏng có chủ đích — sửa port thành số đã bị chiếm
# 2. Push lên dev, chờ deploy
# 3. Xác nhận site chết
curl -s -o /dev/null -w "%{http_code}\n" https://<domain>/actuator/health   # → 502
# 4. Rollback
ssh deploy@<server> '/opt/myapp/rollback.sh'
# 5. Xác nhận sống lại
```

**Chưa test thì chưa có rollback** — chỉ có một script bro *hy vọng* là chạy được.

---

## 🔍 Chuyện gì vừa xảy ra

**`latest` giết rollback.** Nếu artifact và image đều tên `latest`, thì "bản trước" và "bản này" trỏ vào cùng một thứ — không có gì để quay về. Tag theo **commit SHA** biến mỗi build thành một artifact bất biến.

**Rollback nhanh vì không build lại.** Bản cũ đã nằm sẵn trên đĩa. Build lại từ commit cũ có thể ra kết quả khác — dependency đã cập nhật, base image đã đổi.

### Ba chiến lược deploy

| | Cách làm | Tốn | Rủi ro |
|---|---|---|---|
| **Rolling** | Thay từng phần | Rẻ | Có lúc **2 version chạy song song** → API phải tương thích ngược |
| **Blue-Green** | Dựng full môi trường mới, gạt traffic một lần | **Gấp đôi tài nguyên** | Thấp, rollback tức thì |
| **Canary** | 5% traffic sang bản mới, quan sát, tăng dần | Trung bình | An toàn nhất — nhưng **cần đo lường tốt** |

Symlink của bro thực chất là **blue-green thu nhỏ**: bản mới nằm sẵn ở thư mục khác, chuyển đổi là một thao tác nguyên tử.

Canary chỉ có nghĩa khi bro **đo được** bản mới tốt hay xấu — nên nó phụ thuộc [bộ Observability](../observability/README.md).

### Thứ khó rollback nhất: database

Code quay về được. Schema thì không.

```
v1 code  ←→  v1 schema        ✓
v2 code  ←→  v2 schema        ✓
v1 code  ←→  v2 schema        ← rollback code, schema ở lại. Chạy được không?
```

Nguyên tắc: **migration phải tương thích ngược ít nhất một version**.

| Việc | An toàn? | Cách làm đúng |
|---|---|---|
| Thêm cột nullable | ✓ | Cứ thêm |
| Thêm bảng | ✓ | Cứ thêm |
| **Xoá cột** | ✗ | v1: code ngừng dùng → deploy → v2: mới xoá cột |
| **Đổi tên cột** | ✗ | Thêm cột mới → ghi cả hai → chuyển đọc → xoá cột cũ |
| Đổi kiểu dữ liệu | ✗ | Như đổi tên |

Gọi là **expand–contract**: mở rộng trước, thu hẹp sau, mỗi bước một lần deploy.

---

## ⚠️ Bẫy

> **1. Dùng tag `latest`.**
> Vừa không biết đang chạy code nào, vừa làm rollback bất khả thi. Luôn tag theo commit SHA.

> **2. Có `rollback.sh` nhưng chưa bao giờ chạy thử.**
> Lúc cần dùng là lúc đang hoảng, và đó là lúc tệ nhất để phát hiện script sai. Test rollback **định kỳ**, không phải một lần rồi thôi.

> **3. Rollback code mà quên database.**
> Nếu bản mới đã chạy migration xoá cột, code cũ quay về sẽ crash ngay. Đây là lý do quy tắc expand–contract tồn tại.

> **4. Không xoá bản cũ, hoặc xoá hết bản cũ.**
> Giữ quá nhiều thì đầy disk; giữ quá ít thì không có gì để quay về. 5 bản là hợp lý.

> **5. Chọn canary khi chưa có monitoring.**
> Canary nghĩa là *"cho 5% traffic sang rồi quan sát"*. Không có gì để quan sát thì nó chỉ là rolling update với thêm bước thủ công.

---

## ✅ Tự kiểm tra

**1.** Vì sao `latest` làm rollback trở nên bất khả thi?

<details>
<summary>Đáp án</summary>

Vì rollback nghĩa là **quay về một artifact cụ thể**. Nếu bản cũ và bản mới đều tên `latest`, thì không có "bản cũ" nào tồn tại — cái tên đó luôn trỏ vào thứ mới nhất.

Kể cả K8s `rollout undo` cũng vô dụng: nó quay về revision trước, nhưng cả hai revision đều ghi `image: myapp:latest` nên kéo về đúng cùng một image.

Tag theo commit SHA làm mỗi build thành một artifact **bất biến và truy được**.
</details>

**2.** Bro cần xoá cột `phone_number` khỏi bảng `users`. Làm sao để vẫn rollback được?

<details>
<summary>Đáp án</summary>

Tách làm **hai lần deploy** (expand–contract):

**Deploy 1** — code ngừng dùng cột đó, nhưng cột vẫn còn trong DB.
→ Rollback được: code cũ quay về vẫn thấy cột.

**Deploy 2** *(sau khi deploy 1 đã ổn định vài ngày)* — migration xoá cột.
→ Giờ mới xoá, và code đang chạy không cần nó nữa.

Làm một lần duy nhất (xoá cột + deploy code mới cùng lúc) thì rollback code sẽ crash vì code cũ tìm cột không còn.

Nguyên tắc chung: **migration phải tương thích ngược ít nhất một version của code**.
</details>

**3.** Chiến lược nào cho hệ thống chưa có monitoring — rolling, blue-green hay canary?

<details>
<summary>Đáp án</summary>

**Rolling hoặc blue-green.** Không phải canary.

Canary dựa trên *"cho một phần nhỏ traffic sang bản mới rồi **quan sát**"*. Không có gì để quan sát thì bro chỉ đang deploy chậm hơn với thêm bước thủ công — nhận rủi ro mà không nhận được lợi ích.

Blue-green tốt nếu đủ tài nguyên: rollback tức thì, không có giai đoạn hai version chạy song song.

Rolling rẻ hơn nhưng nhớ ràng buộc: **API phải tương thích ngược**, vì có lúc cả hai version cùng phục vụ.
</details>

**4.** Rollback chạy xong, script báo thành công, nhưng site vẫn 502. Kiểm tra gì?

<details>
<summary>Đáp án</summary>

Theo thứ tự:

1. **Symlink đã đổi chưa** — `readlink -f /opt/myapp/current`. Nếu chưa thì script fail âm thầm (thiếu `set -e`?).
2. **App có lên không** — `systemctl status myapp` và `journalctl -u myapp -n 50`.
3. **Database schema** — nếu bản mới đã chạy migration không tương thích ngược, code cũ sẽ crash lúc khởi động. Đây là nguyên nhân số một khiến "rollback không cứu được".
4. **Nginx** — có đang trỏ đúng port không, có cache upstream cũ không.

Nếu là nguyên nhân 3 thì rollback code **không đủ** — phải rollback cả schema, và đó là việc rất khó. Phòng bằng expand–contract.
</details>

**5.** Vì sao "có script rollback" khác với "có khả năng rollback"?

<details>
<summary>Đáp án</summary>

Vì script chưa test là **giả định**, không phải khả năng.

Những thứ chỉ lộ ra khi chạy thật: đường dẫn sai, thiếu quyền `sudo`, `readlink` hành xử khác trên máy đó, không còn bản cũ nào vì đã bị dọn, app cũ không khởi động được vì schema đã đổi.

Và lúc cần dùng rollback là lúc production đang chết, bro đang hoảng, sếp đang gọi — thời điểm tệ nhất để phát hiện script sai.

Test rollback **định kỳ**, coi nó như một phần của quy trình chứ không phải phương án dự phòng để đó.
</details>

---

## Hết bộ CI/CD

Bro đã đi từ *"không có gì"* tới:

```
push code  →  test  →  build  →  deploy tự động  →  rollback được
```

Và quan trọng hơn: bro **đo được** downtime, **truy được** commit nào đang chạy, và **đã thử** rollback thật.

### Đi tiếp

| Tiếp theo | Vì sao |
|---|---|
| [Bộ Observability](../observability/README.md) | Deploy xong rồi làm sao biết nó **tốt hơn hay tệ hơn**? |
| [devops-training M09](../devops-training/09-cicd-co-ban/) · [M14](../devops-training/14-cicd-nang-cao/) | Áp lên app thật của bro |
| GitOps / ArgoCD | Khi đã có K8s — Git thành nguồn sự thật, ngừng `kubectl apply` |

---

⬅️ [Bài 03](./03-deploy-tu-dong.md) · [Mục lục](./README.md)
