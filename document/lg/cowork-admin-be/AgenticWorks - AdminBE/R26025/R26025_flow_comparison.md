# R26025 — Flow Comparison: Pure Kubernetes vs AWX

> So sánh side-by-side flow cấu hình GPU virtualization theo cách **thuần K8s** (admin gõ kubectl) và cách **AWX portal** (custom-built). Mục đích: tách rõ đâu là **NVIDIA/K8s core** (không đổi được, phải tôn trọng), đâu là **AWX custom logic** (dev phải tự implement) — dùng để lên kế hoạch phát triển và phân biệt trách nhiệm với team infra/CM.

---

## 1. Sơ đồ tổng quan

```
                  Pure Kubernetes flow                     AWX flow (R26025)
                  ─────────────────────                    ─────────────────
Prerequisite      Infra: install GPU Operator              Infra: install GPU Operator
                       + tạo tay 2 ConfigMap                   + tạo tay 2 ConfigMap
                       (mig / device-plugin)                   + set 2 cluster property (MLDL)
                                                                hoặc CM tự resolve tên (AWX)

Create Profile    Sửa YAML tay + kubectl apply             Portal UI form → BE DB
                                                            → click "ConfigMap Update"
                                                            → BE gen YAML từ template
                                                            → CM/K8s replaceConfigMap

Apply to Node     Admin coordinate + kubectl label         Portal chọn profile → click Apply
                  (multi-step, dễ sai)                     → BE validate inUseStatus
                                                            → set 2 label (MIG XOR TS)

Verify            Grep log, describe node, kiểm trạng thái  Popup tự hiện đèn giao thông
                  driver bằng lệnh                          (migManagerPhase/devicePluginPhase)

Reset             kubectl label = default (2 lệnh)         Click Reset (1 nút)

Audit             Không có                                  User + timestamp lưu DB
```

---

## 2. Chi tiết Flow — Pure Kubernetes

### Phase A. Setup (làm 1 lần khi build cluster)

| # | Bước | Người làm | Công cụ |
|---|---|---|---|
| A1 | Helm install NVIDIA GPU Operator vào cluster | Infra | `helm install gpu-operator nvidia/gpu-operator -n gpu-operator --create-namespace` |
| A2 | Verify Operator: các DaemonSet (`nvidia-mig-manager`, `nvidia-device-plugin-daemonset`, `nvidia-driver-daemonset`) Ready | Infra | `kubectl get ds -n gpu-operator` |
| A3 | **Tạo tay** 2 ConfigMap profile catalog với ít nhất 1 profile tên `default`: `mig-manager-profile-cm`, `device-plugin-profile-cm` | Infra | `kubectl apply -f mig-manager-profile-cm.yaml` |
| A4 | Config Operator biết tên 2 ConfigMap (qua helm values hoặc patch Operator CR) | Infra | `helm upgrade ... --set migManager.config.name=mig-manager-profile-cm` |
| A5 | Node join → Operator tự schedule pod driver/mig-manager/device-plugin vào node | Auto | (không thao tác) |

### Phase B. Tạo 1 profile mới (mỗi lần cần cấu hình mới)

| # | Bước | Người làm | Công cụ |
|---|---|---|---|
| B1 | Mở file YAML `mig-manager-profile-cm.yaml` sửa tay thêm 1 entry profile mới | Admin | text editor |
| B2 | Validate cú pháp YAML (thường không có tool tự động, phải chạy `yamllint`) | Admin | `yamllint` |
| B3 | Push lên cluster: `kubectl apply -f mig-manager-profile-cm.yaml` | Admin | kubectl |
| B4 | Chờ mig-manager reload — không có tín hiệu rõ ràng, phải grep log | Admin | `kubectl logs -n gpu-operator nvidia-mig-manager-xxxxx -f` |
| B5 | Nếu YAML sai → toàn bộ mig-manager crash-loop → rollback bằng cách `kubectl apply` bản cũ | Admin | kubectl |

### Phase C. Apply profile lên 1 node (mỗi lần đổi cấu hình node)

| # | Bước | Người làm | Công cụ |
|---|---|---|---|
| C1 | Xác định card GPU trên node có hỗ trợ profile không (VD profile `all-1g.5gb` chỉ chạy trên A100_40GB) | Admin | SSH node + `nvidia-smi -L` |
| C2 | Xem có pod/workload nào đang chạy trên node | Admin | `kubectl get pods --field-selector spec.nodeName=<node>` |
| C3 | Map ngược Pod → project/owner (không có tool) — lục portal, Jira, Slack | Admin | thủ công |
| C4 | Coordinate downtime với owner workload | Admin | Slack/mail |
| C5 | Drain node (optional, nếu MIG reconfigure cần reboot): `kubectl drain <node> --ignore-daemonsets --delete-emptydir-data` | Admin | kubectl |
| C6 | Set label — nếu chuyển sang MIG: đặt TS label = `mig-mixed` (sentinel), MIG label = profile | Admin | `kubectl label node <n> nvidia.com/device-plugin.config=mig-mixed --overwrite` + `kubectl label node <n> nvidia.com/mig.config=<profile> --overwrite` |
| C7 | Nếu chuyển sang TS: chỉ set TS label; nếu chuyển từ MIG cũ → phải gỡ label MIG cũ trước | Admin | `kubectl label node <n> nvidia.com/mig.config-` |
| C8 | Chờ mig-manager reconfigure — thời gian không xác định, có thể cần reboot node | Admin | `kubectl logs -f ...` |
| C9 | Nếu label state = `rebooting` → node tự reboot; nếu = `failed` → phải rollback tay | Admin | `kubectl get node <n> -o jsonpath='{.metadata.labels.nvidia\.com/mig\.config\.state}'` |
| C10 | Uncordon node sau khi driver reconfigure xong | Admin | `kubectl uncordon <n>` |
| C11 | Verify allocatable resource mới: | Admin | `kubectl describe node <n> \| grep -A5 Allocatable` |
| C12 | Verify pod driver Ready | Admin | `kubectl get pods -n gpu-operator -o wide \| grep <n>` |

### Phase D. Reset về default

| # | Bước | Công cụ |
|---|---|---|
| D1 | Set MIG label về `default` | `kubectl label node <n> nvidia.com/mig.config=default --overwrite` |
| D2 | Set TS label về `default` | `kubectl label node <n> nvidia.com/device-plugin.config=default --overwrite` |
| D3 | Verify lại như C11-C12 | kubectl |

### Phase E. Audit

Không có gì. Admin phải tự ghi log ra confluence, hoặc chấp nhận mất trace.

---

## 3. Chi tiết Flow — AWX (R26025 port từ MLDL)

### Phase A. Setup (làm 1 lần khi build cluster)

| # | Bước | Người làm | Ghi chú |
|---|---|---|---|
| A1 | Helm install GPU Operator | Infra | **Giống Pure K8s (bước A1)** — AWX không thay thế được |
| A2 | Verify DaemonSet Ready | Infra | **Giống Pure K8s (bước A2)** |
| A3 | Tạo tay 2 ConfigMap có profile `default` | Infra | **Giống Pure K8s (bước A3)** — portal không tự tạo |
| A4 | (MLDL) Set 2 cluster property `MIG_CM_NM`, `DEVICE_PLUGIN_CM_NM` trỏ tới tên ConfigMap | Infra | **AWX bỏ bước này** — CM tự resolve |
| A4' | (AWX) Config Cluster-manager biết tên ConfigMap cho cluster đó | Team CM | **AWX phải tự develop** logic này trong CM |
| A5 | (Admin) Login portal với `sAdmin` → Cluster → Create Initial Data (1 lần) → seed built-in profile vào DB portal | sAdmin | **AWX phải develop** — chỉ chạy 1 lần / cluster, idempotent |

### Phase B. Tạo 1 profile mới

| # | Bước | Người làm | Ghi chú |
|---|---|---|---|
| B1 | Cluster → GPU Virt Profile Mgmt → Create → điền form (Profile Name, GPU Product, Setting Unit, ...) | Admin (portal role) | UI validate real-time (regex Profile Name, GPU Product ↔ GPU Memory autofill, card count → render bảng) |
| B2 | Onblur name → check duplicate qua API | Auto | `GET /profile/../duplicate` |
| B3 | Click Save → BE insert DB (chưa đụng cluster) | Auto | Transaction: insert master + list detail |
| B4 | (Sau khi tạo/sửa 1 hoặc nhiều profile) → click `ConfigMap Update` trên popup ConfigMap List | Admin | Manual action, tách biệt CRUD |
| B5 | BE render YAML từ profile DB qua FreeMarker template → CM `replaceConfigMap` | Auto | 1 API call, không sửa YAML tay |
| B6 | BE update `CM_APPLY_YN=Y, CM_APPLY_TIME=now` cho các profile đã push | Auto | Track state trong DB |

### Phase C. Apply profile lên 1 node

| # | Bước | Người làm | Ghi chú |
|---|---|---|---|
| C1 | Node Management → chọn node → GPU Virtualization Setting | Admin | Popup mở |
| C2 | Popup tự fetch: node label + pod status + resource allocation (1 lần load) | Auto | `GET /nodesetting/../nodes/{node}` gọi CM `node/list` + `pod-status/list` |
| C3 | Hiện badge `MIG Manager` / `Device Plugin` (Running/Pending/Not Found) — admin biết ngay driver Ready chưa | Auto | Đèn giao thông thay cho grep log |
| C4 | Click `GPU Resource Type Assigned Environment` → xem list env đang dùng GPU node này, cột Owner sẵn sàng | Admin | `POST /nodesetting/../environments` |
| C5 | Click kính lúp Profile → popup chọn profile (chỉ list `CM_APPLY_YN=Y`) | Admin | Filter tự động |
| C6 | Click Update → confirm dialog "Do you want to apply GPU virtualization settings?" | Admin | |
| C7 | BE validate `inUseStatus` (chặn IN_USE) | Auto | Gọi CM `node/list` scan |
| C8 | BE set label tự động theo rule XOR: MIG → set 2 label (TS=`mig-mixed` + MIG=profile); TS → set 1 label | Auto | `applyGpuProfileToNode()` gọi CM `node/update` 1 hoặc 2 lần |
| C9 | Admin bấm `Status Update` → refetch, thấy badge cập nhật | Admin | Poll thủ công |

### Phase D. Reset về default

| # | Bước | Ghi chú |
|---|---|---|
| D1 | Click Reset button trên popup GPU Virt Setting | 1 click |
| D2 | BE `applyGpuProfileToNode(gpuVirtualInitYn=true)` → set MIG label = `default` + TS label = `default` | 1 API call thay 2 lệnh kubectl |

### Phase E. Audit

| # | Bước | Ghi chú |
|---|---|---|
| E1 | Profile CRUD: cột `FIRST_REG_USER/TIME`, `LAST_UPD_USER/TIME` trong 3 bảng | Có sẵn |
| E2 | Apply/Reset node label: **chưa có** — Open Question số 3 (history in scope hay defer) | Cần confirm PM |

---

## 4. Bảng đối chiếu Core vs Custom

| Khía cạnh | Pure K8s (core) | AWX (custom logic) |
|---|---|---|
| **Storage của profile catalog** | ConfigMap trong namespace `gpu-operator` — nguồn duy nhất | DB portal (`tae_gpu_virt_profile_mgmt` + 2 bảng detail) — **cache/master** để build UI + validate; ConfigMap chỉ là output đích khi push |
| **YAML generation** | Admin viết tay | FreeMarker template (`mig_configmap.ftl`, `device_plugin_configmap.ftl`) sinh tự động từ DB profile |
| **Node ↔ profile mapping** | Node label (`nvidia.com/mig.config`, `nvidia.com/device-plugin.config`) | **Vẫn là node label** — AWX không thay thế được, chỉ điều khiển set label qua CM |
| **MIG XOR TS enforcement** | Không có — admin phải tự nhớ | **BE logic**: `applyGpuProfileToNode()` khi apply MIG luôn set TS label = `mig-mixed` sentinel |
| **In-use check** | Không có — admin phải `kubectl get pods` tự | **BE logic**: `checkProfileInUse()` gọi CM `node/list` scan label; chặn Update/Delete |
| **Reset semantics** | 2 lệnh label riêng | 1 flag `gpuVirtualInitYn=true` → BE tự set 2 label về `default` |
| **Driver status visibility** | `kubectl logs`, `kubectl describe node` | **BE gọi CM pod-status API** + trả `migManagerPhase`/`devicePluginPhase` → UI badge đèn giao thông |
| **Duplicate name check** | Không có — có thể trùng profile name giữa các ConfigMap | **BE endpoint riêng** `checkProfileNameDuplicate()` + DB unique query |
| **Built-in profile seeding** | Không có concept này — chỉ có 1 ConfigMap ai sửa cũng được | **BE `insertBuiltInProfilesFromInitialData()`** copy từ cluster template `HYB000` sang cluster đích, idempotent |
| **Permission model** | Cần `cluster-admin` để chạy kubectl | **Portal role-based** (`SAU` / sAdmin) — phân quyền hẹp được |
| **Multilingual** | Không (chỉ YAML text) | Common code + `tbl_cmn_code_lang` KO+EN |
| **Audit trail** | Không | Cột `FIRST_REG_USER/TIME`, `LAST_UPD_USER/TIME` (chỉ CRUD profile, chưa có cho apply/reset node) |
| **Environment → Pod mapping** | Không — chỉ thấy Pod, không thấy env/project | **BE endpoint** `retrieveNodeUsageEnvironments()` join DB env với node |

---

## 5. Bảng "AWX có sẵn vs phải tự develop"

| Thành phần | AWX đã có sẵn (dùng lại) | Phải develop mới |
|---|---|---|
| Cluster CRUD + node listing | ✅ `ClusterController` + `NodeGroupController` | |
| CM client `node/list`, `node/update` | ✅ (đã dùng cho các feature khác) | |
| Common code framework | ✅ `CodeController` + `tbl_cmn_code_lang` | |
| Multilingual pattern | ✅ (như Notice, Menu) | |
| Menu + role-based access | ✅ `MenuController` + `AuthorizationController` | |
| K8s ConfigMap operations (get, replace) | Có sẵn ở `ClusterController.getConfigMap/updateConfigMap` **NHƯNG** cho namespace generic, không phải `gpu-operator` scope + không có logic MIG/TS aware | ⚠️ Wrap thêm ở CM layer với 3 API mới (`gpu-virtual/configmap` GET/UPDATE) |
| Pod status API trên K8s | Đã có `EnvironmentPodStateController` cho pod của user workload, KHÔNG có cho pod system namespace | ⚠️ Cần CM API mới `gpu-virtual/pod-status/list` |
| Node label update | ✅ `ClusterController.upsertNodeLabel` (đã có primitive) | Wrap trong `applyGpuProfileToNode()` với logic XOR + sentinel `mig-mixed` |
| DB tables `tae_gpu_virt_profile_*` | | ❌ Develop 3 bảng mới + migration + init data |
| Entity + Repository | | ❌ `GpuVirtualProfile` + `GpuVirtualProfileRepository` (JPA/MyBatis mapper) |
| Service impl | | ❌ `GpuVirtualProfileServiceImpl`, `GpuVirtualNodeSettingServiceImpl` (port từ MLDL) |
| Controller | | ❌ 2 controller + 12+ endpoint mới |
| FreeMarker templates | | ❌ Port `mig_configmap.ftl` + `device_plugin_configmap.ftl` từ MLDL |
| UI screens | | ❌ 8 màn hình (list, create, detail, cm update, cm yaml viewer, node setting, env assigned, profile picker) |
| Cluster template `HYB000` (nguồn built-in) | | ❌ Setup cluster template ảo trong DB seed |
| CM logic tự resolve tên ConfigMap | | ❌ Team CM develop (khác MLDL — MLDL dùng cluster property) |
| Constants (`DEFAULT_MIG_PROFILE_NAME`, `MIXED_TIME_SLICING_PROFILE_NAME`, label keys...) | | ❌ Thêm vào `ApplicationConstant` |

---

## 6. Điểm cần nhớ

- **Cả 2 flow đều dựa trên cùng 1 nền K8s** (ConfigMap + node label + driver DaemonSet). AWX không thay đổi cơ chế NVIDIA, chỉ **wrap + enforce rule + hiển thị trực quan**.
- **AWX không thể bỏ qua Phase A** — GPU Operator + 2 ConfigMap default vẫn phải do infra tạo trước. Portal chỉ có tác dụng từ Phase B trở đi.
- **Điểm khác kiến trúc AWX vs MLDL**:
  - MLDL portal gọi thẳng K8s API + lưu tên ConfigMap dưới dạng cluster property.
  - AWX portal đi qua Cluster-manager + CM tự resolve tên ConfigMap (bỏ 2 cluster property).
- **Logic tinh tế nhất cần port đúng**: **sentinel `"mig-mixed"`** trên TS label. Đây là cơ chế duy nhất để enforce MIG XOR TS ở tầng driver — dev không được đơn giản hoá thành "chỉ set MIG label" khi apply MIG.
- **AWX bổ sung so với K8s pure nhưng KHÔNG bổ sung so với MLDL**: pod-status API, in-use check, duplicate name, audit trail, multilingual — tất cả đều đã có ở MLDL, chỉ là port sang.
