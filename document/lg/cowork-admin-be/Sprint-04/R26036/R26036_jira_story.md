## Title jira
[R26036] Reflect cluster namespace configuration to Admin

---

## VI

**Story Description**
As a System Administrator
I want Admin dùng Actual Namespace của cluster khi gọi K8s
So that Admin chạy đúng trên cluster có remap namespace

**Acceptance Criteria**
- [ ] Bỏ hardcode namespace ở 2 chỗ: `InferenceServingServiceImpl.retrieveInferenceServingDetail` (build `clusterServiceDomain`) và `UserInfoServiceImpl.createClusterUserSharedVolume` (check PV/PVC).
- [ ] Cluster có mapping → dùng actual namespace; cluster không mapping → chạy y như cũ.
- [ ] Regression HYB107 + verify mapping HYB017.

**Specification**
- Resolve namespace qua `KubernetesClient.resolveNamespace` (cache in-JVM, `fallbackToOriginal=true`).
- Cluster-Manager APIs: `GET /v1/api/k8s/namespace/mappings`, `POST /v1/api/k8s/user-shared-volume/exist-pv`, `POST /v1/api/k8s/user-shared-volume/exist-pvc`.

---

## EN

**Story Description**
As a System Administrator
I want Admin to use the cluster's Actual Namespace when calling K8s
So that Admin works correctly on clusters with remapped namespaces

**Acceptance Criteria**
- [ ] Remove hard-coded namespace at 2 sites: `InferenceServingServiceImpl.retrieveInferenceServingDetail` (`clusterServiceDomain`) and `UserInfoServiceImpl.createClusterUserSharedVolume` (PV/PVC check).
- [ ] Cluster with mapping → use actual namespace; cluster without mapping → behaves as today.
- [ ] Regression on HYB107 + mapping verification on HYB017.

**Specification**
- Resolve via `KubernetesClient.resolveNamespace` (in-JVM cache, `fallbackToOriginal=true`).
- Cluster-Manager APIs: `GET /v1/api/k8s/namespace/mappings`, `POST /v1/api/k8s/user-shared-volume/exist-pv`, `POST /v1/api/k8s/user-shared-volume/exist-pvc`.
