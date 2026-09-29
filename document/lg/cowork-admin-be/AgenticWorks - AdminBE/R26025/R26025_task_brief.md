# R26025 — GPU Virtualization Setting

Tài liệu này tổng hợp mọi thứ cần biết trước khi start task R26025. Đọc từ đầu đến cuối mất khoảng 10 phút, đủ cho cả dev, BA và tester nắm được: task này làm gì, làm như thế nào, ranh giới ở đâu, và cần confirm gì trước khi code.

| Thông tin | Giá trị |
|---|---|
| Task ID | R26025 |
| Customer | Mirae Asset Securities |
| Cluster type | ONP, version ≥ v3.23 |
| Scope code | admin-be + portal-fe |
| Dependency | Cluster Manager team (3 API mới) |
| Reference | R26025 spec + MLDL v3.23 design doc |

---

## 1. Tóm tắt trong 3 câu

Khách hàng Mirae Asset đang phải gõ `kubectl` trên terminal để bật MIG hoặc Time-Slicing cho GPU trên các node ONP — cách này dễ sai, không có audit, không có validation. Task R26025 build 3 màn hình mới trong Admin Portal để admin làm việc tương tự bằng thao tác click nút. Toàn bộ scope gói gọn trong 9 API mới ở admin-be và 3 màn UI ở portal-fe.

---

## 2. Bối cảnh

### 2.1 Vấn đề hiện tại

Trước khi có R26025, admin muốn cấu hình GPU virtualization phải làm 3 việc thủ công trên terminal:

1. Viết YAML config và chạy `kubectl edit configmap` — dễ sai syntax, không có preview, mất config nếu gõ nhầm.
2. Chạy `kubectl label node ... --overwrite` — không biết node đó đang chạy pod nào, có thể kill workload đang chạy.
3. Quan sát log Operator bằng `kubectl logs` — không có UI, không audit ai làm gì lúc nào.

### 2.2 Giải pháp

Chuyển 3 việc trên thành các button trong Admin Portal. Admin không cần biết kubectl, không cần viết YAML. Portal có preview trước khi apply, có validation, có audit ai làm gì lúc nào qua metadata trong DB.

> **Định vị task:** R26025 KHÔNG phát minh tính năng mới cho Kubernetes. NVIDIA GPU Operator đã có sẵn khả năng MIG/TS từ trước. Task này chỉ đóng vai trò làm lớp UI wrapper để admin dùng thay vì phải gõ kubectl.

---

## 3. Concept cơ bản (cho non-tech)

### 3.1 GPU virtualization là gì

Hình dung 1 server GPU giống một nhà hàng buffet. Mỗi GPU vật lý là một con gà quay. Bình thường 1 khách vào ăn cả con gà — hiệu quả nếu đói, phí phạm nếu chỉ muốn ăn 1 miếng. GPU virtualization là cách chia con gà thành nhiều phần để nhiều khách ăn cùng lúc. Có 2 cách chia hoàn toàn khác nhau.

### 3.2 MIG vs Time-Slicing

| Đặc điểm | MIG (Multi-Instance GPU) | TS (Time-Slicing) |
|---|---|---|
| Cách chia | Cắt vật lý thành các miếng riêng biệt | Chia thời gian, mọi người dùng chung |
| Isolation | Cứng — mỗi pod exclusive access | Mềm — share compute theo phiên |
| Memory | Tách riêng, không OOM lẫn nhau | Chung, có thể OOM lẫn nhau |
| Reconfig | Cần downtime 30–60 giây, kill workload | Không downtime, không ảnh hưởng workload |
| Phần cứng | Chỉ A100, A30, H100, H200 | Mọi GPU NVIDIA |
| Dùng cho | Production inference có SLA | Dev notebook, experiment |
| Admin tạo | Có màn Create | Không có màn Create, chỉ có built-in |

### 3.3 Ba vai trò trong hệ thống

| Vai trò | Công việc | Analogy |
|---|---|---|
| **Admin** (system admin) | Định nghĩa cách chia GPU, gán cấu hình cho node | Bếp trưởng viết công thức |
| **GPU Operator** (component có sẵn) | Tự động chia GPU vật lý, báo lại số slot cho scheduler | Đầu bếp thực hiện công thức |
| **User** (data scientist) | Tạo Analysis Environment, chọn loại GPU cần dùng | Khách vào order món |

Admin và User không nói chuyện trực tiếp với nhau. Cả hai đều thao tác qua GPU Operator. Admin định nghĩa "có thể có món gì", User order "muốn ăn món gì". Operator là cầu nối duy nhất.

---

## 4. Kiến trúc giải pháp

### 4.1 Ba tầng độc lập

```
┌─────────────────────────────────────────────────────────┐
│ Tầng 1: Portal (team bro build)                          │
│   Admin → portal-fe → admin-be → DB (tae_gpu_virt_*)     │
└─────────────────────────────────────────────────────────┘
                          ↓
┌─────────────────────────────────────────────────────────┐
│ Tầng 2: Cluster Manager (team hạ tầng maintain)         │
│   Bridge duy nhất giữa Portal và Kubernetes             │
└─────────────────────────────────────────────────────────┘
                          ↓
┌─────────────────────────────────────────────────────────┐
│ Tầng 3: Kubernetes Cluster                              │
│   K8s API + 2 ConfigMap + GPU Node (với DaemonSet)      │
│   ├── MIG Manager pod                                    │
│   └── Device Plugin pod                                  │
└─────────────────────────────────────────────────────────┘
```

### 4.2 Nguyên tắc "không nhảy tầng"

`admin-be` KHÔNG bao giờ gọi trực tiếp `k8s API`. Mọi thao tác đụng đến cluster đều đi qua Cluster Manager (CM). Đây là quyết định thiết kế cố ý, có 3 ý nghĩa:

- **Security:** team Portal không cần biết kubeconfig, credential, network policy của cluster khách.
- **Team boundary:** team hạ tầng LG CNS sở hữu quyền cluster, admin-be chỉ là client.
- **Abstraction:** nếu cluster đổi provider (EKS → GKE), chỉ CM phải sửa, admin-be không đổi.

> **Hệ quả cho dev team:** không có debug trực tiếp bằng kubectl. Mọi issue liên quan k8s (label không apply, ConfigMap không update) phải reproduce qua CM API và làm việc với CM team để trace log. Đây là rủi ro về debugability, cần lên plan test integration sớm.

### 4.3 Ai tạo tên ConfigMap

Admin-be **KHÔNG lưu, KHÔNG query, KHÔNG resolve** tên ConfigMap. Tên do team hạ tầng đặt trong Cluster Manager qua 2 property:

- `MIG_CONFIGMAP_NM` (ví dụ: `mig-manager-profile-cm`)
- `DEVICE_PLUGIN_CONFIGMAP_NM` (ví dụ: `device-plugin-profile-cm`)

Admin-be chỉ pass `profileType=MIG` hoặc `profileType=TS` cho CM. CM tự resolve tên qua property của chính nó rồi gọi k8s. Response CM trả về `configmapNm` để admin-be forward lên UI hiển thị, không dùng để BE tự query lại.

---

## 5. Flow đầy đủ 6 giai đoạn

Toàn bộ hành trình từ khi cluster mới cho đến khi pod chạy trên GPU đã chia có 6 giai đoạn. **R26025 chỉ code cho 3 giai đoạn ở giữa** (admin làm), các giai đoạn khác đã có sẵn hoặc ngoài scope.

### Giai đoạn 0 — Setup (team hạ tầng, ngoài scope)

Trigger: manual, làm 1 lần khi provision cluster.

Team hạ tầng cài NVIDIA GPU Operator qua Helm chart. Operator tự tạo 2 ConfigMap rỗng và 2 DaemonSet (MIG Manager + Device Plugin). Sau đó set 2 cluster property (`MIG_CONFIGMAP_NM`, `DEVICE_PLUGIN_CONFIGMAP_NM`) trong Cluster Manager để CM biết ConfigMap nào cần thao tác.

Nếu property chưa set, R26025 vẫn hoạt động nhưng ConfigMap Update sẽ fail — CM trả empty, admin-be forward về UI hiển thị empty state (chứ không throw error).

### Giai đoạn 1 — Admin tạo Profile ⭐ R26025

Trigger: admin bấm Create trong màn *GPU Virtualization Profile Management*.

Admin điền form (Profile Name, Type MIG/TS, GPU Product, cách chia slice), bấm Save. Portal-fe gọi `POST /profile/create` của admin-be, INSERT xuống 3 bảng `tae_gpu_virt_profile_*`. Chưa đụng gì k8s.

Lưu ý: TS không có màn Create, chỉ có View. TS profile toàn bộ đến từ built-in template (14 profile).

### Giai đoạn 2 — Admin publish ConfigMap ⭐ R26025

Trigger: admin bấm nút *ConfigMap Update* ở đầu màn Profile Management.

Admin-be gom mọi profile trong DB, build ra file YAML, gọi CM API replace toàn bộ ConfigMap. Đây là moment DB đồng bộ xuống k8s. Đây cũng là **replace, không phải patch** — DB là source of truth, mọi thay đổi qua kubectl tay sẽ bị ghi đè.

### Giai đoạn 3 — Admin apply Profile cho Node ⭐ R26025

Trigger: admin bấm *Setting* ở màn GPU Virtualization Setting của node.

Admin vào *Node Management → GPU Virtualization Setting*, chọn profile từ popup, bấm Setting. Admin-be gọi CM API `node/update` để gắn label lên node.

Sau bước này là "moment phép màu" — MIG Manager watch phát hiện label mới, đọc ConfigMap, gọi driver chia GPU. Downtime 30–60s cho MIG, không downtime cho TS.

### Giai đoạn 4 — GPU Operator tự thực thi (ngoài scope)

Trigger: tự động, react với event k8s.

MIG Manager chia GPU vật lý xong, Device Plugin scan lại topology, advertise resource key mới lên kubelet. Kubelet report lên k8s API, scheduler mới nhìn thấy resource này trong `allocatable`.

R26025 không code gì cho phần này — chỉ tận dụng behavior có sẵn của NVIDIA GPU Operator.

### Giai đoạn 5 — User tạo Analysis Environment (ngoài scope)

Trigger: user tạo environment qua Portal MLDL (module khác, không phải Admin Portal).

Portal MLDL sinh Pod YAML với resource limits tương ứng (ví dụ `nvidia.com/mig-1g.5gb: 1`), submit lên k8s. Scheduler filter node, bind pod. Kubelet gọi Device Plugin cấp slice cụ thể, mount vào container. Pod chạy training/inference.

---

## 6. Verify sau mỗi bước Admin (cho tester)

Mỗi thao tác Admin tạo ra thay đổi ở 3 tầng: UI, Database, và Kubernetes. Tester cần assert cả 3 để kết luận feature chạy đúng end-to-end.

### 6.1 Sau khi bấm Create Profile

| Tầng | Thay đổi |
|---|---|
| UI | Row mới xuất hiện trong bảng Profile Management với tên, type, GPU product vừa điền. Cột Apply Status = `N`, Apply Date hiển thị `-`. |
| Database | INSERT 1 row vào `tae_gpu_virt_profile_mgmt` và các row chi tiết vào `tae_gpu_virt_profile_mig_detail`. |
| Kubernetes | Không có thay đổi. ConfigMap giữ nguyên. GPU vật lý không đụng. |

### 6.2 Sau khi bấm ConfigMap Update

| Tầng | Thay đổi |
|---|---|
| UI | Popup close, cột Apply Status chuyển từ `N` thành `Y`. Apply Date hiển thị thời gian vừa bấm. |
| Database | UPDATE `CONFIGMAP_APPLY_YN = 'Y'` và `CONFIGMAP_APPLY_TIME` trong `tae_gpu_virt_profile_mgmt`. |
| Kubernetes | 2 ConfigMap trong namespace `gpu-operator` được replace toàn bộ nội dung. Các key mới xuất hiện. GPU vật lý vẫn chưa đổi. |

### 6.3 Sau khi bấm Setting (Apply Node)

| Tầng | Thay đổi |
|---|---|
| UI | Màn GPU Virtualization Setting hiển thị Profile mới trong "Current Profile". Sau 30–60s (MIG) hoặc ngay lập tức (TS), cột Allocatable đổi resource key. |
| Database | Không có thay đổi. Bước này chỉ CM gọi Kubernetes để set label. |
| Kubernetes | Node có label mới (`nvidia.com/mig.config` hoặc `nvidia.com/device-plugin.config`). Với MIG: GPU vật lý bị chia. Với TS: Device Plugin nhân bản resource. `Node.status.allocatable` có resource key mới. |

> **Ghi chú cho tester:** tầng UI và Database tester có thể verify độc lập. Tầng Kubernetes cần dev hoặc DevOps hỗ trợ chạy `kubectl` hoặc cấp quyền dashboard. Với môi trường dev, có thể yêu cầu team cung cấp read-only kubeconfig để tự check.

---

## 7. Scope task (cho dev)

### 7.1 9 API mới ở admin-be

| Nhóm | API | Loại | Ghi chú |
|---|---|---|---|
| Profile | `profile/list` | DB only | Filter theo profileType, GPU Product, Apply Status, Built-in |
| Profile | `profile/get` | DB + CM | Cần check inUseStatus qua CM `/node/list` |
| Profile | `profile/duplicate` | DB only | Check trùng tên |
| Profile | `profile/create` | DB only | Chỉ MIG có Create, TS không |
| Profile | `profile/update` | DB + CM | Chặn nếu profile đang được node dùng |
| Profile | `profile/delete` | DB + CM | Chặn nếu profile đang được node dùng |
| Profile | `profile/init` | DB only | Load built-in template, chỉ sAdmin dùng được |
| ConfigMap | `configmap/list` | CM API mới | Gọi CM 2 lần: `profileType=MIG` và `profileType=TS` |
| ConfigMap | `configmap/get` | CM API mới | Fetch YAML real-time từ k8s |
| ConfigMap | `configmap/update` | CM API mới | Replace toàn bộ, không patch |
| Node | `node/get` | DB + CM | Gộp data từ 3 nguồn: CM `node/list` + CM `pod-status` + monitoring API |
| Node | `node/apply` | CM API cũ | Set label qua CM `node/update` |
| Node | `node/environments` | DB only | List environment problematic khi đổi profile |

### 7.2 5 CM API dependencies

| CM API | Trạng thái | Team maintain |
|---|---|---|
| `POST /k8s/node/list` | Có sẵn | Dùng lại |
| `POST /k8s/node/update` | Có sẵn | Dùng lại |
| `GET /k8s/gpu-virtual/configmap` | Đang dev | CM team |
| `POST /k8s/gpu-virtual/configmap/update` | Đang dev | CM team |
| `GET /k8s/gpu-virtual/pod-status/list` | Đang dev | CM team |

Contract chi tiết của 3 CM API mới nằm ở trang wiki `1568154720`, phải confirm trước khi lock spec admin-be.

### 7.3 Data model (3 bảng)

| Bảng | Vai trò | Field quan trọng |
|---|---|---|
| `tae_gpu_virt_profile_mgmt` | Header profile | cluster_id, profile_type (MIG/TS), profile_name, gpu_product_cd, builtin_yn, configmap_apply_yn |
| `tae_gpu_virt_profile_mig_detail` | Chi tiết MIG | profile_id, mig_devices_type_cd (ALL/EACH), device_no, mig_profile_cd, virt_count |
| `tae_gpu_virt_profile_ts_detail` | Chi tiết TS | profile_id, rename_by_default_yn, resource_name, replica_count |

Migration data lấy từ `v3.23_initall_data.sql` của MLDL. Built-in MIG reference data (HYB000) **chưa hoàn thiện** theo update 2026-02-06, cần verify với BA.

---

## 8. Business rules

### 8.1 Backend

**Data & Logic**

1. Không hỗ trợ MIG + TS đồng thời trên cùng node.
2. TS resource key: `renameByDefault=false` → `nvidia.com/gpu`; `true` → `nvidia.com/gpu.shared`.
3. TS chỉ có 14 profile built-in (replicas 2–8 × rename true/false) + 1 default. Không cho admin tạo mới.
4. MIG built-in per GPU product. Setting Unit `ALL` chỉ có ở built-in; `EACH` (Individual) cho admin tạo.
5. MIG Strategy trong màn TS luôn hardcode = "None", không mở user config.
6. `lastUpdTime` tính từ `MAX(CONFIGMAP_APPLY_TIME)` trong DB, không đọc `creationTimestamp` k8s (bị stale).
7. Admin-be không lưu, không query cluster property tên ConfigMap. Chỉ pass `profileType=MIG/TS` cho CM.
8. Không validate GPU product khi apply profile lên node (chỉ dùng filter search).
9. Không tự sinh ConfigMap mỗi lần CRUD profile — tách riêng thành action `ConfigMap Update`.
10. BE return raw label values cho FE, không tự infer trạng thái node hay xử lý case conflict.
11. Chuyển MIG ↔ TS: BE chỉ update label tương ứng, không tự clear label kia.
12. `profileType` truyền cho CM chỉ có 2 giá trị: `MIG` hoặc `TS` (uppercase).
13. Chặn đổi profile khi node đang có environment active.
14. API `profile/update` và `profile/delete` phải check `inUseStatus` qua CM trước.
15. Message và common code hỗ trợ đa ngôn ngữ (Korean + English).

### 8.2 Frontend

**Màn Profile Management list**

1. Nút *ConfigMap Update* highlight màu khác khi có `updateRequired=true`.
2. Nút *초기데이터 생성* (Initial Data Creation) chỉ hiện với account `sAdmin`.
3. Cột *Apply Date* hiển thị `-` khi Apply Status = `N`.
4. Sau khi bấm ConfigMap Update xong, auto search lại để refresh Apply Status.
5. Bỏ cột *Last Modified Date* khỏi UI popup ConfigMap Update (rule mới 2026-02-06).
6. Popup *View YAML* fetch real-time từ k8s mỗi lần mở.

**Màn Create/Edit Profile**

7. 4 field disable khi edit: `Type`, `GPU Memory`, `Built-in`, `Setting Unit`.
8. Setting Unit = `ALL` chỉ view detail, không cho create mới.
9. Validate mọi GPU card phải có config khi Save (kể cả `mig-enabled: false`).

**Màn Apply cho Node**

10. Popup chọn profile cho node lọc `configmapApplyYn=Y`.
11. Popup có dropdown filter GPU Product cho user tự chọn, không auto-filter theo node.
12. Chặn Apply (disable button hoặc trả 400) khi node có environment active — không phải cảnh báo.

**Màn GPU Virtualization Setting (node view)**

13. Hiển thị: state label, cm/ts label, allocatable, MIG Manager pod và Device Plugin pod status.
14. Chỉ hiển thị environment problematic (không có node khác có GPU type tương ứng).
15. Xử lý case pod status "Not Found" (Operator pod chưa chạy hoặc lỗi).

**Menu display**

16. Menu *GPU Virtualization Profile Management* chỉ hiện với cluster ONP version ≥ v3.23.
17. Menu *GPU Virtualization Setting* ở Node chỉ hiện khi node có `GPU=Yes`.
18. Test đầy đủ với cả Korean và English.

---

## 9. Rủi ro và câu hỏi mở

### 9.1 Rủi ro cần escalate

**Dependency vào CM team (mức độ: cao)**

3 CM API mới đang được CM team dev song song. Contract chi tiết nằm ở trang wiki riêng, chưa integrate. Nếu contract chưa clear, admin-be không thể code tiếp phần ConfigMap và Node Setting.

Đề xuất: gửi 3 câu hỏi cho CM team ngay đầu sprint.

1. CM có validate `profileType` chỉ chấp nhận MIG/TS không? Trả lỗi gì nếu sai?
2. Case cluster property chưa set: CM trả empty list hay 4xx?
3. Có endpoint để check property đã set chưa (để FE disable button)?

**Test environment (mức độ: trung bình)**

Doc note rõ: SONP cluster (HYB016) không test được MIG splitting qua node label — chỉ chạy đúng khi assign qua Node Pool. Cần môi trường ONP thật để QA. Update 2026-02-06 đánh dấu "Completed" nhưng cần double-check với QA team.

**Built-in reference data (mức độ: trung bình)**

Built-in TS: 14 profile đã có, insert query OK. Built-in MIG (HYB000): **chưa hoàn thiện**. Nếu release mà thiếu, admin không có template MIG để chọn — toàn bộ flow MIG không dùng được. Phải verify với BA trước code freeze.

### 9.2 Câu hỏi mở

| # | Câu hỏi | Hỏi ai |
|---|---|---|
| 1 | Đổi tên term "assigned environment" thành gì? Doc chỉ nói "Changing the term" | BA |
| 2 | UI validation cải thiện cụ thể ở chỗ nào? Doc chỉ nói chung "Improvements needed" | BA + QA |
| 3 | Check "GPU resource type" của environment tạo trước khi đổi partition — flow cụ thể? | BA |
| 4 | `MIG_STRATEGY = single` hay `mixed`? Ảnh hưởng cách advertise resource key. | Team hạ tầng |

---

## 10. Definition of Done

### 10.1 Scenario 1: MIG flow end-to-end

- [ ] Admin tạo profile MIG mới (ví dụ `a100-40-all-1g5gb`), lưu DB thành công
- [ ] Popup Profile Detail hiển thị đầy đủ, edit disable đúng 4 field
- [ ] Bấm ConfigMap Update, popup hiển thị 2 ConfigMap với updateRequired highlight
- [ ] Sau Update, ConfigMap trên k8s chứa key mới; UI auto refresh Apply Status
- [ ] Vào Node Management, chọn node GPU, mở GPU Virtualization Setting
- [ ] Chọn profile trong popup Profile Setting (filter `configmapApplyYn=Y`)
- [ ] Bấm Setting, node có label đúng; sau 30–60s allocatable đổi
- [ ] Verify: `nvidia-smi` trong pod chạy trên node đó thấy đúng slice

### 10.2 Scenario 2: TS flow end-to-end

- [ ] Vào Profile Management, filter Type=TS, thấy 14 built-in profile
- [ ] Confirm không có nút Create cho TS profile
- [ ] Bấm ConfigMap Update cho TS ConfigMap, verify YAML update đúng key/value format
- [ ] Apply 1 profile TS cho node, verify Device Plugin restart, không downtime
- [ ] Verify allocatable `nvidia.com/gpu` hoặc `nvidia.com/gpu.shared` đổi
- [ ] Chạy 2 pod cùng lúc trên node, verify share GPU thành công qua `nvidia-smi`

### 10.3 Scenario 3: Chặn thao tác nguy hiểm

- [ ] Node đang có environment active → apply profile mới bị chặn
- [ ] Profile đang dùng bởi node → update/delete profile bị chặn
- [ ] Cluster property chưa set → `configmap/list` trả empty gracefully, không throw 500
- [ ] Account không phải sAdmin → không thấy nút *초기데이터 생성*

### 10.4 Scenario 4: Non-functional

- [ ] Menu *GPU Virtualization Profile Management* chỉ hiện với cluster ONP v3.23+
- [ ] Menu *GPU Virtualization Setting* ở Node chỉ hiện khi `GPU=Yes`
- [ ] UI test với Korean và English đều đầy đủ
- [ ] Migration script chạy thành công trên môi trường test
- [ ] Integration test với CM API mới pass

---

## Phụ lục

### A. Thuật ngữ

| Thuật ngữ | Nghĩa |
|---|---|
| MIG | Multi-Instance GPU — chia vật lý GPU thành nhiều instance độc lập |
| TS | Time-Slicing — nhiều pod share cùng GPU theo thời gian |
| ConfigMap | Object của Kubernetes chứa cấu hình dạng key-value |
| Node label | Cặp key-value gắn vào node, GPU Operator dùng để biết node nào chạy profile gì |
| Resource key | Chuỗi định danh loại tài nguyên (ví dụ `nvidia.com/mig-1g.5gb`) mà scheduler dùng để bind pod |
| Allocatable | Tổng số tài nguyên khả dụng của một loại resource key trên node |
| Analysis Environment | Một môi trường training/inference do user tạo qua Portal MLDL |

### B. Reference

- R26025 spec: `R26025_GPU_가상화_설정.md`
- MLDL v3.23 design doc: `GPU_Virtualization_Settings_Added.html`
- CM API contract (pending): wiki page `1568154720`

### C. Sequence gọi API cho từng scenario

**Tạo profile mới (MIG)**

```
Admin → portal-fe → admin-be POST /profile/duplicate
                  → admin-be POST /profile/create → DB
                                                 ↓
                                            (return profileId)
```

**Update ConfigMap**

```
Admin → portal-fe → admin-be POST /configmap/list
                        → CM GET /gpu-virtual/configmap (MIG)
                        → CM GET /gpu-virtual/configmap (TS)
Admin bấm Update →  admin-be POST /configmap/update
                        → SELECT tất cả profile từ DB
                        → Build YAML
                        → CM POST /gpu-virtual/configmap/update
                        → UPDATE CONFIGMAP_APPLY_YN, CONFIGMAP_APPLY_TIME
```

**Apply profile lên Node**

```
Admin vào Node Setting → admin-be POST /node/get
                            → CM GET /node/list?nodeName=X
                            → CM GET /gpu-virtual/pod-status/list
                            → Monitoring API retrieveNodeGpuResourceUsage
Admin chọn profile   →  admin-be POST /profile/list (filter configmapApplyYn=Y)
Admin bấm Setting    →  admin-be POST /node/apply
                            → CM POST /node/update (set label)
                            ↓
                    (GPU Operator tự trigger reconcile, ngoài scope)
```

---

*Tài liệu version 1.0 · Author: ManhNK · Cần feedback hay đính chính, comment trực tiếp vào file này.*