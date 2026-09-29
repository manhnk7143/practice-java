# R26035 — Kịch bản thực tế (dùng kèm file kiến thức nền)

> Đọc cùng `R26035_kien-thuc-nen-k8s-gateway-vi.md`. File kia giải thích **khái niệm**, file này cho **số thật** để chạy thử từng tình huống.

---

## DỮ LIỆU NỀN

Lấy từ Route thật đang chạy trên hệ thống (màn HttpRoute Detail của Portal):

| Thông tin | Giá trị |
|---|---|
| Cluster | `AWX001` |
| Listener domain đại diện (`HOST_NAME`) | `awx001.awx.lgcns.com` |
| Capability sau migration v1.5 | `SHARED` |
| Route đang có | `simulation-inf2026093209`, type `DEFAULT` |
| `HOST_PREFIX` của route đó | `simulation-inf2026093209` |
| Hostname thật đang chạy | `simulation-inf2026093209.awx001.awx.lgcns.com` |
| Routing Method | Host Based |

Giả sử có thêm 1 route `CUSTOM` do người dùng tự tạo:

| Route | `HOST_PREFIX` | Hostname thật |
|---|---|---|
| `portal-custom` (CUSTOM) | `portal` | `portal.awx001.awx.lgcns.com` |

> Kiểm chứng dữ liệu nền bằng SQL ở cuối file.

---

## THỨ TỰ VALIDATE KHI TẠO LISTENER

Nhớ thứ tự này thì đoán được kịch bản nào ra lỗi gì (lỗi nào bắn trước thì dừng luôn):

```
1. Protocol hợp lệ?                         → sai: 400
2. Có chọn capability chưa?                 → thiếu: 400
3. HOST_NAME đúng định dạng?                → sai: 400  invalidListenerHostName
4. HOST_NAME trùng listener đang chạy?      → trùng: 409 duplicateHostName
5. (chỉ khi PATH_ONLY / SHARED)
   5a. Có phải tên dành riêng?              → phải: 400  reservedListenerHostName
   5b. Đụng hostname Route Host đang chạy?  → đụng: 409  listenerHostNameConflict
6. Lấy port từ cluster → ghi DB
```

---

## CÁC KỊCH BẢN

### KB1 — Đăng ký listener mới hợp lệ ✅

**Nhập:** `HOST_NAME = shop.lgcns.com`, capability = `PATH_ONLY`

| Bước | Kết quả |
|---|---|
| 3. Định dạng | OK — tên miền cố định, 3 label |
| 4. Trùng | Không, chưa có listener nào tên này |
| 5a. Tên dành riêng | Không khớp mẫu `-aer<số>` / `-inf<số>` |
| 5b. Đụng Route Host | Không có route nào ghép ra `shop.lgcns.com` |

→ **Tạo thành công.** DB ghi `HOST_NAME = shop.lgcns.com`, `LISTENER_ROUTE_CAPABILITY = PATH_ONLY`.

Từ giờ listener này **chỉ nhận Route kiểu Path** (`shop.lgcns.com/abc`). Portal sẽ không cho gắn Route kiểu Host vào nó.

---

### KB2 — Nhập Host Name khác hoa/thường ❌ 409

**Nhập:** `HOST_NAME = AWX001.AWX.LGCNS.COM`, capability = `SHARED`

Trước R26035 thì **lọt** (so sánh chuỗi nguyên văn nên `AWX001...` khác `awx001...`) → tạo ra 2 listener trùng ý nghĩa.

Sau R26035: bước 4 chuyển cả 2 vế về chữ thường → phát hiện trùng với listener nền.

→ **409 `awx.admin.duplicateHostName`**, kèm hướng dẫn *"hãy mở rộng listener hiện có sang chế độ dùng chung"*.

---

### KB3 — Nhập Host Name dạng wildcard ❌ 400

**Nhập:** `HOST_NAME = *.awx001.awx.lgcns.com`

Dừng ngay ở bước 3: label đầu là `*` không khớp mẫu ký tự cho phép.

→ **400 `awx.admin.invalidListenerHostName`**

Các trường hợp cũng bị chặn ở bước này: `https://awx.lgcns.com`, `awx.lgcns.com:443`, `awx.lgcns.com/path`, `awx.lgcns.com.`, `127.0.0.1`, `localhost` (chỉ 1 label), domain tiếng Hàn.

> ⚠️ **Nhưng listener cũ đang có `*.` trong DB thì không sao** — xem KB8.

---

### KB4 — Listener Path trùng tên dành riêng ❌ 400

**Nhập:** `HOST_NAME = simulation-inf2026093209.awx001.awx.lgcns.com`, capability = `PATH_ONLY`

Đây đúng là hostname của Route `DEFAULT` đang chạy. Nhưng lỗi trả về **không phải** lỗi xung đột:

Bước 5a chạy **trước** 5b. Label đầu `simulation-inf2026093209` khớp mẫu `<gì đó>-inf<số>`.

→ **400 `awx.admin.reservedListenerHostName`**

**Chi tiết đáng nhớ:** cùng một hostname, tuỳ hình dạng tên mà ra 2 lỗi khác nhau. Tên có dạng `-aer<số>`/`-inf<số>` thì ra 400 (tên dành riêng), tên bình thường thì ra 409 (xung đột) — xem KB5.

---

### KB5 — Listener Path đụng hostname Route đang chạy ❌ 409

**Nhập:** `HOST_NAME = portal.awx001.awx.lgcns.com`, capability = `PATH_ONLY`

| Bước | Kết quả |
|---|---|
| 5a. Tên dành riêng | Không khớp (`portal` không có dạng `-aer`/`-inf`) → đi tiếp |
| 5b. Đụng Route Host | Query ghép `portal` + `awx001.awx.lgcns.com` = `portal.awx001.awx.lgcns.com` → **trùng khớp** |

→ **409 `awx.admin.listenerHostNameConflict`**

**Vì sao phải chặn:** nếu cho qua, sẽ có 2 Route cùng khai một hostname —

```
Route cũ (Host):  portal.awx001.awx.lgcns.com  path Prefix "/"     ← 1 ký tự
Route mới (Path): portal.awx001.awx.lgcns.com  path Prefix "/abc"  ← 4 ký tự
```

Gateway API **không loại bỏ Route nào** — nó gộp cả hai rồi xét từng request, **prefix dài hơn thắng**:

| Request | Đi về đâu |
|---|---|
| `portal.awx001.awx.lgcns.com/xyz` | Route **cũ** |
| `portal.awx001.awx.lgcns.com/abc` | Route **mới** — prefix dài hơn |

→ Route mới **cắt mất nhánh `/abc`** của route cũ, không phải chiếm sạch traffic.

Nguy hiểm vì **im lặng**: cả 2 Route đều `Accepted: True`, không lỗi nào bắn ra, chủ môi trường cũ không hay biết. Thêm nữa, cùng một hostname giờ thuộc 2 listener khác nhau → dữ liệu mơ hồ về quyền sở hữu.

> Thứ tự ưu tiên là theo spec Gateway API; hành vi thực tế của Envoy trên cluster mình chưa kiểm chứng. Requirement chỉ yêu cầu chặn, không giải thích lý do.

---

### KB6 — Cùng tên đó nhưng chọn Host-based ✅

**Nhập:** `HOST_NAME = portal.awx001.awx.lgcns.com`, capability = `SUBDOMAIN_ONLY`

Bước 5 **bỏ qua hoàn toàn** (chỉ chạy cho `PATH_ONLY`/`SHARED`).

→ **Tạo thành công.**

**Vì sao được phép:** `SUBDOMAIN_ONLY` không phục vụ tại chính hostname đó, nó chỉ đẻ ra tên miền con bên dưới như `abc.portal.awx001.awx.lgcns.com`. Không giành hostname với ai.

So sánh KB5 và KB6: **cùng một Host Name, khác capability, khác kết quả.** Đây là điểm cốt lõi của cả ticket.

---

### KB7 — Mở rộng capability

Giả sử có listener `shop.lgcns.com` = `PATH_ONLY` (từ KB1):

| Đổi sang | Kết quả | Vì sao |
|---|---|---|
| `SHARED` | ✅ Cho | Mở rộng. **Không** chạy lại kiểm tra 5a/5b vì vốn đã phục vụ Path rồi |
| `SUBDOMAIN_ONLY` | ❌ 400 | Đổi ngang giữa 2 kiểu riêng |

Với listener `SUBDOMAIN_ONLY` (từ KB6):

| Đổi sang | Kết quả | Vì sao |
|---|---|---|
| `SHARED` | ⚠️ Cho, **nhưng phải qua kiểm tra 5a + 5b** | Giờ mới bắt đầu phục vụ Path nên phải check. Với `portal.awx001.awx.lgcns.com` thì **fail 409** vì đụng Route Host đang chạy |
| `PATH_ONLY` | ❌ 400 | Đổi ngang |

Với listener nền `awx001.awx.lgcns.com` (đã là `SHARED` sau migration):

| Đổi sang | Kết quả |
|---|---|
| `SUBDOMAIN_ONLY` hoặc `PATH_ONLY` | ❌ 400 — thu hẹp, không cho |
| `SHARED` (gửi lại giá trị cũ) | ✅ Không làm gì cả, coi như không đổi |

---

### KB8 — Listener cũ dạng wildcard vẫn dùng bình thường ✅

Giả sử trong DB có listener cũ `HOST_NAME = *.awx001.awx.lgcns.com` (dữ liệu trước v1.5).

| Thao tác | Kết quả |
|---|---|
| Xem chi tiết | ✅ Bình thường, **không** báo lỗi định dạng |
| Sửa external HTTP/HTTPS port | ✅ Bình thường |
| Đăng ký **mới** với tên đó | ❌ 400 (KB3) |

**Đây là kịch bản hồi quy quan trọng nhất.** Quy tắc định dạng mới **chỉ áp cho luồng tạo mới**, tuyệt đối không áp ngược lên dữ liệu cũ — nếu không, mọi listener cũ sẽ không sửa được nữa.

---

### KB9 — Xoá listener đang được dùng ❌ 409

Thử xoá listener nền `awx001.awx.lgcns.com`:

| Nguồn tham chiếu | Có dữ liệu? |
|---|---|
| `tae_route_mgmt.LISTENER_ID` | ✅ Có route `simulation-inf2026093209` |
| `tae_anly_env_create_mgmt.HTTP_SUBDOMAIN_LISTENER_ID` | (tuỳ dữ liệu) |
| `tae_infer_env_network.HTTP_SUBDOMAIN_LISTENER_ID` / `HTTP_PATH_LISTENER_ID` | ✅ Có, vì dịch vụ `INF2026093209` đang dùng |

→ **409 `awx.admin.listenerInUse`**, dữ liệu **không đổi gì**.

**Điểm mới:** trước R26035 chỉ check dòng đầu. Nếu route đã bị xoá nhưng môi trường vẫn trỏ vào listener thì **xoá lọt** → môi trường mất đường vào. Giờ chặn cả 3 nguồn.

Xoá cả Gateway cũng vậy: chỉ cần **1 listener con** bị tham chiếu là chặn toàn bộ.

---

## BẢNG TỔNG HỢP

| KB | Nhập gì | Capability | Kết quả |
|---|---|---|---|
| 1 | `shop.lgcns.com` | `PATH_ONLY` | ✅ Tạo được |
| 2 | `AWX001.AWX.LGCNS.COM` | `SHARED` | ❌ 409 trùng |
| 3 | `*.awx001.awx.lgcns.com` | bất kỳ | ❌ 400 sai định dạng |
| 4 | `simulation-inf2026093209.awx001...` | `PATH_ONLY` | ❌ 400 tên dành riêng |
| 5 | `portal.awx001.awx.lgcns.com` | `PATH_ONLY` | ❌ 409 xung đột |
| 6 | `portal.awx001.awx.lgcns.com` | `SUBDOMAIN_ONLY` | ✅ Tạo được |
| 7 | đổi capability | — | Chỉ mở rộng sang `SHARED` |
| 8 | listener cũ `*.` | — | ✅ Xem/sửa port bình thường |
| 9 | xoá listener đang dùng | — | ❌ 409 đang tham chiếu |

---

## TỰ KIỂM CHỨNG DỮ LIỆU NỀN

**Xem listener và capability hiện tại:**
```sql
SELECT l.LISTENER_ID, l.HOST_NAME, l.LISTENER_ROUTE_CAPABILITY,
       l.PORT, l.DEL_YN, g.CLUSTER_ID
FROM tae_gateway_listener l
JOIN tae_gateway_mgmt g ON g.GATEWAY_ID = l.GATEWAY_ID
WHERE g.CLUSTER_ID = 'AWX001' AND l.DEL_YN = 'N';
```

**Xem toàn bộ hostname thật đang bị chiếm** — chính là dữ liệu mà kiểm tra 5b dùng:
```sql
SELECT r.ROUTE_NAME, r.ROUTE_TYPE, r.ROUTE_NAMESPACE,
       CONCAT(h.HOST_PREFIX, '.',
              TRIM(TRAILING '.' FROM REPLACE(l.HOST_NAME, '*.', ''))) AS hostname_that
FROM tae_route_mgmt r
JOIN tae_http_route h       ON h.ROUTE_ID    = r.ROUTE_ID
JOIN tae_gateway_listener l ON l.LISTENER_ID = r.LISTENER_ID
JOIN tae_gateway_mgmt g     ON g.GATEWAY_ID  = l.GATEWAY_ID
WHERE g.CLUSTER_ID = 'AWX001'
  AND r.ROUTE_TYPE IN ('DEFAULT','CUSTOM')
  AND IFNULL(TRIM(h.HOST_PREFIX),'') <> '';
```

Kết quả câu này = danh sách hostname mà **không listener Path nào được trùng**.

**Đối chiếu với cluster:**
```bash
kubectl get httproute -A -o custom-columns=\
'NS:.metadata.namespace,NAME:.metadata.name,HOSTNAMES:.spec.hostnames'
```

Cột `HOSTNAMES` phải khớp với cột `hostname_that` của câu SQL trên. Lệch nhau nghĩa là DB và cluster đã mất đồng bộ.

---

## BA CÂU ĐỂ TỰ KIỂM TRA

1. Cùng `HOST_NAME = portal.awx001.awx.lgcns.com`, vì sao `PATH_ONLY` bị chặn mà `SUBDOMAIN_ONLY` lại được?
2. `simulation-inf2026093209.awx001.awx.lgcns.com` vừa là tên dành riêng, vừa đụng Route đang chạy — hệ thống trả lỗi nào, vì sao?
3. Listener cũ `*.awx001.awx.lgcns.com` sửa được port nhưng không đăng ký mới được. Vì sao lại không mâu thuẫn?

<details>
<summary>Đáp án</summary>

1. Vì `SUBDOMAIN_ONLY` không phục vụ tại chính hostname đó, chỉ đẻ tên miền con bên dưới → không giành hostname với Route Host nào. Kiểm tra 5a/5b chỉ chạy cho listener có phục vụ Path.
2. **400 tên dành riêng.** Vì bước 5a chạy trước 5b, gặp lỗi là dừng luôn, không chạy tới kiểm tra xung đột.
3. Vì kiểm tra định dạng **chỉ gắn vào luồng tạo mới**. Luồng xem/sửa dùng hàm chuẩn hoá khoan dung (tự bỏ `*.`), không validate. Cố ý thiết kế vậy để dữ liệu cũ không bị khoá.

</details>

---

> Xem thêm: `R26035_kien-thuc-nen-k8s-gateway-vi.md` (khái niệm + flow 6 bước) · `R26035_analysis_vi.md` (phân tích đầy đủ).
