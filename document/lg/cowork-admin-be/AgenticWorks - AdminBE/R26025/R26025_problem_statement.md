# R26025 — Problem Statement & Solution Direction

> Tài liệu này bổ trợ cho `R26025_analysis_*.md` — nêu rõ **vấn đề đang gặp** ở 2 góc nhìn (non-tech / tech), **cách làm thủ công hiện tại** với ví dụ lệnh cụ thể, các **rủi ro cần giải quyết**, và **hướng xử lý theo thiết kế DAP MLDL** mà AWX sẽ port sang.

---

## 1. Vấn đề — Góc nhìn Non-Tech (dành cho BA / PM / Tester)

### 1.1. Ngữ cảnh nghiệp vụ

Platform AWX chạy 3 loại workload dùng GPU:
- **Training job** — huấn luyện model AI, chạy vài giờ đến vài ngày.
- **Inference service** — model đã train, deploy thành API predict, chạy 24/7.
- **Analysis environment** — Jupyter notebook cho data scientist thử nghiệm.

Mỗi card GPU (VD NVIDIA A100 giá ~15,000 USD, 40GB memory) rất mạnh và đắt. Nhiều workload nhỏ chỉ ăn ~10% năng lực card → nếu để 1 workload chiếm nguyên 1 card thì lãng phí 90% tài nguyên. NVIDIA cho phép chia sẻ 1 card cho nhiều workload theo 2 cách: **MIG** (chia vật lý thành nhiều mảnh độc lập, cách ly thật) hoặc **Time-Slicing** (chia sẻ theo thời gian, không cách ly).

Việc cấu hình chia sẻ này gọi là **"GPU Virtualization Profile"** — 1 hồ sơ có tên, mô tả rõ chia thế nào, dùng cho card GPU nào.

### 1.2. Vấn đề hiện tại (nói bằng ngôn ngữ vận hành)

**Portal AWX hiện chưa có màn hình nào để cấu hình chia sẻ GPU.** Muốn chia 1 card A100 thành 7 mảnh cho 7 workload, admin phải:

1. **Đăng nhập trực tiếp vào server cluster bằng SSH** (không dùng portal).
2. **Viết tay file cấu hình** (dạng YAML) tuân đúng cú pháp NVIDIA quy định, mỗi dấu cách sai là toàn bộ hệ thống GPU ngừng hoạt động.
3. **Chạy loạt lệnh dòng dòng** để đẩy cấu hình lên cluster và gán cho từng máy chủ (node).
4. **Tự đối chiếu log hệ thống** để biết cấu hình đã có hiệu lực chưa — cluster không có UI báo cáo.
5. **Tự kiểm tra thủ công** xem có ai đang chạy training/inference trên card đó không, trước khi thay đổi — vì nếu đang chạy mà đổi, workload sẽ bị kill mất checkpoint (mất công train lại từ đầu).

### 1.3. Hậu quả admin đang chịu

- **Chỉ 1–2 người biết làm** (những người rành Kubernetes) → nghẽn cổ chai, người này nghỉ phép là không ai config được.
- **Rủi ro dừng dịch vụ**: 1 lỗi typo trong file YAML → toàn bộ workload GPU trên cluster crash → mất SLA với khách hàng.
- **Không có audit trail**: không biết ai đổi cấu hình, đổi lúc nào, đổi cho ai → khi có sự cố không truy được nguyên nhân.
- **Không có kiểm soát "đang dùng"**: đã có ca training job chạy 12 tiếng bị kill giữa chừng vì admin không biết ai đang chạy trên card đó.
- **Mất thời gian điều phối**: thay đổi 1 cấu hình cần 30–60 phút vì phải liên hệ nhiều team để confirm không kill nhầm workload.

### 1.4. Điều feature này mang lại

Sau khi có R26025:
- Admin thao tác **hoàn toàn trên portal**, click chuột thay vì gõ lệnh.
- Portal **tự kiểm tra và chặn** các thao tác nguy hiểm (xoá profile đang có node dùng, đổi profile khi có workload đang chạy).
- **Nhiều admin** có thể làm được (không cần biết Kubernetes/kubectl), phân quyền dễ.
- **Trạng thái pod** (GPU driver đã reconfigure xong chưa) hiển thị trực tiếp trên màn hình dạng đèn giao thông — không phải mở log tra cứu.
- **Đa ngôn ngữ KO/EN** sẵn sàng cho vận hành ở nhiều site.

---

## 2. Vấn đề — Góc nhìn Tech (dành cho Dev / SRE / DevOps)

### 2.1. Vị trí kỹ thuật của tính năng

GPU chia sẻ trên K8s được điều khiển bởi 2 daemon do NVIDIA cung cấp:
- **`nvidia-mig-manager`** (DaemonSet) — reconfigure phần cứng MIG theo label `nvidia.com/mig.config` của node.
- **`nvidia-device-plugin-daemonset`** (DaemonSet) — advertise resource type cho kubelet (nvidia.com/gpu, nvidia.com/mig-*, nvidia.com/gpu.shared), reconfigure theo label `nvidia.com/device-plugin.config`.

Mỗi daemon đọc cấu hình từ 1 ConfigMap trong namespace `gpu-operator`:
- `mig-manager-profile-cm` — chứa các MIG profile.
- `device-plugin-profile-cm` — chứa các Time-Slicing profile.

Việc "cấu hình chia GPU" thực chất là 2 bước:
1. Đảm bảo profile mong muốn tồn tại trong ConfigMap.
2. Gán node label trỏ đúng profile.

### 2.2. Cách làm thủ công hiện tại (không có R26025)

#### Bước 1 — Viết ConfigMap YAML cho MIG catalog

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: mig-manager-profile-cm
  namespace: gpu-operator
data:
  config.yaml: |
    version: v1
    mig-configs:
      all-disabled:
        - devices: all
          mig-enabled: false
      all-1g.5gb:
        - devices: all
          mig-enabled: true
          mig-devices:
            "1g.5gb": 7
      mig-mix-profile_01:
        - devices: all
          mig-enabled: true
          mig-devices:
            "4g.20gb": 1
            "3g.20gb": 1
      mig-individual-profile_02:
        - devices: [0]
          mig-enabled: true
          mig-devices: {"1g.5gb": 7}
        - devices: [1]
          mig-enabled: false
        - devices: [2]
          mig-enabled: true
          mig-devices: {"1g.10gb": 4}
        - devices: [3]
          mig-enabled: false
```

Apply:
```bash
kubectl apply -f mig-manager-profile-cm.yaml
```

**Rủi ro:**
- Sai indent YAML → `kubectl apply` báo pass nhưng mig-manager không reload nổi → toàn bộ node MIG crash-loop.
- Sai tên slice (`1g.5gb` vs `1g.5GB` vs `1G.5GB`) → không có validation → chỉ phát hiện khi workload không schedule được.
- Tên profile không unique cluster-wide → ghi đè profile cũ mà không cảnh báo.

#### Bước 2 — Viết ConfigMap YAML cho Time-Slicing catalog

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: device-plugin-profile-cm
  namespace: gpu-operator
data:
  ts-replicas-4-rename-true: |
    version: v1
    sharing:
      timeSlicing:
        renameByDefault: true
        resources:
          - name: nvidia.com/gpu
            replicas: 4
  ts-replicas-8-rename-false: |
    version: v1
    sharing:
      timeSlicing:
        renameByDefault: false
        resources:
          - name: nvidia.com/gpu
            replicas: 8
```

**Rủi ro:**
- `renameByDefault` quyết định resource type xuất ra kubelet: `true` → `nvidia.com/gpu.shared`, `false` → `nvidia.com/gpu` (đè lên type gốc). Set nhầm `false` khi cluster có workload dùng `nvidia.com/gpu` không share → workload cũ bỗng dưng share GPU với workload mới, hiệu năng sụt.
- Số replicas > 8 → device-plugin chấp nhận nhưng driver không kham nổi context switching → GPU thrashing.

#### Bước 3 — Gán profile cho node bằng label

**Áp MIG:**
```bash
kubectl label node mldl-llm001-gpu1 nvidia.com/mig.config=all-1g.5gb --overwrite
```

**Chuyển sang Time-Slicing** (phải xoá label MIG trước, nếu không 2 driver tranh nhau):
```bash
kubectl label node mldl-llm001-gpu1 nvidia.com/mig.config-
kubectl label node mldl-llm001-gpu1 nvidia.com/device-plugin.config=ts-replicas-4-rename-true --overwrite
```

**Reset:**
```bash
kubectl label node mldl-llm001-gpu1 nvidia.com/mig.config=all-disabled --overwrite
kubectl label node mldl-llm001-gpu1 nvidia.com/device-plugin.config=default --overwrite
```

**Rủi ro:**
- **Không có ràng buộc "MIG hoặc TS, không cả hai"** ở tầng K8s — admin có thể lỡ tay đặt cả 2 label ≠ default → mig-manager và device-plugin cùng cố reconfigure → node vô dụng.
- **Không kiểm tra ai đang dùng** — label lại là kill workload đang chạy trên node đó tức thì, không cảnh báo, không rollback.
- **Không phân biệt "gán MIG" và "reset về default"** — cả 2 đều là lệnh label, dev SRE mới dễ lẫn.

#### Bước 4 — Xác minh apply đã có hiệu lực

Kubernetes chỉ trả kết quả label thành công ở tầng API, không đảm bảo NVIDIA driver đã reconfigure. Phải tự check bằng:

```bash
# Kiểm tra mig-manager pod trên node đó Ready chưa
kubectl get pods -n gpu-operator -l app=nvidia-mig-manager \
  --field-selector spec.nodeName=mldl-llm001-gpu1 -o wide

# Đọc log để biết reconfigure đã xong hay đang chờ reboot
kubectl logs -n gpu-operator nvidia-mig-manager-xxxxx --tail=100

# Kiểm tra device-plugin đã advertise resource mới chưa
kubectl describe node mldl-llm001-gpu1 | grep -A5 "Allocatable"
# Kỳ vọng thấy: nvidia.com/mig-1g.5gb: 7

# Kiểm tra trạng thái label result
kubectl get node mldl-llm001-gpu1 \
  -o jsonpath='{.metadata.labels.nvidia\.com/mig\.config\.state}'
# Kỳ vọng: success (hoặc pending/rebooting/failed)
```

**Rủi ro:**
- Chuyển giữa các MIG profile không tương thích cần **reboot node** — mig-manager tự động drain + reboot, nhưng nếu node có workload không tolerate reschedule → mất dịch vụ.
- Log chạy dòng, admin phải grep tìm error — dễ bỏ sót.
- Không có timeout — có case pod ở trạng thái `pending` mãi mà không ai biết cho tới khi user báo workload không chạy được.

#### Bước 5 — Điều tra ai đang chiếm GPU trước khi đổi

```bash
kubectl get pods --all-namespaces -o json | \
  jq '.items[] |
      select(.spec.nodeName == "mldl-llm001-gpu1") |
      select(.spec.containers[].resources.limits | keys[]? |
             test("nvidia.com/")) |
      {ns: .metadata.namespace, name: .metadata.name,
       gpu: .spec.containers[].resources.limits}'
```

**Rủi ro:**
- Câu này chỉ cho ra Pod (VD `pjt20260193-aer2026070087-dp-666d4c9646-zmztc`) — không map ngược được ra project, owner, loại workload (training/inference/analysis).
- Admin phải lục qua nhiều hệ thống (portal, Jira, Slack) để tìm chủ sở hữu → 30–60 phút cho 1 lần thay đổi.

### 2.3. Ma trận rủi ro tổng hợp

| Rủi ro | Nguyên nhân gốc | Hậu quả |
|---|---|---|
| Toàn bộ workload GPU chết | Sai YAML ConfigMap, không có validation | Vi phạm SLA, mất khách |
| Node vô dụng | Set nhầm cả label MIG + TS, driver tranh chấp | Downtime cho tới khi debug tay |
| Kill workload đang chạy | Không kiểm tra in-use trước khi label lại | Mất checkpoint training (mất giờ/ngày công) |
| "Tưởng apply xong nhưng chưa" | Không xem `migManagerPhase` / `devicePluginPhase` | Pod pending vô hạn, user báo mới biết |
| Node treo ở pending sau reboot | Reconfigure MIG cần reboot mà admin không biết | Cần drain thủ công, kéo dài downtime |
| Không audit | Label CLI không log ai làm | Không truy được nguyên nhân sự cố |
| Nghẽn 1–2 người biết kubectl | Cần cluster-admin, không phân quyền hẹp được | Nghẽn vận hành, khó offboard |
| Điều phối tốn thời gian | Không map được Pod ↔ owner | 30–60 phút / lần đổi |

### 2.4. Vấn đề cần giải quyết (tech requirements)

1. **Đưa cấu hình từ file YAML rời rạc thành entity có schema** — tên profile, mô tả, owner, thời gian sửa cuối đều lưu trong DB portal, có validation trước khi cho lưu.
2. **Tách "quản lý danh mục profile" và "đẩy lên cluster"** — 2 hành động riêng biệt, có nút riêng, để admin CRUD profile mà không sợ phá workload đang chạy.
3. **Enforce ràng buộc MIG XOR TS** ở tầng portal — chặn về mặt logic trước khi label thật xuống K8s.
4. **Check in-use trước mọi thao tác nguy hiểm** — trước khi xoá/sửa profile hoặc thay label node, quét CM `node/list` để biết có workload đang bind vào profile đó không.
5. **Hiển thị trạng thái driver** (`migManagerPhase` / `devicePluginPhase`) trực tiếp trên UI dạng badge đèn giao thông — bỏ nhu cầu tra log.
6. **Xử lý Reset đúng nghĩa**: không phải gỡ label, mà là set về profile `default` (đã ship sẵn trong ConfigMap template) cho cả MIG và TS — đảm bảo luôn có phương án fallback an toàn.
7. **Đi qua Cluster-manager thay vì gọi thẳng K8s** — giữ portal không cần lưu kubeconfig, dùng lại pattern đã có (`node/list`, `node/update`), tận dụng CM tự resolve tên ConfigMap.
8. **Multilingual KO/EN** đầy đủ cho vận hành tại nhiều site.

---

## 3. Hướng giải quyết — Theo thiết kế DAP MLDL đã port sang AWX

Tính năng này đã được xây và chạy production trên platform **DAP MLDL** (cho Mirae Asset Securities). Ticket R26025 là port thiết kế đã proven đó sang AWX, có điều chỉnh cho phù hợp kiến trúc AWX (đi qua Cluster-manager) và bổ sung cải tiến pod-status.

### 3.1. Kiến trúc tổng thể

```
┌─────────────────────────────────────────────────────────┐
│  Admin Portal UI (AWX)                                  │
│  ├─ Cluster > (more) > GPU Virtualization Profile Mgmt │
│  └─ Node > (more) > GPU Virtualization Setting          │
└─────────────────────────────────────────────────────────┘
                        │  POST /v1/api/gpu-virtual/**
                        ▼
┌─────────────────────────────────────────────────────────┐
│  admin-be (Spring Boot)                                 │
│  ├─ tae_gpu_virt_profile_mgmt                           │
│  ├─ tae_gpu_virt_profile_mig_detail                     │
│  └─ tae_gpu_virt_profile_ts_detail                      │
└─────────────────────────────────────────────────────────┘
                        │  POST /v1/api/k8s/**
                        ▼
┌─────────────────────────────────────────────────────────┐
│  Cluster-manager (CM)                                   │
│  ├─ node/list, node/update              [existing]      │
│  ├─ gpu-virtual/configmap (GET)         [new]           │
│  ├─ gpu-virtual/configmap/update (POST) [new]           │
│  └─ gpu-virtual/pod-status/list (GET)   [new]           │
└─────────────────────────────────────────────────────────┘
                        │  Kubernetes API
                        ▼
┌─────────────────────────────────────────────────────────┐
│  Kubernetes cluster                                     │
│  ├─ ConfigMap: mig-manager-profile-cm                   │
│  ├─ ConfigMap: device-plugin-profile-cm                 │
│  ├─ Node labels: awx.node.gpu.type / awx.node.gpu.count │
│  ├─ DaemonSet: nvidia-mig-manager                       │
│  └─ DaemonSet: nvidia-device-plugin-daemonset           │
└─────────────────────────────────────────────────────────┘
```

### 3.2. Ánh xạ vấn đề → giải pháp

| Vấn đề thủ công | Giải pháp trong R26025 |
|---|---|
| Viết YAML tay dễ sai | Portal generate YAML từ profile DB đã validate; admin chỉ chọn từ common code |
| Sai typo profile name | Duplicate-name check trước Create/Update, quy định lowercase/digit/hyphen |
| Nhầm cả MIG + TS trên node | Backend `node/apply` chỉ update đúng 1 loại label, ràng buộc XOR ở tầng logic |
| Kill workload đang chạy | `inUseStatus` (IN_USE / NOT_IN_USE / FAILED) chặn Save khi ≠ NOT_IN_USE, kể cả khi không xác định (FAILED) |
| Không biết driver đã reconfigure | `node/get` gọi CM pod-status → hiện `migManagerPhase` / `devicePluginPhase` dạng badge |
| Reset gỡ label không đúng | `node/apply` với `gpuVirtualInitYn=true` → set cả label MIG lẫn TS về profile `default` (nằm sẵn trong ConfigMap template) |
| Chưa biết ConfigMap đã đồng bộ chưa | `configmap/list` trả `updateRequired` bằng cách so DB `CM_APPLY_TIME` với ConfigMap thật trên cluster |
| CRUD profile tự động phá workload | Tách "ConfigMap Update" thành nút thủ công riêng — profile CRUD chỉ update DB, không đụng cluster tới khi admin bấm Update |
| Không audit | Cột `FIRST_REG_USER/TIME` + `LAST_UPD_USER/TIME` trong cả 3 bảng |
| Nghẽn kubectl privilege | Portal đi qua CM bằng service account cố định; admin chỉ cần quyền portal, không cần kubeconfig |
| Không map Pod ↔ owner | `node/environments` list env đã bind vào GPU của node theo project/owner |

### 3.3. Điểm khác biệt AWX so với MLDL gốc

Thiết kế MLDL gốc gọi thẳng Kubernetes và lưu tên ConfigMap dưới dạng cluster property. AWX điều chỉnh 3 điểm:

1. **Đi qua Cluster-manager thay vì K8s trực tiếp** — portal không cần kubeconfig, dùng lại pattern của AWX.
2. **Bỏ 2 cluster property** `MIG_CONFIGMAP_NM` / `DEVICE_PLUGIN_CONFIGMAP_NM` — CM tự resolve tên ConfigMap, portal gửi request chỉ mang `profileType`.
3. **Thêm `migManagerPhase` / `devicePluginPhase`** vào response `node/get` — MLDL bản gốc chỉ đề xuất mà chưa từng implement; AWX build sẵn từ đầu qua CM API mới `gpu-virtual/pod-status/list`.

Ngoài 3 điểm trên, **toàn bộ DB schema, business rule, UX flow, và validation rule được port 1:1 từ MLDL** — không phải thiết kế lại từ đầu, giảm rủi ro thiết kế sai.

### 3.4. Business rule đã được chốt sẵn (không tranh luận lại)

Team MLDL đã tranh luận và chốt các rule sau — dev/tester nên coi là ràng buộc cứng, không đưa ra để review lại trừ khi PM yêu cầu:

- Không hỗ trợ cấu hình đồng thời MIG + TS trên cùng 1 node.
- Không validate `GPU Product` của profile khớp GPU type thật của node (chỉ filter gợi ý).
- Không lưu label MIG/TS của node dưới dạng cluster property — luôn đọc trực tiếp từ node.
- ConfigMap update không auto-trigger khi CRUD profile — luôn là hành động thủ công.
- Chỉ profile MIG kiểu `ALL` được đánh dấu built-in.
- TS chỉ cấu hình `replicas` (2–8) và `renameByDefault`; MIG Strategy luôn `NONE`, ẩn với user.
- Profile `default` không nằm trong DB, sống trong ConfigMap template.
- `inUseStatus = FAILED` (không xác định được) chặn Save y như `IN_USE` — không coi là an toàn để cho sửa.

---

## 4. Flow End-to-End: UI ↔ API ↔ Backend

> Map trực tiếp các màn hình thật với API và logic BE (theo source `com.lgcns.mldl.interfaces.admin.gpuvirtual.*`). AWX port sang giữ nguyên contract, chỉ đổi transport K8s trực tiếp → Cluster-manager.

### 4.1. Luồng cấp Cluster — Profile Management

**Màn 1 → 2. Cluster context menu → "GPU Virtualization Profile Management"**

Click menu → mở popup Profile List. FE gọi `GET /profile/{clusterId}/profiles` với filter (Type, Profile Name, GPU Product, Built-in, Apply Status). BE `retrieveGpuProfileList()` query `tae_gpu_virt_profile_mgmt` (soft-delete filter) + join detail để tính `migProfileExprList` dạng đọc được (VD `"1g.5gb*7"`). Đổi filter → refetch cùng endpoint.

**Màn 3. Click `Create` → Popup Create Profile**

- **Onload**: `Type` locked theo entry point (MIG). `GPU Product` dropdown load từ common code `GPU_PRODUCT_CD`; onchange → auto-fill `GPU Memory` từ `OPT_CODE_ONE`. `Setting Unit` chọn Individual → hiện `GPU Card Count`; onchange Card Count → render bảng `MIG Split Setting` với N row (index 0..N-1).
- **Kính lúp MIG Profile**: mở popup con → gọi lại `GET /profile/{clusterId}/profiles` filter `builtinProfileYn=Y, configmapApplyYn=Y, migDevicesTypeCd=ALL, gpuProductCd=<current>` — chỉ lấy template built-in cùng GPU Product.
- **Onblur Profile Name**: `GET /profile/{clusterId}/profiles/duplicate?profileNm=..&profileTypeCd=..` → BE `isProfileNameDuplicate()` count DB.
- **Click Save**: `POST /profile/{clusterId}/profiles/create` body `{profileTypeCd, profileNm, profileDesc, gpuProductCd, gpuMemory, migDevicesTypeCd, gpuCount, profileDetailList[]}`. BE `createGpuProfile()` chạy trong 1 transaction: insert master → insert list detail (MIG dùng `insertGpuMigProfileDetail`, TS dùng `insertGpuTsProfileDetail`). Trả `profileId`. FE đóng popup + refetch list.

**Màn 5. Click Profile Name → Popup Profile Detail**

- FE gọi `GET /profile/{clusterId}/profiles/{profileId}?profileTypeCd=..`. BE `retrieveGpuProfile()` query master + detail + đồng thời gọi CM `node/list` để compute `inUseStatus` (`IN_USE` / `NOT_IN_USE` / `FAILED`).
- **Rule disable UI theo response**: Built-in Y → khoá toàn bộ, ẩn Edit/Delete. Not built-in + `IN_USE`/`FAILED` → khoá toàn bộ, ẩn Edit/Delete. Not built-in + `NOT_IN_USE` → chỉ khoá Type/GPU Product/Setting Unit, bật Edit/Delete.
- **Click Edit → Save**: `POST /profile/{clusterId}/profiles/{profileId}/update` body chủ yếu là `profileDetailList` mới. BE `updateGpuProfile()` transactional: `validateProfile()` (chặn built-in + `IN_USE`) → update master → delete toàn bộ detail cũ theo `profileId` → reinsert detail mới.
- **Click Delete**: `POST /profile/{clusterId}/profiles/{profileId}/delete`. BE `deleteGpuProfile()` cũng gọi `validateProfile()` trước → soft delete `DEL_YN='Y'`.

**Màn 4. Click `ConfigMap Update` → Popup ConfigMap List**

- **Onload**: `GET /profile/{clusterId}/configmaps`. BE `retrieveGpuConfigmapList()` đọc 2 cluster property (`MIG_CM_NM`, `DEVICE_PLUGIN_CM_NM`), với mỗi property khác rỗng → gọi K8s `getConfigmapData()` để verify tồn tại → so `retrieveUpdateRequiredCount()` (đếm profile có `configmapApplyYn=N` hoặc `LAST_UPD_TIME > CM_APPLY_TIME`) → set `updateRequired`. Trả list 0-2 row. Property rỗng → popup "No data." (như ảnh 4).
- **Click `View YAML` từng row**: dialog YAML có toggle `current` / `expected` → `GET /profile/{clusterId}/configmaps/{configmapNm}?profileTypeCd=..&viewType=current|expected`. BE `retrieveGpuConfigmapYaml()`: `current` → fetch YAML thật từ K8s; `expected` → generate qua FreeMarker template (`mig_configmap.ftl` hoặc `device_plugin_configmap.ftl`).
- **Click `ConfigMap Update` từng row**: confirm dialog → `POST /profile/{clusterId}/configmaps/{configmapNm}` body `{profileTypeCd}`. BE `updateGpuConfigmap()` transactional: generate YAML từ profile DB → K8s `replaceNamespacedConfigMap()` full-replace → update `configmapApplyYn=Y, configmapApplyTime=now` cho toàn bộ profile trong batch. **Mỗi row (MIG / TS) là 1 action độc lập** — không phải update chung.

**Menu "Create Initial Data" (sAdmin only, không nằm trong ảnh)**: `GET /profile/{clusterId}/init`. BE `insertBuiltInProfilesFromInitialData()` lấy toàn bộ built-in profile từ cluster template `HYB000`, với mỗi profile check tồn tại trong target cluster qua `checkExistingProfileByClusterId()` → nếu chưa có mới insert (idempotent).

### 4.2. Luồng cấp Node — GPU Virtualization Setting

**Màn 6. Cluster → "Node Management" → Node context menu → "GPU Virtualization Setting"**

Chỉ enable khi cột `GPU Y/N = Yes`. Click → mở popup.

**Màn 7. Popup GPU Virtualization Setting — onload**

FE gọi `GET /nodesetting/{clusterId}/nodes/{nodeName}`. BE `retrieveNodeGpuSetting()` thực thi 3 bước:

1. **Fetch node label**: `clusterService.retrieveNode()` → K8s node info → `labelMap`.
2. **Compute `gpuVirtualTypeCd` theo 4-case rule**:
   - `migLabel = default AND tsLabel = default` → **NONE** (chưa cấu hình / đã reset).
   - `migLabel ≠ default AND tsLabel = "mig-mixed"` (giá trị sentinel) → **MIG** (khớp profile từ DB qua `retrieveGpuProfileByName` để lấy `profileId`).
   - `migLabel = default AND tsLabel ≠ default` → **TS**.
   - Mọi case còn lại → **MIXED** — không nên xảy ra (platform không expose), chỉ xuất hiện nếu ai đó lỡ kubectl label tay; UI dùng để cảnh báo.
3. **Fetch pod status**: 2 lần gọi `retrievePodStatusByAppLabel()` → K8s `readPodStatusList(namespace=gpu-operator)` với `app=nvidia-mig-manager` và `app=nvidia-device-plugin-daemonset` → trả về `phase` (Running / Pending / Not Found / Unknown).

Response gồm: `gpuVirtualTypeCd, profileTypeCd, gpuProfileName, gpuProfileId, defaultMigProfileName, defaultTsProfileName, migManagerPhase, devicePluginPhase`.

**Phần Basic Info + GPU Resource Status** trong popup: `GPU Product`, `GPU Count`, `MIG Status` (từ node label `nvidia.com/mig.config.state`), `MIG Type`, `Time Slice Type` (từ 2 label profile), `MIG Manager`, `Device Plugin` (từ pod-status). Bảng `GPU Resource Status` = `node.status.allocatable` + `node.status.allocated` (aggregated từ K8s node), accordion mở ra list Pod đang chiếm.

**Nút `Status Update`**: refetch `GET /nodesetting/{clusterId}/nodes/{nodeName}`.

**Kính lúp `Profile`**: mở popup con → `GET /profile/{clusterId}/profiles?configmapApplyYn=Y&profileTypeCd=..` (chỉ profile đã push lên ConfigMap mới eligible).

**Click `Update` (Apply)**: confirm dialog "Do you want to apply GPU virtualization settings?" → `POST /nodesetting/{clusterId}/nodes/{nodeName}/apply` body `{profileTypeCd, gpuProfileName, gpuVirtualInitYn: false}`. BE `applyGpuProfileToNode()`:

- Nếu `profileTypeCd = MIG`: **set 2 label** — TS label = `"mig-mixed"` (sentinel), MIG label = profile chọn. Đây là cơ chế enforce "MIG XOR TS" — TS driver thấy `mig-mixed` sẽ nhường quyền cho MIG.
- Nếu `profileTypeCd = TS`: chỉ set 1 label — TS label = profile chọn (MIG label giữ nguyên `default`).

**Click `Reset`**: confirm → cùng endpoint `apply` body `{gpuVirtualInitYn: true}`. BE set **cả 2 label về `"default"`** — không phải xoá label. `default` là profile không nằm DB, được định nghĩa trong ConfigMap template.

**Màn 8. Click `GPU Resource Type Assigned Environment` → Popup env list**

FE gọi `POST /nodesetting/{clusterId}/nodes/{nodeName}/environments` body:
- `paramType`: loại tra cứu (VD `"gpuResourceType"`).
- `paramValueList`: list resource type xuất hiện trên node (VD `["nvidia.com/gpu", "nvidia.com/mig-1g.5gb"]`) — validate bắt buộc không rỗng.
- `envTypeCode`: null (all) hoặc filter `AE` (Analysis) / `IS` (Inference Service) / `IW` (Inference Workflow) / `SC` (Scheduling) — validate allowed set.
- `includeUnassigned`: bool = state checkbox — quyết định có bao gồm env dùng `Auto assign` (chưa gán node cứng) hay không.

BE `retrieveNodeUsageEnvironments()` query DB các bảng env (`tae_anly_env_create_mgmt`, `tae_infer_env_create_mgmt`...) join theo GPU resource type + node hostname. Trả về list env cấp cluster (không chỉ node hiện tại) — cột `Node Name = "Auto assign"` nghĩa là env chưa cứng vào node.

Toggle checkbox → refetch cùng endpoint với `includeUnassigned` mới.

### 4.3. Sơ đồ tổng quan các endpoint

| Màn hình | UI action | Endpoint | Backend method |
|---|---|---|---|
| Profile List | Onload / Search | `GET /profile/{clusterId}/profiles` | `retrieveGpuProfileList` |
| Create Profile | Duplicate check | `GET /profile/{clusterId}/profiles/duplicate` | `isProfileNameDuplicate` |
| Create Profile | MIG Profile lookup | `GET /profile/{clusterId}/profiles` (filter built-in) | `retrieveGpuProfileList` |
| Create Profile | Save | `POST /profile/{clusterId}/profiles/create` | `createGpuProfile` |
| Profile Detail | Onload | `GET /profile/{clusterId}/profiles/{profileId}` | `retrieveGpuProfile` + `checkProfileInUse` |
| Profile Detail | Update | `POST /profile/{clusterId}/profiles/{profileId}/update` | `updateGpuProfile` |
| Profile Detail | Delete | `POST /profile/{clusterId}/profiles/{profileId}/delete` | `deleteGpuProfile` |
| ConfigMap List | Onload | `GET /profile/{clusterId}/configmaps` | `retrieveGpuConfigmapList` |
| ConfigMap List | View YAML | `GET /profile/{clusterId}/configmaps/{configmapNm}` | `retrieveGpuConfigmapYaml` |
| ConfigMap List | Update | `POST /profile/{clusterId}/configmaps/{configmapNm}` | `updateGpuConfigmap` |
| (Menu) | Create Initial Data | `GET /profile/{clusterId}/init` | `insertBuiltInProfilesFromInitialData` |
| Node GPU Setting | Onload / Status Update | `GET /nodesetting/{clusterId}/nodes/{nodeName}` | `retrieveNodeGpuSetting` |
| Node GPU Setting | Profile lookup | `GET /profile/{clusterId}/profiles` (filter applied) | `retrieveGpuProfileList` |
| Node GPU Setting | Update / Reset | `POST /nodesetting/{clusterId}/nodes/{nodeName}/apply` | `applyGpuProfileToNode` |
| Env Assigned | Onload / Toggle | `POST /nodesetting/{clusterId}/nodes/{nodeName}/environments` | `retrieveNodeUsageEnvironments` |

> AWX chuyển thể: prefix đổi thành `/v1/api/gpu-virtual/**`, mọi lời gọi K8s trong BE (`getConfigmapData`, `replaceNamespacedConfigMap`, `readPodStatusList`, `updateNodeLabel`, `retrieveNode`) thay bằng lời gọi Cluster-manager tương ứng. Contract input/output giữ nguyên, business rule giữ nguyên.

---

## 5. Tham chiếu

- Requirement R26025: <https://wire.lgcns.com/confluence/spaces/BDP/pages/1564050820/R26025_GPU+%EA%B0%80%EC%83%81%ED%99%94+%EC%84%A4%EC%A0%95>
- Source code MLDL (nguồn chuẩn để port): `com.lgcns.mldl.interfaces.admin.gpuvirtual.profile.controller.GpuVirtualProfileController`, `GpuVirtualNodeSettingController` và 2 service impl tương ứng trong `com.lgcns.mldl.business.admin.gpuvirtual.**`.
- CM API design (mới cho AWX): <https://wire.lgcns.com/confluence/spaces/BDP/pages/1568154720/%EC%8B%A0%EA%B7%9C+GPU+%EA%B0%80%EC%83%81%ED%99%94+%EC%84%A4%EC%A0%95+%EA%B4%80%EB%A0%A8+CM+API>
- Reference implementation gốc: DAP MLDL Wiki — *"[New] Added GPU virtualization settings feature"* (Im Seung-ah, Manager/AI Platform Innovation Team, cập nhật 2026-03-16).
- Init data: `mldl v3.23_initall_data.sql`.
- Doc phân tích chi tiết đi kèm: `R26025_analysis_en.md`, `R26025_analysis_vi.md`, `R26025_jira_story.md`, `R26025_fp.md`.
