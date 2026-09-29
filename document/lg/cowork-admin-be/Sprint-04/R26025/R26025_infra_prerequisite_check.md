# R26025 — Infra Prerequisite Checklist

## Bước 1 — Node có GPU
```bash
kubectl get nodes -o json | jq '.items[] | {name: .metadata.name, gpuLabels: .metadata.labels | with_entries(select(.key | startswith("nvidia.com")))}'
```
Expected: ít nhất 1 node có `nvidia.com/gpu.present: "true"`.

## Bước 2 — GPU Operator đã cài
```bash
kubectl get deployment,daemonset -n gpu-operator
```
Expected: `gpu-operator` (Deployment) `READY = 1/1`; các DaemonSet (`gpu-feature-discovery`, `nvidia-device-plugin-daemonset`, `nvidia-dcgm-exporter`...) có `DESIRED = READY > 0`.

## Bước 3 — GPU có hỗ trợ MIG không
```bash
kubectl get nodes -L nvidia.com/mig.capable | grep -v "<none>"
```
Expected: ít nhất 1 node có cột `nvidia.com/mig.capable = true`. (GPU dòng L4/T4 sẽ luôn ra `false` — giới hạn phần cứng, không sửa được.)

## Bước 4 — `nvidia-mig-manager` DaemonSet
```bash
kubectl get daemonset -n gpu-operator nvidia-mig-manager
```
Expected: `DESIRED = READY > 0`.
- `DESIRED = 0` → cluster không có node MIG-capable (khớp Bước 3 fail, không phải lỗi).
- `DESIRED > 0` nhưng `READY < DESIRED` → có node hỗ trợ nhưng daemon lỗi/chưa rollout, cần debug riêng.

> Lưu ý: đây là DaemonSet, chạy liên tục 24/7 ngay khi deploy — không phụ thuộc việc có ai đang apply MIG tại thời điểm check hay không. Check này xác nhận **capability** (cluster có hỗ trợ), không phải **usage** (đang có ai dùng).

## Bước 5 — ConfigMap MIG + Time-Slicing
```bash
kubectl get configmap -n gpu-operator | grep -E "mig-manager-profile-cm|device-plugin-profile-cm"
```
Expected: tồn tại cả 2 ConfigMap.

> Tên 2 ConfigMap này (`mig-manager-profile-cm`, `device-plugin-profile-cm`) **không phải do admin/dev đặt** — đây là tên mặc định do Helm chart của NVIDIA GPU Operator sinh ra lúc cài đặt (theo `clusterPolicy.migManager.config.name` / `clusterPolicy.devicePlugin.config.name`), có thể verify qua `helm get values gpu-operator -n gpu-operator --all | grep -A2 "migManager\|devicePlugin"`. Dev chỉ cần biết đúng tên này để đọc/ghi nội dung, không tự tạo mới.

## Bước 6 — Quyền thao tác của dev/service account
```bash
kubectl auth can-i update nodes
kubectl auth can-i patch configmaps -n gpu-operator
kubectl auth can-i get pods -n gpu-operator
```
Expected: cả 3 lệnh trả `yes`.

> Không dùng verb `label` — đây không phải verb hợp lệ trong RBAC (chỉ có `get/list/watch/create/update/patch/delete...`), `kubectl` sẽ cảnh báo và kết quả không đáng tin. Gán label thuộc verb `update`/`patch` trên resource `nodes`.

---

## Kết luận (theo kết quả check thật trên cluster hiện tại)

| Bước | Trạng thái | Pass để làm gì / Không pass thì sao |
|---|---|---|
| 1-2 | ✅ Pass | Điều kiện nền để mọi bước sau có ý nghĩa. Không pass → dừng, không có gì để làm tiếp |
| 3-4 (MIG) | ❌ Fail — GPU (L4, T4) không hỗ trợ MIG phần cứng | Pass mới đủ điều kiện dev/test nhánh MIG. Không pass → chặn cứng, phải xin infra cấp node GPU MIG-capable, không sửa được bằng cấu hình |
| 5 | ⚠️ Chỉ có `device-plugin-profile-cm` (TS). `mig-manager-profile-cm` không tồn tại — do Helm value `migManager.config.create: false` | Pass mới có chỗ để CRUD profile (ghi ConfigMap). Thiếu `mig-manager-profile-cm` → bật lại `migManager.config.create=true` + `helm upgrade` khi đã có node MIG-capable |
| 6 | ✅ Pass (`update nodes`, `patch configmaps`, `get pods` đều `yes`) | Pass mới gọi được API Apply/ConfigMap Update thật. Không pass → xin cấp thêm quyền RBAC cho service account/kubeconfig đang dùng |

**Time-Slicing**: đủ điều kiện dev/test ngay (lưu ý node `ip-172-20-1-49` đang chạy TS thật, tránh đụng workload).
**MIG**: chưa đủ điều kiện — cần infra cấp node GPU MIG-capable (A100/A30/H100/H200/B200...), đồng thời bật lại `migManager.config.create=true` trong Helm values khi có node phù hợp.

---

# Phần B — Checklist các component khác (ngoài K8s thuần) trước khi dev bắt đầu code

> Phần A chỉ verify hạ tầng K8s/GPU Operator. Dev còn phụ thuộc các thành phần khác trong hệ thống AWX — cần pass hết các mục dưới đây mới thực sự bắt đầu code được (tham chiếu `R26025_dev_task_breakdown.md` Phase 0).

## Bước 7 — Cluster-manager (CM) có 3 API mới chưa

Theo Architecture Decision (`analysis_vi.md` mục 4), admin-be **không gọi K8s trực tiếp** mà đi qua CM. 3 API sau là **mới hoàn toàn**, MLDL gốc không có:

```bash
curl -X GET  http://<cm-host>/gpu-virtual/configmap?clusterId=GEN001&profileType=MIG
curl -X POST http://<cm-host>/gpu-virtual/configmap/update -d '{"clusterId":"GEN001","profileType":"MIG"}'
curl -X GET  http://<cm-host>/gpu-virtual/pod-status/list?clusterId=GEN001&app=nvidia-mig-manager
```
Expected: cả 3 trả `200`, không phải `404 Not Found`.
- **`404`** → CM team chưa build xong endpoint này — **blocker cứng**, không code được phần gọi CM tương ứng cho tới khi có.

## Bước 8 — CM API có sẵn (`node/list`, `node/update`) đủ trả field cần dùng

```bash
curl -X GET http://<cm-host>/node/list?clusterId=GEN001
```
Expected: response có field `labelMap` chứa đủ `nvidia.com/mig.config`, `nvidia.com/device-plugin.config` cho từng node — không chỉ field cũ dùng cho tính năng Node Management khác.

## Bước 9 — admin-be gọi được tới CM (network/auth)

```bash
# Từ pod/host admin-be đang chạy
curl -I http://<cm-host>/actuator/health
```
Expected: `200`. Nếu admin-be và CM khác namespace/network policy → cần xin mở firewall/NetworkPolicy trước.

## Bước 10 — DB schema đã có 3 bảng GPU Virtualization chưa

```sql
SHOW TABLES LIKE 'tae_gpu_virt_profile%';
```
Expected: có đủ `tae_gpu_virt_profile_mgmt`, `tae_gpu_virt_profile_mig_detail`, `tae_gpu_virt_profile_ts_detail`.
- Chưa có → chạy DDL trước (Phase 1 trong `dev_task_breakdown.md`), không phải infra fail mà là task dev chưa làm.

## Bước 11 — Common code đã seed chưa

```sql
SELECT CODE_ID, CODE_VALUE FROM tbl_cmn_code WHERE CODE_ID IN ('PROFILE_TYPE_CD','GPU_PRODUCT_CD','MIG_DEVICES_TYPE_CD','MIG_PROFILE_CD');
```
Expected: có đủ record cho cả 4 nhóm code, kèm bản dịch KO/EN trong `tbl_cmn_code_lang`.

## Bước 12 — Cluster template cho Init Data (built-in profile) đã có chưa

MLDL dùng cluster `HYB000` làm nguồn built-in profile để copy (`profile/init`). AWX cần 1 cluster template tương đương.
```sql
SELECT DISTINCT CLUSTER_ID FROM tae_gpu_virt_profile_mgmt WHERE BUILTIN_PROFILE_YN = 'Y';
```
Expected: có ít nhất 1 `CLUSTER_ID` chứa sẵn built-in profile mẫu để `insertBuiltInProfilesFromInitialData()` copy sang cluster đích.
- Chưa có → cần thống nhất với PM/DBA xem AWX dùng cluster nào làm template, hoặc seed tay theo `v3.23_initall_data.sql`.

---

## Kết luận Phần B

| Bước | Ý nghĩa nếu Fail |
|---|---|
| 7 | Blocker cứng — chặn code phần gọi CM tương ứng (ConfigMap list/update, pod-status) |
| 8 | Chặn code phần `node/get` (đọc label + suy luận trạng thái) |
| 9 | Chặn toàn bộ — admin-be không gọi được CM thì không API nào chạy được kể cả đã code xong |
| 10 | Chặn toàn bộ backend — chưa có bảng thì không insert/query được gì |
| 11 | Chặn dropdown/validate trên UI (GPU Product, MIG Profile...) dù backend đã xong |
| 12 | Chặn tính năng "Create Initial Data" — các API khác vẫn code/test được bình thường |

**Khuyến nghị**: chạy Phần B song song Phần A càng sớm càng tốt — đặc biệt Bước 7 và 9 (phụ thuộc team CM) nên hỏi ngay từ đầu sprint vì thời gian chờ team khác thường là rủi ro tiến độ lớn nhất, không phải effort code thực tế.
