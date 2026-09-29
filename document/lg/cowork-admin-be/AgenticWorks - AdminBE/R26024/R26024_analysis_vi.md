# R26024 — Xóa cột Cluster Type / Thay đổi hiển thị On-Premise

## 1. Tổng quan

### 1.1. Applicable Versions
TBD

### 1.2. Tóm tắt
Màn hình quản lý Cluster hiện đang hiển thị cột "Cloud Type" và checkbox "Scalable" không có giá trị với người quản trị. Ticket này dọn dẹp UI bằng cách: xóa cột "Cloud Type" khỏi danh sách (giữ lại cột "Cluster Type" nhưng hiển thị `cloudTypeNm`), xóa checkbox "Scalable" khỏi màn hình tạo/chi tiết, lấy danh sách dropdown "Cluster Type" từ common code API `codeType=CLOUDTP`, thêm "On-Premise" (`codeId=default`) vào code list đó, và thay thế filter "Cloud Type" trên màn hình Resource Quota bằng filter "Category" (`instCategory`).

---

## 2. Yêu cầu

1. **Common code**: Thêm entry "On-Premise" vào code list `CLOUDTP` với `codeId = "default"`.
2. **Màn hình danh sách Cluster**: Xóa cột "Cloud Type". Cột "Cluster Type" giữ nguyên nhưng hiển thị `cloudTypeNm` (resolve từ `CLOUDTP`).
3. **Màn hình tạo / chi tiết Cluster**:
   - Xóa checkbox "Scalable".
   - Dropdown "Cluster Type" lấy dữ liệu từ common code API với `codeType=CLOUDTP`.
   - Backend nhận và lưu `cloudType` mà không thay đổi business logic.
4. **Tìm kiếm Resource Quota**: Xóa filter "Cloud Type"; thêm filter "Category" (`instCategory`) vào thay thế. Dữ liệu dropdown của filter này được lấy từ API mới: `GET /v1/api/resource/quota/on-premise/node-type-options`.

---

## 3. Phân tích cơ chế

### 3.1. Tác động DB

#### 3.1.1. DDL
Không thay đổi DDL. Bảng `tae_cluster_mgmt` đã có sẵn cả hai cột `clusterType` và `cloudType`.

#### 3.1.2. Init Data
Thêm entry mới vào common code group `CLOUDTP`:
- Giá trị code: code đại diện cho "On-Premise" (ví dụ: `default` hoặc một code riêng)
- Tên hiển thị: `On-Premise`

Điều này cho phép dropdown FE liệt kê "On-Premise" cùng với các entry hiện có. Giá trị code cụ thể cần được xác nhận (xem Open Questions).

---

### 3.2. Tác động API

#### POST `/v1/api/cluster/list` — Danh sách Cluster
- **Thay đổi**: Xóa `cloudTypeNm` (hoặc `cloudType`) khỏi response để FE không còn render cột "Cloud Type". Đảm bảo `clusterTypeNm` được populate từ `cloudTypeNm` (resolve từ `CLOUDTP`) để cột "Cluster Type" hiển thị đúng nhãn.
- Input: không thay đổi.

#### POST `/v1/api/cluster/create` — Tạo Cluster
- **Thay đổi**: Không thay đổi backend logic. FE gửi giá trị `cloudType` từ dropdown CLOUDTP. Backend lưu nguyên.
- Input/output: không thay đổi ở contract API.

#### POST/GET `/v1/api/cluster/{clusterId}` — Chi tiết/Chỉnh sửa Cluster
- **Thay đổi**: Đảm bảo response trả về `cloudType` và `cloudTypeNm` (resolve từ `CLOUDTP`) để màn hình edit populate đúng giá trị dropdown.

#### POST `/v1/api/resource/quota/on-demand/list` — `ResourceQuotaController.retrieveResourceQuotaOnDemandList`
- **Hiện tại**: Request có field `cloudType` bắt buộc (`@NotBlank`).
- **Thay đổi**:
  - Xóa `cloudType` khỏi request (hoặc chuyển optional và bỏ qua).
  - Thêm `instCategory` làm filter tùy chọn.
  - Update service/repository để lọc theo `instCategory` thay vì `cloudType`.
- Output: không thay đổi.

---

### 3.3. Tác động UI

- **Danh sách Cluster**: Xóa cột "Cloud Type"; cột "Cluster Type" giữ nguyên và hiển thị `cloudTypeNm`.
- **Tạo / Chi tiết Cluster**: Xóa checkbox "Scalable"; dropdown "Cluster Type" lấy dữ liệu từ common code API `codeType=CLOUDTP`.
- **Tìm kiếm Resource Quota**: Xóa filter "Cloud Type"; thêm filter "Category" (`instCategory`).

---

## 4. Quyết định kiến trúc

Trường `clusterType` (luôn là `"ONP"`) là phân loại nội bộ không có giá trị hiển thị với người quản trị. Thay vì xóa khỏi DB hay API, UI đơn giản không hiển thị nó nữa và sử dụng `cloudType` (mapping qua code group `CLOUDTP`) làm selector phía người dùng. Cách tiếp cận này giữ nguyên toàn bộ backend logic và chỉ yêu cầu:
- Thêm một entry code mới trong `CLOUDTP`
- FE tự xử lý mapping "On-Premise" → `cloudType = "default"`
- Cleanup nhỏ ở API response (bỏ `clusterTypeNm` khỏi list output nếu có)

Đối với màn hình Resource Quota, việc thay `cloudType` bằng `nodeType` làm search filter phù hợp hơn với dữ liệu hiển thị (list đã trả về `nodeType` cho từng row).

---

## 5. Ràng buộc

- Business logic backend dùng `cloudType = "default"` nội bộ (ví dụ: `ResourceQuotaServiceImpl` xử lý MEMORY/DISK) tuyệt đối **không thay đổi** — chỉ thay đổi tham số request ở tầng API.
- Việc thêm entry `CLOUDTP` không được làm ảnh hưởng hành vi hiện tại của `cloudType = "AWS"`.
- Nếu `cloudType` hiện là `@NotBlank` trong `RetrieveResourceQuotaOnDemand`, validation đó phải được bỏ hoặc chuyển field thành optional.

---

## 6. Cân nhắc thêm

- **Cluster hiện có**: Các cluster đã lưu với `cloudType = "default"` sẽ hiển thị "On-Premise" trên màn hình edit sau khi thêm entry `CLOUDTP`. Cần kiểm tra code lookup resolve đúng `"default"` → `"On-Premise"`.
- **On-Demand list không có cloudType filter**: Bỏ `cloudType` khỏi search có thể khiến list trả về record của nhiều cloud type. Xác nhận FE xử lý đúng khi bảng có mixed cloud type (các field `cloudTypeNm` đã có trong output).
- **Filter nodeType**: Xác nhận các giá trị code của `nodeType` và filter này là free-text hay dropdown từ code group.

---

## 7. Tài liệu tham khảo

- Confluence: https://wire.lgcns.com/confluence/spaces/BDP/pages/1552737167/R26024_%ED%81%B4%EB%9F%AC%EC%8A%A4%ED%84%B0+on-premise+%EC%82%AD%EC%A0%9C
- Entity: `Cluster.java` → `tae_cluster_mgmt` (fields: `clusterType`, `cloudType`)
- Input models: `ClusterInput.java`, `ResourceQuotaRequest.java`
- Service: `ResourceQuotaServiceImpl.java` — `retrieveResourceQuotaOnDemandList(String cloudType, ...)`
- Controller: `ResourceQuotaController.java` — `POST /v1/api/resource/quota/on-demand/list`

## 8. Khác
N/A

---

## Open Questions

| # | Câu hỏi | Raised By | Status |
|---|---|---|---|
| 1 | ~~Giá trị code cho "On-Premise" trong CLOUDTP?~~ Đã xác nhận: `codeId=default` | Dev | Closed |
| 2 | `cloudType` / `cloudTypeNm` có cần xóa hoàn toàn khỏi API response cluster list không, hay chỉ ẩn ở FE? | Dev | Open |
| 3 | On-Demand list khi bỏ filter `cloudType` sẽ trả về tất cả cloud type hay mặc định một giá trị? | Dev | Open |
| 4 | ~~Filter nodeType~~ Đã xác nhận: Category filter dùng field `instCategory` | Dev | Closed |
