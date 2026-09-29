# R26035 — Cải thiện cơ chế quản lý Gateway API Listener

Áp dụng: v1.5 · Jira: `SVBPP049-2976` (admin-be) / `IT250221R-4458` (portal-backend)

## 1. Tóm tắt

Hiện 1 listener (bản ghi `tae_gateway_listener`, là **listener logic** chứ không phải listener vật lý của K8s) được dùng cho cả Route kiểu Host lẫn Route kiểu Path mà hệ thống không kiểm soát → khách hàng có thể phải chuẩn bị certificate cho cả 2 dạng URL nhưng không được cảnh báo.

Giải pháp: mỗi listener phải khai báo **phương thức Route hỗ trợ**, kèm siết validate HOST_NAME và validate tham chiếu khi xoá.

| UI | DB | Ý nghĩa |
|---|---|---|
| Host-based only | `SUBDOMAIN_ONLY` | Chỉ gắn được Route kiểu Host |
| Path-based only | `PATH_ONLY` | Chỉ gắn được Route kiểu Path |
| Host & Path | `SHARED` | Gắn được cả 2 |

## 2. Yêu cầu

| # | Yêu cầu | Khi vi phạm |
|---|---|---|
| R1 | Thêm cột `LISTENER_ROUTE_CAPABILITY`; bắt buộc chọn khi tạo; hiển thị ở màn danh sách (cạnh HOST_NAME) và màn chi tiết | — |
| R2 | HOST_NAME mới phải là domain cố định: không `*`, scheme, port, path. Không áp ngược lên dữ liệu cũ | 400 |
| R3 | HOST_NAME không được trùng trên **toàn hệ thống** theo canonical (lowercase; bỏ trailing dot khi so sánh), chỉ so với listener `DEL_YN='N'` | 409 + hướng dẫn mở rộng listener cũ sang `Host & Path` |
| R4 | Capability chỉ được **mở rộng**: `SUBDOMAIN_ONLY`→`SHARED` (chạy kiểm tra R5), `PATH_ONLY`→`SHARED` (bỏ qua R5). Cấm thu hẹp và chuyển ngang. Update không cho sửa HOST_NAME / protocol / tên listener / port | 400 |
| R5 | Listener cung cấp Path (`PATH_ONLY`/`SHARED`), khi tạo mới hoặc mở rộng từ `SUBDOMAIN_ONLY`: (a) không trùng exact hostname hữu hiệu của Route Host `DEFAULT`/`CUSTOM` cùng cluster; (b) không dùng tên host dành riêng của Default Route. `SUBDOMAIN_ONLY` miễn cả 2 | (a) 409 · (b) 400 |
| R6 | Không xoá được listener/Gateway khi còn tham chiếu từ `tae_route_mgmt.LISTENER_ID`, `tae_anly_env_create_mgmt.HTTP_SUBDOMAIN_LISTENER_ID`, `tae_infer_env_network.HTTP_SUBDOMAIN_LISTENER_ID`/`HTTP_PATH_LISTENER_ID`; rollback toàn bộ | 409 |
| R7 | Migration v1.5: thêm cột, backfill toàn bộ listener cũ = `SHARED`, giữ nguyên HOST_NAME cũ (kể cả wildcard) | — |
| R8 | Ngoài phạm vi: tạo/quản lý Route, chọn listener cho môi trường, phán định certificate/`certificateRefs`, path conflict giữa các Route | — |

## 3. Thay đổi kỹ thuật

### 3.1. DB

Thêm 1 cột `tae_gateway_listener.LISTENER_ROUTE_CAPABILITY` (varchar 20). Không thêm unique constraint — chặn trùng do Admin BE làm ở tầng application.

Script: **portal-backend** `schema/awx/latest/02_ddl_alter_foundation.sql`, 4 bước: `ADD COLUMN ... NULL` → backfill `SHARED WHERE IS NULL` → thêm cột listener id cho 2 bảng môi trường → `MODIFY COLUMN ... NOT NULL`.

> ⚠️ Trên dev, bước cuối **chưa chạy** → cột còn nullable, đã lọt 1 bản ghi `NULL` (insert tay) khiến Update listener đó trả `400 invalidListenerCapabilityTransition` sai bản chất. Cần devops chạy nốt trước release.

### 3.2. API

Không thêm/xoá API, path và quyền `SAU` giữ nguyên.

| Method | Endpoint | Thay đổi |
|---|---|---|
| POST | `/v1/api/cluster/gateway-listener/list` | Output thêm `listenerRouteCapability` |
| GET | `/v1/api/cluster/gateway-listener/{gatewayListenerId}` | Output thêm field; **lọc `DEL_YN='N'`** — listener đã xoá trả `404` (sửa bug cũ dùng `findById`) |
| POST | `/v1/api/cluster/gateway-listener/create` | Input thêm `listenerRouteCapability` (**bắt buộc**) + validate R2/R3/R5 |
| POST | `/v1/api/cluster/gateway-listener/update` | Input thêm `listenerRouteCapability` (optional, chỉ để mở rộng); áp ma trận R4 |
| POST | `/v1/api/cluster/gateway-listener/delete` | Mở rộng kiểm tra tham chiếu (R6) |
| POST | `/v1/api/cluster/gateway/delete` | Chặn nếu **bất kỳ** listener con nào bị tham chiếu |
| POST | `/v1/api/cluster/gateway-listener/get-port` | Không đổi |

**Thứ tự validate ở create:** protocol → capability null → format HOST_NAME → trùng canonical toàn cục → (nếu cung cấp Path) reserved name → trùng listener Path-capable cùng cluster → xung đột Route Host → resolve port/tên listener → lưu.

### 3.3. Bảng lỗi

| Tình huống | HTTP | Message code |
|---|---|---|
| Sai format HOST_NAME | 400 | `awx.admin.invalidListenerHostName` |
| Thiếu capability | 400 | `err.7.isRequired` |
| Chuyển đổi capability không hợp lệ | 400 | `awx.admin.invalidListenerCapabilityTransition` |
| Reserved host name của Default Route | 400 | `awx.admin.reservedListenerHostName` |
| Trùng HOST_NAME active | 409 | `awx.admin.duplicateHostName` |
| Xung đột hostname Route Host | 409 | `awx.admin.listenerHostNameConflict` |
| Listener/Gateway đang được tham chiếu | 409 | `awx.admin.listenerInUse` |
| Listener đã xoá / không tồn tại | 404 | ❌ còn **hard-code** `"Gateway listener not found: "` (3 vị trí) |

> Message lưu ở bảng `tbl_dctnr_mgmt`. Key `awx.admin.duplicateHostName` có sẵn từ trước, nội dung hiện chỉ là `"This hostname is already in use."` — **thiếu câu hướng dẫn mở rộng sang Host & Path** mà requirement yêu cầu → cần update đủ 5 ngôn ngữ (en/ko/ja/de/pl).

## 4. Architecture Decision

| # | Quyết định | Lý do / đánh đổi |
|---|---|---|
| 1 | Chặn trùng với listener Path-capable khác cùng cluster (`findActivePathCapableHostNamesByClusterId`) → `409` | Spec không nêu; tránh 2 listener cùng sở hữu 1 hostname. Chi phí: thêm 1 query |
| 2 | Bỏ tiền tố `*.` ở cả 2 vế khi so canonical | Wildcard legacy và domain gốc tính là 1 hostname. Chặt hơn spec: còn `*.awx.lgcns.com` thì không đăng ký được `awx.lgcns.com` |
| 3 | Chỉ nhận domain ASCII (label theo chuẩn RFC); loại 1 label, IPv4, > 253 ký tự, label > 63 ký tự, IDN | Giữ quy tắc canonical đơn giản; tránh 2 cách viết của cùng 1 domain không khớp nhau |
| 4 | Suy reserved host name từ quy ước đặt tên môi trường (`-aer<n>` / `-inf<n>`) bằng regex trên label đầu | Requirement không định nghĩa — là giả định của dev; BA cần confirm, phải sửa nếu quy ước đổi |
| 5 | Kiểm tra tham chiếu bằng native query `COUNT(1)` gom trong repository mới `GatewayListenerReferenceRepository` | Không đụng các luồng đang dùng 2 entity môi trường; đánh đổi: không có quan hệ ở tầng ORM |

## 5. Phía Portal & UI

- Portal cũng enforce capability trước khi tạo HTTPRoute: `validateHttpRouteListener()` → `400 awx.gateway.listener.capabilityMismatch`. `RouteHostingType` suy ra từ request (`hostPrefix` khác rỗng → `SUBDOMAIN`, ngược lại → `PATH`).
- **Capability không xuất hiện trong YAML HTTPRoute.** Field bị ảnh hưởng là `spec.hostnames`: `SUBDOMAIN` → `["<hostPrefix>.<HOST_NAME>"]`, `PATH` → `["<HOST_NAME>"]`. `parentRefs[].sectionName` lấy từ tên listener (http/https), độc lập capability.
- UI: `Listener Name`/`Port` auto-fill theo Protocol và **disable** (BE ghi đè bằng giá trị đọc từ Gateway trên K8s). Màn chi tiết chỉ hiển thị option được phép mở rộng → **không thao tác được** để chạm chốt chặn `invalidListenerCapabilityTransition` của BE qua UI (chỉ còn unit test phủ). Nút Delete nằm trong menu `"..."` ở màn Detail.

## 6. Ràng buộc

- HOST_NAME không sửa được sau khi tạo; capability chỉ đi 1 chiều tới `SHARED`.
- Không quá 1 listener active cùng canonical HOST_NAME trên toàn hệ thống.
- Chặn trùng theo cơ chế "đọc rồi ghi" → **có race condition**, requirement chấp nhận (không dùng unique constraint / distributed lock).
- Kiểm tra xung đột chỉ áp cho Route `DEFAULT`/`CUSTOM`; Route `TEST` không áp dụng.

## 7. Rủi ro / việc còn lại

| # | Nội dung | Mức |
|---|---|---|
| 1 | Cột `LISTENER_ROUTE_CAPABILITY` còn nullable trên dev (bước migration cuối chưa chạy) | Cao |
| 2 | Message `duplicateHostName` thiếu câu hướng dẫn mở rộng theo requirement | Trung bình |
| 3 | Lỗi 404 "listener không tồn tại" còn hard-code, chưa có message code và hướng dẫn "tải lại danh sách" | Trung bình |
| 4 | Thiếu unit test hồi quy: update external port của listener HOST_NAME wildcard | Trung bình |
| 5 | `RouteMgmtRepository` và `findFirstByHostNameAndDelYn` trở thành dead code | Thấp |

## 8. Open Questions

8/10 câu hỏi ban đầu đã được đóng bởi implementation. Còn lại:

| # | Question | Status |
|---|---|---|
| 5 | Field `domainType` trong `RetrieveGatewayListenerOutput` xử lý thế nào? API vẫn trả `"domainType": null` | Open |
| 8 | Check tham chiếu môi trường có cần lọc theo trạng thái không? Code hiện chỉ cần listener id khác NULL là tính "đang tham chiếu" | Open |

## 9. Tham chiếu

- Requirement gốc: `requirement-sprint-05/R26035_Gateway API 리스너 관리 체계 개선.html`
- **admin-be** `feature/SVBPP049-2976`: `ClusterServiceImpl` (các method `*GatewayListener*` + `deleteGateway`), `GatewayListenerReferenceRepository` (mới), `GatewayListenerRepository`, `ListenerRouteCapability` (mới), `ClusterRequest`/`ClusterInput`/`ClusterOutput`/`ClusterMapper`, entity `GatewayListener`
- **portal-backend** `feature/IT250221R-4458` (module `awx-foundation`): `ListenerRouteCapability`, `RouteHostingType`, `GatewayListenerServiceImpl.validateHttpRouteListener()`, `HttpRouteService.buildHostnames()`, script migration
- Tài liệu liên quan: `R26035_dev-code-review-vi.md` (review code chi tiết), `R26035_scenario-shared-vi.md` / `R26035_scenario-thuc-te-vi.md` (kịch bản), `R26035_TC.xlsx` (test case)
