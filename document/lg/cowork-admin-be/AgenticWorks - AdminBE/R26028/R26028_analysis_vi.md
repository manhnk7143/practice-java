# R26028 — SKU CPU/Memory Hỗ trợ nhập giá trị thập phân

## 1. Tổng quan

### 1.1. Applicable Versions
TBD

### 1.2. Tóm tắt
Màn hình quản lý SKU hiện tại chỉ cho phép CPU nhập số nguyên, trong khi Memory đã hỗ trợ thập phân. Ticket này cho phép CPU và Memory nhập tối đa 1 chữ số thập phân, đồng thời sửa bug GPU đang nhận giá trị thập phân (phải là số nguyên). Không cần thay đổi schema DB vì tất cả giá trị spec đã được lưu dạng VARCHAR.

---

## 2. Yêu cầu

1. **CPU hỗ trợ thập phân**: `cpuVal` khi tạo SKU cho phép nhập tối đa 1 chữ số thập phân (vd: `0.5`, `1.5`). Từ 2 chữ số thập phân trở lên bị từ chối.
2. **Memory hỗ trợ thập phân**: `memoryVal` khi tạo SKU cho phép nhập tối đa 1 chữ số thập phân. Từ 2 chữ số thập phân trở lên bị từ chối.
3. **GPU chỉ nhận số nguyên (sửa bug)**: `gpuVal` phải bị giới hạn chỉ nhập số nguyên. Hiện tại đang nhận thập phân — đây là bug cần sửa.
4. **Hiển thị list/detail**: SKU list và detail hiển thị đúng giá trị thập phân CPU/Memory (không cần thay đổi — giá trị được lưu dạng VARCHAR và trả về nguyên vẹn).

---

## 3. Phân tích cơ chế

### 3.1. Tác động DB

#### 3.1.1. DDL (optional)
Không cần thay đổi schema. `SKU_CPU_VAL`, `SKU_MEM_VAL`, `SKU_GPU_VAL` trong `tae_sku_mgmt` đã là `VARCHAR` — các chuỗi thập phân (vd: `"1.5"`) có thể lưu mà không cần sửa đổi.

| Bảng | Thay đổi |
|---|---|
| `tae_sku_mgmt` | Không thay đổi |

#### 3.1.2. Init Data (optional)
Không cần khởi tạo dữ liệu.

---

### 3.2. Tác động API

| Method | Endpoint | Thay đổi |
|---|---|---|
| POST | /v1/api/resource/sku/create | Thêm validation `@Pattern` cho `cpuVal`, `memoryVal` (tối đa 1 thập phân) và `gpuVal` (chỉ số nguyên) trong `InsertSkuRequest` |
| POST | /v1/api/resource/sku/list | Không thay đổi — trả về giá trị VARCHAR lưu sẵn |
| GET | /v1/api/resource/sku/{skuId} | Không thay đổi — trả về giá trị VARCHAR lưu sẵn |
| POST | /v1/api/resource/sku/update | Không thay đổi — `UpdateSkuRequest` không expose các field cpu/gpu/mem |

**Validation rule cần thêm vào `InsertSkuRequest`:**
- `cpuVal`: pattern `^\d+(\.\d)?$` — số nguyên hoặc 1 chữ số thập phân
- `memoryVal`: pattern `^\d+(\.\d)?$` — tương tự
- `gpuVal`: pattern `^\d+$` — chỉ số nguyên (sửa bug)

### 3.3. Tác động UI (optional)
Không có thay đổi UI phía backend. FE cần áp dụng validation tương ứng trên các field input của màn hình tạo/sửa SKU.

---

## 4. Quyết định kiến trúc

Validation bằng `@Pattern` trên `InsertSkuRequest` là tầng enforcement phù hợp. Vì giá trị lưu dạng VARCHAR, không cần chuyển đổi kiểu dữ liệu hay migration DB. Thay đổi nhỏ và không ảnh hưởng dữ liệu hiện tại.

---

## 5. Ràng buộc

| No | Item | Quyết định |
|---|---|---|
| 1 | Độ chính xác thập phân | Tối đa 1 chữ số thập phân cho CPU và Memory. Pattern `^\d+(\.\d)?$` enforce điều này. |
| 2 | GPU chỉ nhận số nguyên | Pattern `^\d+$` enforce. Đây là sửa bug — dữ liệu GPU thập phân đang tồn tại trong DB không thuộc scope ticket này. |
| 3 | Phạm vi Update API | `UpdateSkuRequest` không chứa field cpu/gpu/mem — không cần thay đổi validation. |

---

## 6. Cân nhắc thêm

| Trường hợp | Hành vi |
|---|---|
| SKU hiện tại có CPU/Memory thập phân | Đã lưu đúng dạng VARCHAR — không cần migration |
| SKU hiện tại có GPU thập phân (bug data) | Ngoài scope ticket này — chỉ ngăn nhập mới |
| Portal module hỗ trợ thập phân | Ticket riêng dự kiến Sprint sau — thay đổi admin-be độc lập |

---

## 7. Tài liệu tham khảo

- Requirement: https://wire.lgcns.com/confluence/spaces/BDP/pages/1564058612/R26028
- Entity: `SkuMgmt.java` → `tae_sku_mgmt`
- Request: `ResourceSkuRequest.java` — `InsertSkuRequest`
- Controller: `ResourceSkuController.java` — `POST /v1/api/resource/sku/create`

## 8. Khác
N/A


## Story Description
As a System Administrator
I want to input CPU and Memory values with up to 1 decimal place when creating a SKU
So that I can configure resource specs with more precise granularity

## Acceptance Criteria
- [ ] CPU value accepts decimal input up to 1 decimal place (e.g. 0.5, 1.5); 2+ decimal places rejected
- [ ] Memory value accepts decimal input up to 1 decimal place; 2+ decimal places rejected
- [ ] GPU value only accepts integers; decimal input is rejected (bug fix)
- [ ] SKU list and detail display CPU/Memory decimal values correctly

## Specification
- Add @Pattern validation on cpuVal, memoryVal in InsertSkuRequest: allow ^\d+(\.\d)?$
- Add @Pattern validation on gpuVal: restrict to ^\d+$ (integer only — bug fix)
- No DB schema change required (SKU_CPU_VAL, SKU_MEM_VAL, SKU_GPU_VAL already VARCHAR)
- UpdateSkuRequest does not expose cpu/gpu/mem fields — no change needed for update API