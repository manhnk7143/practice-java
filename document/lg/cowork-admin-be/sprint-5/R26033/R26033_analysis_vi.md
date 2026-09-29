## 1. Overview

### 1.1. Applicable Versions
admin-be — module `cluster` (`business/cluster`, `domain/cluster`), liên quan module `security` (Keycloak client), module mới **Inbound Rule** (chưa tồn tại, cần tạo mới). Nằm trong scope "시스템 인증 2차 설계" (System Authentication Phase 2, dự kiến ~2026.09).

### 1.2. Summary
**Actual (hiện trạng):** admin-be hiện đã quản lý được thông tin từng Cluster (`tae_cluster_mgmt`) và property của Cluster (`tae_cluster_property` — bao gồm các thông tin Keycloak/Cluster-Manager). Tuy nhiên **chưa có cơ chế để một Cluster A gọi được sang Cluster B** — mỗi cluster hoạt động độc lập, chưa có khái niệm "quyền gọi chéo giữa các cluster".

**Expected (kỳ vọng):** Bổ sung tính năng **Inbound Rule** — cho phép Admin cấu hình "Cluster nào được phép gọi vào Cluster nào" theo hướng Caller → Callee, trong phạm vi cùng Tenant (compCd). Khi thiết lập, hệ thống tự động cấu hình hạ tầng xác thực (Keycloak External IDP + Keycloak Client + đăng ký thông tin ở Auth Manager) để Caller thực sự gọi được Callee.

**Solution (hướng xử lý):**
1. Tận dụng lại API `POST /v1/api/clusters/create` (Auth Manager) đã có sẵn để đăng ký `clusterId` + Keycloak property của Callee vào Auth Manager của Caller.
2. Xây mới màn hình/API **Inbound Rule**: từ màn Cluster List, thêm menu hành động "Inbound Rule" — mở popup chọn các Cluster được phép gọi vào Cluster đang chọn (Callee).
3. Khi Save, thực hiện chuỗi 4 bước gọi 3 hệ thống từ xa (Callee Keycloak ×2, Caller Auth Manager ×1) theo cơ chế **idempotent, không có transaction phân tán** — có thể fail giữa chừng và retry lại an toàn (xem mục 4).
4. Khi xóa Inbound Rule, thực hiện ngược lại (xóa IDP, xóa Client, xóa thông tin ở Auth Manager) theo cùng cơ chế idempotent, đồng thời ghi lịch sử xóa vào bảng `tae_delete_log` có sẵn.

## 2. Requirements

- **[Đăng ký Cluster vào Auth Manager]** Khi đăng ký một Cluster mới (hoặc khi cấu hình Inbound Rule lần đầu), Caller Cluster phải gọi `POST /v1/api/clusters/create` để đăng ký `clusterId` + property Keycloak (`CLUSTER_KEYCLOAK_URL_FROM_PORTAL`, `CLUSTER_KEYCLOAK_REALM`, `AUTH_SERVICE_URL(_FROM_PORTAL)`, `CLUSTER_MANAGER_URL_FROM_PORTAL`, `CLUSTER_KEYCLOAK_ADMIN_CLIENT_ID/SECRET`) của Callee vào Auth Manager của mình.
- **[Menu Inbound Rule]** Trên màn Cluster List, thêm action "Inbound Rule" vào context menu (menu "...") của mỗi dòng cluster.
  - Mở popup hiển thị: Cluster đang chọn (Callee) + Tenant (소속회사/compCd) của nó (read-only), danh sách checkbox các Cluster khác **cùng compCd** — tick chọn Cluster nào được phép gọi vào Callee này.
  - Chỉ cho phép chọn các Cluster có trạng thái **사용 (useYn = Y)**; Cluster đang khóa (useYn ≠ Y) không được chọn làm Caller.
  - Có nút Lưu (저장) / Hủy (취소).
- **[Thêm Inbound Rule]** Khi Save (tick thêm Caller mới cho Callee đang chọn), hệ thống thực hiện tuần tự:
  0. Xác thực property (validate) của cả Caller và Callee bằng cách gọi `GET /v1/api/k8s/info/issuer` (đã có sẵn qua `KubernetesClient.readIssuerUrl`).
  1. Đọc `kubeIssuerUrl` của Caller — lấy từ DB nội bộ (cột `KUBE_ISSUER_URL` của `tae_cluster_mgmt`), không cần gọi ra ngoài.
  2. Gọi Callee Keycloak: tạo Kubernetes External Identity Provider, alias `k8s-external-idp-{lower(callerClusterId)}`.
  3. Gọi Callee Keycloak: tạo/tái sử dụng Keycloak Client `awx-auth-manager-sa-{lower(callerClusterId)}` (Client Authenticator = Signed JWT - Federated, Federated Subject = `system:serviceaccount:infra:auth-manager-sa`), gắn IDP ở bước 2 làm Identity Provider của Client.
  4. Gọi Caller's Auth Manager: `GET /v1/api/clusters/{calleeClusterId}` — nếu 404 thì `POST /v1/api/clusters/create`, nếu đã có thì `POST /v1/api/clusters/{calleeClusterId}/update`.
- **[Xóa Inbound Rule / gỡ 1 Caller khỏi danh sách]** Thực hiện ngược lại: xóa Keycloak Client `awx-auth-manager-sa-{lower(callerClusterId)}`, xóa External IDP `k8s-external-idp-{lower(callerClusterId)}` trên Callee Keycloak, xóa thông tin Caller trên Auth Manager của Callee (thứ tự cụ thể do dev quyết định khi implement, xem Open Questions #3). Ghi lịch sử xóa vào `tae_delete_log` với `target_type = "CLST"`, `target_id = clusterId`, `target_info` = dữ liệu Inbound Rule bị xóa.
- **[Idempotent + Retry]** Toàn bộ luồng thêm/xóa không có transaction xuyên hệ thống → bắt buộc:
  - Trước mỗi bước, GET kiểm tra tồn tại trước — nếu đã tồn tại thì skip bước đó (idempotent), áp dụng cho cả bước IDP, Client, đăng ký ở Auth Manager.
  - Nếu 1 bước fail, **không rollback/xoá các bước đã tạo thành công trước đó** — chỉ đánh dấu trạng thái dòng dữ liệu Inbound Rule là `FAILED`, ghi nhận bước bị fail để lần sau retry tiếp tục từ đó.
  - Local record phải được commit **ngay sau mỗi bước** (transaction riêng, `@Transactional(REQUIRES_NEW)`) — tránh trường hợp tạo thành công ở hệ thống ngoài nhưng local record bị rollback theo transaction cha (→ orphan object không thể truy vết).
  - Trên UI: chỉ trạng thái `COMPLETED` hiển thị bình thường; dòng fail giữa chừng hiển thị badge cảnh báo + action **[재시도/Retry]**, bấm Retry sẽ tiếp tục từ bước đã lưu (không làm lại từ đầu).
  - Xóa cũng idempotent tương tự: xóa 1 IDP/Client không tồn tại (đã xóa trước đó) vẫn coi là thành công.
- **[Common Code]** Thêm data khởi tạo (init data) cho bảng mã dùng chung liên quan Inbound Rule (trạng thái Rule: COMPLETED/FAILED, loại target log CLST...).
- **[Màn hình tra cứu]** Hiển thị thông tin cơ bản của Caller Cluster, thông tin Callee Cluster, trạng thái được phép gọi (호출허용여부) trên popup Inbound Rule.

## 3. Mechanism Analysis

### 3.1. DB Impact

#### 3.1.1. DDL (optional)
- **Bảng mới `tae_cluster_inbound_mgmt`** (Inbound Rule) — lưu quan hệ Caller → Callee:
  - Khóa nghiệp vụ gợi ý: (`CALLEE_CLUSTER_ID`, `CALLER_CLUSTER_ID`) — 1 dòng = 1 quyền gọi 1 chiều.
  - `COMP_CD`: tenant sở hữu rule (bằng compCd của Callee, dùng để giới hạn chọn Caller cùng tenant).
  - Cột theo dõi tiến trình thiết lập (để hỗ trợ idempotent/retry): trạng thái tổng (`COMPLETED` / `FAILED`), bước đang fail (IDP / CLIENT / AUTH_MANAGER), thời điểm cập nhật gần nhất.
  - `USE_YN`/tương đương để đánh dấu rule đang hiệu lực; cột chuẩn `FIRST_REG_USER/TIME`, `LAST_UPD_USER/TIME` theo `CommonEntity` sẵn có của hệ thống.
  - *(Bảng/cột cụ thể BA chưa chốt DDL — cần dev thiết kế chi tiết trước khi implement, xem Open Questions #6.)*
- **Không đổi schema** `tae_cluster_mgmt`, `tae_cluster_property`, `tae_delete_log` — tái sử dụng nguyên trạng.

#### 3.1.2. Init Data (optional)
- Thêm insert script cho common code (nhóm mã trạng thái Inbound Rule, nếu dùng `tbl_cmn_code`).

### 3.2. API Impact

| Method | Endpoint | Impact |
|---|---|---|
| POST | `/v1/api/clusters/create` *(Auth Manager — external, không phải admin-be)* | Đã có sẵn theo tài liệu Auth-Manager. admin-be gọi API này (đóng vai Caller) để đăng ký Callee vào Auth Manager của Caller. Request gồm `clusterId`, `clusterKeycloakUrl`, `clusterKeycloakRealm`, `authManagerUrl`, `clusterManagerUrl`, `clusterType`, `cloudType`, `clusterNm`, `useYn`, `localCluster`. |
| GET | `/v1/api/k8s/info/issuer` *(Cluster-Manager — external)* | **Đã dùng sẵn** trong admin-be qua `KubernetesClient.readIssuerUrl(clusterId)` (dùng ở `ClusterServiceImpl.updateKubernetesIssuerUrl`). Dùng lại cho bước 0 (validate property) + đọc `kubeIssuerUrl`. |
| POST/GET/PUT/DELETE | Keycloak Admin REST — Client (`/admin/realms/{realm}/clients...`) | **Đã có sẵn** qua `KeycloakClientApiClient` (`createClient/findClientByClientId/getClientByUuid/updateClient/deleteClient` — overload nhận `clusterId, realm, authServerUrl` để gọi cross-cluster). Dùng lại để tạo/tra cứu/xóa Client `awx-auth-manager-sa-{lower(clusterId)}` trên Callee Keycloak. |
| POST/GET/DELETE | Keycloak Admin REST — Identity Provider (`/admin/realms/{realm}/identity-provider/instances...`) | **Chưa có** — cần build mới (client tương tự `KeycloakClientApiClient` nhưng cho Identity Provider) để tạo/tra cứu/xóa External IDP `k8s-external-idp-{lower(clusterId)}` trên Callee Keycloak. |
| POST | `/v1/api/inbound-rule/list` *(mới, gợi ý)* | Lấy danh sách Caller đang được phép gọi vào 1 Callee — hiển thị popup Inbound Rule (tick sẵn các Caller đã cấu hình). Input: `calleeClusterId`. Output: danh sách Caller (`clusterId`, `clusterNm`, `useYn`, trạng thái rule). |
| POST | `/v1/api/inbound-rule/create` *(mới, gợi ý)* | Thêm 1 hoặc nhiều Caller cho 1 Callee — chạy chuỗi 4 bước idempotent ở mục 2. Trả về trạng thái từng Caller (COMPLETED/FAILED + bước fail nếu có). |
| POST | `/v1/api/inbound-rule/delete` *(mới, gợi ý)* | Gỡ 1 Caller khỏi danh sách được phép gọi 1 Callee — chạy chuỗi xóa idempotent, ghi `tae_delete_log`. |
| POST | `/v1/api/inbound-rule/retry` *(mới, gợi ý)* | Retry lại rule đang ở trạng thái `FAILED` — tiếp tục từ bước đã lưu, không làm lại từ đầu. |

*Các endpoint "mới, gợi ý" chưa được BA đặt tên chính thức trong requirement — dev tự đặt path theo convention hiện có của module `cluster` (`/v1/api/cluster/...`), cần thống nhất lại khi implement.*

### 3.3. UI Impact (optional)
- **Cluster List:** context menu ("...") của mỗi dòng cluster có thêm mục **"Inbound Rule"**.
- **Popup Inbound Rule:**
  - Header: "Inbound Rule" — mô tả "[Callee] 을 호출할 수 있는 Cluster".
  - Thông tin Callee (read-only): 클러스터 (clusterId), 소속회사 (compCd).
  - Danh sách checkbox "호출 허용 클러스터" — liệt kê các Cluster cùng compCd, kèm cột 사용여부; **chỉ Cluster useYn=Y mới chọn được** (Cluster useYn=N hiển thị nhưng disable, hoặc bị ẩn — cần confirm, xem Open Questions #4).
  - Nút 저장 (Save) / 취소 (Cancel).
  - Cần bổ sung: action gỡ 1 Caller khỏi danh sách (bỏ tick + Save, hoặc icon xóa riêng — theo sketch của BA là bỏ tick).
  - Rule đang `FAILED` hiển thị badge cảnh báo + nút **Retry**.

## 4. Architecture Decision
Vì luồng thiết lập Inbound Rule chạm vào **3 hệ thống từ xa** (Callee Keycloak ×2 lần gọi, Caller Auth Manager ×1 lần gọi) mà **không có transaction phân tán**, nhóm chọn mô hình **Saga thủ công, idempotent, resumable**:
- Idempotency qua "GET-before-write": mỗi bước luôn kiểm tra tồn tại trước khi tạo/xóa → gọi lại (retry) nhiều lần vẫn an toàn.
- Không rollback (không compensating transaction) khi fail giữa chừng — vì việc xóa ngược một IDP/Client vừa tạo cũng có thể fail, gây vòng lặp lỗi phức tạp hơn. Thay vào đó giữ nguyên trạng thái đã tạo, đánh dấu `FAILED` + bước fail, cho retry tiếp tục.
- Local record dùng `@Transactional(REQUIRES_NEW)` để **tách rời khỏi transaction HTTP request chính** — đảm bảo nếu remote call ở bước sau fail và toàn request bị rollback, trạng thái "đã tạo thành công ở remote" của các bước trước vẫn được ghi nhận local (tránh **orphan object** — tài nguyên tồn tại ở Keycloak/Auth Manager nhưng hệ thống admin-be "quên mất" đã tạo nó, không thể quản lý/xóa được nữa — đây là rủi ro nghiêm trọng nhất theo đánh giá của BA).

## 5. Restrictions
- Inbound Rule chỉ quản lý được giữa các Cluster **cùng Tenant (compCd)**.
- Inbound Rule là **một chiều** (Caller → Callee); muốn hai chiều phải tạo 2 rule riêng (A→B và B→A).
- Chỉ Cluster có `useYn = Y` mới được chọn làm Caller.
- Không có transaction phân tán thật sự — tính nhất quán dữ liệu dựa vào cơ chế idempotent + retry thủ công (người dùng phải chủ động bấm Retry khi thấy trạng thái Failed).

## 6. Further Considerations
- Test môi trường 2 chiều GEN003 ↔ AWX001 đang được chuẩn bị (phụ trách: 신현주 책임/AI플랫폼기술팀) — có thể dùng làm case verify khi dev xong.
- API `GET /v1/api/k8s/info/issuer` phía Cluster-Manager: theo requirement, phần "cluster discovery (iss) 조회 API" được ghi chú **[신규]** — cần xác nhận API này (mà admin-be đang gọi qua `KubernetesClient`) đã đáp ứng đủ yêu cầu hay Cluster-Manager team cần phát triển thêm.
- Property cần cấu hình đúng cho cả Caller/Callee trước khi tạo Inbound Rule (`CLUSTER_KEYCLOAK_URL_FROM_PORTAL`, `CLUSTER_KEYCLOAK_REALM`, `CLUSTER_KEYCLOAK_ADMIN_CLIENT_ID/SECRET`, `CLUSTER_MANAGER_URL_FROM_PORTAL`, `AUTH_SERVICE_URL(_FROM_PORTAL)`) — thiếu property sẽ fail ngay bước 0 với message tương ứng bảng validate trong requirement gốc (mục 1.2 Higher Requirements).

## 7. References
- Confluence: *R26033_타 클러스터 호출 설정 추가(9월)* — Sprint#5 Requirements, DAP 플랫폼 WIRE-Wiki (file requirement gửi kèm, dạng screenshot/drawio, chưa có URL public riêng).
- Confluence liên quan: *[Auth-Manager] 클러스터 관리 API & 토큰 발급 API 개발* (được nhắc trong requirement, chưa có link cụ thể).
- Keycloak Admin REST API doc: https://www.keycloak.org/docs-api/latest/rest-api/index.html#_identity_providers (keycloak version 26.6.3).

## 8. Other
Không có.

---

## Open Questions

| # | Question | Raised By | Status |
|---|---|---|---|
| 1 | Hướng xử lý khi **xóa** Inbound Rule bị fail giữa chừng — BA ghi rõ trong sketch "삭제 실패시 어떻게 처리할 것인가에 대한 고민이 필요함" và phần cuối tài liệu chỉ đưa ra hướng "tham khảo" (idempotent + FAILED + Retry) cho **thêm mới**, chưa khẳng định áp dụng y hệt cho xóa. Cần PM/BA xác nhận có áp dụng đúng cơ chế này cho luồng xóa không. | BA (ghi trong Screen Sketch) | Open |
| 2 | Lịch sử thay đổi Inbound Rule (thêm/sửa/retry) nên lưu ở đâu? BA ghi "변경에 대한 이력이 어딘가에 남아야함" nhưng chỉ có hướng dẫn ghi `tae_delete_log` cho **xóa**; chưa rõ có cần bảng history riêng cho create/update/retry hay tận dụng `tae_operating_event_mgmt` sẵn có. | BA (ghi trong Screen Sketch) | Open |
| 3 | "호출 허용 클러스터 제거 기능" (gỡ 1 Caller khỏi danh sách của 1 Callee) — thao tác UI là bỏ tick rồi Save (xử lý như 1 phần của luồng create/update), hay là 1 action xóa riêng biệt theo từng dòng? | BA (ghi trong Screen Sketch) | Open |
| 4 | Cluster có `useYn ≠ Y` trong popup Inbound Rule: ẩn hẳn khỏi danh sách chọn, hay vẫn hiển thị nhưng ở trạng thái disable (không tick được)? | Dev | Open |
| 5 | DDL chi tiết bảng `tae_cluster_inbound_mgmt` (tên cột, PK, cột lưu trạng thái/bước fail) chưa được BA cung cấp — cần dev tự thiết kế và duyệt lại trước khi implement. | Dev | Open |
| 6 | Endpoint nội bộ cho Inbound Rule (list/create/delete/retry) trong mục 3.2 là do dev đề xuất theo convention hiện có — cần BA/PM xác nhận lại tên path và có yêu cầu UI riêng nào khác (ví dụ phân trang danh sách rule) không. | Dev | Open |
| 7 | API `GET /v1/api/k8s/info/issuer` hiện admin-be đã gọi qua `KubernetesClient.readIssuerUrl` — cần xác nhận với Cluster-Manager team đây đã là API final (ghi chú "[신규] cluster discovery (iss) 조회 API 개발" trong requirement) hay còn thay đổi response format. | Dev | Open |
| 8 | Ở runtime, chỉ Pod chạy đúng ServiceAccount `system:serviceaccount:infra:auth-manager-sa` mới tự lấy được token từ Callee (do Keycloak Client trên Callee chỉ trust subject này). Vậy 1 Pod nghiệp vụ bình thường trong Caller muốn gọi sang Callee thì gọi qua Auth Manager theo cơ chế nào — Auth Manager cấp lại token cho Pod dùng tiếp, hay Auth Manager đóng vai trò proxy chuyển tiếp toàn bộ request? Requirement gốc chưa mô tả giao diện/API nội bộ này (xem `R26033_sequence_diagram_vi.md` mục 7.3). | Dev | Open |
