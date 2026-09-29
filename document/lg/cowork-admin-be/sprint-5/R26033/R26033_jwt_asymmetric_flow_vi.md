# R26033 — JWT bất đối xứng: nguyên lý & cách áp dụng trong Inbound Rule

> File bổ sung cho `R26033_analysis_vi.md` và `R26033_sequence_diagram_vi.md`. Mục đích: giúp dev hiểu **vì sao** 4 bước thiết lập Inbound Rule lại là "dựng chuỗi tin cậy public key", và ở runtime token đi qua những chặng nào. Không thay thế mục 3.2 API Impact.

---

## 0. Ý đồ của BA — tóm gọn

**Bài toán:** Các cluster (AWX001, GEN003, HYB017...) hiện là những "ốc đảo" — mỗi cluster có Keycloak riêng, không biết nhau, nên **không có cách nào để Cluster A gọi API sang Cluster B một cách được xác thực**. R26033 là bước chuẩn bị cho "시스템 인증 2차" (Auth Phase 2): muốn tích hợp chéo cluster thì trước hết phải có cơ chế tin cậy giữa chúng.

**Điều BA muốn:** Admin đứng ở màn Cluster List, chọn Cluster B, mở popup **Inbound Rule**, tick "Cluster A được phép gọi vào tôi", bấm Save — **và thế là xong**. Toàn bộ hạ tầng xác thực để A thật sự gọi được B phải được **admin-be tự động dựng**; admin không phải vào Keycloak hay Auth Manager cấu hình tay.

**Cách BA chọn:** không chia sẻ secret giữa 2 cluster, mà dùng **chuỗi tin cậy public key** (JWT bất đối xứng — chi tiết ở mục 1–4):

| # | Việc admin-be tự làm | Ý nghĩa |
|---|---|---|
| 1 | Tạo External IDP trên Keycloak B trỏ tới issuer/JWKS của K8s A | B tin **Kubernetes của A** |
| 2 | Tạo Keycloak Client trên B với federated subject `system:serviceaccount:infra:auth-manager-sa` | B chỉ tin **đúng workload Auth Manager** của A |
| 3 | Đăng ký B vào Auth Manager của A | A biết **token endpoint của B** ở đâu |

→ Runtime: Auth Manager A cầm SA token do K8s A ký sang đổi lấy token của B, rồi gọi API của B như một client bình thường.

**Ràng buộc BA đặt ra:**
- Rule **một chiều** (A→B ≠ B→A), chỉ trong **cùng tenant** (`compCd`), chỉ cluster `useYn = Y` mới được làm Caller.
- Xóa rule phải dọn ngược lại 3 thứ đã tạo và ghi `tae_delete_log` (`target_type = CLST`).

**Mối lo lớn nhất của BA:** setup chạm 2–3 hệ thống từ xa mà **không có transaction phân tán**. BA sợ nhất **orphan object** — tạo xong IDP/Client trên Keycloak B nhưng admin-be "quên" mất, sau này không ai dọn được. Vì thế BA yêu cầu rõ:
- Idempotent: GET-check trước mỗi bước; **không rollback** khi fail giữa chừng.
- Commit local record **ngay sau mỗi bước** (`@Transactional(REQUIRES_NEW)`).
- Fail → đánh dấu `FAILED` + bước lỗi, admin bấm **Retry** để tiếp tục đúng chỗ, không làm lại từ đầu.

> **Một câu:** BA muốn biến việc "cho phép cluster A gọi cluster B" từ một chuỗi thao tác thủ công trên nhiều hệ thống thành **một cái checkbox trong admin-be**, dựa trên **tin cậy public key thay vì chia sẻ secret**, và chấp nhận **fail-then-retry thay vì cố làm transaction xuyên hệ thống**.

Những điểm BA **chưa chốt** (xử lý xóa fail, nơi lưu lịch sử thay đổi, DDL bảng mới, Pod nghiệp vụ gọi qua Auth Manager theo cơ chế nào...) xem bảng Open Questions trong `R26033_analysis_vi.md`.

---

## 1. JWT bất đối xứng là gì

### 1.1. So với JWT đối xứng (HS256)

| | HS256 (đối xứng) | RS256 / ES256 (bất đối xứng) |
|---|---|---|
| Khóa | 1 secret dùng chung | Cặp **private key** (ký) + **public key** (verify) |
| Ai ký được token | Bất kỳ ai giữ secret | **Chỉ** bên giữ private key |
| Ai verify được | Bất kỳ ai giữ secret | Bất kỳ ai có public key |
| Lộ khóa ở phía verify | Kẻ tấn công **tạo được token giả** | Vô hại — public key vốn là công khai |
| Phân phối khóa | Phải sync secret tới mọi service | Publish public key qua **JWKS endpoint**, verifier tự fetch |
| Rotate khóa | Phải đổi secret đồng thời mọi nơi | Thêm key mới vào JWKS với `kid` mới, key cũ giữ đến khi token cũ hết hạn |

### 1.2. Ba vai trò

| Vai trò | Giữ gì | Làm gì |
|---|---|---|
| **Issuer (Auth Server)** | Private key | Ký token, publish public key qua discovery (`/.well-known/openid-configuration` → `jwks_uri`) |
| **Client** | Không giữ khóa | Nhận token, gửi kèm request (`Authorization: Bearer ...`) |
| **Verifier (Resource Server)** | Public key (fetch từ JWKS, cache) | Verify chữ ký + check `iss`, `aud`, `sub`, `exp`, rồi mới tin claims |

### 1.3. Cấu trúc token liên quan đến verify

```
header  = { "alg": "RS256", "typ": "JWT", "kid": "abc123" }   ← kid: chọn đúng public key trong JWKS
payload = { "iss": "...", "sub": "...", "aud": "...", "exp": ..., ... }
signature = Sign(privateKey, base64url(header) + "." + base64url(payload))
```

Verifier chỉ cần: `Verify(publicKey[kid], header.payload, signature) == true` → payload chắc chắn do Issuer tạo và chưa bị sửa.

---

## 2. Sequence diagram — flow JWT bất đối xứng tổng quát

### 2.1. Thiết lập tin cậy (làm 1 lần)

```mermaid
sequenceDiagram
    participant Issuer as Issuer (Auth Server)<br/>giữ PRIVATE key
    participant JWKS as Discovery / JWKS endpoint
    participant Verifier as Verifier (Resource Server)

    Issuer->>Issuer: Sinh cặp khóa RSA/EC, cất private key vào vault
    Issuer->>JWKS: Publish public key(s) kèm kid<br/>/.well-known/openid-configuration → jwks_uri
    Verifier->>Verifier: Cấu hình: chỉ tin issuer = <issuer URL>,<br/>lấy key từ jwks_uri, hard-code alg = RS256
    Note over Verifier: Verifier KHÔNG BAO GIỜ nhận private key
```

### 2.2. Phát token & verify (mỗi request)

```mermaid
sequenceDiagram
    participant Client
    participant Issuer as Issuer (Auth Server)<br/>PRIVATE key
    participant Verifier as Verifier (Resource Server)
    participant JWKS as JWKS endpoint<br/>PUBLIC key

    Client->>Issuer: (1) Xác thực (login / client credential / assertion)
    Issuer->>Issuer: (2) Tạo header{alg,kid} + payload{iss,sub,aud,exp}<br/>ký bằng PRIVATE key
    Issuer-->>Client: (3) JWT = header.payload.signature

    Client->>Verifier: (4) Request + Authorization: Bearer <JWT>
    Verifier->>Verifier: (5) Decode header → đọc kid
    alt kid chưa có trong cache
        Verifier->>JWKS: (6) GET jwks_uri
        JWKS-->>Verifier: public keys [{kid, n, e}, ...]
        Verifier->>Verifier: cache theo kid
    end
    Verifier->>Verifier: (7) Verify(publicKey[kid], header.payload, signature)
    Verifier->>Verifier: (8) Check iss / aud / sub / exp / nbf
    alt hợp lệ
        Verifier-->>Client: (9) 200 — xử lý theo claims (sub, roles...)
    else chữ ký sai hoặc claim sai
        Verifier-->>Client: 401 Unauthorized
    end
```

### 2.3. Rotate khóa (không downtime)

```mermaid
sequenceDiagram
    participant Issuer
    participant JWKS
    participant Verifier

    Issuer->>JWKS: Thêm key mới (kid=k2), GIỮ key cũ (kid=k1)
    Issuer->>Issuer: Token mới ký bằng k2
    Verifier->>Verifier: Gặp kid=k2 lạ → refetch JWKS → cache k2
    Note over Verifier: Token cũ (k1) vẫn verify được đến khi hết exp
    Issuer->>JWKS: Sau max(exp) của token cũ → gỡ k1
```

### 2.4. Lỗi phổ biến khi implement verifier

| Lỗi | Hậu quả | Cách tránh |
|---|---|---|
| Đọc `alg` từ token rồi verify theo đó | Kẻ tấn công đổi `alg` → `HS256`, dùng **public key làm HMAC secret** để ký token giả (algorithm confusion) | Hard-code thuật toán chấp nhận |
| Chỉ verify chữ ký, không check `exp`/`iss`/`aud` | Token hết hạn / token của hệ thống khác vẫn được chấp nhận | Luôn check đủ claims chuẩn |
| Cache JWKS mà không refetch khi gặp `kid` lạ | Sau rotate khóa, toàn bộ token mới bị reject | Refetch on unknown `kid` (có rate-limit) |
| Verifier không reach được JWKS endpoint qua network | Không verify được gì cả dù cấu hình đúng | Kiểm tra network trước khi go-live (xem mục 5) |

---

## 3. Map sang R26033 — hai chặng JWT bất đối xứng

Trong R26033, **Caller A gọi Callee B** không dùng 1 mà **2 chặng** JWT bất đối xứng nối tiếp nhau. Mỗi chặng có Issuer / Verifier / JWKS riêng:

| | **Chặng 1** — A chứng minh danh tính với B | **Chặng 2** — A gọi API của B |
|---|---|---|
| **Issuer** (private key) | kube-apiserver của **Cluster A** (SA signing key) | **Keycloak B** (realm key) |
| **Token** | Projected ServiceAccount Token, `sub = system:serviceaccount:infra:auth-manager-sa` | `access_token` cấp cho client `awx-auth-manager-sa-{lower(a)}` |
| **JWKS / public key** | `kubeIssuerUrl(A)` → `/.well-known/openid-configuration` → `jwks_uri` | `{keycloakUrlB}/realms/{realm}/protocol/openid-connect/certs` |
| **Verifier** | **Keycloak B**, qua External IDP `k8s-external-idp-{lower(a)}` | Ingress/Gateway/Service của **B** |
| **Vai trò Client** | Auth Manager Pod của A (dùng SA token làm `client_assertion`) | Auth Manager Pod của A (dùng `access_token` làm Bearer) |

> **Điểm mấu chốt:** A không cần biết trước bất kỳ secret nào của B. B tin A **chỉ nhờ public key của Kubernetes A** — đúng tinh thần JWT bất đối xứng. 4 bước Inbound Rule làm gì? Chúng chính là "mục 2.1 Thiết lập tin cậy" của flow tổng quát, được **tự động hóa bởi admin-be**.

### 3.1. Bảng map: bước Inbound Rule ↔ khái niệm JWT ↔ code

| Bước Inbound Rule | Tương ứng trong flow JWT (mục 2) | Code hiện có / cần làm |
|---|---|---|
| **Bước 1** — đọc `kubeIssuerUrl` của A | "Issuer publish discovery URL" — địa chỉ để Verifier tìm được `jwks_uri` | **Có sẵn.** Cột `KUBE_ISSUER_URL` — `admin/domain/cluster/entity/Cluster.java` (`kubeIssuerUrl`). Fetch 1 lần qua `ClusterServiceImpl.updateKubernetesIssuerUrl` → `getK8sIssuerUrl` → `KubernetesClient.readIssuerUrl` (`GET /v1/api/k8s/info/issuer`, model `IssuerUrl.issuer`). Trong R26033 chỉ đọc từ DB, gọi `updateKubernetesIssuerUrl(callerId)` nếu null. |
| **Bước 2** — tạo External IDP trên Keycloak B | "Verifier cấu hình: tin issuer X, lấy key từ jwks_uri của X" (mục 2.1) | **Chưa có.** Cần `KeycloakIdentityProviderApiClient` mới, copy pattern `KeycloakClientApiClient.createClient(clusterId, realm, authServerUrl, ...)`: token admin qua `keycloakClusterAuthService.getClientAccessToken(calleeId)`, header qua `makeHeaders`. 3 method: `findIdpByAlias` (GET, 404 → chưa có), `createIdp`, `deleteIdp`. |
| **Bước 3** — tạo Client `awx-auth-manager-sa-{a}` (Signed JWT-Federated, subject cố định) | "Verifier check `sub`/`aud` sau khi verify chữ ký" (bước 8 mục 2.2) — khoanh vùng **chỉ 1 subject** của A được đổi token | **Tái dùng** `KeycloakClientApiClient.findClientByClientId(clusterId, realm, authServerUrl, clientId)` để GET-check, `createClient(...)` để tạo, `deleteClient(...)` để xóa. `ClientRepresentation` cần `clientAuthenticatorType` = federated-JWT + attribute trỏ alias IDP bước 2 + federated subject. |
| **Bước 4** — đăng ký B vào Auth Manager của A | "Client biết token endpoint của Issuer ở đâu" (bước 1 mục 2.2, chặng 1) | **Chưa có.** Client gọi `GET /v1/api/clusters/{B}` → 404 thì `POST .../create`, có thì `POST .../{B}/update`. |

### 3.2. Payload tham khảo cho bước 2 (Keycloak Admin REST)

`POST /admin/realms/{realm}/identity-provider/instances`

```json
{
  "alias": "k8s-external-idp-{lower(a)}",
  "providerId": "oidc",
  "enabled": true,
  "config": {
    "issuer": "<kubeIssuerUrl của A>",
    "useJwksUrl": "true",
    "jwksUrl": "<kubeIssuerUrl của A>/openid/v1/jwks",
    "validateSignature": "true"
  }
}
```

> Tên attribute của Client ở bước 3 (federated JWT authenticator, alias IDP, federated subject) **phải đối chiếu với Keycloak 26.6.3**: tạo tay 1 client trên admin console, `GET /admin/realms/{realm}/clients/{uuid}` rồi copy đúng key.

### 3.3. Vai trò của federated subject `system:serviceaccount:infra:auth-manager-sa`

#### Nó là gì

Là **`sub` claim** trong JWT mà Kubernetes tự phát cho Pod. Format cố định của K8s:

```
system:serviceaccount:<namespace>:<serviceaccount-name>
                       └─ infra   └─ auth-manager-sa
```

Nghĩa là: *"token này thuộc về ServiceAccount `auth-manager-sa`, namespace `infra`, trên cluster đã ký nó"*.

**Lưu ý quan trọng: `sub` định danh ServiceAccount (workload identity), KHÔNG định danh một Pod cụ thể.** Token của K8s có thêm claim `kubernetes.io.pod.name` / `pod.uid` cho từng Pod, nhưng Keycloak Federated Subject chỉ so khớp `sub` — nên **mọi Pod chạy dưới SA đó** đều có cùng `sub` và đều được chấp nhận:

| Claim trong SA token | Cho biết | Keycloak B có dùng để verify không |
|---|---|---|
| `iss` | Cluster nào | ✅ qua External IDP |
| `sub` | **ServiceAccount nào** | ✅ so khớp chính xác với Federated Subject |
| `kubernetes.io.pod.name` / `pod.uid` | Pod cụ thể nào | ❌ không dùng |
| `kubernetes.io.node.name` | Node nào | ❌ không dùng |

Hệ quả:
- 3 replica của Auth Manager → cùng `sub` → đều gọi được B. Đây là điều **mong muốn**: scale không cần cấu hình gì thêm ở Keycloak B.
- Nhưng **bất kỳ Deployment nào khác** trong namespace `infra` của A khai `serviceAccountName: auth-manager-sa` cũng lấy được token của B. Ranh giới tin cậy thực sự nằm ở **"ai được quyền chạy Pod với SA đó trong namespace `infra`"** — tức RBAC / admission policy phía K8s A, không phải Keycloak B.

#### Nó được lấy từ đâu

Không ai cấp hay cấu hình giá trị này bằng tay — nó do **kube-apiserver của Cluster A sinh ra và ký** khi Kubelet mount Projected SA Token vào Pod:

```
1. Helm/manifest của Auth Manager (Cluster A):
   ServiceAccount: name=auth-manager-sa, namespace=infra
   Deployment:     serviceAccountName: auth-manager-sa
                   volumes.projected.serviceAccountToken (audience, expirationSeconds)

2. Kubelet A tạo token, kube-apiserver A ký bằng SA-signing PRIVATE key:
   {
     "iss": "<kubeIssuerUrl A>",
     "sub": "system:serviceaccount:infra:auth-manager-sa",   ← sinh từ (1)
     "aud": [...],
     "kubernetes.io": { "namespace": "infra",
                        "serviceaccount": { "name": "auth-manager-sa", "uid": "..." },
                        "pod": { "name": "...", "uid": "..." } },
     "exp": ...
   }

3. Mount vào Pod tại /var/run/secrets/.../token → Auth Manager đọc file này làm client_assertion
```

Vì `sub` nằm **trong payload đã được ký**, không ai sửa được nó mà chữ ký vẫn hợp lệ. Cách duy nhất để có token mang `sub` này là **chạy Pod đúng ServiceAccount đó, trên đúng Cluster A**.

#### Vai trò trong flow verify

Verify ở chặng 1 gồm 2 lớp (tương ứng bước (7) và (8) của mục 2.2):

| Lớp | Câu hỏi Keycloak B đặt ra | Được trả lời bởi |
|---|---|---|
| (7) Chữ ký | *"Token này có thật do K8s A ký không?"* | **External IDP** (bước 2 Inbound Rule) — public key của A |
| (8) Claims | *"Đúng là K8s A ký — nhưng là ServiceAccount nào của A?"* | **Federated Subject** (bước 3 Inbound Rule) — `sub` phải khớp chính xác |

- Nếu chỉ có lớp (7): **bất kỳ Pod nào** trong Cluster A (Pod nghiệp vụ, Pod chạy SA `default`...) cũng cầm SA token của mình sang Keycloak B đổi được access token → toàn bộ cluster A được tin, không phải một danh tính cụ thể.
- Lớp (8) thu hẹp lại: Keycloak Client `awx-auth-manager-sa-{a}` chỉ cấp token khi `sub` khớp `system:serviceaccount:infra:auth-manager-sa` → **chỉ các Pod chạy dưới SA `auth-manager-sa` (namespace `infra`) của A** — tức workload Auth Manager — có danh tính được B tin. Pod nghiệp vụ chạy SA khác muốn gọi B bắt buộc đi qua Auth Manager (lý do phát sinh Open Question #8).

Tóm lại: **IDP trả lời "cluster nào", `sub` trả lời "ServiceAccount (workload) nào trong cluster đó"**. Cặp (IDP, `sub`) đóng vai trò giống `client_id` + `client_secret` trong OAuth thông thường — nhưng "secret" ở đây là quyền được K8s A ký token với đúng `sub`, không có chuỗi bí mật nào phải chia sẻ với B.

#### Hệ quả thực tế cần lưu ý

| # | Vấn đề | Hướng xử lý |
|---|---|---|
| 1 | Giá trị này **hard-code theo cách deploy Auth Manager**. Nếu team Auth Manager đổi namespace (`infra` → `platform`) hoặc tên SA, mọi Inbound Rule đã COMPLETED sẽ **fail ở runtime** trong khi control plane vẫn xanh. | Đưa vào constant/config chung của admin-be; ghi vào tài liệu deploy Auth Manager như một **contract** giữa 2 team. |
| 2 | `sub` là identity theo **cluster**, không theo tenant — giá trị giống hệt nhau trên mọi cluster. Thứ phân biệt Cluster A với Cluster C là **`iss` + chữ ký**, không phải `sub`. | Mỗi Caller bắt buộc có IDP riêng (`k8s-external-idp-{a}`), không dùng chung IDP cho nhiều Caller. |
| 3 | Keycloak so khớp `sub` **chính xác chuỗi** — sai 1 ký tự (hoa/thường, thiếu prefix `system:`) là 401 mà không có message rõ. | Khi verify môi trường GEN003 ↔ AWX001, decode thử SA token thật (`kubectl exec ... cat /var/run/secrets/.../token` → jwt.io) để đối chiếu `sub` trước khi test end-to-end. |
| 4 | `sub` không phân biệt Pod — **Pod nào dùng được SA `auth-manager-sa` là gọi được B**. Nếu namespace `infra` cho phép tạo Pod tùy ý, workload lạ có thể mượn SA này. | Phía K8s A: giới hạn RBAC ai được tạo Pod/`serviceAccountName` trong namespace `infra`; không tái dùng SA này cho workload khác. Ngoài scope admin-be, nhưng cần ghi vào tài liệu deploy Auth Manager. |

---

## 4. Sequence diagram R26033

### 4.1. Control plane — admin-be dựng chuỗi tin cậy (= mục 2.1 được tự động hóa)

```mermaid
sequenceDiagram
    actor Admin
    participant BE as admin-be (Inbound Rule Service)
    participant DB as tae_cluster_mgmt /<br/>tae_cluster_inbound_mgmt
    participant KC_B as Keycloak B (Verifier chặng 1,<br/>Issuer chặng 2)
    participant AM_A as Auth Manager A (Client)

    Admin->>BE: Save Inbound Rule A → B

    Note over BE,DB: Bước 1 — "Public key của A ở đâu?" → query DB nội bộ admin-be<br/>(chỉ khi null mới call Cluster-Manager A: GET /v1/api/k8s/info/issuer)
    BE->>DB: SELECT kube_issuer_url FROM tae_cluster_mgmt WHERE cluster_id = A
    DB-->>BE: kubeIssuerUrl(A)  (nếu null → updateKubernetesIssuerUrl(A))

    Note over BE,KC_B: Bước 2 — "B: hãy tin public key của A" → call Keycloak Admin REST API của B<br/>(Identity Provider API — cần KeycloakIdentityProviderApiClient mới)
    BE->>KC_B: GET /admin/realms/{realm}/identity-provider/instances/k8s-external-idp-{a}
    KC_B-->>BE: 404 → chưa có
    BE->>KC_B: POST /admin/realms/{realm}/identity-provider/instances<br/>{issuer = kubeIssuerUrl(A), jwksUrl = .../openid/v1/jwks}
    KC_B-->>BE: 201
    BE->>DB: commit (REQUIRES_NEW): step = IDP_DONE

    Note over BE,KC_B: Bước 3 — "B: chỉ subject auth-manager-sa của A được đổi token" → call Keycloak Admin REST API của B<br/>(Client API — tái dùng KeycloakClientApiClient)
    BE->>KC_B: GET /admin/realms/{realm}/clients?clientId=awx-auth-manager-sa-{a}
    KC_B-->>BE: [] → chưa có
    BE->>KC_B: POST /admin/realms/{realm}/clients {authenticator = Signed JWT-Federated,<br/>idp = k8s-external-idp-{a},<br/>subject = system:serviceaccount:infra:auth-manager-sa}
    KC_B-->>BE: 201
    BE->>DB: commit: step = CLIENT_DONE

    Note over BE,AM_A: Bước 4 — "A: token endpoint của B ở đây" → call Auth Manager API của A<br/>(Cluster API — cần AuthManagerApiClient mới)
    BE->>AM_A: GET /v1/api/clusters/B → 404
    BE->>AM_A: POST /v1/api/clusters/create {clusterId=B, keycloakUrl, realm, ...}
    AM_A-->>BE: 200
    BE->>DB: commit: status = COMPLETED
    BE-->>Admin: COMPLETED
```

**Tóm tắt bước nào gọi service nào:**

| Bước | Service được gọi | API | Client trong admin-be |
|---|---|---|---|
| 0 (pre-validate) | Cluster-Manager của A và B | `GET /v1/api/k8s/info/issuer` | `KubernetesClient.readIssuerUrl` (có sẵn) |
| 1 | DB nội bộ admin-be (`tae_cluster_mgmt`) | — | `ClusterRepository` / `ClusterServiceImpl.updateKubernetesIssuerUrl` (có sẵn) |
| 2 | **Keycloak B** — Admin REST, Identity Provider | `GET/POST/DELETE /admin/realms/{realm}/identity-provider/instances[/{alias}]` | `KeycloakIdentityProviderApiClient` (**mới**) |
| 3 | **Keycloak B** — Admin REST, Client | `GET/POST/DELETE /admin/realms/{realm}/clients[?clientId=...]` | `KeycloakClientApiClient` (có sẵn) |
| 4 | **Auth Manager A** — Cluster API | `GET /v1/api/clusters/{B}`, `POST /v1/api/clusters/create`, `POST /v1/api/clusters/{B}/update` | `AuthManagerApiClient` (**mới**) |
| mỗi bước | DB nội bộ admin-be (`tae_cluster_inbound_mgmt`) | — | Repository mới, `@Transactional(REQUIRES_NEW)` |

Token để gọi Keycloak B ở bước 2, 3: `KeycloakClusterAuthService.getClientAccessToken(calleeClusterId)` (client_credentials, property `CLUSTER_KEYCLOAK_ADMIN_CLIENT_ID/SECRET` của B).

Sau khi COMPLETED, trạng thái hệ thống đúng bằng "sau mục 2.1" của flow tổng quát: **Verifier (Keycloak B) đã biết lấy public key của Issuer (K8s A) ở đâu**, và **Client (Auth Manager A) đã biết Issuer chặng 2 (Keycloak B) ở đâu**.

### 4.2. Data plane — runtime, mỗi lần A gọi B (= mục 2.2 chạy 2 lần liên tiếp)

```mermaid
sequenceDiagram
    participant K8sA as kube-apiserver A<br/>(Issuer chặng 1, PRIVATE key)
    participant AM as Auth Manager Pod A<br/>(Client)
    participant KC_B as Keycloak B<br/>(Verifier chặng 1 / Issuer chặng 2)
    participant JWKS_A as JWKS của A<br/>kubeIssuerUrl/openid/v1/jwks
    participant GW_B as Gateway B<br/>(Verifier chặng 2)
    participant JWKS_B as JWKS của B<br/>/realms/{realm}/.../certs
    participant PodB as Pod đích B

    Note over AM: Có 1 request nghiệp vụ cần gọi sang B
    AM->>AM: Check cache access_token của B (theo calleeClusterId)

    alt access_token của B chưa có / sắp hết hạn  →  chạy CHẶNG 1 (request ①, riêng biệt)
    rect rgb(235, 245, 255)
    Note over K8sA,JWKS_A: CHẶNG 1 — A chứng minh danh tính với B bằng public key của K8s A<br/>→ Auth Manager A call Keycloak B (Token endpoint), Keycloak B call kube-apiserver A (JWKS)
    AM->>K8sA: call kube-apiserver A: TokenRequest API<br/>POST /api/v1/namespaces/infra/serviceaccounts/auth-manager-sa/token {audiences=[Keycloak B]}<br/>(hoặc đọc file projected volume — Kubelet mount sẵn)
    K8sA-->>AM: SA token (JWT ký bằng SA-signing PRIVATE key của A)<br/>iss = kubeIssuerUrl(A), sub = system:serviceaccount:infra:auth-manager-sa, aud = Keycloak B, kid = k1
    AM->>KC_B: call Keycloak B: POST /realms/{realm}/protocol/openid-connect/token<br/>client_id = awx-auth-manager-sa-{a}<br/>client_assertion_type = jwt-bearer<br/>client_assertion = <SA token>
    KC_B->>KC_B: Đọc iss → khớp IDP k8s-external-idp-{a}
    alt kid=k1 chưa cache
        KC_B->>JWKS_A: call kube-apiserver A: GET {kubeIssuerUrl}/openid/v1/jwks
        JWKS_A-->>KC_B: public keys của K8s A
    end
    KC_B->>KC_B: Verify chữ ký + check sub == federated subject của client + aud + exp
    KC_B-->>AM: access_token (ký bằng PRIVATE key của Keycloak B, kid = b1)
    AM->>AM: cache access_token theo expires_in
    Note over AM,KC_B: Hết vai trò của Keycloak B — nó KHÔNG nằm trên đường đi của request nghiệp vụ
    end
    else access_token của B còn hạn
        Note over AM: Bỏ qua chặng 1, dùng token trong cache
    end

    rect rgb(235, 255, 235)
    Note over AM,PodB: CHẶNG 2 — A gọi API của B bằng token do B cấp (request ②, gọi THẲNG Gateway B)<br/>→ Auth Manager A call Gateway B (API nghiệp vụ), Gateway B call Keycloak B (JWKS)
    AM->>GW_B: call Gateway B: GET/POST <API nghiệp vụ><br/>Authorization: Bearer <access_token của B>
    alt kid=b1 chưa cache
        GW_B->>JWKS_B: call Keycloak B: GET /realms/{realm}/protocol/openid-connect/certs
        JWKS_B-->>GW_B: public keys của Keycloak B
    end
    GW_B->>GW_B: Verify chữ ký + iss/aud/exp (offline, không cần hit Keycloak)
    GW_B->>PodB: Forward request
    PodB-->>GW_B: Response
    GW_B-->>AM: Response
    end
```

**Tóm tắt ai gọi ai ở runtime (admin-be không tham gia):**

| # | Bên gọi | Service được gọi | API |
|---|---|---|---|
| 1 | Auth Manager A | **kube-apiserver A** | TokenRequest API `POST /api/v1/namespaces/infra/serviceaccounts/auth-manager-sa/token` (hoặc đọc file projected volume, không phải HTTP) |
| 2 | Auth Manager A | **Keycloak B** | `POST /realms/{realm}/protocol/openid-connect/token` (client_assertion) — **request ①** |
| 3 | Keycloak B | **kube-apiserver A** (qua `kubeIssuerUrl`) | `GET {kubeIssuerUrl}/openid/v1/jwks` |
| 4 | Auth Manager A | **Gateway B** | API nghiệp vụ, `Authorization: Bearer` — **request ②** |
| 5 | Gateway B | **Keycloak B** | `GET /realms/{realm}/protocol/openid-connect/certs` (chỉ khi gặp `kid` lạ, không phải mỗi request) |
| 6 | Gateway B | **Pod đích B** | forward request |

**Hiểu đúng / hiểu sai về vai trò của Keycloak B:**

| ❌ Hiểu sai | ✅ Thực tế |
|---|---|
| Pod A gửi request nghiệp vụ (kèm SA token) → request *đi qua* Keycloak B → Keycloak B đổi token rồi *chuyển tiếp* tới Pod B | Pod A tự thực hiện **2 request riêng biệt, tuần tự**: ① tới Keycloak B để **đổi** SA token → access token của B; ② tới **thẳng Gateway/Pod B** với access token đó. Keycloak B không proxy, không chuyển tiếp gì. |
| Mỗi request nghiệp vụ đều phải qua Keycloak B | Request ① chỉ chạy khi access token của B **chưa có hoặc sắp hết hạn** (cache theo `expires_in`). Bình thường chỉ có request ② chạy. |
| Pod B nhận và verify SA token của K8s A | Pod B **không biết gì về Kubernetes A**. Nó chỉ nhận token do Keycloak B ký và verify bằng JWKS của chính Keycloak B — giống mọi client nội bộ khác của B. |

Vì sao BA chọn Keycloak B làm **trust broker** thay vì để Gateway B trust thẳng JWKS của K8s A: thêm Caller mới chỉ cần thêm IDP + Client trên Keycloak B (admin-be làm được qua API, không phải sửa config Gateway); Pod B không phải hiểu claim của K8s; có chỗ gắn role/audience cho từng Caller trên Client `awx-auth-manager-sa-{a}`; rotate key của K8s A chỉ ảnh hưởng Keycloak B, không lan tới Gateway.

### 4.3. Đối chiếu từng bước 2.2 ↔ 4.2

| Bước ở mục 2.2 | Chặng 1 (K8s A → Keycloak B) | Chặng 2 (Keycloak B → Gateway B) |
|---|---|---|
| (1) Client xác thực với Issuer | Kubelet tự mount SA token — không cần gọi API | Auth Manager gửi SA token làm `client_assertion` |
| (2)(3) Issuer ký & trả token | kube-apiserver ký SA token bằng SA-signing key | Keycloak B ký `access_token` bằng realm private key |
| (4) Client gửi token | `client_assertion` tới token endpoint của B | `Authorization: Bearer` tới Gateway B |
| (5)(6) Verifier lấy public key theo `kid` | Keycloak B fetch `jwksUrl` cấu hình ở **bước 2 Inbound Rule** | Gateway B fetch `/certs` của Keycloak B |
| (7) Verify chữ ký | Keycloak B (qua IDP) | Gateway B |
| (8) Check claims | `iss` = issuer IDP, `sub` = federated subject cấu hình ở **bước 3 Inbound Rule**, `aud`, `exp` | `iss` = realm B, `aud`, `exp` |
| (9) Tin claims | Cấp token cho client `awx-auth-manager-sa-{a}` | Forward tới Pod B |

---

## 5. Lưu ý khi đối chiếu với code hiện tại & rủi ro cần chốt

### 5.1. Đừng nhầm hai lớp xác thực

| Lớp | Cơ chế | Code |
|---|---|---|
| **Control plane** — admin-be gọi Keycloak B để tạo IDP/Client (bước 2, 3) | `client_credentials` với `CLUSTER_KEYCLOAK_ADMIN_CLIENT_ID/SECRET` — **shared secret, không phải bất đối xứng** | `KeycloakClusterAuthService.getForceClientAccessToken` → `KeycloakAuthApiClient.token(authServerUrl, realm, clientId, secret)` |
| **Data plane** — A gọi B ở runtime (mục 4.2) | JWT bất đối xứng 2 chặng | Không nằm trong admin-be; admin-be chỉ dựng cấu hình |

Khi debug "A không gọi được B": lớp control plane COMPLETED **không** đảm bảo data plane chạy — xem 5.2.

### 5.2. Rủi ro có thể làm data plane fail dù 4 bước đều COMPLETED

| # | Rủi ro | Liên quan bước JWT nào | Hướng xử lý / cần xác nhận |
|---|---|---|---|
| 1 | **Keycloak B không reach được `kubeIssuerUrl(A)`** qua network (kube-apiserver A chỉ có IP nội bộ) | Bước (6) chặng 1 — fetch JWKS | Xác nhận issuer là URL public/reachable từ B. Nếu không: IDP phải cấu hình public key tĩnh (`useJwksUrl=false` + `publicKeySignatureVerifier`) và admin-be phải fetch JWKS của A rồi nhét vào IDP — thay đổi scope bước 2. |
| 2 | **`aud` của Projected SA Token** mặc định là `https://kubernetes.default.svc`, còn Keycloak thường yêu cầu `aud` = token endpoint / issuer của B | Bước (8) chặng 1 — check `aud` | Auth Manager Pod của A phải mount token với `serviceAccountToken.audience` phù hợp (cấu hình Helm/Pod spec phía Auth Manager, không thuộc admin-be). Cần thống nhất với team Auth Manager giá trị `aud`. |
| 3 | **Rotate SA-signing key của K8s A** → `kid` mới | Mục 2.3 | Keycloak cache JWKS; cần kiểm tra IDP có refetch khi gặp `kid` lạ hay không (Keycloak mặc định có, nhưng có khoảng trễ / rate-limit). |
| 4 | Gateway B verify bằng **introspection** thay vì JWKS | Bước (7) chặng 2 | Pattern hiện tại trong admin-be (`KeycloakClusterAuthService.validateToken`) là introspection — gọi ngược Keycloak mỗi request. Với data plane nên verify offline bằng JWKS để không phụ thuộc Keycloak B mỗi call. Thuộc phía Gateway B, không phải admin-be — ghi nhận để team hạ tầng quyết. |
| 5 | Tên attribute `ClientRepresentation` cho Signed JWT-Federated | Bước 3 Inbound Rule | Đối chiếu Keycloak 26.6.3 trước khi code (xem ghi chú mục 3.2). |
| 6 | **Federated subject lệch với SA thật của Auth Manager** (đổi namespace/tên SA khi deploy) | Bước (8) chặng 1 — check `sub` | Chốt `system:serviceaccount:infra:auth-manager-sa` thành contract giữa admin-be và team Auth Manager; xem mục 3.3. |

### 5.3. Vì sao xóa Inbound Rule phải đi ngược thứ tự

Chuỗi tin cậy là: **IDP (public key) ← Client (subject) ← Auth Manager (endpoint)**. Xóa Auth Manager entry trước để A ngừng xin token, rồi xóa Client, cuối cùng xóa IDP — tránh khoảng thời gian Client vẫn tồn tại nhưng IDP đã mất (Keycloak báo lỗi cấu hình thay vì 401 sạch). Idempotent: 404 ở bất kỳ bước nào = thành công.

---

## 6. Runtime — Code mẫu: service trong Pod A lấy token gọi sang B

> Phần này thuộc scope **Auth Manager** (không phải admin-be). Đưa vào đây để dev admin-be hiểu đầu ra của 4 bước Inbound Rule được tiêu thụ như thế nào, và để có script verify end-to-end sau khi Inbound Rule COMPLETED.

### 6.1. Token nằm ở đâu — 2 cách Pod nhận SA token

| Cách | Cơ chế | Phù hợp khi |
|---|---|---|
| **Projected volume** | Khai `volumes.projected.serviceAccountToken{audience}` trong Pod spec; Kubelet ghi token vào file và tự rotate | Chỉ gọi 1 Callee cố định. Mỗi Callee mới = thêm volume + restart Pod |
| **TokenRequest API** *(khuyến nghị)* | Pod gọi `POST /api/v1/namespaces/infra/serviceaccounts/auth-manager-sa/token` với `audiences=[Keycloak B]` | Auth Manager gọi **nhiều** Callee, mỗi Callee có `aud` khác nhau — không cần restart khi có Inbound Rule mới |

Token mặc định mount ở `/var/run/secrets/kubernetes.io/serviceaccount/token` có `aud = https://kubernetes.default.svc` → **Keycloak B sẽ reject** (sai audience). Không dùng token này để gọi B.

### 6.2. RBAC cần có (TokenRequest API)

```yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata: { name: sa-token-requester, namespace: infra }
rules:
- apiGroups: [""]
  resources: ["serviceaccounts/token"]
  resourceNames: ["auth-manager-sa"]
  verbs: ["create"]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata: { name: auth-manager-sa-token, namespace: infra }
subjects: [{ kind: ServiceAccount, name: auth-manager-sa, namespace: infra }]
roleRef: { kind: Role, name: sa-token-requester, apiGroup: rbac.authorization.k8s.io }
```

### 6.3. `CrossClusterTokenService` — code mẫu (Java, fabric8 + Spring RestClient)

```java
@Component
@RequiredArgsConstructor
public class CrossClusterTokenService {

    private static final String SA_NAMESPACE = "infra";
    private static final String SA_NAME      = "auth-manager-sa";                    // contract với admin-be (mục 3.3)
    private static final String CLIENT_PREFIX = "awx-auth-manager-sa-";              // trùng tên Client bước 3 Inbound Rule
    private static final String ASSERTION_TYPE = "urn:ietf:params:oauth:client-assertion-type:jwt-bearer";

    private final KubernetesClient k8s;          // new KubernetesClientBuilder().build() — in-cluster config
    private final RestClient restClient;
    private final String localClusterId;         // clusterId của chính cluster A (từ config Auth Manager)
    private final Map<String, CachedToken> cache = new ConcurrentHashMap<>();

    /** Access token của Callee B — dùng làm Bearer khi gọi API B */
    public String getAccessToken(CalleeCluster callee) {
        // [Block 1] cache — mỗi Callee 1 entry, refresh trước khi hết hạn 30s
        CachedToken c = cache.get(callee.getClusterId());
        if (c != null && c.expireAt() > System.currentTimeMillis() + 30_000) {
            return c.token();
        }

        String realmIssuer = callee.getKeycloakUrl() + "/realms/" + callee.getRealm();

        // [Block 2] CHẶNG 1a — xin SA token của chính Pod này, aud = Keycloak B (không ra khỏi cluster A)
        String saToken = k8s.serviceAccounts().inNamespace(SA_NAMESPACE).withName(SA_NAME)
                .tokenRequest(new TokenRequestBuilder()
                        .withNewSpec()
                            .withAudiences(realmIssuer)
                            .withExpirationSeconds(600L)
                        .endSpec().build())
                .getStatus().getToken();

        // [Block 3] CHẶNG 1b — đem SA token sang Keycloak B đổi lấy access token của B
        MultiValueMap<String, String> form = new LinkedMultiValueMap<>();
        form.add("grant_type", "client_credentials");
        form.add("client_id", CLIENT_PREFIX + localClusterId.toLowerCase());
        form.add("client_assertion_type", ASSERTION_TYPE);
        form.add("client_assertion", saToken);

        Map<String, Object> res = restClient.post()
                .uri(realmIssuer + "/protocol/openid-connect/token")
                .contentType(MediaType.APPLICATION_FORM_URLENCODED)
                .body(form)
                .retrieve()
                .body(new ParameterizedTypeReference<>() {});

        // [Block 4] cache theo expires_in do Keycloak B trả về
        String accessToken = (String) res.get("access_token");
        long expireAt = System.currentTimeMillis() + ((Number) res.get("expires_in")).longValue() * 1000;
        cache.put(callee.getClusterId(), new CachedToken(accessToken, expireAt));
        return accessToken;
    }

    /** [Block 5] CHẶNG 2 — gọi API nghiệp vụ của B */
    public <T> T callCallee(CalleeCluster callee, String path, Class<T> responseType) {
        return restClient.get()
                .uri(callee.getApiUrl() + path)
                .header("Authorization", "Bearer " + getAccessToken(callee))
                .retrieve()
                .body(responseType);
    }

    private record CachedToken(String token, long expireAt) {}
}
```

`CalleeCluster` (keycloakUrl, realm, apiUrl) chính là bản ghi mà **bước 4 Inbound Rule** đã ghi vào Auth Manager qua `POST /v1/api/clusters/create` — Auth Manager tra theo `calleeClusterId`.

### 6.4. Giải thích từng block

| Block | Làm gì | Tương ứng mục 2.2 / 4.2 | Lưu ý |
|---|---|---|---|
| **1 — cache** | Tránh gọi Keycloak B mỗi request. Key = `calleeClusterId` vì mỗi Callee là 1 Keycloak khác nhau, token không dùng chéo được | — | Pattern giống `KeycloakClusterAuthService.clientAuthCache` trong admin-be. Refresh sớm 30s để tránh race lúc hết hạn |
| **2 — TokenRequest** | Hỏi kube-apiserver A: *"ký cho tôi 1 JWT của SA `auth-manager-sa`, `aud` = Keycloak B, sống 10 phút"*. kube-apiserver ký bằng SA-signing **private key** của A | Bước (1)(2)(3) — Client xin token từ Issuer chặng 1 | Không ra khỏi cluster A. `aud` phải đúng thứ Keycloak B expect (rủi ro #2 mục 5.2). Cần RBAC mục 6.2, nếu thiếu → 403 |
| **3 — client_assertion** | Gửi SA token tới token endpoint của B theo RFC 7523. `client_id` phải trùng Client tạo ở bước 3 Inbound Rule. Keycloak B: đọc `iss` → tìm IDP → fetch JWKS của A → verify chữ ký → so `sub` với Federated Subject → cấp token | Bước (4)–(9) — Verifier chặng 1 | Không có `client_secret` — đây là điểm khác biệt cốt lõi so với `KeycloakAuthApiClient.token(...)` hiện tại của admin-be. `invalid_client` → soi bảng 5.2 |
| **4 — cache put** | Lưu access token của B với `expires_in` do B quyết định | — | Token này do **Keycloak B** ký (private key của B) — Gateway B verify bằng JWKS của B |
| **5 — gọi B** | Gắn Bearer, gọi API nghiệp vụ của B như 1 client bình thường | Bước (4)–(9) — Verifier chặng 2 | 401 ở đây dù bước 3 OK → token thiếu `aud`/role mà Gateway B yêu cầu (rủi ro #4 mục 5.2) |

### 6.5. Verify tay không cần code

```bash
CTX_A="<context cluster A>"
AUD="https://<keycloak-b>/realms/<realmB>"

# (Block 2) xin SA token — cần kubectl >= 1.24
TOKEN=$(kubectl --context "$CTX_A" -n infra create token auth-manager-sa --audience "$AUD" --duration 10m)

# soi claims: iss = kube_issuer_url của A trong tae_cluster_mgmt, sub = system:serviceaccount:infra:auth-manager-sa
echo "$TOKEN" | cut -d. -f2 | tr '_-' '/+' | base64 -d 2>/dev/null | jq .

# (Block 3) đổi token tại Keycloak B — chỉ chạy được khi Inbound Rule A→B đã COMPLETED
curl -s -X POST "$AUD/protocol/openid-connect/token" \
  -d grant_type=client_credentials \
  -d client_id=awx-auth-manager-sa-<lower(a)> \
  -d client_assertion_type=urn:ietf:params:oauth:client-assertion-type:jwt-bearer \
  -d client_assertion="$TOKEN" | jq .

# (Block 5) gọi B
curl -H "Authorization: Bearer <access_token>" https://<gateway-b>/<api>
```

Hoặc từ trong Pod A (test TokenRequest API + RBAC):

```bash
kubectl --context "$CTX_A" -n infra exec -it deploy/<auth-manager> -- sh
T=$(cat /var/run/secrets/kubernetes.io/serviceaccount/token)
curl -s -X POST https://kubernetes.default.svc/api/v1/namespaces/infra/serviceaccounts/auth-manager-sa/token \
  --cacert /var/run/secrets/kubernetes.io/serviceaccount/ca.crt \
  -H "Authorization: Bearer $T" -H "Content-Type: application/json" \
  -d '{"apiVersion":"authentication.k8s.io/v1","kind":"TokenRequest","spec":{"audiences":["'"$AUD"'"],"expirationSeconds":600}}' \
  | jq -r .status.token
```

`403` → thiếu RBAC mục 6.2.

---

## 7. Tóm tắt 1 câu cho dev

> 4 bước Inbound Rule = admin-be tự động **cấu hình Verifier (Keycloak B) tin public key của Issuer (K8s A) và giới hạn đúng 1 subject**, cộng với **báo cho Client (Auth Manager A) biết Issuer chặng 2 ở đâu**; runtime sau đó chạy đúng flow JWT bất đối xứng chuẩn, 2 lần liên tiếp, admin-be không tham gia.

---

## 8. References

- `R26033_analysis_vi.md` — mục 2 (4 bước), mục 4 (Architecture Decision), Open Questions #7, #8.
- `R26033_sequence_diagram_vi.md` — mục 3 (happy path), mục 7 (runtime).
- admin-be: `essential/domain/cluster/k8s/client/KubernetesClient.readIssuerUrl`, `admin/business/cluster/service/ClusterServiceImpl.updateKubernetesIssuerUrl`, `admin/domain/cluster/entity/Cluster.kubeIssuerUrl`, `foundation/domain/keycloak/client/client/KeycloakClientApiClient`, `essential/framework/common/keycloak/service/KeycloakClusterAuthService`.
- Keycloak Admin REST — Identity Providers: https://www.keycloak.org/docs-api/latest/rest-api/index.html#_identity_providers
- Kubernetes Service Account Token Volume Projection: https://kubernetes.io/docs/tasks/configure-pod-container/configure-service-account/#serviceaccount-token-volume-projection
- RFC 7523 — JWT Profile for OAuth 2.0 Client Authentication (`client_assertion`): https://datatracker.ietf.org/doc/html/rfc7523
