# Bài 02 — Secret và quyền

> **Bộ**: [CI/CD](./README.md) · **Thời lượng**: ~30 phút · **Bài trước**: [01](./01-chuyen-gi-vua-xay-ra.md) · **Bài tiếp**: [03 — Deploy tự động](./03-deploy-tu-dong.md)

---

## 🎯 Kết quả sau 30 phút

Pipeline SSH được vào server của bro và chạy lệnh ở đó — mà trong repo **không có một dòng credential nào**.

```
✓ deploy   ▶ 12s
  ✓ Setup SSH key
  ✓ Run on server
      Linux srv-01 5.15.0 x86_64
      app.jar  38.2 MB
```

Và nếu ai đó cố `echo` secret ra log, họ chỉ thấy `***`.

---

## 🔨 Làm cho nó chạy

### Bước 1 — Tạo key riêng cho CI

**Không dùng key cá nhân của bro.** Tạo một cặp riêng, chỉ để deploy:

```bash
ssh-keygen -t ed25519 -f ~/.ssh/ci_deploy -C "ci@github" -N ""
```

Đẩy public key lên server, vào **user deploy** — không phải root:

```bash
ssh-copy-id -i ~/.ssh/ci_deploy.pub deploy@<server>
```

### Bước 2 — Cất private key vào GitHub

Repo → **Settings → Secrets and variables → Actions → New repository secret**

| Tên | Giá trị |
|---|---|
| `SSH_PRIVATE_KEY` | nội dung file `~/.ssh/ci_deploy` (cả `-----BEGIN...` và `-----END...`) |
| `SSH_HOST` | IP hoặc domain server |
| `SSH_USER` | `deploy` |

### Bước 3 — Dùng trong workflow

```yaml
  deploy:
    runs-on: ubuntu-latest
    needs: build
    steps:
      - name: Setup SSH key
        run: |
          mkdir -p ~/.ssh
          echo "${{ secrets.SSH_PRIVATE_KEY }}" > ~/.ssh/id_ed25519
          chmod 600 ~/.ssh/id_ed25519
          ssh-keyscan -H "${{ secrets.SSH_HOST }}" >> ~/.ssh/known_hosts

      - name: Run on server
        run: |
          ssh ${{ secrets.SSH_USER }}@${{ secrets.SSH_HOST }} \
            'uname -a && ls -lh /opt/myapp/'
```

### Bước 4 — Thử làm lộ secret

Thêm một step `run: echo "${{ secrets.SSH_HOST }}"` rồi push. Nhìn log:

```
***
```

GitHub tự che. **Nhưng đừng tin vào đó** — xem Bẫy #2.

---

## 🔍 Chuyện gì vừa xảy ra

**Secret được tiêm vào lúc chạy, không nằm trong repo.** Runner nhận giá trị qua biến môi trường, dùng xong máy bị huỷ.

**Nguyên tắc quyền tối thiểu.** Key `ci_deploy` chỉ vào được **một** user trên **một** server, làm được **một** việc. So với key cá nhân của bro — thứ mở được mọi server bro có quyền. Server bị chiếm thì thiệt hại giới hạn ở đúng chỗ đó.

**`ssh-keyscan` không phải thủ tục thừa.** Không có nó, SSH sẽ hỏi *"máy lạ, có tin không?"* và pipeline treo mãi. Nhưng nó cũng có nghĩa là bro **tin bất kỳ máy nào** trả lời ở IP đó — chấp nhận được với server của mình, không chấp nhận được với môi trường nhạy cảm (lúc đó phải ghim fingerprint cụ thể).

**Ba mức nơi cất secret**, chọn theo phạm vi:

| Mức | Phạm vi | Dùng khi |
|---|---|---|
| Repository secret | Một repo | Mặc định |
| Environment secret | Một môi trường (`prod`, `staging`) | Cần **duyệt tay** trước khi dùng |
| Organization secret | Nhiều repo | Token dùng chung, ví dụ registry |

---

## ⚠️ Bẫy

> **1. Dùng key SSH cá nhân cho CI.**
> Repo bị lộ hoặc runner bị chiếm là kẻ tấn công vào được **mọi server** bro có quyền. Luôn tạo key riêng, gắn với user riêng, quyền tối thiểu.

> **2. Tin rằng GitHub sẽ che mọi secret.**
> Nó chỉ che khi chuỗi khớp **chính xác**. Nếu bro `base64` nó, cắt một nửa, hay in ra dạng JSON có escape — nó hiện nguyên. **Đừng bao giờ cố in secret ra để debug.**

> **3. Secret trong log của lệnh, không phải trong `echo`.**
> `curl -H "Authorization: Bearer $TOKEN" -v` sẽ in header ra stderr. `mvn -X` in cả settings. Cẩn thận với các cờ verbose.

> **4. Key không hết hạn, không ai nhớ nó tồn tại.**
> Ghi lại: key nào, cho repo nào, vào server nào, tạo ngày nào. Đặt lịch xoay 6–12 tháng. Nhân viên nghỉ việc mà key CI vẫn sống là lỗ hổng phổ biến.

> **5. `secrets` không có trong pull request từ fork.**
> GitHub cố tình không cấp — nếu không, ai cũng mở được PR để in secret của bro. Nên job deploy phải giới hạn ở nhánh của chính repo.

---

## ✅ Tự kiểm tra

**1.** Vì sao không dùng key SSH cá nhân cho CI, dù nó chạy được?

<details>
<summary>Đáp án</summary>

**Phạm vi thiệt hại.** Key cá nhân mở được mọi server bro có quyền. Runner bị chiếm hoặc secret bị lộ là mất tất cả cùng lúc.

Key riêng cho CI: một user, một server, một việc. Bị lộ thì thu hồi đúng nó, không ảnh hưởng gì khác — và biết chính xác cái gì đã bị ảnh hưởng.

Đây là nguyên tắc **least privilege**, áp dụng được cho mọi credential chứ không riêng SSH.
</details>

**2.** Bro thêm `run: echo $TOKEN | base64` để debug. GitHub có che không?

<details>
<summary>Đáp án</summary>

**Không.** GitHub che bằng cách so khớp chuỗi **chính xác** với giá trị secret. `base64` tạo ra một chuỗi hoàn toàn khác nên nó in nguyên ra log.

Tương tự với: cắt một phần chuỗi, đổi hoa thường, in dạng JSON có escape ký tự.

Kết luận: **cơ chế che là lưới an toàn cuối cùng, không phải chỗ dựa.** Đừng bao giờ cố in secret ra để debug — thay vào đó in độ dài (`${#TOKEN}`) hoặc 4 ký tự đầu.
</details>

**3.** Khi nào dùng environment secret thay vì repository secret?

<details>
<summary>Đáp án</summary>

Khi cần **duyệt tay trước khi deploy**, hoặc khi các môi trường dùng credential khác nhau.

Environment secret gắn với một môi trường (`production`), và môi trường có thể cấu hình *required reviewers* — pipeline dừng chờ người bấm nút mới chạy tiếp và mới truy cập được secret.

Đó là cách cài yêu cầu *"nhánh `main` deploy thủ công"* của [devops-training module 09](../devops-training/09-cicd-co-ban/) mà không phải viết logic thủ công.
</details>

**4.** `ssh-keyscan` làm gì, và nó đánh đổi cái gì?

<details>
<summary>Đáp án</summary>

Nó lấy host key của server rồi ghi vào `known_hosts`, để SSH không hỏi *"máy lạ, có tin không?"* — nếu không hỏi thì pipeline sẽ treo mãi vì không ai trả lời.

**Đánh đổi**: bro đang tin **bất kỳ máy nào** đang trả lời ở IP đó tại thời điểm chạy. Nếu có ai chen giữa (MITM) thì bro tin nhầm.

Chấp nhận được với server của mình. Với môi trường nhạy cảm thì nên **ghim fingerprint cụ thể** vào secret, thay vì scan mỗi lần.
</details>

---

⬅️ [Bài 01](./01-chuyen-gi-vua-xay-ra.md) · [Mục lục](./README.md) · [Bài 03 — Deploy tự động](./03-deploy-tu-dong.md) ➡️
