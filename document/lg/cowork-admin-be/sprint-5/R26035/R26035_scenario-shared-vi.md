# R26035 — Mô phỏng 5 tình huống của `SHARED`

> Chi tiết hoá bảng "Phía Admin BE" — mỗi tình huống có request thật, các bước code chạy, kết quả, và trạng thái DB trước/sau.

---

## DỮ LIỆU NỀN

Cluster `AWX001`, lấy từ Route thật đang chạy:

| Listener | `HOST_NAME` | Capability |
|---|---|---|
| L1 | `awx001.awx.lgcns.com` | `SHARED` (do migration v1.5) |

| Route | Type | `HOST_PREFIX` | Hostname thật |
|---|---|---|---|
| `simulation-inf2026093209` | `DEFAULT` | `simulation-inf2026093209` | `simulation-inf2026093209.awx001.awx.lgcns.com` |
| `portal-custom` | `CUSTOM` | `portal` | `portal.awx001.awx.lgcns.com` |

---

## THỨ TỰ CODE CHẠY

**Khi tạo mới** (`createGatewayListener`):
```
1. Protocol hợp lệ?                     → sai: 400
2. Capability có được gửi không?        → thiếu: 400 err.7.isRequired
3. Định dạng HOST_NAME?                 → sai: 400 invalidListenerHostName
4. Trùng canonical toàn hệ thống?       → trùng: 409 duplicateHostName
5. Lấy Gateway để biết cluster
6. validatePathListenerHostName()  ← CHỈ chạy khi PATH_ONLY hoặc SHARED
     6a. Tên dành riêng?                        → 400 reservedListenerHostName
     6b. Trùng listener Path khác cùng cluster? → 409 listenerHostNameConflict
     6c. Đụng hostname Route Host?              → 409 listenerHostNameConflict
7. Lấy port từ cluster → lưu DB
```

**Khi sửa** (`updateGatewayListener`): chạy `applyListenerCapabilityTransition()` **trước**, rồi mới merge các field khác. Bước 4 (check trùng) **không chạy** ở luồng này.

---

## TÌNH HUỐNG 1 — Tạo mới với `SHARED`

> Bảng ghi: *"Chạy đủ validate, gồm cả check reserved name + check xung đột"*

### 1a. Thành công ✅

```json
POST /v1/api/cluster/gateway-listener/create
{ "gatewayId": 1, "protocol": "HTTPHTTPS",
  "hostName": "shop.lgcns.com", "listenerRouteCapability": "SHARED" }
```

| Bước | Kết quả |
|---|---|
| 3. Định dạng | ✅ 3 label, không ký tự cấm |
| 4. Trùng canonical | ✅ Chưa có listener nào |
| 6a. Tên dành riêng | ✅ `shop` không khớp mẫu `-aer<số>`/`-inf<số>` |
| 6b. Listener Path khác | ✅ L1 là `awx001.awx.lgcns.com`, khác |
| 6c. Route Host | ✅ Không route nào ghép ra `shop.lgcns.com` |

→ **200.** DB thêm dòng `HOST_NAME = shop.lgcns.com`, `LISTENER_ROUTE_CAPABILITY = SHARED`.

Từ giờ listener này nhận **cả 2 kiểu Route**.

### 1b. Fail vì tên dành riêng ❌

```json
{ "hostName": "simulation-inf2026093209.awx001.awx.lgcns.com",
  "listenerRouteCapability": "SHARED" }
```

Bước 6a: label đầu `simulation-inf2026093209` khớp mẫu `<gì đó>-inf<số>`.

→ **400 `awx.admin.reservedListenerHostName`**

> Dừng ở 6a, **không chạy tới 6c**. Nên dù hostname này cũng đang bị Route `DEFAULT` chiếm, lỗi trả về vẫn là "tên dành riêng" chứ không phải "xung đột".

### 1c. Fail vì đụng Route Host ❌

```json
{ "hostName": "portal.awx001.awx.lgcns.com",
  "listenerRouteCapability": "SHARED" }
```

| Bước | Kết quả |
|---|---|
| 6a | ✅ `portal` không khớp mẫu → đi tiếp |
| 6c | ❌ Ghép `portal` + `awx001.awx.lgcns.com` = trùng khớp |

→ **409 `awx.admin.listenerHostNameConflict`**

### 1d. Cùng tên đó nhưng chọn `SUBDOMAIN_ONLY` ✅

```json
{ "hostName": "portal.awx001.awx.lgcns.com",
  "listenerRouteCapability": "SUBDOMAIN_ONLY" }
```

Bước 6 **bị bỏ qua hoàn toàn** (không phục vụ Path).

→ **200, tạo được.**

**So sánh 1c vs 1d: cùng Host Name, chỉ khác capability, khác hẳn kết quả.** Đây là lý do tồn tại của cả trường `LISTENER_ROUTE_CAPABILITY`.

---

## TÌNH HUỐNG 2 — `SUBDOMAIN_ONLY` → `SHARED`

> Bảng ghi: *"Cho, nhưng phải qua check xung đột — giờ mới bắt đầu phục vụ tại chính domain gốc"*

**Vì sao phải check:** khi còn là `SUBDOMAIN_ONLY`, listener chỉ đẻ tên miền con (`abc.portal.awx001...`), **không phục vụ tại chính hostname của nó**. Chuyển sang `SHARED` là lúc nó **bắt đầu nhận Route Path chạy ngay tại hostname gốc** → phải kiểm tra hostname đó có ai chiếm chưa.

### 2a. Thành công ✅

Listener `shop2.lgcns.com` đang là `SUBDOMAIN_ONLY`:

```json
POST /v1/api/cluster/gateway-listener/update
{ "listenerId": 7, "listenerRouteCapability": "SHARED" }
```

| Bước | Kết quả |
|---|---|
| Ma trận chuyển đổi | ✅ `SUBDOMAIN_ONLY` → `SHARED` là mở rộng |
| 6a/6b/6c chạy lại với `shop2.lgcns.com` | ✅ Sạch |

→ **200.** DB đổi `SUBDOMAIN_ONLY` → `SHARED`. `HOST_NAME` **không đổi**.

### 2b. Fail ❌ — chính là listener tạo ở 1d

Listener `portal.awx001.awx.lgcns.com` (`SUBDOMAIN_ONLY`, tạo được ở 1d) giờ xin mở rộng:

```json
{ "listenerId": 8, "listenerRouteCapability": "SHARED" }
```

Bước 6c chạy → đụng Route Host `portal-custom`.

→ **409 `awx.admin.listenerHostNameConflict`**, capability **giữ nguyên** `SUBDOMAIN_ONLY`.

> **Đây là tình huống hay nhất của cả ticket:** listener này **tạo được** ở dạng `SUBDOMAIN_ONLY` (1d) nhưng **không mở rộng được** sang `SHARED`. Muốn mở rộng thì phải gỡ Route `portal-custom` trước.

---

## TÌNH HUỐNG 3 — `PATH_ONLY` → `SHARED`

> Bảng ghi: *"Cho, bỏ qua check — vốn đã phục vụ Path rồi"*

Listener `shop.lgcns.com` đang là `PATH_ONLY`:

```json
{ "listenerId": 9, "listenerRouteCapability": "SHARED" }
```

Code vào nhánh `PATH_ONLY` → `SHARED`: **set thẳng, không gọi `validatePathListenerHostName`**.

→ **200**, luôn thành công.

**Lý do:** listener này đã phục vụ Path từ trước, tập Route Path hiện có đã hợp lệ. Chạy lại kiểm tra chỉ tạo rủi ro chặn nhầm một listener đang chạy bình thường. Requirement chỉ định trực tiếp điều này, không phải suy diễn.

> ⚠️ **Điểm cần biết:** đây là một "lỗ hổng có chủ ý". Nếu vì lý do nào đó hostname của listener `PATH_ONLY` **đã** đụng Route Host (do dữ liệu cũ, hoặc do Route được tạo sau), thì việc mở rộng sang `SHARED` **vẫn lọt** vì không kiểm tra lại. Requirement chấp nhận đánh đổi này.

---

## TÌNH HUỐNG 4 — `SHARED` → kiểu riêng

> Bảng ghi: *"❌ Chặn 400"*

### 4a. `SHARED` → `SUBDOMAIN_ONLY`

```json
{ "listenerId": 1, "listenerRouteCapability": "SUBDOMAIN_ONLY" }
```
→ **400 `awx.admin.invalidListenerCapabilityTransition`**

### 4b. `SHARED` → `PATH_ONLY`
→ **400**, cùng mã lỗi.

**Vì sao chặn:** listener L1 đang có Route Host `simulation-inf2026093209` chạy. Nếu cho thu hẹp về `PATH_ONLY`, Route đó lập tức trở thành **không hợp lệ với khai báo của listener** — dữ liệu tự mâu thuẫn với chính nó. Code không đi gỡ Route hộ, nên cách an toàn duy nhất là cấm thu hẹp.

Tương tự, `SUBDOMAIN_ONLY` ↔ `PATH_ONLY` (đổi ngang) cũng **400**.

---

## TÌNH HUỐNG 5 — Gửi lại `SHARED`

> Bảng ghi: *"Không làm gì, coi như không đổi"*

### 5a. Gửi trùng giá trị hiện tại

```json
{ "listenerId": 1, "externalHttpPort": "30100", "listenerRouteCapability": "SHARED" }
```

Code so `requested == current` → **return sớm**, không validate gì. Sau đó merge external port bình thường.

→ **200**, chỉ port được cập nhật.

**Vì sao cần nhánh này:** FE thường gửi lại nguyên form gồm cả capability hiện tại. Nếu code coi "gửi capability = có ý định đổi" thì mọi lần sửa port đều dính lỗi chuyển đổi.

### 5b. Không gửi capability

```json
{ "listenerId": 1, "externalHttpPort": "30100" }
```
`requested == null` → cũng return sớm. → **200.**

### 5c. ⚠️ Trường hợp lỗi: capability hiện tại đang `null`

Nếu migration **backfill sót** một bản ghi (`LISTENER_ROUTE_CAPABILITY` = null), rồi ai đó update listener đó:

| So sánh | Kết quả |
|---|---|
| `requested = SHARED`, `current = null` | Không khớp nhánh nào → rơi xuống `throw` cuối |

→ **400 `awx.admin.invalidListenerCapabilityTransition`** — **báo sai bản chất lỗi**. Nguyên nhân thật là thiếu dữ liệu, không phải người dùng chuyển đổi sai.

Đây là điểm em xếp mức **Cao** trong file review. Cộng thêm entity khai `nullable = false` → **bắt buộc chạy DB migration trước, deploy code sau**.

---

## BẢNG TỔNG HỢP

| # | Tình huống | Input | Kết quả |
|---|---|---|---|
| 1a | Tạo mới `SHARED`, tên sạch | `shop.lgcns.com` | ✅ 200 |
| 1b | Tạo mới `SHARED`, tên dành riêng | `simulation-inf...` | ❌ 400 reserved |
| 1c | Tạo mới `SHARED`, đụng Route Host | `portal.awx001...` | ❌ 409 conflict |
| 1d | Cùng tên 1c nhưng `SUBDOMAIN_ONLY` | `portal.awx001...` | ✅ 200 |
| 2a | `SUBDOMAIN_ONLY` → `SHARED`, sạch | — | ✅ 200 |
| 2b | `SUBDOMAIN_ONLY` → `SHARED`, đụng Route | — | ❌ 409 conflict |
| 3 | `PATH_ONLY` → `SHARED` | — | ✅ 200, bỏ qua check |
| 4a/4b | `SHARED` → kiểu riêng | — | ❌ 400 transition |
| 5a/5b | Gửi lại `SHARED` / không gửi | — | ✅ 200, no-op |
| 5c | `current = null` (backfill sót) | — | ⚠️ 400 sai bản chất |

---

## KIỂM CHỨNG BẰNG SQL

**Xem capability hiện tại + phát hiện bản ghi backfill sót (case 5c):**
```sql
SELECT l.LISTENER_ID, l.HOST_NAME, l.LISTENER_ROUTE_CAPABILITY, l.DEL_YN
FROM tae_gateway_listener l
JOIN tae_gateway_mgmt g ON g.GATEWAY_ID = l.GATEWAY_ID
WHERE g.CLUSTER_ID = 'AWX001'
ORDER BY l.LISTENER_ROUTE_CAPABILITY IS NULL DESC, l.LISTENER_ID;
```
Dòng nào `LISTENER_ROUTE_CAPABILITY` là `NULL` → chính là case 5c.

**Danh sách hostname mà listener có Path không được trùng (dữ liệu của bước 6c):**
```sql
SELECT r.ROUTE_NAME, r.ROUTE_TYPE,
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

---

## BA ĐIỀU RÚT RA

1. **`SHARED` khi tạo mới thì bị soi kỹ nhất**, nhưng khi *mở rộng từ* `PATH_ONLY` thì lại **không bị soi gì**. Không mâu thuẫn — vì listener đó đã phục vụ Path sẵn rồi.
2. **Tạo được không có nghĩa là mở rộng được.** Case 1d tạo thành công nhưng 2b mở rộng thất bại, cùng một Host Name.
3. **`SHARED` là đường một chiều.** Vào rồi không ra được. Mà migration đặt toàn bộ listener cũ = `SHARED` → đám legacy kẹt vĩnh viễn ở trạng thái rộng nhất.

---

> Xem thêm: `R26035_scenario-thuc-te-vi.md` (9 kịch bản tổng quát) · `R26035_kien-thuc-nen-k8s-gateway-vi.md` (khái niệm) · `R26035_dev-code-review-vi.md` (review code).
