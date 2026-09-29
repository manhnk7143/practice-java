# R26033 — Vấn đề, Giải pháp & Sequence Diagram

> File bổ sung minh họa cho `R26033_analysis_vi.md`, dùng để dev hình dung nhanh luồng gọi giữa các hệ thống. Không thay thế mục 3.2 API Impact.

## 0. Vấn đề hiện tại (Problem)

Mỗi Cluster (AWX001, AWX003, HYB017, TST002...) hiện đang **hoạt động độc lập, không có cơ chế xác thực lẫn nhau**:

- Cluster A muốn gọi API sang Cluster B → **không có cách nào để B xác thực rằng request đến từ A là hợp lệ**, vì B không biết gì về A (không có Identity Provider, không có Client nào đại diện cho A trên Keycloak của B).
- admin-be (đóng vai trò quản trị trung tâm) cũng chưa biết B tồn tại từ góc nhìn của A — chưa đăng ký B vào Auth Manager của A.
- → Nếu có nhu cầu tích hợp chéo cluster (ví dụ AWX001 gọi sang GEN003 để lấy dữ liệu), **hiện tại không triển khai được**, hoặc phải làm thủ công/không có kiểm soát tập trung.

## 1. Giải pháp (Solution)

Xây dựng tính năng **Inbound Rule**: Admin, đứng ở Cluster B (Callee), khai báo "Cluster A được phép gọi vào tôi". Khi khai báo, hệ thống **tự động dựng hạ tầng xác thực cần thiết** để A thật sự gọi được B, gồm 3 việc:

1. Trên Keycloak của B: tạo **External Identity Provider** tin tưởng JWT do Kubernetes của A phát hành.
2. Trên Keycloak của B: tạo **Keycloak Client** đại diện cho A, gắn với IDP ở bước 1.
3. Trên Auth Manager của A: đăng ký thông tin kết nối tới B (Keycloak URL, Auth Manager URL...) để A biết cách lấy token gọi sang B.

Vì 3 việc này chạm 2 hệ thống từ xa khác nhau (Keycloak của B, Auth Manager của A) và **không có transaction xuyên hệ thống**, giải pháp phải tự chịu được lỗi giữa chừng: mỗi bước tự kiểm tra tồn tại trước khi làm (idempotent), lỗi thì dừng và cho phép **Retry** tiếp tục đúng chỗ thay vì làm lại từ đầu hoặc rollback.

Các bước thực hiện cụ thể được minh họa bằng sequence diagram ở các mục dưới đây.

## 2. Điều kiện tiên quyết — đăng ký Cluster vào Auth Manager

**Vấn đề con:** Trước khi A gọi được B, Auth Manager của A phải "biết" B tồn tại (Keycloak URL, Cluster Manager URL của B...). Việc này tận dụng lại API `POST /v1/api/clusters/create` đã có sẵn ở Auth Manager — admin-be chỉ cần gọi đúng lúc với đúng property.

**Các bước:**
1. Admin nhập/khai báo property Keycloak, Cluster-Manager của Callee (B) vào `tae_cluster_property` (qua màn Cluster Property đã có sẵn).
2. admin-be gọi `POST /v1/api/clusters/create` tới Auth Manager của Caller (A), truyền toàn bộ property của B.

```mermaid
sequenceDiagram
    actor Admin
    participant BE as admin-be
    participant AM_A as Caller(A) Auth Manager
    participant CM as ClusterProperty DB (nội bộ)

    Admin->>BE: Đăng ký property Keycloak/Cluster-Manager cho Callee(B)
    BE->>CM: Lưu tae_cluster_property (CLUSTER_KEYCLOAK_URL_FROM_PORTAL, REALM, ...)
    Admin->>BE: Trigger đăng ký B vào Auth Manager của A
    BE->>AM_A: POST /v1/api/clusters/create<br/>{clusterId: B, clusterKeycloakUrl, realm,<br/>authManagerUrl, clusterManagerUrl, ...}
    AM_A-->>BE: 200 OK
    BE-->>Admin: Đăng ký thành công
```

## 3. Thêm Inbound Rule (Caller A → Callee B) — happy path

**Bối cảnh:** Admin đang xem Cluster B (Callee), mở popup "Inbound Rule", tick chọn A làm Caller được phép gọi, bấm Save.

**Các bước thực hiện (đúng theo thứ tự requirement):**
- **Bước 0 — Pre-validate:** Gọi `GET /v1/api/k8s/info/issuer` để xác nhận property Keycloak/Cluster-Manager của A và B đều hợp lệ, tránh chạy nửa chừng rồi mới phát hiện thiếu cấu hình.
- **Bước 1 — Đọc `kubeIssuerUrl` của A:** Lấy trực tiếp từ DB nội bộ (`tae_cluster_mgmt.KUBE_ISSUER_URL`), **không cần gọi ra ngoài** vì admin-be đã lưu sẵn giá trị này khi A được đăng ký (tái dùng cơ chế đã có ở `ClusterServiceImpl.updateKubernetesIssuerUrl`).
- **Bước 2 — Tạo External IDP trên Keycloak của B:** kiểm tra tồn tại (GET) → nếu chưa có thì POST tạo mới, alias `k8s-external-idp-{lower(A)}`, dùng issuer đọc ở bước 1 để B tin tưởng JWT do K8s của A phát hành.
- **Bước 3 — Tạo/tái dùng Keycloak Client trên B:** kiểm tra tồn tại (GET theo `clientId`) → nếu chưa có thì POST tạo Client `awx-auth-manager-sa-{lower(A)}`, Authenticator = Signed JWT-Federated, Federated Subject = `system:serviceaccount:infra:auth-manager-sa`, gắn Identity Provider = IDP tạo ở bước 2.
- **Bước 4 — Đăng ký B vào Auth Manager của A:** GET `/v1/api/clusters/{B}` trên Auth Manager của A → 404 thì POST create, đã có thì POST update.
- Sau mỗi bước, **commit trạng thái local ngay** (transaction riêng `REQUIRES_NEW`) — để nếu bước sau fail, các bước đã xong vẫn được ghi nhận, không bị rollback theo transaction của cả request.

```mermaid
sequenceDiagram
    actor Admin
    participant BE as admin-be (Inbound Rule Service)
    participant DB as tae_cluster_inbound_mgmt
    participant CM_A as Caller(A) Cluster-Manager
    participant KC_B as Callee(B) Keycloak
    participant AM_A as Caller(A) Auth Manager

    Admin->>BE: Save Inbound Rule (calleeClusterId=B, callerClusterId=A)
    BE->>DB: upsert row (A→B, status=IN_PROGRESS)

    Note over BE,CM_A: Bước 0 — Pre-validate property (song song A & B)
    BE->>CM_A: GET /v1/api/k8s/info/issuer (A)
    CM_A-->>BE: issuer OK
    BE->>KC_B: (tương đương) validate property Keycloak của B
    KC_B-->>BE: OK

    Note over BE: Bước 1 — Đọc kubeIssuerUrl của A từ DB nội bộ (không gọi ra ngoài)
    BE->>DB: SELECT kube_issuer_url FROM tae_cluster_mgmt WHERE cluster_id=A

    Note over BE,KC_B: Bước 2 — Tạo External IDP trên Keycloak của B
    BE->>KC_B: GET identity-provider/instances/k8s-external-idp-{lower(A)}
    KC_B-->>BE: 404 Not Found (chưa có → không skip)
    BE->>KC_B: POST identity-provider/instances (alias=k8s-external-idp-{lower(A)}, issuer=kubeIssuerUrl A)
    KC_B-->>BE: 201 Created
    BE->>DB: commit ngay (REQUIRES_NEW): step=IDP_DONE

    Note over BE,KC_B: Bước 3 — Tạo/tái dùng Keycloak Client trên B
    BE->>KC_B: GET clients?clientId=awx-auth-manager-sa-{lower(A)}
    KC_B-->>BE: [] (chưa có)
    BE->>KC_B: POST clients (clientId=awx-auth-manager-sa-{lower(A)},<br/>authenticator=Signed JWT-Federated,<br/>federatedSubject=system:serviceaccount:infra:auth-manager-sa,<br/>identityProvider=k8s-external-idp-{lower(A)})
    KC_B-->>BE: 201 Created
    BE->>DB: commit ngay: step=CLIENT_DONE

    Note over BE,AM_A: Bước 4 — Đăng ký B vào Auth Manager của A
    BE->>AM_A: GET /v1/api/clusters/B
    AM_A-->>BE: 404 Not Found
    BE->>AM_A: POST /v1/api/clusters/create {clusterId: B, ...}
    AM_A-->>BE: 200 OK
    BE->>DB: commit ngay: status=COMPLETED

    BE-->>Admin: Inbound Rule A→B: COMPLETED
```

## 4. Vấn đề "fail giữa chừng" & giải pháp Retry

**Vấn đề:** Vì không có transaction xuyên hệ thống, bước 3 có thể fail sau khi bước 2 đã tạo IDP thành công trên Keycloak của B. Nếu xử lý sai (ví dụ rollback bằng cách xóa IDP vừa tạo), có thể chính thao tác rollback đó cũng fail → hệ thống rơi vào trạng thái không nhất quán và không biết đường nào mà lần.

**Giải pháp:** Không rollback. Giữ nguyên IDP đã tạo, đánh dấu rule ở trạng thái `FAILED` kèm bước bị lỗi (`failedStep=CLIENT`). Khi Admin bấm **Retry**, hệ thống đọc lại bước đã lỏi, **GET-check lại từng bước từ đầu** — bước nào đã tồn tại (như IDP ở bước 2) thì skip, chỉ làm tiếp bước còn thiếu.

```mermaid
sequenceDiagram
    actor Admin
    participant BE as admin-be (Inbound Rule Service)
    participant DB as tae_cluster_inbound_mgmt
    participant KC_B as Callee(B) Keycloak
    participant AM_A as Caller(A) Auth Manager

    rect rgb(255, 235, 235)
    Note over BE,KC_B: Lần chạy #1 — fail ở bước 3 (Client)
    BE->>KC_B: Bước 2: tạo IDP k8s-external-idp-{lower(A)}
    KC_B-->>BE: 201 Created
    BE->>DB: commit ngay (REQUIRES_NEW): step=IDP_DONE
    BE->>KC_B: Bước 3: tạo Client awx-auth-manager-sa-{lower(A)}
    KC_B-->>BE: 500 Internal Error (timeout)
    BE->>DB: commit ngay: status=FAILED, failedStep=CLIENT
    BE-->>Admin: Hiển thị badge cảnh báo + nút [Retry] (IDP đã tạo, KHÔNG bị xóa lại)
    end

    rect rgb(235, 255, 235)
    Note over Admin,AM_A: Lần chạy #2 — Admin bấm Retry
    Admin->>BE: Retry Inbound Rule A→B
    BE->>DB: đọc row: failedStep=CLIENT → tiếp tục từ bước 3
    BE->>KC_B: GET identity-provider/instances/k8s-external-idp-{lower(A)}
    KC_B-->>BE: 200 (đã tồn tại) → SKIP bước 2 (idempotent)
    BE->>KC_B: Bước 3: tạo Client awx-auth-manager-sa-{lower(A)}
    KC_B-->>BE: 201 Created
    BE->>DB: commit: step=CLIENT_DONE
    BE->>AM_A: Bước 4: GET/POST /v1/api/clusters/B
    AM_A-->>BE: 200 OK
    BE->>DB: commit: status=COMPLETED
    BE-->>Admin: Inbound Rule A→B: COMPLETED
    end
```

## 5. Gỡ Caller khỏi Inbound Rule (Xóa quyền A → B)

**Bối cảnh:** Admin bỏ tick Caller A trong popup Inbound Rule của B, bấm Save → hệ thống phải dọn ngược lại đúng 3 thứ đã tạo ở mục 3, theo thứ tự ngược: xóa đăng ký ở Auth Manager của A trước, rồi xóa Client, cuối cùng xóa IDP trên Keycloak của B. Đồng thời ghi lại đã xóa gì vào `tae_delete_log` (bảng có sẵn) để có thể tra soát sau này.

**Lưu ý:** xóa cũng phải idempotent — xóa 1 resource không còn tồn tại (404) vẫn tính là thành công, không phải lỗi.

```mermaid
sequenceDiagram
    actor Admin
    participant BE as admin-be (Inbound Rule Service)
    participant DB as tae_cluster_inbound_mgmt
    participant LOG as tae_delete_log
    participant KC_B as Callee(B) Keycloak
    participant AM_A as Caller(A) Auth Manager

    Admin->>BE: Bỏ tick Caller A trong popup Inbound Rule của B, Save
    BE->>DB: đọc row A→B hiện tại (để ghi vào delete log)

    Note over BE,AM_A: Xóa thông tin B khỏi Auth Manager của A
    BE->>AM_A: DELETE /v1/api/clusters/B (hoặc tương đương)
    AM_A-->>BE: 200 OK (hoặc 404 → coi như thành công, idempotent)

    Note over BE,KC_B: Xóa Keycloak Client trên B
    BE->>KC_B: DELETE clients/awx-auth-manager-sa-{lower(A)}
    KC_B-->>BE: 204 No Content (hoặc 404 → thành công)

    Note over BE,KC_B: Xóa External IDP trên B
    BE->>KC_B: DELETE identity-provider/instances/k8s-external-idp-{lower(A)}
    KC_B-->>BE: 204 No Content (hoặc 404 → thành công)

    BE->>LOG: insert tae_delete_log<br/>(target_id=B, target_type=CLST, target_info=rule A→B đã xóa)
    BE->>DB: delete/deactivate row A→B
    BE-->>Admin: Đã gỡ quyền gọi A→B

    Note over BE: Nếu 1 bước fail giữa chừng — xem Open Questions #1<br/>(hướng xử lý xóa dở dang chưa được BA chốt)
```

## 6. Popup Inbound Rule — luồng UI tổng quan

**Bối cảnh:** Gộp lại toàn bộ thao tác Admin thực hiện trên UI, ánh xạ sang việc gọi flow thêm (mục 3) hoặc xóa (mục 5) tương ứng.

```mermaid
sequenceDiagram
    actor Admin
    participant FE as Cluster List (FE)
    participant BE as admin-be
    participant DB as tae_cluster_inbound_mgmt

    Admin->>FE: Click "..." trên dòng Cluster B → chọn "Inbound Rule"
    FE->>BE: GET/POST danh sách Cluster cùng compCd với B + rule hiện tại
    BE->>DB: query rule theo calleeClusterId=B
    BE-->>FE: {calleeCluster: B, compCd, allowedCallerList: [A(checked), C, D...]}
    FE-->>Admin: Hiển thị popup, chỉ cluster useYn=Y mới tick được

    alt Admin tick thêm Caller mới
        Admin->>FE: Tick thêm Cluster C, bấm Lưu
        FE->>BE: Save inbound rule [A(giữ), C(mới)]
        Note over BE: Chạy flow mục 3 cho C→B (A→B đã COMPLETED thì bỏ qua)
        BE-->>FE: Kết quả từng rule (COMPLETED/FAILED)
    else Admin bỏ tick Caller cũ
        Admin->>FE: Bỏ tick A, bấm Lưu
        FE->>BE: Save inbound rule [C only]
        Note over BE: Chạy flow xóa (mục 5) cho A→B
        BE-->>FE: Đã gỡ A→B
    else Admin bấm Hủy
        Admin->>FE: Cancel
        FE-->>Admin: Đóng popup, không đổi gì
    end
```

---

## 7. Runtime — Pod của Cluster A thực sự gọi sang Pod của Cluster B

Các mục 2–6 ở trên là **luồng Admin cấu hình** (control plane) — chạy 1 lần khi thiết lập Inbound Rule. Mục này minh họa **luồng runtime thực tế** (data plane) — mỗi khi có 1 request nghiệp vụ đi từ A sang B, sau khi Inbound Rule A→B đã ở trạng thái COMPLETED.

### 7.1. Vấn đề: Pod ở A lấy token bằng cách nào để gọi sang B?

A và B là 2 Kubernetes cluster tách biệt, không chung Keycloak, không chia sẻ secret nào với nhau theo cách thủ công. Câu hỏi cốt lõi: **Pod ở A lấy "vé" (token) ở đâu ra để B tin tưởng và cho vào?**

Câu trả lời nằm ở chính cơ chế đã dựng tại mục 3: bước 2 (External IDP trên B tin tưởng issuer = `kubeIssuerUrl` của A) + bước 3 (Keycloak Client trên B có Authenticator = **Signed JWT - Federated**, chỉ chấp nhận JWT có `subject = system:serviceaccount:infra:auth-manager-sa`). Nghĩa là:

- Kubernetes của A **tự động cấp và mount sẵn** cho Pod chạy dưới ServiceAccount `auth-manager-sa` (namespace `infra`) một **Projected ServiceAccount Token** (JWT) — không cần gọi API nào để xin, Kubelet tự ký bằng issuer nội bộ của A (chính là `kubeIssuerUrl` đã đăng ký ở bước 1).
- Pod này (Auth Manager của A) đem thẳng JWT đó sang **Keycloak của B**, dùng làm "client assertion" trong request lấy token (chuẩn OAuth2 JWT-Bearer / Keycloak Federated Client Credential).
- Keycloak B xác thực: chữ ký JWT có khớp issuer đã trust (External IDP bước 2) không, `subject` có đúng `system:serviceaccount:infra:auth-manager-sa` không → khớp cả 2 thì Keycloak B **issue một access token của chính B** cho Client `awx-auth-manager-sa-{lower(A)}`.
- Từ đây, Pod A cầm access token do B cấp, gọi thẳng API/Pod thực tế bên B như một client bình thường của B (Bearer token).

→ **Điểm mấu chốt:** A không cần biết secret nào của B trước — "danh tính" của A được B tin tưởng thông qua chuỗi tin cậy Kubernetes-issuer → External IDP → Keycloak Client, được thiết lập sẵn ở bước Inbound Rule.

### 7.2. Giải pháp / Các bước (runtime, mỗi lần gọi)

1. Kubernetes của A mount sẵn Projected SA Token vào Pod Auth Manager (tự động, có TTL ngắn, tự rotate — không phải bước admin-be xử lý).
2. Auth Manager (A) gọi Token Endpoint của Keycloak B, gửi JWT ở bước 1 làm `client_assertion`.
3. Keycloak B verify JWT qua External IDP đã trust → cấp `access_token` (Bearer) cho Client đại diện A.
4. Auth Manager (A) — hoặc Pod nghiệp vụ đứng sau Auth Manager — dùng `access_token` này gọi trực tiếp API của Pod/Service bên B (qua Ingress/Gateway của B).
5. Ingress/Service bên B xác thực Bearer token bằng public key của chính Keycloak B (token do B tự cấp nên xác thực như 1 token nội bộ bình thường của B) → hợp lệ → forward request tới Pod B.
6. Pod B xử lý, trả response ngược lại Pod A.

```mermaid
sequenceDiagram
    participant PodA as Pod nghiệp vụ (Cluster A)
    participant AMPod as Auth Manager Pod (Cluster A)<br/>SA: system:serviceaccount:infra:auth-manager-sa
    participant K8sA as Kubernetes API/Kubelet (A)
    participant KC_B as Keycloak (Cluster B)
    participant GW_B as Ingress/Gateway (Cluster B)
    participant PodB as Pod đích (Cluster B)

    Note over K8sA,AMPod: (1) Kubelet tự mount Projected SA Token vào Auth Manager Pod<br/>JWT: iss=kubeIssuerUrl(A), sub=system:serviceaccount:infra:auth-manager-sa<br/>(tự rotate theo TTL, không cần gọi API xin)

    PodA->>AMPod: (0) "Cho tôi gọi sang Cluster B" (internal call trong A)

    Note over AMPod,KC_B: (2) Lấy access token từ B bằng chính JWT của Kubernetes A
    AMPod->>KC_B: POST /realms/{realm}/protocol/openid-connect/token<br/>client_id=awx-auth-manager-sa-{lower(A)}<br/>client_assertion_type=urn:ietf:params:oauth:client-assertion-type:jwt-bearer<br/>client_assertion=<Projected SA Token của A>
    KC_B->>KC_B: (3) Verify JWT qua External IDP k8s-external-idp-{lower(A)}<br/>(kiểm tra chữ ký theo issuer đã trust + subject khớp)
    KC_B-->>AMPod: access_token (do B cấp, Bearer)

    Note over AMPod,PodB: (4)-(6) Gọi thật sang B bằng access_token vừa nhận
    AMPod->>GW_B: (4) GET/POST <API nghiệp vụ của B><br/>Header: Authorization: Bearer <access_token>
    GW_B->>KC_B: (5) Verify token (JWKS/introspect) — token này do B tự cấp nên xác thực như token nội bộ
    KC_B-->>GW_B: Token hợp lệ, claims OK
    GW_B->>PodB: Forward request
    PodB-->>GW_B: Response
    GW_B-->>AMPod: Response
    AMPod-->>PodA: (6) Trả kết quả về Pod nghiệp vụ ban đầu
```

### 7.3. Lưu ý quan trọng — chỉ Auth Manager mới có "danh tính được B tin tưởng"

Vì Keycloak B chỉ chấp nhận JWT có `subject = system:serviceaccount:infra:auth-manager-sa`, **chỉ Pod chạy đúng ServiceAccount đó** (Auth Manager của A) mới tự lấy được token từ B. Một Pod nghiệp vụ bình thường trong A (chạy SA khác) **không tự gọi thẳng sang B được** — theo đúng thiết kế trong requirement, Pod nghiệp vụ phải đi qua Auth Manager của A như một broker/proxy nội bộ (bước 0 trong diagram trên). Đây là điểm requirement gốc **chưa mô tả rõ giao diện/API nội bộ** giữa Pod nghiệp vụ và Auth Manager (Auth Manager cấp lại token cho Pod dùng tiếp, hay tự làm proxy chuyển tiếp toàn bộ request?) — xem Open Questions #8 bổ sung trong `R26033_analysis_vi.md`.

