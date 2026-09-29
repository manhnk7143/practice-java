# R26025 — End-to-End Flow Overview (Portal ↔ K8s ↔ Pod Test)

## 1. Trạng thái hạ tầng sau khi Prerequisite Checklist Pass

| Thành phần | Có sẵn |
|---|---|
| Node label mô tả phần cứng | `nvidia.com/gpu.present`, `nvidia.com/gpu.product`, `nvidia.com/mig.capable` |
| Node label điều khiển (ban đầu = default) | `nvidia.com/mig.config=default`, `nvidia.com/device-plugin.config=default` |
| ConfigMap MIG | `mig-manager-profile-cm` (namespace `gpu-operator`), key `default` có sẵn |
| ConfigMap TS | `device-plugin-profile-cm` (namespace `gpu-operator`), key `default` có sẵn |
| DaemonSet | `nvidia-mig-manager` (nếu có node MIG-capable), `nvidia-device-plugin-daemonset` |
| Resource node đang advertise | `nvidia.com/gpu: N` (chưa chia gì, trạng thái NONE) |

---

## 2. Mapping thao tác Portal → K8s → Cách verify

### 2.1. Cluster level — Profile Management

**Field mapping popup Create/Edit/Detail Profile:**

Basic Information (dùng chung MIG/TS):
| Field UI | Cột DB | Ghi chú |
|---|---|---|
| Profile Name | `PROFILE_NM` | chỉ `a-z`, `0-9`, `-` |
| Description | `PROFILE_DESC` | optional |
| Type | `PROFILE_TYPE_CD` | khoá cứng theo entry point, không sửa |
| Built-in (radio Y/N) | `BUILTIN_PROFILE_YN` | `Y` → disable toàn bộ field khác (kể cả ở chế độ Edit) |

Detailed Information — TS:
| Field UI | Cột DB | Ghi chú |
|---|---|---|
| Resource Name Change Status (Y/N) | `RENAME_BY_DEFAULT_YN` (bảng `tae_gpu_virt_profile_ts_detail`) | Chính là `renameByDefault` — `Y` → resource pod xin đổi thành `nvidia.com/gpu.shared`; `N` → giữ `nvidia.com/gpu` |
| Replica Count | `RESOURCE_REPLICA` (cùng bảng) | 2–8 |
| *(ẩn, không hiện UI)* | `TS_MIG_STRATEGY_CD` | luôn `NONE`, tồn tại trong schema nhưng không bao giờ show |

Detailed Information — MIG:
| Field UI | Cột DB | Ghi chú |
|---|---|---|
| Setting Unit (ALL / Individual) | `MIG_DEVICES_TYPE_CD` (bảng `tae_gpu_virt_profile_mgmt`) | `ALL` → 1 slice pattern áp toàn bộ card; `INDIVIDUAL` → cấu hình riêng từng card. Chỉ profile `ALL` được đánh dấu built-in |
| GPU Card Count (chỉ hiện khi Individual) | `GPU_COUNT` (bảng `tae_gpu_virt_profile_mgmt`) | `NULL` khi `ALL`; quyết định số row render trong bảng per-card bên dưới |
| Bảng per-card — cột `No` | `DEVICE_NO` (bảng `tae_gpu_virt_profile_mig_detail`) | `'ALL'` khi Setting Unit=ALL; `'0','1','2'...` (card index) khi INDIVIDUAL |
| Bảng per-card — MIG Activation Status | `MIG_ENABLED_YN` (cùng bảng) | Bắt buộc set rõ cho mọi card index (kể cả Deactivated) trước khi Save |
| Bảng per-card — MIG Profile (kính lúp) + Virt Count | `MIG_PROFILE_CD` + `MIG_VIRT_COUNT` (cùng bảng) | Kính lúp filter `builtinProfileYn=Y, configmapApplyYn=Y, migDevicesTypeCd=ALL, gpuProductCd=<current>` |

| Thao tác UI | Ghi vào đâu | Verify |
|---|---|---|
| Create / Update / Delete Profile | Chỉ DB portal (3 bảng `tae_gpu_virt_profile_*`) — **chưa đụng K8s** | Query DB, hoặc xem `Apply Status = No` trên UI list |
| `ConfigMap Update` | K8s ConfigMap (`mig-manager-profile-cm` hoặc `device-plugin-profile-cm`), namespace `gpu-operator` — **replace toàn bộ nội dung** | `kubectl get configmap <cm-name> -n gpu-operator -o yaml` trước/sau, `diff` — key mới phải xuất hiện đúng nội dung |

### 2.2. Node level — GPU Virtualization Setting

| Thao tác UI | Ghi vào đâu | Verify |
|---|---|---|
| `Update` (Apply MIG profile) | Label node: `nvidia.com/device-plugin.config=mig-mixed` + `nvidia.com/mig.config=<profile>` | `kubectl label node <node> --list \| grep nvidia.com` |
| `Update` (Apply TS profile) | Label node: `nvidia.com/device-plugin.config=<profile>` (MIG label giữ `default`) | như trên |
| `Reset` | Cả 2 label về `default` | như trên — expected cả 2 = `default` |
| Sau khi label đổi (mọi case) | DaemonSet tương ứng tự đọc ConfigMap, chia GPU / đổi resource advertise | `kubectl describe node <node> \| grep -A5 Allocatable`; `kubectl get pods -n gpu-operator -l app=nvidia-mig-manager\|nvidia-device-plugin-daemonset` |

---

## 3. Test cuối — chạy Pod để xác nhận flow đúng

Sau khi Apply xong trên UI, verify bằng cách **chạy thật 1 pod xin đúng resource type mong đợi**.

### Case MIG (VD Apply profile `a100-7x5gb`, slice `1g.5gb`)
```yaml
apiVersion: v1
kind: Pod
metadata:
  name: verify-mig
spec:
  nodeSelector:
    kubernetes.io/hostname: <node>
  containers:
  - name: test
    image: pytorch/pytorch:2.3.0-cuda12.1-cudnn8-runtime
    resources:
      limits:
        nvidia.com/mig-1g.5gb: 1
```
Expected: `kubectl get pod verify-mig` → `Running`. Nếu `Pending` → label/ConfigMap/DaemonSet chưa đúng, `kubectl describe pod` xem lý do `Insufficient nvidia.com/mig-1g.5gb`.

### Case TS (VD Apply profile rename=true, replicas=4)
```yaml
resources:
  limits:
    nvidia.com/gpu.shared: 1
```
Deploy 2-3 pod cùng lúc để verify chia sẻ đúng (tất cả cùng `Running` trên 1 node dù chỉ có 1 GPU vật lý).

### Case Reset (default)
```yaml
resources:
  limits:
    nvidia.com/gpu: 1
```
Expected: `Running` bình thường, không share, không chia slice.

---

## 4. Checklist xác nhận 1 vòng test hoàn chỉnh

1. ☐ Trước Apply: `kubectl describe node` — ghi lại `Allocatable` hiện tại (baseline).
2. ☐ Bấm `ConfigMap Update` → diff ConfigMap có thay đổi đúng.
3. ☐ Bấm `Update`/`Reset` trên Node Setting → label đổi đúng giá trị mong đợi.
4. ☐ Đợi `migManagerPhase`/`devicePluginPhase` trên UI chuyển `Running`/`success` (không phải `Pending`).
5. ☐ `kubectl describe node` lần 2 — `Allocatable` đổi đúng resource type kỳ vọng.
6. ☐ Deploy pod test đúng resource key tương ứng → `Running`.
7. ☐ (Optional) Deploy thêm 1 pod xin resource **sai loại** (VD `nvidia.com/gpu` khi node đang MIG) → phải `Pending`, xác nhận hệ thống chặn đúng.

---

## 5. Ví dụ full luồng chi tiết — Apply TS profile lên node thật

**Bối cảnh**: cluster hiện tại chưa có node MIG-capable (theo `R26025_infra_prerequisite_check.md`), nên ví dụ dùng **nhánh TS** — profile `time-slicing-4-rename-true` (replicas=4, rename=Y) áp lên node `mldl-llm001-gpu1` (baseline: `nvidia.com/gpu` allocatable=4, allocated=3).

### Bước 1 — Baseline trước khi đổi gì
```bash
kubectl describe node mldl-llm001-gpu1 | grep -A5 "Allocatable:"
# nvidia.com/gpu: 4
kubectl label node mldl-llm001-gpu1 --list | grep nvidia.com
# nvidia.com/mig.config=default
# nvidia.com/device-plugin.config=default
```

### Bước 2 — Cluster level: xác nhận profile đã có trong DB + ConfigMap
Trên UI Profile Management, mở `time-slicing-4-rename-true` → confirm `Resource Name Change Status = Y`, `Replica Count = 4`, `Apply Status` cột list.
- Nếu `Apply Status = No` → bấm **ConfigMap Update** trước:
```bash
kubectl get configmap device-plugin-profile-cm -n gpu-operator -o yaml | grep -A8 "time-slicing-4:"
```
Expected: xuất hiện key `time-slicing-4` với `renameByDefault: true`, `replicas: 4`.

### Bước 3 — Node level: Apply profile
Trên popup GPU Virtualization Setting của `mldl-llm001-gpu1` → kính lúp `Profile` → chọn `time-slicing-4-rename-true` → `Update` → confirm dialog.

```bash
kubectl label node mldl-llm001-gpu1 --list | grep nvidia.com
# nvidia.com/device-plugin.config=time-slicing-4-rename-true
# nvidia.com/mig.config=default   (không đổi, vì đang Apply TS)
```

### Bước 4 — Verify DaemonSet đã reconfigure
```bash
kubectl get pods -n gpu-operator -l app=nvidia-device-plugin-daemonset --field-selector spec.nodeName=mldl-llm001-gpu1
# Running
```
Trên UI: `Device Plugin` badge chuyển từ `Not Found`/`Pending` → `Running`.

### Bước 5 — Verify resource advertise đã đổi
```bash
kubectl describe node mldl-llm001-gpu1 | grep -A5 "Allocatable:"
# nvidia.com/gpu.shared: 16   (4 GPU vật lý x 4 replicas)
# (nvidia.com/gpu biến mất khỏi Allocatable)
```
Trên UI: bảng GPU Resource Status hiện `nvidia.com/gpu.shared` allocatable=16, `nvidia.com/gpu` allocatable=0 — **3 pod cũ đang chiếm `nvidia.com/gpu` (đã liệt kê ở phần drill-down trước) sẽ bị kill/reschedule** vì resource đó không còn tồn tại.

### Bước 6 — Test bằng pod thật
```yaml
apiVersion: v1
kind: Pod
metadata:
  name: verify-ts-shared
spec:
  nodeSelector:
    kubernetes.io/hostname: mldl-llm001-gpu1
  containers:
  - name: test
    image: pytorch/pytorch:2.3.0-cuda12.1-cudnn8-runtime
    resources:
      limits:
        nvidia.com/gpu.shared: 1
```
```bash
kubectl apply -f verify-ts-shared.yaml
kubectl get pod verify-ts-shared
# Running
```
Deploy thêm pod xin sai key để confirm hệ thống chặn đúng:
```yaml
resources:
  limits:
    nvidia.com/gpu: 1   # ← key này không còn tồn tại trên node sau khi TS rename
```
```bash
kubectl describe pod wrong-key-pod | tail -3
# Warning  FailedScheduling  ...  Insufficient nvidia.com/gpu
```

### Bước 7 — Reset về default (dọn dẹp môi trường test)
Trên UI, bấm `Reset` → confirm.
```bash
kubectl label node mldl-llm001-gpu1 --list | grep nvidia.com
# nvidia.com/mig.config=default
# nvidia.com/device-plugin.config=default

kubectl describe node mldl-llm001-gpu1 | grep -A5 "Allocatable:"
# nvidia.com/gpu: 4   (trở lại baseline Bước 1)
```

**Kết luận ví dụ**: full vòng Create/verify Profile (DB) → ConfigMap Update (K8s ConfigMap) → Apply (K8s Node Label) → DaemonSet reconfigure (K8s resource advertise) → Pod test (K8s scheduler) → Reset (rollback) — đúng toàn bộ chuỗi 3 tầng đã mô tả xuyên suốt tài liệu, verify được ở mỗi bước bằng `kubectl`, không phải tin suông vào UI.

---

## 6. Ví dụ riêng — Update Profile (sửa profile đã Apply) → ảnh hưởng ConfigMap

Khác Create (profile mới, `CM_APPLY_YN=N` từ đầu), **Update trên profile đã từng Apply** có 1 hệ quả cần biết: DB tự động đưa `CM_APPLY_YN` về `N` lại, dù ConfigMap thật trên cluster **chưa hề đổi** cho tới khi bấm ConfigMap Update lần nữa.

### Bối cảnh
Profile `time-slicing-4-rename-true` đã Apply xong ở mục 5 (`Apply Status = Yes`). Giờ sửa `Replica Count` từ `4` → `6`.

### Bước 1 — Sửa trên UI
Profile Management → mở `time-slicing-4-rename-true` → Edit → đổi `Replica Count = 6` → Save.

```bash
# Ngay sau Save — DB đã đổi, nhưng ConfigMap thật CHƯA đổi
kubectl get configmap device-plugin-profile-cm -n gpu-operator -o yaml | grep -A8 "time-slicing-4:"
# vẫn thấy replicas: 4  (cũ, chưa cập nhật)
```
Trên UI: cột `Apply Status` của row này tự động chuyển lại `No` — đây chính là cơ chế `updateRequired` (so `LAST_UPD_TIME` DB vs `CM_APPLY_TIME`).

### Bước 2 — Node đang Apply profile này vẫn chạy nguyên trạng cũ
```bash
kubectl describe node mldl-llm001-gpu1 | grep -A5 "Allocatable:"
# nvidia.com/gpu.shared: 16   (vẫn theo replicas=4 cũ, vì DaemonSet chưa được báo đổi)
```
→ Xác nhận đúng nguyên tắc "tách rời": sửa DB không tự động ảnh hưởng cluster, kể cả khi node đang dùng chính profile đó.

### Bước 3 — Bấm ConfigMap Update để đẩy thay đổi thật
```bash
kubectl get configmap device-plugin-profile-cm -n gpu-operator -o yaml | grep -A8 "time-slicing-4:"
# replicas: 6   (đã cập nhật)
```
Trên UI: `Apply Status` row này về lại `Yes`.

### Bước 4 — Verify node đã nhận cấu hình mới
```bash
kubectl describe node mldl-llm001-gpu1 | grep -A5 "Allocatable:"
# nvidia.com/gpu.shared: 24   (4 GPU x 6 replicas, đã đổi theo cấu hình mới)
```

**Điểm mấu chốt rút ra**: Update Profile **không tự re-trigger Apply lên node** — dù ConfigMap đã update, node vẫn giữ nguyên giá trị cũ **cho tới khi DaemonSet tự đọc lại** ConfigMap (thường tự động, vài giây sau khi ConfigMap Update thành công vì DaemonSet watch ConfigMap). Không cần bấm lại `Update` ở Node Setting — vì label trên node **không đổi** (`device-plugin.config` vẫn = `time-slicing-4-rename-true`, chỉ nội dung bên trong key đó trong ConfigMap thay đổi).

---

## 7. ConfigMap Update chỉ đụng đúng 1 ConfigMap (không bao giờ cả 2 cùng lúc)

1 lần bấm `ConfigMap Update` luôn gắn với **1 type cụ thể** (MIG hoặc TS) — request gửi CM chỉ mang `{profileType}`, nên chỉ đúng 1 trong 2 ConfigMap bị ghi đè.

### Ví dụ TS — input UI → ConfigMap trước/sau

**Input Create Profile (TS):**
```
Profile Name: time-slicing-6-rename-false
Resource Name Change Status: N
Replica Count: 6
```

**`device-plugin-profile-cm` TRƯỚC:**
```yaml
data:
  default: |
    version: v1
    sharing: {}
  time-slicing-4-rename-true: |
    version: v1
    sharing:
      timeSlicing:
        renameByDefault: true
        resources:
          - name: nvidia.com/gpu
            replicas: 4
```

**SAU khi bấm ConfigMap Update (type=TS):**
```yaml
data:
  default: |
    version: v1
    sharing: {}
  time-slicing-4-rename-true: |
    version: v1
    sharing:
      timeSlicing:
        renameByDefault: true
        resources:
          - name: nvidia.com/gpu
            replicas: 4
  time-slicing-6-rename-false: |          # ← key mới
    version: v1
    sharing:
      timeSlicing:
        renameByDefault: false
        resources:
          - name: nvidia.com/gpu
            replicas: 6
```
→ `mig-manager-profile-cm` không hề bị đụng.

### Ví dụ MIG — input UI → ConfigMap trước/sau

**Input Create Profile (MIG):**
```
Profile Name: a100-4x10gb
GPU Product: A100_40GB
Setting Unit: ALL
MIG Profile: 1g.10gb, Virt Count: 4
```

**`mig-manager-profile-cm` TRƯỚC:**
```yaml
data:
  config.yaml: |
    version: v1
    mig-configs:
      default:
        - devices: all
          mig-enabled: false
      a100-7x5gb:
        - devices: all
          mig-enabled: true
          mig-devices:
            "1g.5gb": 7
```

**SAU khi bấm ConfigMap Update (type=MIG):**
```yaml
data:
  config.yaml: |
    version: v1
    mig-configs:
      default:
        - devices: all
          mig-enabled: false
      a100-7x5gb:
        - devices: all
          mig-enabled: true
          mig-devices:
            "1g.5gb": 7
      a100-4x10gb:                        # ← key mới
        - devices: all
          mig-enabled: true
          mig-devices:
            "1g.10gb": 4
```
→ `device-plugin-profile-cm` không hề bị đụng.

### Tóm quy tắc

| Profile Create/Update là loại gì | ConfigMap bị ảnh hưởng |
|---|---|
| MIG | Chỉ `mig-manager-profile-cm` |
| TS | Chỉ `device-plugin-profile-cm` |
| Cả 2 loại cùng có thay đổi chưa Apply | Phải bấm **2 lần riêng biệt** — không có nút update cả 2 cùng lúc |

---

## 8. Node Setting — input UI → Node Label trước/sau (tương tự format mục 7)

Khác ConfigMap Update (ảnh hưởng cả cluster), mỗi lần Apply/Reset ở đây **chỉ ảnh hưởng đúng 1 node** — node đang mở popup.

### Ví dụ Apply MIG

**Input trên popup GPU Virtualization Setting (node `gpu-node-01`):**
```
Profile: a100-7x5gb
```

**Label TRƯỚC:**
```
nvidia.com/mig.config = default
nvidia.com/device-plugin.config = default
```
**Label SAU khi bấm `Update`:**
```
nvidia.com/mig.config = a100-7x5gb              # ← đổi
nvidia.com/device-plugin.config = mig-mixed     # ← đổi kèm (sentinel bắt buộc)
```
**Resource advertise SAU (khi DaemonSet reconfigure xong):**
```
TRƯỚC: nvidia.com/gpu: 1
SAU:   nvidia.com/mig-1g.5gb: 7   (nvidia.com/gpu biến mất)
```

### Ví dụ Apply TS

**Input:**
```
Profile: time-slicing-4-rename-true
```

**Label TRƯỚC:**
```
nvidia.com/mig.config = default
nvidia.com/device-plugin.config = default
```
**Label SAU:**
```
nvidia.com/mig.config = default                              # ← KHÔNG đổi
nvidia.com/device-plugin.config = time-slicing-4-rename-true  # ← đổi
```
**Resource advertise SAU:**
```
TRƯỚC: nvidia.com/gpu: 1
SAU:   nvidia.com/gpu.shared: 4   (1 GPU x 4 replicas, rename=true nên đổi tên key)
```

### Ví dụ Reset

**Input**: bấm nút `Reset` (không cần chọn Profile).

**Label TRƯỚC (giả sử đang Apply MIG a100-7x5gb):**
```
nvidia.com/mig.config = a100-7x5gb
nvidia.com/device-plugin.config = mig-mixed
```
**Label SAU:**
```
nvidia.com/mig.config = default              # ← cả 2 đưa về default
nvidia.com/device-plugin.config = default
```
**Resource advertise SAU:**
```
TRƯỚC: nvidia.com/mig-1g.5gb: 7
SAU:   nvidia.com/gpu: 1   (trở về GPU nguyên card, không chia gì)
```

### Tóm quy tắc

| Thao tác | Label bị đổi | Label giữ nguyên |
|---|---|---|
| Apply MIG | `mig.config` = profile chọn, `device-plugin.config` = `mig-mixed` | — (cả 2 đều đổi) |
| Apply TS | `device-plugin.config` = profile chọn | `mig.config` giữ nguyên (thường là `default`) |
| Reset | Cả 2 về `default` | — |

**Khác biệt cốt lõi so với mục 7**: ConfigMap Update ảnh hưởng **nội dung dùng chung cả cluster** (nhiều node có thể cùng bị ảnh hưởng nếu đang trỏ tới profile vừa sửa); Node Setting Apply/Reset chỉ ảnh hưởng **con trỏ của đúng 1 node** đang thao tác, không đụng gì tới node khác dù chúng trỏ chung 1 profile.
