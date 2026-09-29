# R26025 — Infra Flow (K8s / NVIDIA GPU Operator)

> Tài liệu bổ trợ cho `R26025_analysis_*.md` và `R26025_problem_statement.md` — tập trung riêng vào **luồng hạ tầng K8s thật sự xảy ra** khi admin bấm nút trên portal, không đi sâu API/DB (đã có ở 2 tài liệu kia).

---

## 1. Các thành phần hạ tầng liên quan — đã có sẵn hay cần dev thêm mới?

| Thành phần | Loại | Vai trò | **Trạng thái** |
|---|---|---|---|
| `mig-manager-profile-cm` | ConfigMap (namespace `gpu-operator`) | Catalog các MIG profile (nội dung chia GPU vật lý) | 🟢 **Có sẵn** — tạo lúc cài NVIDIA GPU Operator (nằm ngoài phạm vi ticket, portal chỉ *ghi vào* nó) |
| `device-plugin-profile-cm` | ConfigMap (namespace `gpu-operator`) | Catalog các Time-Slicing profile | 🟢 **Có sẵn** — tương tự trên |
| `nvidia-mig-manager` | DaemonSet | Đọc label MIG → tra ConfigMap → chia lại GPU vật lý (có thể drain + reboot) | 🟢 **Có sẵn** — do NVIDIA GPU Operator cài, dev R26025 không đụng tới code này |
| `nvidia-device-plugin-daemonset` | DaemonSet | Đọc label TS/MIG → advertise resource GPU cho kubelet | 🟢 **Có sẵn** — NVIDIA GPU Operator |
| Node label `nvidia.com/mig.config` / `nvidia.com/device-plugin.config` | Label | Cơ chế "label để trigger reconfigure" | 🟢 **Có sẵn** — là **contract** do NVIDIA định nghĩa, dev chỉ cần **gọi đúng key/value**, không tự tạo cơ chế này |
| Node label `nvidia.com/mig.config.state` | Label (mig-manager tự set) | Kết quả reconfigure (`success`/`pending`/`failed`) | 🟢 **Có sẵn** — NVIDIA tự set, portal chỉ đọc |
| `kubelet` | Node agent | Nhận resource advertise, expose `Allocatable` | 🟢 **Có sẵn** — K8s core |
| **DB: `tae_gpu_virt_profile_mgmt` + 2 bảng detail** | Bảng DB portal | Lưu danh mục profile (master + MIG detail + TS detail) | 🔴 **Cần dev thêm mới** — port từ MLDL, tạo DDL + init data cho AWX |
| **Common code**: `PROFILE_TYPE_CD`, `GPU_PRODUCT_CD`, `MIG_DEVICES_TYPE_CD`, `MIG_PROFILE_CD`... | Master data | Danh mục dropdown, validate | 🔴 **Cần dev thêm mới** — insert vào `tbl_cmn_code`, đa ngôn ngữ KO/EN |
| **Module `business/cluster/gpu-virtual`** (12+ API `POST /v1/api/gpu-virtual/**`) | Backend admin-be | CRUD profile, ConfigMap list/update, node apply/get, env lookup | 🔴 **Cần dev thêm mới hoàn toàn** — port logic Java từ MLDL sang AWX, đổi transport sang gọi CM |
| **2 màn UI**: Profile Management (Cluster) + GPU Virtualization Setting (Node) | Frontend | Toàn bộ popup/table/form mô tả ở `analysis_vi.md` mục 3.3 | 🔴 **Cần dev thêm mới hoàn toàn** — chưa tồn tại trên AWX |
| **Cluster-manager (CM) API mới**: `gpu-virtual/configmap` (GET), `gpu-virtual/configmap/update` (POST), `gpu-virtual/pod-status/list` (GET) | Backend CM (service riêng, không phải admin-be) | Cầu nối giữa admin-be và K8s thật — admin-be gọi CM thay vì gọi K8s trực tiếp | 🟡 **Cần team CM thêm mới** — đây là **phụ thuộc ngoài phạm vi code admin-be**, dev R26025 (portal) không tự làm được phần này, phải phối hợp với team Cluster-manager |
| CM `node/list`, `node/update` | Backend CM | Đọc/ghi label node | 🟢 **Có sẵn** — AWX đã dùng cho các tính năng Node Management khác, R26025 chỉ tái sử dụng |
| Cluster property `MIG_CONFIGMAP_NM` / `DEVICE_PLUGIN_CONFIGMAP_NM` | Cấu hình | Tên ConfigMap (dùng trong MLDL) | ⚪ **Không làm ở AWX** — quyết định kiến trúc bỏ hẳn, CM tự resolve tên ConfigMap thay vì portal lưu |
| Provisioning ConfigMap mặc định `default` lúc cài GPU Operator | Hạ tầng cluster | Đảm bảo luôn có fallback an toàn cho Reset | 🟡 **Có sẵn về mặt lý thuyết, nhưng cần xác nhận** — phụ thuộc quy trình cài đặt cluster của team infra, chưa có gì đảm bảo mọi cluster AWX đều có sẵn (xem mục "Further Considerations" trong `analysis_vi.md`) |

**Chú giải màu:**
- 🟢 Có sẵn, dev R26025 chỉ **gọi tới** / **đọc**, không phải viết mới.
- 🔴 Chưa tồn tại, nằm **trong phạm vi code phải viết** của ticket này (DB/Backend/UI trong `admin-be` + FE).
- 🟡 Phụ thuộc bên ngoài (team khác / hạ tầng khác) — cần phối hợp, không tự chủ động làm được, là rủi ro tiến độ nếu bên kia chưa sẵn sàng.
- ⚪ Cố tình không làm (quyết định kiến trúc loại bỏ).

---

## 2. Sơ đồ luồng dữ liệu (data flow) — 3 tầng

```
┌────────────┐   generate YAML    ┌───────────────┐   reconfigure    ┌──────────────┐
│  DB Portal │ ─────────────────► │   ConfigMap    │ ─────────────────►│  GPU vật lý  │
│ (profile)  │  "ConfigMap Update"│ (catalog định  │  daemon đọc        │  trên node   │
└────────────┘        (thủ công)  │  nghĩa cách chia)│  label + CM       └──────────────┘
                                   └───────────────┘         ▲
                                                              │ trỏ tới
                                                     ┌────────┴────────┐
                                                     │   Node Label    │
                                                     │ (chọn profile   │
                                                     │  nào cho node)  │
                                                     └─────────────────┘
                                                              ▲
                                                              │ set qua
                                                     ┌────────┴────────┐
                                                     │  Portal "Apply" │
                                                     └─────────────────┘
```

**Nguyên tắc quan trọng nhất**: 3 tầng (DB → ConfigMap → Node Label) hoàn toàn **tách rời**, mỗi tầng chỉ cập nhật khi có hành động thủ công riêng — không có tầng nào tự động đồng bộ sang tầng kia.

---

## 3. Flow hạ tầng khi Apply MIG profile lên 1 node

> Chú thích mỗi bước: 🔴 = code dev R26025 viết/gọi (admin-be + CM API mới) · 🟢 = hạ tầng có sẵn tự chạy, dev không đụng tới.

### Bước 0 — Điều kiện tiên quyết 🔴
ConfigMap `mig-manager-profile-cm` đã chứa sẵn profile muốn áp (đã bấm "ConfigMap Update" từ trước — hành động này gọi API `configmap/update` mà dev R26025 phải viết, cả ở admin-be lẫn phối hợp CM team làm endpoint `gpu-virtual/configmap/update`).

### Bước 1 — Portal set label (Cluster-manager → K8s API) 🔴
Đây là code dev viết (`applyGpuProfileToNode()` port sang AWX, gọi CM thay vì K8s trực tiếp). Tương đương về mặt hiệu ứng với:
```bash
# Bước enforce MIG XOR TS: set TS label sang sentinel "mig-mixed" TRƯỚC
kubectl label node <node> nvidia.com/device-plugin.config=mig-mixed --overwrite

# Rồi mới set MIG label = tên profile MIG được chọn
kubectl label node <node> nvidia.com/mig.config=<profileName> --overwrite
```
→ Hành động K8s API-level, xảy ra gần như tức thì (vài trăm ms). **Endpoint CM để set label này (`node/update`) đã có sẵn 🟢** — AWX dùng lại pattern cũ, không phải build mới.

### Bước 2 — `nvidia-mig-manager` DaemonSet phản ứng 🟢 (hoàn toàn có sẵn, ngoài code dev)
- Pod `nvidia-mig-manager` chạy trên **chính node đó** phát hiện label `nvidia.com/mig.config` đổi (qua watch API).
- Tra cứu ConfigMap `mig-manager-profile-cm`, đọc đúng key = tên profile → lấy cấu hình `mig-devices` (VD `1g.5gb: 7`).
- Thực thi chia MIG thật qua NVIDIA driver (`nvidia-smi mig -cgi ...`).
- **Một số thay đổi cấu hình MIG (không tương thích với cấu hình hiện tại) yêu cầu drain pod + reboot node** — đây là bước tốn thời gian nhất (vài chục giây đến vài phút), không phải mọi lần Apply đều cần reboot.
- Trong lúc xử lý, mig-manager tự set thêm label `nvidia.com/mig.config.state` = `pending` → `rebooting` (nếu cần) → `success`/`failed`.
- **Dev R26025 không viết dòng code nào cho bước này** — đây là lý do ticket phải thêm bước 4 (đọc lại trạng thái) thay vì coi Apply xong ngay khi API trả 200.

### Bước 3 — `nvidia-device-plugin-daemonset` phản ứng 🟢 (có sẵn)
- Sau khi MIG chia xong, device-plugin (cũng chạy trên node đó) phát hiện GPU đã có device MIG mới → publish resource mới lên K8s API server:
  ```
  node.status.allocatable:
    nvidia.com/mig-1g.5gb: 7
  ```
- Trước đó (nếu node từng full GPU) thì `nvidia.com/gpu` biến mất khỏi allocatable, thay bằng các `nvidia.com/mig-*`.

### Bước 4 — Portal đọc lại trạng thái 🔴 (phần này là điểm AWX bổ sung so với MLDL gốc)
- User bấm "Status Update" hoặc mở lại popup Node → gọi `node/get`.
- Backend đọc lại **label thật** (không cache) → suy luận `gpuVirtualTypeCd = MIG` theo rule 4-case.
- Backend gọi thêm K8s pod-status API lọc theo `app=nvidia-mig-manager` / `app=nvidia-device-plugin-daemonset` trong namespace `gpu-operator` → hiện `migManagerPhase`/`devicePluginPhase` (Running/Pending/...) trên UI dạng đèn giao thông.
- **Endpoint CM `gpu-virtual/pod-status/list` phục vụ bước này hoàn toàn mới 🔴** — MLDL gốc chưa từng có, AWX phải phối hợp team CM build từ đầu (khác biệt kiến trúc mục 4 `analysis_vi.md`).

### Bước 5 — Pod thật sự dùng GPU 🟢 (K8s scheduler có sẵn, không phải code ticket này)
Từ lúc này, pod khai `resources.limits: {"nvidia.com/mig-1g.5gb": 1}` sẽ được scheduler xếp vào node — hành vi scheduling gốc của K8s, ticket R26025 không chạm vào.

---

## 4. Flow hạ tầng khi Apply Time-Slicing

Đơn giản hơn MIG — **không cần reboot, không chia vật lý**, chỉ đổi cách device-plugin advertise resource. Bước set label (🔴 code dev viết) → phần DaemonSet phản ứng (🟢 có sẵn):

```bash
kubectl label node <node> nvidia.com/device-plugin.config=<tsProfileName> --overwrite
# (MIG label giữ nguyên "default", không đụng tới)
```
- `nvidia-device-plugin-daemonset` đọc lại ConfigMap `device-plugin-profile-cm`, thấy `sharing.timeSlicing.replicas = N`.
- Advertise resource theo `renameByDefault`:
  - `true` → `nvidia.com/gpu.shared: N` (N pod chia sẻ 1 GPU theo thời gian)
  - `false` → `nvidia.com/gpu: N` (ghi đè số lượng logic của resource gốc)
- Không có bước reboot vì không đụng tới driver MIG — chỉ là thay đổi cách kubelet đếm resource.

---

## 5. Flow hạ tầng khi Reset

```bash
kubectl label node <node> nvidia.com/mig.config=default --overwrite
kubectl label node <node> nvidia.com/device-plugin.config=default --overwrite
```
- `default` là **key có sẵn trong ConfigMap template** khi cài GPU Operator (không phải profile trong DB portal) — đảm bảo luôn tồn tại kể cả khi DB profile bị xoá/lỗi.
- MIG Manager thấy `mig.config=default` → thường nghĩa là tắt hẳn MIG, trả GPU về trạng thái nguyên card (`mig-enabled: false`).
- Device Plugin thấy `device-plugin.config=default` → advertise lại `nvidia.com/gpu: 1` (nguyên card, không share).

---

## 6. Timing thực tế cần biết khi test/vận hành

| Hành động | Có cần reboot node? | Thời gian điển hình |
|---|---|---|
| Apply MIG (card đang ở trạng thái tương thích) | Không | Vài giây – vài chục giây |
| Apply MIG (đổi profile khác hẳn cấu hình MIG hiện tại) | **Có** (drain + reboot) | Vài phút, tuỳ thời gian boot node |
| Apply TS | Không | Gần như tức thì (chỉ đổi cách đếm resource) |
| Reset về default | Tuỳ theo cấu hình đang có (nếu đang MIG → tương đương "tắt MIG", có thể cần reboot) | Vài giây – vài phút |

→ Đây là lý do UI **bắt buộc phải có `migManagerPhase`** — vì khoảng thời gian giữa "label đã set" và "GPU thực sự sẵn sàng" có thể kéo dài, không thể coi Apply xong ngay khi API trả 200.

---

## 7. Checklist debug khi Apply không có hiệu lực (dành cho khi lên môi trường thật)

1. `kubectl get node <node> --show-labels | grep nvidia.com` — xác nhận label đã đổi đúng giá trị mong muốn.
2. `kubectl get pods -n gpu-operator -l app=nvidia-mig-manager --field-selector spec.nodeName=<node>` — pod có Running không.
3. `kubectl logs -n gpu-operator <mig-manager-pod>` — tìm lỗi parse ConfigMap (sai tên slice, sai indent YAML).
4. `kubectl describe node <node> | grep -A5 Allocatable` — xác nhận resource mới đã xuất hiện (`nvidia.com/mig-*` hoặc `nvidia.com/gpu.shared`).
5. `kubectl get node <node> -o jsonpath='{.metadata.labels.nvidia\.com/mig\.config\.state}'` — xem kết quả reconfigure (`success`/`pending`/`failed`).
6. Nếu node có workload cũ chưa tolerate reschedule → kiểm tra pod có bị stuck `Terminating` do drain không xong.
7. **Ghi nhận từ QA MLDL** (mục 6, `analysis_vi.md`): trên ít nhất 1 cluster test, chỉ set label trực tiếp không đủ — phải gán thêm node vào **Node Pool** thì MIG mới thực sự có hiệu lực. Cần verify lại hành vi này trên cluster AWX/CM trước release (Open Question #5).

---

## 8. Tham chiếu
- `R26025_analysis_vi.md` — mục 3 (DB/API/UI impact)
- `R26025_problem_statement.md` — mục 2.2 (cách làm thủ công hiện tại, ví dụ lệnh cụ thể)
- Source MLDL: `GpuVirtualNodeSettingServiceImpl.applyGpuProfileToNode()`, `GpuVirtualProfileServiceImpl.updateGpuConfigmap()`
