# R26035 — Review code dev HQ: Message code & Đối chiếu Requirement

**Đối tượng review:** branch `feature/gateway-api-listener-improve` (repo `admin-be`), 4 commit của Kim Seong-mo, diff so với `develop`: 11 file, +565/−54.

**Commit list:**

| Commit | Nội dung |
|---|---|
| `57d9d234` | IT250221R-4458 — Cải thiện cơ chế quản lý Gateway listener |
| `ba0de828` | IT250221R-4458 — Sửa lỗi ép kiểu trong lúc validate xoá listener |
| `1dad419a` | IT250221R-4458 — Sửa lỗi ép kiểu trong lúc validate xoá listener |
| `7b7c7936` | IT250221R-4458 — Siết validate xung đột hostname listener, thêm logic chuẩn hoá hostname dạng wildcard |

**Phương pháp:** đọc tĩnh toàn bộ diff và đối chiếu với file requirement gốc. **Chưa build, chưa chạy test, chưa truy vấn DB.** Số dòng trong tài liệu này là số dòng trên file thuộc branch (`ClusterServiceImpl.java` bản branch), không phải bản `develop`.

---

## 1. Các đoạn throw exception KHÔNG theo mã lỗi (hard-code chuỗi)

Quy ước hiện tại của dự án: message hiển thị cho người dùng được lưu ở bảng `tbl_dctnr_mgmt` và được tham chiếu qua message code (ví dụ `awx.admin.listenerInUse`). Các chỗ truyền thẳng chuỗi tiếng Anh/tiếng Hàn vào `ApiException` sẽ **không đa ngôn ngữ được** và hiển thị nguyên văn cho người dùng.

### 1.1. Do dev tự viết/sửa trong loạt commit này (dòng `+` trong diff)

| # | Dòng | Method | Nội dung đang hard-code | HTTP | Requirement có yêu cầu message không | Đánh giá |
|---|---|---|---|---|---|---|
| 1 | 1867 | `retrieveGatewayMgmt` (method **mới do dev tạo**) | `"Gateway not found: " + gatewayId` | 404 | Không nằm trong bảng lỗi của requirement | Dev tách method mới từ `resolveGatewayListenerInfo` và bê nguyên chuỗi hard-code cũ sang. Là dòng mới hoàn toàn → nên chuẩn hoá thành message code luôn |
| 2 | 1795 | `createGatewayListener` | `"err.7.isRequired"` | 400 | Requirement không quy định riêng | Có dùng message code nhưng là **code dùng chung "trường bắt buộc"**, không phải code riêng của listener. Thực tế nhánh này gần như không bao giờ chạy vì `@NotNull` ở `CreateGatewayListenerRequest` đã chặn trước ở tầng controller → dead branch |

### 1.2. Sẵn có từ trước, nằm trong method dev đã sửa (dev giữ nguyên, không chuẩn hoá)

| # | Dòng | Method | Nội dung đang hard-code | HTTP | Requirement có yêu cầu message không | Đánh giá |
|---|---|---|---|---|---|---|
| 3 | 1753 | `retrieveGatewayListenerDetails` | `"Gateway listener not found: " + listenerId` | 404 | ✅ **CÓ** — bảng lỗi mục 3: "listener đã bị xoá hoặc không tồn tại → 404 → hướng dẫn người dùng tải lại danh sách" | **Điểm hụt rõ nhất.** Dev đã sửa dòng ngay trên (`findById` → `findByListenerIdAndDelYn`) để đáp ứng requirement, nhưng giữ nguyên message hard-code → không có hướng dẫn "tải lại danh sách", không đa ngôn ngữ |
| 4 | 1827 | `deleteGatewayListener` | `"Gateway listener not found: " + listenerId` | 404 | ✅ CÓ (như trên) | Cùng vấn đề với #3 |
| 5 | 1839 | `updateGatewayListener` | `"Gateway listener not found: " + input.getListenerId()` | 404 | ✅ CÓ (như trên) | Cùng vấn đề với #3 |
| 6 | 1790 | `createGatewayListener` | `"Unsupported protocol: '" + ... + "'. Accepted values: " + ...` | 400 | Không | Pre-existing, dev chỉ xoá dòng comment phía trên. Nằm ngay trong method trọng tâm của ticket |

### 1.3. Sẵn có từ trước, cùng khu vực chức năng nhưng dev không đụng tới

| # | Dòng | Method | Nội dung đang hard-code | HTTP |
|---|---|---|---|---|
| 7 | 1730 | `retrieveGatewayListenerList` | `"Gateway not found: " + input.getGatewayId()` | 404 |
| 8 | 1761 | `retrievePortGatewayListener` | `"Cluster not found."` | 404 |
| 9 | 1767 | `retrievePortGatewayListener` | `result.getMessage()` (message thô từ Kubernetes client) | 400 |
| 10 | 1885 | `buildListenerResolved` | `"No HTTP or HTTPS listener found in gateway configuration."` | 400 |
| 11 | 1889 | `buildListenerResolved` | `"No HTTP or HTTPS listener name found in gateway configuration."` | 400 |
| 12 | 1894 | `buildListenerResolved` | `"Cannot determine listener info for protocol: " + ...` | 400 |
| 13 | 1608 | `createSecurityPolicy` | Chuỗi tiếng Hàn hard-code, nội dung: "Tên SecurityPolicy đã được đăng ký rồi" | 409 |
| 14 | 1781 / 1819 / 1847 | các khối `catch` chung | `new ApiException(HttpStatus.INTERNAL_SERVER_ERROR, true, e)` | 500 | 

> Ghi chú cho nhóm 1.3: đây là nợ kỹ thuật có sẵn của `ClusterServiceImpl`, **không phải lỗi dev gây ra ở ticket này**. Liệt kê để thấy toàn cảnh và để quyết định có gom vào phạm vi sửa hay không.

### 1.4. Các throw ĐÃ chuẩn (dùng message code) — để đối chiếu

| Dòng | Method | Message code | HTTP | Trạng thái trong `tbl_dctnr_mgmt` |
|---|---|---|---|---|
| 1574 | `deleteGateway` | `awx.admin.listenerInUse` | 409 | ✅ Đã insert (ko/en/ja/de) |
| 1800 | `createGatewayListener` | `awx.admin.duplicateHostName` | 409 | ✅ Đã có sẵn trong DB từ trước |
| 1829 | `deleteGatewayListener` | `awx.admin.listenerInUse` | 409 | ✅ Đã insert |
| 1900 / 1905 / 1910 | `normalizeNewListenerHostName` | `awx.admin.invalidListenerHostName` | 400 | ✅ Đã insert |
| 1938 | `applyListenerCapabilityTransition` | `awx.admin.invalidListenerCapabilityTransition` | 400 | ✅ Đã insert |
| 1948 | `validatePathListenerHostName` | `awx.admin.reservedListenerHostName` | 400 | ✅ Đã insert |
| 1952 / 1955 | `validatePathListenerHostName` | `awx.admin.listenerHostNameConflict` | 409 | ✅ Đã insert |

**Nhận xét:** dev đã chuẩn hoá tốt **toàn bộ message nghiệp vụ mới** (7 vị trí, 6 message code). Phần còn hụt chỉ nằm ở **nhóm lỗi 404 "listener không tồn tại"** — vốn có trong bảng lỗi của requirement nhưng vẫn đang hard-code (mục #3, #4, #5).

**Đề xuất bổ sung 1 message code mới:**

| Message code đề xuất | HTTP | Nội dung EN gợi ý |
|---|---|---|
| `awx.admin.listenerNotFound` | 404 | `The listener has been deleted or does not exist. Refresh the list and try again.` |

---

## 2. Đối chiếu Requirement ↔ Code dev đã viết

Ký hiệu: ✅ đã đáp ứng · ⚠️ đã làm nhưng có điểm cần xác nhận · ❌ chưa làm · ➖ ngoài phạm vi Admin BE

### 2.1. Higher Requirements (mục 1.2 của requirement)

| # | Yêu cầu | Trước (develop) → Sau (branch) | Trạng thái | Dev code ở đâu | Cách xử lý |
|---|---|---|---|---|---|
| H1 | Đăng ký listener bắt buộc nhập phương thức Route hỗ trợ | **Trước:** không tồn tại khái niệm này, tạo listener chỉ cần gatewayId / listenerName / protocol / hostName / port → **Sau:** bắt buộc chọn 1 trong 3 giá trị, thiếu là 400 | ✅ | `ClusterRequest.CreateGatewayListenerRequest` (`@NotNull` trên `listenerRouteCapability`); `ClusterServiceImpl:1795` | Chặn 2 tầng: `@NotNull` ở request + kiểm tra null trong service |
| H2 | HOST_NAME mới chỉ nhận domain cố định (không `*`, scheme, port, path) | **Trước:** không validate gì, nhập `*.awx.lgcns.com` hay `https://x.com:443/a` đều lưu được → **Sau:** chỉ nhận domain cố định ≥ 2 label, sai là 400 | ✅ | `normalizeNewListenerHostName` (`:1898–1912`), `LISTENER_HOST_LABEL_PATTERN` (`:111`), `IPV4_HOST_PATTERN` (`:113`) | Trim-check → lowercase → chặn độ dài > 253 và IPv4 → tách label theo `.`, yêu cầu ≥ 2 label, mỗi label ≤ 63 ký tự khớp regex `[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?`. Dấu `*`, `:`, `/` bị loại gián tiếp vì không khớp regex label |
| H3 | Chặn trùng HOST_NAME active toàn cục, bỏ qua hoa/thường và dấu chấm cuối | **Trước:** `findFirstByHostNameAndDelYn` so sánh **chuỗi nguyên văn** → `AWX.lgcns.com` và `awx.lgcns.com` lọt qua như 2 bản ghi khác nhau → **Sau:** so theo canonical (lowercase + bỏ trailing dot + bỏ `*.`) trong native query | ⚠️ | `GatewayListenerRepository.countActiveByCanonicalHostName` + `ClusterServiceImpl:1799–1801` | Native query lọc `DEL_YN='N'`, `LOWER(TRIM(TRAILING '.' FROM ...))`, **và bỏ luôn tiền tố `*.`**. Không giới hạn theo gateway/cluster → đúng phạm vi toàn cục. ⚠️ Phần bỏ `*.` là **siết chặt hơn spec** (xem Q1 mục 3) |
| H4 | Không đăng ký 2 listener cùng HOST_NAME cho 2 capability khác nhau | **Trước:** không có capability nên không có ràng buộc; chỉ cần chuỗi khác nhau là tạo được → **Sau:** trùng canonical là chặn, bất kể capability | ✅ | Hệ quả của H3 | Vì check trùng không phân biệt capability nên tự động chặn |
| H5 | Hướng dẫn mở rộng listener cũ sang chế độ Host·Path dùng chung | **Trước:** ném 409 `awx.admin.duplicateHostName` chỉ báo trùng → **Sau:** vẫn dùng đúng message code đó, nhưng requirement yêu cầu nội dung phải kèm hướng dẫn mở rộng (chưa verify nội dung trong DB) | ⚠️ | `ClusterServiceImpl:1800` → `awx.admin.duplicateHostName` | Message code đã có sẵn trong DB từ trước. ⚠️ Cần kiểm tra nội dung `LABLE_NM` hiện tại đã có câu hướng dẫn mở rộng chưa, và đã đủ 4 ngôn ngữ chưa |
| H6 | Capability chỉ được mở rộng, không thu hẹp/chuyển ngang | **Trước:** không có khái niệm capability → không có ràng buộc nào → **Sau:** ma trận chuyển đổi 1 chiều, chỉ cho phép mở rộng sang `SHARED` | ✅ | `applyListenerCapabilityTransition` (`:1919–1939`) | Xem chi tiết ma trận ở mục 2.3 |
| H7 | Chặn xoá listener/Gateway khi còn Route hoặc môi trường tham chiếu | **Trước:** chỉ check `tae_route_mgmt` → listener đang được môi trường phân tích/inference dùng vẫn **xoá được** → **Sau:** check đủ 3 bảng / 4 cột | ✅ | `hasListenerReference` (`:1985`), `GatewayListenerReferenceRepository`, gọi tại `:1574` (deleteGateway) và `:1829` (deleteGatewayListener) | 3 native query `COUNT(1)`, nối bằng toán tử OR ngắn mạch (short-circuit) |
| H8 | v1.5 migration: toàn bộ listener cũ → `SHARED` | **Trước:** cột `LISTENER_ROUTE_CAPABILITY` chưa tồn tại → **Sau:** cột được thêm và backfill toàn bộ `SHARED` (do đội common DB migration thực hiện) | ➖ | Không có trong repo `admin-be` | Thuộc đội common DB migration (đúng phân công trong requirement mục 4). Repo admin-be không có Flyway/Liquibase, `ddl-auto: none`, không file `.sql` |

### 2.2. User Scenarios (mục 2 của requirement)

| Scenario | Yêu cầu chính | Trước (develop) → Sau (branch) | Trạng thái | Dev code ở đâu / như nào |
|---|---|---|---|---|
| **S1** — Đăng ký listener mới | Nhập HOST_NAME cố định + chọn capability; lưu và trả về ở list/detail | **Trước:** tạo xong là lưu, không validate hostname, không có capability → **Sau:** thêm 5 bước validate trước khi lưu, hostname được chuẩn hoá lowercase rồi mới ghi DB | ✅ | `createGatewayListener` (`:1787`). Thứ tự: validate protocol → validate capability null → `normalizeNewListenerHostName` → check trùng canonical → `retrieveGatewayMgmt` lấy clusterId → `validatePathListenerHostName` → resolve port/tên listener vật lý → `setHostName(canonical)` → save. Output thêm field ở `ClusterOutput.RetrieveGatewayListenerOutput` |
| S1-a | `PATH_ONLY`/`SHARED` phải check xung đột hostname Route Host cùng cluster | **Trước:** không có bất kỳ kiểm tra nào với Route đang tồn tại → **Sau:** query ghép hostname hữu hiệu từ `tae_http_route` và so exact | ✅ | `validatePathListenerHostName` (`:1941`) → `countHostRouteReferencesByClusterAndHostName` |
| S1-b | `SUBDOMAIN_ONLY` **không** thuộc đối tượng check | **Trước:** không áp dụng (chưa có capability) → **Sau:** return sớm, không chạy 2 kiểm tra của nhóm Path | ✅ | `providesPathRoute` (`:1959`) return sớm nếu không phải `PATH_ONLY`/`SHARED` |
| S1-c | `PATH_ONLY`/`SHARED` không được dùng reserved host name; FE cảnh báo, BE chặn cuối | **Trước:** không có khái niệm reserved host name → **Sau:** BE chặn 400 theo regex | ✅ | `isReservedPathListenerHostName` (`:1964`) + `RESERVED_PATH_LISTENER_HOST_LABEL_PATTERN` (`:114`) |
| **S2** — Đăng ký trùng HOST_NAME | Từ chối kể cả khác hoa/thường, khác Gateway/cluster; hướng dẫn mở rộng | **Trước:** chỉ chặn khi chuỗi trùng tuyệt đối → **Sau:** chặn theo canonical, phạm vi toàn hệ thống | ⚠️ | `countActiveByCanonicalHostName` — query không có điều kiện gateway/cluster nên đúng phạm vi toàn cục; lowercase 2 vế. ⚠️ Nội dung message hướng dẫn cần verify (H5) |
| **S3** — Mở rộng capability | `SUBDOMAIN_ONLY`→`SHARED` phải check xung đột + reserved; `PATH_ONLY`→`SHARED` **không** check lại; không sửa HOST_NAME/protocol/tên/port | **Trước:** API update chỉ sửa được external HTTP/HTTPS port, không có gì để mở rộng → **Sau:** thêm luồng mở rộng capability kèm điều kiện theo từng nhánh | ✅ | `applyListenerCapabilityTransition`: nhánh `SUBDOMAIN_ONLY`→`SHARED` gọi `retrieveGatewayMgmt` + `validatePathListenerHostName` với hostname đã chuẩn hoá bằng `normalizeExistingListenerHostName` (bản khoan dung); nhánh `PATH_ONLY`→`SHARED` set thẳng, không validate. Không sửa được HOST_NAME vì `UpdateGatewayListenerInput` không có field đó |
| **S4** — Thu hẹp / chuyển ngang | Từ chối | **Trước:** không áp dụng → **Sau:** ném 400 `invalidListenerCapabilityTransition` | ✅ | Rơi xuống `throw` cuối `applyListenerCapabilityTransition` (`:1938`) |
| **S5** — Listener cũ wildcard: xem chi tiết & sửa external port | Không báo lỗi format, vẫn xem/sửa được; không áp ngược quy tắc mới | **Trước:** xem/sửa bình thường (vì không có validate nào) → **Sau:** **vẫn xem/sửa bình thường** — hành vi cố ý giữ nguyên, validate mới chỉ gắn vào luồng create | ✅ | Luồng update **không** gọi `normalizeNewListenerHostName`; chỉ dùng `normalizeExistingListenerHostName` (`:1969`) — hàm này strip `*.` và trailing dot chứ không validate. Luồng detail chỉ đọc, không validate. **Đây là điểm dễ sai nhất và dev đã làm đúng** |
| **S6** — Xoá listener đang được tham chiếu | Từ chối, hướng dẫn gỡ tham chiếu, không đổi dữ liệu | **Trước:** chỉ Route mới chặn được; môi trường tham chiếu thì **xoá lọt** → **Sau:** cả 3 nguồn đều chặn, message đổi sang mã lỗi | ✅ | Check chạy **trước** `setDelYn("Y")`; `deleteGateway` check trước mọi thao tác soft-delete → không có mutation nào xảy ra khi fail |

### 2.3. Ma trận chuyển đổi capability (mục 1.2 + Scenario 3, 4)

| Từ → Đến | Requirement | Code xử lý | Khớp |
|---|---|---|---|
| `SUBDOMAIN_ONLY` → `SHARED` | Cho phép, kèm check xung đột + reserved | `:1925–1932` — gọi `retrieveGatewayMgmt` + `validatePathListenerHostName` rồi mới set | ✅ |
| `PATH_ONLY` → `SHARED` | Cho phép, **không** check lại | `:1933–1937` — set thẳng | ✅ |
| `SHARED` → `SUBDOMAIN_ONLY` / `PATH_ONLY` | Không cho phép | Rơi xuống `throw` (`:1938`) | ✅ |
| `SUBDOMAIN_ONLY` ↔ `PATH_ONLY` | Không cho phép | Rơi xuống `throw` (`:1938`) | ✅ |
| Gửi trùng giá trị hiện tại | Requirement không nói rõ | `:1921–1923` — return sớm, coi là no-op | ✅ Hợp lý |
| Không gửi (null) | Requirement không nói rõ | `:1921–1923` — return sớm | ✅ Hợp lý (cho phép chỉ sửa external port) |
| **Giá trị hiện tại = `null`** | Không đề cập | **Không có nhánh xử lý** → rơi xuống `throw` 400 | ❌ Xem mục 4, lỗi #2 |

### 2.4. External API (mục 3 của requirement)

| API | Yêu cầu | Trước (develop) → Sau (branch) | Trạng thái | Dev code ở đâu |
|---|---|---|---|---|
| `POST /v1/api/cluster/gateway-listener/list` | Thêm `listenerRouteCapability` vào response | **Trước:** response không có field này → **Sau:** thêm 1 field, input không đổi | ✅ | `ClusterOutput.RetrieveGatewayListenerOutput` + MapStruct tự map |
| `GET /v1/api/cluster/gateway-listener/{listenerId}` | Thêm field; **listener đã xoá không trả về** | **Trước:** `findById` không lọc `DEL_YN` → listener đã xoá mềm **vẫn trả về 200** → **Sau:** lọc `DEL_YN='N'`, đã xoá thì 404; response thêm capability | ✅ | `:1753` đổi `findById` → `findByListenerIdAndDelYn(listenerId, "N")`. ⚠️ Message 404 vẫn hard-code (mục 1.2 #3) |
| `POST .../create` | `listenerRouteCapability` bắt buộc + 4 loại validate | **Trước:** 5 field input, chỉ có 1 kiểm tra (trùng chuỗi hostname) → **Sau:** 6 field input, 5 bước validate theo thứ tự | ✅ | `createGatewayListener` (`:1787`) — xem S1 |
| `POST .../update` | Áp quy tắc chuyển đổi; **không** cho sửa HOST_NAME | **Trước:** 3 field input, merge thẳng vào entity không kiểm tra gì → **Sau:** thêm field capability, chạy quy tắc chuyển đổi **trước** merge và cho mapper bỏ qua field này khi merge | ✅ | `applyListenerCapabilityTransition` gọi **trước** merge; `ClusterMapper` thêm `@Mapping(target = "listenerRouteCapability", ignore = true)` để merge không ghi đè capability |
| `POST .../delete` | 409 khi còn Route/môi trường tham chiếu | **Trước:** chỉ check `existsByListenerId` trên Route, message hard-code → **Sau:** check 3 nguồn, dùng mã lỗi `awx.admin.listenerInUse` | ✅ | `:1829` |
| `POST .../get-port` | Không đổi | **Trước → Sau:** không thay đổi | ✅ | Giữ nguyên |
| Gateway delete | Chặn nếu 1 listener con bị tham chiếu | **Trước:** chỉ check Route (`existsByListenerIdIn`) → **Sau:** check 3 nguồn cho toàn bộ listener con | ✅ | `:1574` |
| Path & quyền API | Giữ nguyên | **Trước → Sau:** không thay đổi, quyền `SAU` giữ nguyên | ✅ | `ClusterController` không thay đổi (không có trong diff) |

**Bảng lỗi (mục 3 requirement):**

| Tình huống | HTTP yêu cầu | Trước (develop) → Sau (branch) | Code dev | Khớp |
|---|---|---|---|---|
| Sai format HOST_NAME | 400 | **Trước:** không có kiểm tra → **Sau:** mã lỗi mới | `awx.admin.invalidListenerHostName` | ✅ |
| Chuyển đổi capability không được phép | 400 | **Trước:** không có khái niệm → **Sau:** mã lỗi mới | `awx.admin.invalidListenerCapabilityTransition` | ✅ |
| Trùng HOST_NAME active | 409 | **Trước:** đã có mã lỗi nhưng chỉ bắt trùng chuỗi tuyệt đối → **Sau:** giữ mã lỗi, đổi cách so sánh sang canonical | `awx.admin.duplicateHostName` | ✅ |
| Xung đột hostname Route Host | 409 | **Trước:** không có kiểm tra → **Sau:** mã lỗi mới | `awx.admin.listenerHostNameConflict` | ✅ |
| Reserved host name của Default Route | 400 | **Trước:** không có kiểm tra → **Sau:** mã lỗi mới | `awx.admin.reservedListenerHostName` | ✅ |
| Listener/Gateway đang được tham chiếu | 409 | **Trước:** chuỗi hard-code, chỉ bắt Route → **Sau:** mã lỗi, bắt đủ 3 nguồn | `awx.admin.listenerInUse` | ✅ |
| Listener đã xoá/không tồn tại | 404 + hướng dẫn tải lại danh sách | **Trước:** listener đã xoá còn trả 200, message hard-code → **Sau:** đã trả đúng 404 nhưng **message vẫn hard-code** | Chuỗi hard-code `"Gateway listener not found: "` | ❌ **Chưa đạt** |

### 2.5. DB (mục 4 của requirement)

| Đối tượng | Yêu cầu | Phụ trách | Trạng thái |
|---|---|---|---|
| Thêm cột `LISTENER_ROUTE_CAPABILITY` | Giá trị `SUBDOMAIN_ONLY`/`PATH_ONLY`/`SHARED` | Đội common DB migration | ➖ Ngoài repo. Phía code: `GatewayListener` khai `@Enumerated(EnumType.STRING)`, `@Column(nullable = false, length = 20)` |
| Backfill listener cũ = `SHARED` | | Đội common DB migration | ➖ Ngoài repo — **là dependency chặn release**, xem mục 4 lỗi #2 |
| Giữ nguyên HOST_NAME cũ (kể cả wildcard) | | Đội common DB migration | ➖ Code không đụng dữ liệu cũ ✅ |
| Không thêm unique constraint; Admin BE check ở application | | Admin BE | ✅ `countActiveByCanonicalHostName` ở tầng service, không có DDL |
| Check tham chiếu 4 cột / 3 bảng | `tae_route_mgmt.LISTENER_ID`, `tae_anly_env_create_mgmt.HTTP_SUBDOMAIN_LISTENER_ID`, `tae_infer_env_network.HTTP_SUBDOMAIN_LISTENER_ID` + `HTTP_PATH_LISTENER_ID` | Admin BE | ✅ Đủ 4 cột trong `GatewayListenerReferenceRepository` (3 query) |

### 2.6. Restrictions & Considerations (mục 6, 7, 8 của requirement)

| Ràng buộc | Trạng thái | Code |
|---|---|---|
| HOST_NAME không sửa được sau khi tạo | ✅ | `UpdateGatewayListenerInput` / `UpdateGatewayListenerRequest` không có field `hostName` |
| Chỉ mở rộng capability, không thu hẹp | ✅ | `applyListenerCapabilityTransition` |
| Không quá 1 listener active cùng canonical HOST_NAME | ⚠️ | `countActiveByCanonicalHostName` — có race condition (đọc rồi ghi), **đúng như requirement chấp nhận** (nguyên văn: không đưa unique constraint DB hay distributed lock riêng vào phạm vi lần này) |
| HOST_NAME wildcard cũ không bị coi là vi phạm | ✅ | Xem S5 |
| Chỉ so exact, không chặn theo phạm vi suffix | ✅ | Query dùng `=` chứ không `LIKE`/suffix match |
| Chỉ xét Route `DEFAULT` và `CUSTOM`, bỏ `TEST` | ✅ | `AND r.ROUTE_TYPE IN ('DEFAULT', 'CUSTOM')` trong `countHostRouteReferencesByClusterAndHostName` |
| Không phán định certificate / `certificateRefs` | ✅ | Không có code liên quan certificate |
| Không ràng buộc `protocol` / `sectionName` theo capability | ✅ | Logic protocol giữ nguyên như cũ, độc lập với capability |
| Xung đột path giữa các Route thuộc Portal | ✅ | Admin không xử lý path |

**Nguồn dữ liệu hostname Route Host** (điểm requirement mô tả bằng lời, không chỉ rõ bảng):

```
tae_route_mgmt r
  JOIN tae_http_route hr ON hr.ROUTE_ID = r.ROUTE_ID
  JOIN tae_gateway_listener gl ON gl.LISTENER_ID = r.LISTENER_ID
  JOIN tae_gateway_mgmt gw ON gw.GATEWAY_ID = gl.GATEWAY_ID
```

Hostname hữu hiệu được ghép: `LOWER(hr.HOST_PREFIX + '.' + listener HOST_NAME đã bỏ '*.' và trailing dot)`, lọc `gw.CLUSTER_ID = :clusterId`, `gl.DEL_YN='N'`, `gw.DEL_YN='N'`, `r.ROUTE_TYPE IN ('DEFAULT','CUSTOM')`, `IFNULL(TRIM(hr.HOST_PREFIX),'') <> ''`.

Đã đối chiếu với DDL thật của `tae_http_route`: `ROUTE_ID bigint NOT NULL PK`, `HOST_PREFIX varchar(255) NULL`, FK `ROUTE_ID → tae_route_mgmt(ROUTE_ID) ON DELETE CASCADE`. → Tên bảng/cột **chính xác**; `ROUTE_ID` là PK nên join 1:1, `COUNT(1)` không bị nhân dòng; điều kiện `HOST_PREFIX` rỗng đã xử lý đúng cột nullable. ✅

---

## 3. Điểm dev làm khác / chặt hơn requirement (cần BA xác nhận)

| # | Điểm | Requirement nói gì | Code làm gì | Ảnh hưởng |
|---|---|---|---|---|
| Q1 | Chuẩn hoá tiền tố `*.` | Canonical = lowercase; khi so với dữ liệu cũ thì lowercase + bỏ trailing dot. **Không nhắc tới `*.`** | `countActiveByCanonicalHostName` và `normalizeExistingListenerHostName` đều **bỏ tiền tố `*.`** | Nếu tồn tại legacy `*.awx.lgcns.com` thì **không đăng ký được** `awx.lgcns.com` mới. Commit `7b7c7936` ghi rõ đây là chủ ý, nhưng chặt hơn spec |
| Q2 | Định nghĩa reserved host name | Chỉ nói "tên Host dành riêng cho Default Route", không định nghĩa giá trị cụ thể | Regex `^[a-z0-9](?:[a-z0-9-]*[a-z0-9])?-(?:aer\|inf)[0-9]+$` áp lên **label đầu tiên**. Test xác nhận: `service-name-inf10.*` và `service-name-aer10.*` bị chặn, `portal.*` thì không | Là **giả định của dev**. Lưu ý: `aer00010` đứng một mình (không có phần `-` phía trước) **không** khớp regex |
| Q3 | HOST_NAME có trailing dot khi nhập mới | Quy định "áp dụng chuẩn bỏ dấu chấm cuối" | Bị **reject 400** (label cuối rỗng → sai format), không chuẩn hoá | Hợp lý với định nghĩa "domain cố định", nhưng khác cách đọc chữ trong spec |
| Q4 | Domain quốc tế hoá (IDN) | Không đề cập | **Loại thẳng** — regex chỉ nhận `[A-Za-z0-9-]`; test có case domain Unicode tiếng Hàn bị reject | Quyết định rõ ràng, chỉ cần BA biết |
| Q5 | Query thứ 2 trong `validatePathListenerHostName` | Không yêu cầu | `findActivePathCapableHostNamesByClusterId` load toàn bộ hostname của listener có Path trong cluster về so sánh in-memory | Với luồng create thì trùng mục đích với check global đã chạy trước; chỉ thực sự cần cho luồng update. Không sai, chỉ dư |

---

## 4. Tổng hợp việc còn thiếu

| # | Việc | Mức độ | Chi tiết |
|---|---|---|---|
| 1 | Lỗi 404 "listener không tồn tại" chưa dùng message code | Trung bình | 3 vị trí: `:1753`, `:1827`, `:1839`. Requirement **có** liệt kê trong bảng lỗi kèm hướng dẫn "tải lại danh sách". Đề xuất thêm `awx.admin.listenerNotFound` |
| 2 | Không có nhánh xử lý `currentCapability == null` | **Cao** | Nếu backfill sót bản ghi nào, update listener đó ném 400 `invalidListenerCapabilityTransition` — sai bản chất lỗi. Cộng với `nullable=false` trên entity → thứ tự release DB trước, code sau là **bắt buộc** |
| 3 | Thiếu 5 test case | Trung bình | (a) 409 trùng canonical hostname; (b) xung đột với Route Host thật; (c) `PATH_ONLY`→`SHARED` bỏ qua validate; (d) **hồi quy S5** — listener wildcard cũ sửa external port không bị chặn; (e) detail listener đã xoá → 404. Hiện có 12 test mới, chất lượng tốt (riêng hostname sai đã cover 15 giá trị) |
| 4 | Dead code | Thấp | `RouteMgmtRepository` không còn nơi nào dùng; `GatewayListenerRepository.findFirstByHostNameAndDelYn` không còn dùng |
| 5 | Dead branch | Thấp | `:1795` kiểm tra capability null — không bao giờ chạy vì `@NotNull` đã chặn ở controller |
| 6 | Chưa verify | — | Chưa build/chạy test; chưa đối chiếu branch FE (`admin-fe/feature/gateway-api-listener-improve`) về UI và cách hiển thị 6 message |
| 7 | Nội dung message `awx.admin.duplicateHostName` | Thấp | Key đã có sẵn trong DB. Cần check `LABLE_NM` đã có câu hướng dẫn "mở rộng sang chế độ Host·Path dùng chung" chưa và đã đủ 4 ngôn ngữ (ko/en/ja/de) chưa |
| 8 | 2 mã Jira khác nhau | Thấp | Repo schema ghi `IT250221R-4060` (cải thiện **chính sách** quản lý listener), branch admin-be ghi `IT250221R-4458` (cải thiện **cơ chế** quản lý listener) — xác nhận không sót MR nào |

---

## 5. Kết luận

Phần **logic nghiệp vụ BE về cơ bản đã hoàn chỉnh**: cover đủ 8/8 higher requirement, 6/6 scenario, 7/7 API, 4/4 cột check tham chiếu, và toàn bộ ma trận chuyển đổi capability. Các điểm dễ sai nhất của requirement — không áp ngược validate lên dữ liệu wildcard cũ (S5), bỏ qua re-validate khi `PATH_ONLY`→`SHARED`, loại Route `TEST` khỏi kiểm tra xung đột — đều đã được xử lý đúng.

Về message code: dev chuẩn hoá **7/8 nhóm lỗi** trong bảng lỗi của requirement. Nhóm duy nhất còn hụt là **404 listener không tồn tại** (3 vị trí hard-code).

Việc còn lại chủ yếu là **bổ sung test + 1 message code + 1 nhánh phòng vệ null + dọn dead code**, cộng với các điểm cần xác nhận cross-team (5 giả định thiết kế, thứ tự release DB, branch FE).
