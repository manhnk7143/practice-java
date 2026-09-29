# R26036 — Áp dụng cấu hình Namespace của Cluster vào Admin (VI)

## 1. Overview

### 1.1. Applicable Versions
TBD.

### 1.2. Summary
Cluster-Manager giờ hỗ trợ map Logical Namespace (`development`, `inference`, ...) sang Actual Namespace (`awx-development`, `awx-inference`, ...). Admin đang hardcode logical namespace ở 2 chỗ khi gọi K8s → sửa để dùng actual namespace của cluster đích. Cluster không có mapping vẫn chạy như cũ.

## 2. Requirements

1. `InferenceServingServiceImpl.getInferenceServingDetail:167` — build `clusterServiceDomain` từ actual namespace thay vì hardcode `inference`.
2. `UserInfoServiceImpl.createClusterUserSharedVolume` (3 block ~line 1777, 1793, 1810) — bỏ ghép PV/PVC name, gọi API check với `{namespace (logical), userId}`.
3. Cache namespace mapping in-JVM để tránh gọi Cluster-Manager mỗi request.

## 3. Mechanism Analysis

### 3.1. DB Impact
Không có.

### 3.2. API Impact

**Admin-BE APIs (bị ảnh hưởng hành vi, không đổi contract public):**

| Method | Endpoint | Service method | Thay đổi |
|---|---|---|---|
| POST | `/v1/api/inference/serving/{inferSvcId}` | `InferenceServingServiceImpl.retrieveInferenceServingDetail` | `clusterServiceDomain` giờ dùng actual namespace của cluster đích, không hardcode `inference` |
| POST | `/v1/api/user/create` | `UserInfoServiceImpl.insertUser` | Luồng con `createClusterUserSharedVolume` không còn ghép PV/PVC name; check tồn tại qua Cluster-Manager với `{logical namespace, userId}` |
| POST | `/v1/api/user/upload-template` | `UserInfoServiceImpl.importExcelFileInsertUser` | Bulk insert user — chung luồng con như trên |

Ngoài ra: flow internal `insertUserFromKeycloak` (auto-provisioning khi user đăng nhập OAuth Keycloak lần đầu) — không phải endpoint public nhưng dùng cùng luồng con `createClusterUserSharedVolume` nên cũng bị ảnh hưởng hành vi.

**Cluster-Manager APIs (Admin-BE call):**

| Method | Endpoint | Kiểu | Ghi chú |
|---|---|---|---|
| GET | `/v1/api/k8s/namespace/mappings` | Mới sử dụng | Lấy full mapping của cluster, cache 1 lần in-JVM |
| POST | `/v1/api/k8s/user-shared-volume/exist-pv` | Đã có — đổi request payload | Request mới: `{namespace (logical), userId}` |
| POST | `/v1/api/k8s/user-shared-volume/exist-pvc` | Đã có — đổi request payload | Request mới: `{namespace (logical), userId}` |

**Admin nội bộ:**
- Thêm `NamespaceMappingCache` (in-JVM) + `NamespaceMappingsResponse` DTO.
- `KubernetesClient`: thêm `resolveNamespace(clusterId, ns)` + `getNamespaceMappings(clusterId)`; đổi payload của `existsUserSharedPv/Pvc`.

### 3.3. UI Impact
Không có.

## 4. Architecture Decision

- Business code giữ logical namespace, chỉ convert sang actual ở boundary khi gọi K8s.
- Cache in-JVM (`ConcurrentHashMap.computeIfAbsent`, lifetime-of-JVM). Muốn refresh phải restart Admin.
- `fallbackToOriginal=true` — cluster không có mapping vẫn trả logical name → giữ backward compat.

## 5. Restrictions

- Cluster không có mapping phải chạy y hệt hiện tại.
- Logical namespace vẫn là dạng chuẩn trong DB/DTO/log/event.

## 6. Further Considerations

- Cần confirm với Cluster-Manager team: các API generic khác (`list-environment-status` ở `InferenceServingServiceImpl:608`, Secret CRUD ở `ClusterServiceImpl:585/665/721`) có tự resolve namespace không. Nếu không → phải sửa thêm.
- `K8sConstants.POSTFIX_USER_SHARED_VOLUME(_CLAIM)` sau change không còn caller → có thể remove.
- Test: HYB107 regression tổng, HYB017 verify mapping (`development → awx-development`, `inference → awx-inference`).

## 7. References

- Requirement: <https://wire.lgcns.com/confluence/spaces/BDP/pages/1585992427/>
- Owner Cluster-Manager: 이예진 책임/AI플랫폼Innovation팀

---

## Open Questions

| # | Question | Raised By | Status |
|---|---|---|---|
| 1 | `list-environment-status` (dùng ở `InferenceServingServiceImpl:608`) và Secret CRUD API có auto-resolve namespace không? Nếu không → cần sửa thêm. | Dev | Open |
| 2 | Delete user (`KubernetesClient.deleteUserSharedVolume(clusterId, userId)`) — Cluster-Manager có sweep tất cả zone khi xóa không? | Dev | Open |
