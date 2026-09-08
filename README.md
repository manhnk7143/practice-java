# R26035 — Hiểu task qua 1 flow thực tế

> Thay vì học khái niệm rời rạc, đi theo **một kịch bản có thật từ đầu đến cuối**, xem mỗi bước ai làm, đụng bảng nào, và R26035 thay đổi chỗ nào.

**Bối cảnh giả định:** khách hàng mới, domain `awx.lgcns.com`, cluster `HYB001`.

---

## PHẦN 0 — GIẢI THÍCH KIỂU KHÔNG KỸ THUẬT

Hình dung hệ thống như **một khu đô thị**, mỗi môi trường/dịch vụ là **một hộ dân** cần có địa chỉ để khách tìm tới.

| Trong hệ thống | Ví von |
|---|---|
| Cluster | Khu đô thị |
| Gateway | Cổng chính + bảo vệ của khu |
| Listener | Quầy tiếp đón ở cổng, giữ **tên khu** để cấp địa chỉ |
| `HOST_NAME` | Tên khu, ví dụ *"Khu Awx"* |
| HTTPRoute | Tấm biển địa chỉ của một hộ cụ thể |
| Certificate | Giấy chứng nhận địa chỉ đó là thật |

### Có 2 cách đánh địa chỉ cho các hộ

**Cách 1 — mỗi hộ một nhà mặt phố riêng** (Host-based)
```
Nhà Simulation, Khu Awx    →  simulation.awx.lgcns.com
Nhà Dev-test,   Khu Awx    →  dev-test.awx.lgcns.com
```

**Cách 2 — tất cả ở chung một toà, phân biệt bằng số phòng** (Path-based)
```
Khu Awx, phòng 001         →  awx.lgcns.com/path001
Khu Awx, phòng 002         →  awx.lgcns.com/path002
```

### Vấn đề khiến BA phải làm ticket này

Giấy chứng nhận địa chỉ (certificate) có 2 loại, và **không loại nào phủ được cả hai cách trên**:

- Giấy loại A: chứng nhận **"mọi nhà mặt phố trong Khu Awx"** → dùng được cho cách 1, **không** dùng được cho chính "Khu Awx"
- Giấy loại B: chứng nhận **"Khu Awx"** → dùng được cho cách 2

Trước đây hệ thống cho một quầy tiếp đón cấp **cả hai kiểu địa chỉ cùng lúc** mà không hỏi han gì. Khách chỉ xin một loại giấy → tới lúc có người ghé thăm mới phát hiện **địa chỉ không có giấy chứng nhận** → khách không vào được.

### R26035 làm gì

Bắt quầy tiếp đón **khai báo trước** mình cấp kiểu địa chỉ nào — *chỉ nhà mặt phố*, *chỉ số phòng*, hay *cả hai* — để khách biết đường xin đúng giấy ngay từ đầu.

Kèm thêm 3 luật cho chặt chẽ:
1. **Không hai quầy trùng tên khu** — dễ loạn địa chỉ
2. **Không cấp địa chỉ đã có người ở** — tránh hai nhà cùng một địa chỉ
3. **Không dỡ quầy khi còn hộ đang dùng địa chỉ do quầy đó cấp**

> Phần mình code (Admin BE) chỉ là **quyển sổ ghi chép của quầy tiếp đón** — kiểm tra khai báo có hợp lệ không rồi ghi sổ. Việc dựng cổng, làm biển địa chỉ, xin giấy chứng nhận là của người khác.

---

## PHẦN 1 — FLOW THỰC TẾ, 6 BƯỚC

### Bước 0 — DevOps dựng Gateway trên cluster

DevOps viết file YAML và apply lên K8s:

```yaml
kind: Gateway
metadata: { name: envoy-gw, namespace: envoy-gw }
spec:
  listeners:
    - { name: http,  protocol: HTTP,  port: 80 }
    - { name: https, protocol: HTTPS, port: 443, tls: { certificateRefs: [...] } }
```

Từ giờ cluster có "cửa khẩu" tên `envoy-gw`, mở port 80 và 443.

> **Admin BE không tham gia bước này.** Gateway phải có sẵn trên cluster trước.

---

### Bước 1 — Admin đăng ký Gateway đó vào hệ thống

System Administrator vào màn Gateway Controller, nhập tên + namespace của Gateway.

| | |
|---|---|
| **API** | `POST /v1/api/cluster/gateway/create` |
| **Code** | `ClusterServiceImpl.createGateway()` |
| **Làm gì** | Gọi `KubernetesClient.readGatewayConfig()` để **kiểm tra Gateway có thật trên cluster không** → nếu có thì ghi 1 dòng vào `tae_gateway_mgmt` |
| **Ghi DB** | `tae_gateway_mgmt` (`CLUSTER_ID`, `GATEWAY_NAME`, `GATEWAY_NAMESPACE`) |
| **Có tạo gì trên cluster không** | **Không.** Chỉ đọc để verify. (Riêng SecurityPolicy nếu bật thì mới ghi lên cluster) |

**Đây là điểm mấu chốt:** Admin chỉ **"đăng ký tham chiếu"** tới Gateway có sẵn, chứ không tạo Gateway.

---

### Bước 2 — Admin đăng ký "listener logic" ⭐ CHỖ R26035 SỬA NHIỀU NHẤT

System Administrator nhập `HOST_NAME = awx.lgcns.com` và bấm lưu.

| | |
|---|---|
| **API** | `POST /v1/api/cluster/gateway-listener/create` |
| **Code** | `ClusterServiceImpl.createGatewayListener()` |
| **Ghi DB** | `tae_gateway_listener` |

Code làm 2 việc:
1. Gọi `readGatewayConfig()` → lấy về port và tên listener vật lý → ghép thành `PORT = "80/443"`, `LISTENER_NAME = "http/https"` (hàm `buildListenerResolved`)
2. Ghi 1 dòng vào `tae_gateway_listener`

**Cần hiểu rõ `HOST_NAME` là gì:**

Nó **không phải** hostname của listener vật lý trên K8s. Bằng chứng: class `GatewayLookup.Listener` mà code dùng để đọc Gateway **chỉ có `name`, `port`, `protocol`, `tls` — không có field `hostname`**.

`HOST_NAME` là **domain đại diện** — nguyên liệu để **Portal** sau này ghép ra hostname thật cho từng môi trường.

> **Không có gì được tạo trên Kubernetes ở bước này.** Chỉ là 1 dòng trong DB.

---

### Bước 3 — User tạo môi trường phân tích (Portal làm)

User vào Portal, tạo môi trường mới, chọn listener vừa đăng ký ở bước 2.

| | |
|---|---|
| **Ai làm** | **Portal**, không phải Admin BE |
| **Ghi DB** | `tae_anly_env_create_mgmt.HTTP_SUBDOMAIN_LISTENER_ID` = ID listener vừa chọn |

> Với dịch vụ inference thì tương tự nhưng ghi vào `tae_infer_env_network.HTTP_SUBDOMAIN_LISTENER_ID` hoặc `HTTP_PATH_LISTENER_ID`.

**Ghi nhớ:** đây chính là 3 cột mà R26035 bắt Admin phải **check trước khi cho xoá listener**.

---

### Bước 4 — Portal ghép hostname và tạo HTTPRoute thật

Portal lấy `HOST_NAME` từ listener, ghép với tiền tố của môi trường:

```
HOST_PREFIX  = "aer00010"          (mã môi trường)
HOST_NAME    = "awx.lgcns.com"     (từ listener ở bước 2)
                    ↓
hostname thật = "aer00010.awx.lgcns.com"
```

Rồi Portal tạo `HTTPRoute` thật trên cluster:

```yaml
kind: HTTPRoute
spec:
  parentRefs: [{ name: envoy-gw, sectionName: https }]
  hostnames: [ aer00010.awx.lgcns.com ]     ← hostname vừa ghép
  rules:
    - matches: [{ path: { type: PathPrefix, value: / } }]
      backendRefs: [{ name: svc-aer00010, port: 8080 }]
```

Đồng thời ghi DB:

| Bảng | Nội dung |
|---|---|
| `tae_route_mgmt` | `LISTENER_ID`, `ROUTE_NAME`, `ROUTE_TYPE` (`DEFAULT`/`CUSTOM`/`TEST`) |
| `tae_http_route` | `HOST_PREFIX` = `"aer00010"` |

> **Admin BE không làm bước này.** Nhưng R26035 bắt Admin phải **đọc 2 bảng này** để kiểm tra xung đột.

---

### Bước 5 — User truy cập URL

```
Trình duyệt gõ  https://aer00010.awx.lgcns.com/api/abc
   │
   │ (1) DNS: "aer00010.awx.lgcns.com" → IP cluster
   │     ⚠ Cần bản ghi wildcard *.awx.lgcns.com thì subdomain mới resolve được
   ▼
   │ (2) Bắt tay TLS trên port 443
   │     ⚠ Certificate phải phủ được "aer00010.awx.lgcns.com"
   ▼
Gateway envoy-gw
   │ (3) Đọc header Host + path → tìm HTTPRoute khớp
   ▼
HTTPRoute (tạo ở bước 4)  →  Service  →  Pod  →  app
```

**Hai chỗ có chữ ⚠ chính là lý do đẻ ra R26035** — xem Phần 2.

---

### Bước 6 — Admin muốn xoá listener

| | |
|---|---|
| **API** | `POST /v1/api/cluster/gateway-listener/delete` |
| **Code** | `ClusterServiceImpl.deleteGatewayListener()` |
| **Vấn đề cũ** | Chỉ check `tae_route_mgmt` → listener đang được môi trường ở **bước 3** dùng vẫn **xoá lọt** |
| **R26035** | Phải check thêm `tae_anly_env_create_mgmt` và `tae_infer_env_network` |

---

## PHẦN 2 — VÌ SAO CẦN R26035?

Ở **bước 2**, listener `awx.lgcns.com` hiện đang cho dùng cả 2 kiểu URL cùng lúc:

| Kiểu | URL sinh ra | Cert cần có |
|---|---|---|
| **Host-based** (subdomain) | `aer00010.awx.lgcns.com` | `*.awx.lgcns.com` |
| **Path-based** | `awx.lgcns.com/path0001` | `awx.lgcns.com` |

Vấn đề: **wildcard cert `*.awx.lgcns.com` KHÔNG phủ chính `awx.lgcns.com`**. Đây là quy tắc của TLS, không phải lỗi hệ thống.

→ Khách dùng cả 2 kiểu mà chỉ chuẩn bị 1 cert → tới **bước 5(2)** mới phát hiện lỗi TLS. Hệ thống trước giờ **không cảnh báo gì**.

**Giải pháp của R26035:** bắt listener khai báo trước ở bước 2 rằng nó nhận kiểu Route nào:

| Giá trị | Nghĩa | Cert khách cần chuẩn bị |
|---|---|---|
| `SUBDOMAIN_ONLY` | Chỉ Host-based | `*.awx.lgcns.com` |
| `PATH_ONLY` | Chỉ Path-based | `awx.lgcns.com` |
| `SHARED` | Cả hai | **Cả hai** |

> Admin **chỉ ghi nhận ý định và hiển thị lưu ý**, không kiểm tra cert có đủ hay không — requirement loại trừ rõ ràng.

---

## PHẦN 3 — ADMIN BE PHẢI LÀM NHỮNG GÌ

### Bảng mapping: yêu cầu gốc → bước nào → làm gì

| Yêu cầu (requirement) | Rơi vào bước | Admin BE phải làm |
|---|---|---|
| Thêm `LISTENER_ROUTE_CAPABILITY` | Bước 2 | Thêm field vào entity + 4 API (list/detail/create/update). **Cột DB do đội common DB migration thêm**, không phải mình |
| HOST_NAME mới chỉ nhận domain cố định | Bước 2 | Validate format lúc create: chặn `*`, scheme, port, path |
| Chặn trùng HOST_NAME toàn hệ thống | Bước 2 | So sánh canonical (lowercase, bỏ dấu chấm cuối), phạm vi mọi Gateway/cluster |
| Listener có Path không được đụng hostname Route Host | Bước 2 ↔ đọc dữ liệu bước 4 | Query `tae_route_mgmt` + `tae_http_route`, ghép `HOST_PREFIX + HOST_NAME`, so exact, chỉ xét `DEFAULT`/`CUSTOM` |
| Không dùng reserved host name | Bước 2 | Chặn hostname dạng `<gì đó>-aer<số>` / `-inf<số>` (tên dành cho Route tự sinh ở bước 4) |
| Capability chỉ được mở rộng | Bước 2 (update) | Chỉ cho `SUBDOMAIN_ONLY`→`SHARED` và `PATH_ONLY`→`SHARED` |
| Chặn xoá khi còn tham chiếu | Bước 6 | Check thêm 2 bảng môi trường của bước 3 |
| Dữ liệu cũ không bị áp ngược quy tắc | Bước 2 (update/detail) | Listener wildcard cũ vẫn xem/sửa port bình thường |

### Vì sao lại có luật "listener Path phải check xung đột"?

Quay lại **bước 4**: đã tồn tại hostname thật `aer00010.awx.lgcns.com`.

Giờ ở **bước 2**, ai đó đăng ký listener mới `HOST_NAME = aer00010.awx.lgcns.com`, kiểu `PATH_ONLY`. Nếu cho qua, tới bước 4 sẽ có **2 HTTPRoute giành nhau 1 hostname**:

```
Route cũ:  hostname = aer00010.awx.lgcns.com , path Prefix "/"          ← 1 ký tự
Route mới: hostname = aer00010.awx.lgcns.com , path Prefix "/path0001"  ← 9 ký tự
```

**Chuyện gì xảy ra khi 2 Route cùng hostname?** Gateway API **không loại bỏ cái nào** — nó gộp cả hai lại rồi mới xét từng request. Quy tắc chọn: Exact path thắng Prefix, và giữa các Prefix thì **prefix dài hơn thắng**.

| Request | Đi về đâu |
|---|---|
| `aer00010.awx.lgcns.com/abc` | Route **cũ** (chỉ khớp `/`) |
| `aer00010.awx.lgcns.com/path0001` | Route **mới** — prefix dài hơn thắng |
| `aer00010.awx.lgcns.com/path0001/xyz` | Route **mới** |

→ Route mới **cắt mất một nhánh đường dẫn** của route cũ (không phải chiếm sạch traffic).

**Nguy hiểm ở chỗ nó diễn ra im lặng:**
- Không lỗi nào bắn ra, cả 2 Route đều `Accepted: True`
- Chủ môi trường cũ không được báo gì — ứng dụng của họ trước đó phục vụ `/path0001` thì giờ URL đó trả về nội dung service khác
- Khó truy vết: nhìn vào môi trường cũ thấy vẫn bình thường, phải đọc HTTPRoute của người khác mới hiểu
- Ở tầng dữ liệu: cùng một hostname giờ thuộc **2 listener khác nhau** → mơ hồ ai là chủ, xoá listener này thì route kia ra sao

Vì vậy chặn ngay từ bước 2 rẻ hơn nhiều so với để lọt rồi đi gỡ.

> Thứ tự ưu tiên trên là **theo spec Gateway API**; hành vi thực tế của Envoy trên cluster mình **chưa được kiểm chứng**. Requirement gốc chỉ yêu cầu chặn, **không giải thích lý do** — phần cơ chế trên là suy ra từ spec.

Còn `SUBDOMAIN_ONLY` **không cần check**, vì nó không phục vụ tại chính hostname đó — nó chỉ đẻ ra tên miền con bên dưới.

---

## PHẦN 4 — RANH GIỚI: AI LÀM GÌ

| Việc | Admin BE | Portal | DevOps/K8s |
|---|---|---|---|
| Dựng Gateway trên cluster | | | ✅ |
| Chuẩn bị DNS + certificate | | | ✅ (khách/DevOps) |
| Đăng ký Gateway vào DB | ✅ | | |
| Đăng ký listener logic + validate | ✅ | | |
| Chọn listener cho môi trường | | ✅ | |
| Ghép hostname, tạo HTTPRoute thật | | ✅ | |
| Kiểm tra cert có đủ không | ❌ ngoài phạm vi | | ✅ |
| Kiểm tra path conflict giữa các Route | ❌ ngoài phạm vi | ✅ | |
| Chặn xoá listener đang dùng | ✅ | | |

**Câu tóm gọn nhất:** Admin BE **không đụng gì tới Kubernetes** ngoài việc **đọc** Gateway để lấy port. Toàn bộ R26035 là **validate dữ liệu trong DB** trước khi cho ghi.

---

## PHẦN 5 — TỰ KIỂM TRA XEM ĐÃ THẤM CHƯA

1. `HOST_NAME` trong `tae_gateway_listener` là hostname của listener vật lý trên K8s — **đúng hay sai?**
2. Gọi API tạo listener của Admin có tạo ra thứ gì trên cluster không?
3. Hostname `aer00010.awx.lgcns.com` được ghép từ đâu, ở bước nào, do ai làm?
4. Vì sao `SUBDOMAIN_ONLY` không cần check xung đột còn `PATH_ONLY` thì cần?
5. Vì sao cột `LISTENER_ROUTE_CAPABILITY` không nằm trong code của mình mà vẫn chặn được release?

<details>
<summary>Đáp án</summary>

1. **Sai.** Là domain đại diện của Admin. Class đọc Gateway từ K8s còn không có field `hostname`.
2. **Không.** Chỉ đọc Gateway để lấy port/tên, rồi ghi 1 dòng DB.
3. Ở **bước 4, do Portal làm**: `HOST_PREFIX` (`tae_http_route`) + `HOST_NAME` (listener).
4. Vì `SUBDOMAIN_ONLY` chỉ đẻ tên miền con, không phục vụ tại chính hostname đó nên không giành hostname với Route Host nào.
5. Vì entity khai `nullable = false` — nếu code lên trước khi đội DB thêm cột thì **toàn bộ API listener chết**. Phải chạy DB trước, code sau.

</details>

---

> Xem tiếp: `R26035_analysis_vi.md` (phân tích requirement) · `R26035_dev-code-review-vi.md` (review code dev HQ đã viết).
