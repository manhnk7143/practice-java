# K8s GPU Concepts — Q&A (Node Label / ConfigMap / MIG / TS)

> Ghi chú học kiến thức nền K8s + NVIDIA GPU Operator, phục vụ hiểu bản chất trước khi làm task GPU Virtualization. Nội dung thuần kỹ thuật, không gắn ngữ cảnh dự án cụ thể.

---

## Câu hỏi 1: Nếu node đang được gán MIG mà pod lại khai báo resource kiểu TS thì hệ thống chạy như thế nào?

**Trả lời:**

Không có gì "chạy sai" theo nghĩa lỗi hệ thống — đây thuần túy là bài toán **resource không tồn tại**, và K8s xử lý y hệt như trường hợp scheduler không tìm đủ tài nguyên bình thường.

### Cơ chế cụ thể

Khi node đang ở chế độ MIG (`mig.config=a100-7x5gb`, `device-plugin.config=mig-mixed`), `nvidia-device-plugin-daemonset` trên node đó **không advertise `nvidia.com/gpu` hay `nvidia.com/gpu.shared` nữa** — 2 resource này biến mất hoàn toàn khỏi `Allocatable` của node, thay vào đó chỉ còn các resource dạng `nvidia.com/mig-*`:

```
# kubectl describe node <node>  — khi đang MIG
Allocatable:
  nvidia.com/mig-1g.5gb: 7
  cpu: ...
  memory: ...
  # KHÔNG có nvidia.com/gpu
  # KHÔNG có nvidia.com/gpu.shared
```

Nếu pod YAML xin:
```yaml
resources:
  limits:
    nvidia.com/gpu: 1        # hoặc nvidia.com/gpu.shared: 1
```

### Điều gì xảy ra với pod đó

1. **Scheduler nhìn vào node này** → so khớp resource request với `Allocatable` → không thấy key `nvidia.com/gpu` nào cả → coi node này không đủ điều kiện, bỏ qua, xét tiếp các node khác trong cluster.
2. **Nếu có node khác vẫn ở chế độ thường** (chưa MIG/TS, vẫn advertise `nvidia.com/gpu` bình thường) → pod sẽ được schedule sang node đó thay vì node dự định.
3. **Nếu không còn node nào khác đủ điều kiện** → pod ở trạng thái `Pending` vô thời hạn, không crash, không exception, chỉ đứng chờ mãi.
4. Xem lý do bằng:
   ```
   kubectl describe pod <pod>
   ```
   sẽ thấy event kiểu:
   ```
   Warning  FailedScheduling  ...  0/3 nodes are available:
   3 Insufficient nvidia.com/gpu.
   ```

### Điểm quan trọng cần phân biệt

- Đây **không phải lỗi do "trỏ sai loại"** theo nghĩa hệ thống phát hiện và chặn — K8s scheduler **không hề biết khái niệm MIG/TS**, nó chỉ so khớp tên resource key kiểu chuỗi text thuần túy. Việc pod "xin nhầm loại" chỉ là hệ quả tự nhiên của tên resource không khớp, y hệt pod xin `cpu: 1000` mà node chỉ có `cpu: 4`.
- **Không có cảnh báo rõ ràng** nói "bạn đang xin sai loại GPU" — người vận hành phải tự biết node đang cấu hình gì để viết đúng resource key.
- Nếu ép cứng pod vào đúng node đó (`nodeSelector`/`nodeName`) → pod **Pending mãi mãi**, không có node khác để fallback.

---

## Câu hỏi 2: Ví dụ 1 flow admin thao tác với k8s, từ bước 1 đến 7 (theo bản mô tả node label/ConfigMap đã chốt)

**Bối cảnh — 7 bước gốc (đã thống nhất trước đó):**
1. Server có GPU vật lý join K8s → thành worker node (K8s core chưa biết gì về GPU).
2. Cluster đã cài sẵn NVIDIA GPU Operator (điều kiện tiên quyết, phần mềm độc lập với K8s core).
3. GPU Feature Discovery (GFD) trong GPU Operator tự phát hiện driver GPU trên node mới → tự gán label mô tả phần cứng (`nvidia.com/gpu.product`, `gpu.count`, `mig.capable`...).
4. 2 ConfigMap (`mig-manager-profile-cm`, `device-plugin-profile-cm`) đã được tạo sẵn từ lúc cài GPU Operator, ban đầu chỉ có key `default`.
5. Admin ghi thêm nội dung (profile mới) vào ConfigMap đã tồn tại sẵn đó.
6. Admin gán label riêng cho từng node, trỏ tới đúng 1 profile trong ConfigMap.
7. Pod phải khai đúng loại resource tương ứng với cấu hình đang áp trên node.

**Trả lời — ví dụ flow bằng `kubectl`:**

### Bước 1-3 — Join node + GFD tự phát hiện (admin không cần làm gì thêm)

```bash
# Admin join server có GPU vào cluster (thao tác hạ tầng, không liên quan GPU)
kubeadm join <control-plane-endpoint> --token <token> ...

# Kiểm tra node đã join thành công
kubectl get nodes
# NAME      STATUS   ROLES    AGE   VERSION
# node-4    Ready    <none>   30s   v1.29.0

# Vài phút sau (GPU Operator đã cài sẵn từ trước), GFD tự gán label —
# admin chỉ cần verify, không cần set tay:
kubectl get node node-4 --show-labels | grep nvidia.com/gpu
# nvidia.com/gpu.product=A100-SXM4-80GB,nvidia.com/gpu.count=8,nvidia.com/mig.capable=true
```

### Bước 4 — Verify 2 ConfigMap đã tồn tại sẵn (không tạo mới)

```bash
kubectl get configmap -n gpu-operator
# NAME                          DATA   AGE
# mig-manager-profile-cm        1      45d
# device-plugin-profile-cm      1      45d

kubectl get configmap mig-manager-profile-cm -n gpu-operator -o yaml
# data:
#   config.yaml: |
#     version: v1
#     mig-configs:
#       default:
#         - devices: all
#           mig-enabled: false
```
→ Chỉ có key `default`, chưa có gì khác — object đã tồn tại sẵn, chỉ chờ ghi thêm nội dung.

### Bước 5 — Admin ghi thêm profile vào ConfigMap

```bash
kubectl edit configmap mig-manager-profile-cm -n gpu-operator
```
Nội dung sau khi sửa:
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
      a100-4x10gb:
        - devices: all
          mig-enabled: true
          mig-devices:
            "1g.10gb": 4
```
```bash
# Verify đã ghi đúng
kubectl get configmap mig-manager-profile-cm -n gpu-operator -o jsonpath='{.data.config\.yaml}'
```

### Bước 6 — Gán label cho từng node (đây là bước "Apply")

```bash
# Node 1 → chạy MIG profile a100-7x5gb
kubectl label node node-1 nvidia.com/mig.config=a100-7x5gb --overwrite

# Node 2 → chạy MIG profile a100-4x10gb
kubectl label node node-2 nvidia.com/mig.config=a100-4x10gb --overwrite

# Node 3 → giữ default, không cấu hình gì
kubectl label node node-3 nvidia.com/mig.config=default --overwrite

# Node 4 → trùng profile với Node 1
kubectl label node node-4 nvidia.com/mig.config=a100-7x5gb --overwrite
```

Verify daemon đã reconfigure xong (chờ vài chục giây đến vài phút):
```bash
kubectl get pods -n gpu-operator -l app=nvidia-mig-manager -o wide
# nvidia-mig-manager-xxxxx   1/1   Running   node-1

kubectl describe node node-1 | grep -A5 Allocatable
# Allocatable:
#   nvidia.com/mig-1g.5gb: 7
```

### Bước 7 — Admin viết pod đúng resource key tương ứng với từng node

```bash
# Pod muốn chạy trên Node 1 (đang MIG, slice 1g.5gb)
cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: train-job-node1
spec:
  nodeSelector:
    kubernetes.io/hostname: node-1
  containers:
  - name: trainer
    image: pytorch/pytorch:2.3.0-cuda12.1-cudnn8-runtime
    resources:
      limits:
        nvidia.com/mig-1g.5gb: 1
EOF

# Verify pod đã schedule thành công (không Pending)
kubectl get pod train-job-node1 -o wide
# train-job-node1   1/1   Running   node-1
```

Thử case sai (minh hoạ Câu hỏi 1 ở trên) — pod xin nhầm resource:
```bash
cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: wrong-job-node1
spec:
  nodeSelector:
    kubernetes.io/hostname: node-1
  containers:
  - name: trainer
    image: pytorch/pytorch:2.3.0-cuda12.1-cudnn8-runtime
    resources:
      limits:
        nvidia.com/gpu: 1        # ← Node 1 đang MIG, resource này không tồn tại ở đây
EOF

kubectl get pod wrong-job-node1
# wrong-job-node1   0/1   Pending   0   10s

kubectl describe pod wrong-job-node1 | tail -5
# Warning  FailedScheduling  ...  0/4 nodes are available: 1 Insufficient nvidia.com/gpu (node-1 do đang MIG)
```

### Tóm gọn trình tự thao tác của admin

```
1. kubeadm join                          → node vào cluster
2-3. (tự động, không cần lệnh)           → GFD gán label phần cứng
4. kubectl get configmap                 → verify ConfigMap có sẵn
5. kubectl edit configmap                → ghi thêm profile mới vào nội dung
6. kubectl label node ... --overwrite    → Apply profile cho từng node riêng lẻ
7. kubectl apply -f pod.yaml             → chạy workload, đúng resource key theo node
```
