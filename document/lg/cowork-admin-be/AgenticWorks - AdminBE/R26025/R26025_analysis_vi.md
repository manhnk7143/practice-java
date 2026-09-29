# R26025 — Thiết kế chức năng: Cấu hình GPU Virtualization

## 1. Tổng quan

### 1.1. Phiên bản áp dụng
AWX v3.x. Port từ DAP MLDL v3.23.

### 1.2. Tóm tắt

**Actual:** Admin portal chưa có màn hình nào quản lý GPU virtualization. Admin/DevOps phải SSH vào cluster, viết tay ConfigMap YAML và chạy `kubectl label` để gán profile cho từng node — không có nơi tra "node này đang chạy profile gì", "profile này còn dùng không". Sửa/xoá nhầm profile đang dùng → workload trên node đó chết mà không có cảnh báo.

**Expected:** Admin thực hiện toàn bộ trên UI portal, không cần kubectl. Gồm 2 màn chính:
- **GPU Virtualization Profile Management** (cấp Cluster): tạo/sửa/xoá profile MIG hoặc Time-Slicing, nút **ConfigMap Update** thủ công tách riêng.
- **GPU Virtualization Setting** (cấp Node): chọn profile, Apply, hoặc Initialize/Reset về `default`, kèm hiển thị trạng thái pod GPU real-time.

**Solution:** Thêm module `business/cluster/gpu-virtual` vào admin-be với 3 bảng DB mới và 13 API `POST /v1/api/gpu-virtual/**`. Điểm khác biệt quan trọng so với MLDL gốc: AWX route mọi lời gọi tới cluster qua **Cluster-manager (CM)** — portal không gọi thẳng K8s, không lưu tên ConfigMap dưới dạng cluster property. CM tự resolve ConfigMap; request gửi CM chỉ cần `profileType`.

| | MLDL (nguồn gốc) | AWX (implement) |
|---|---|---|
| Gọi K8s | Trực tiếp | Qua Cluster-manager |
| Tên ConfigMap | Lưu dưới cluster property | CM tự resolve, không cần property |
| Pod-status | Chưa có | Bổ sung `migManagerPhase`/`devicePluginPhase` |

---

## 2. Yêu cầu

### 2.1 GPU Virtualization Profile Management (cấp Cluster)

**Vị trí menu:** Admin Service → Cluster/System → Cluster → (Xem thêm) → GPU Virtualization Profile Management

| Chức năng | Mô tả |
|---|---|
| Danh sách profile | List/search với filter: Type (MIG/TS), Profile Name, GPU Product, Built-in (Y/N), Apply Status (Y/N). |
| Tạo profile | Nhập thông tin profile (MIG hoặc TS), lưu DB với `CM_APPLY_YN = 'N'`. |
| Xem chi tiết | Popup detail; disable field theo rule in-use. |
| Sửa profile | Chỉ được sửa khi `inUseStatus = NOT_IN_USE`. |
| Xoá profile | Soft delete; chỉ được xoá khi `inUseStatus = NOT_IN_USE`. |
| Kiểm tra trùng tên | Trước create/update, scope theo `clusterId + profileTypeCd`. |
| Tạo dữ liệu ban đầu | Seed profile built-in cho cluster; idempotent; chỉ hiện với account `sAdmin`. |
| ConfigMap Update | Thủ công, tách biệt khỏi CRUD — admin phải bấm rõ ràng sau khi sửa profile. |
| Xem YAML ConfigMap | Viewer raw YAML từ cluster thực tế. |

**Rule disable popup detail:**

| Trạng thái profile | Rule |
|---|---|
| Built-in | Disable toàn bộ field. Không có nút Edit/Delete. |
| Không built-in, không đang dùng | Khoá: Type, GPU Memory, Built-in, Setting Unit. Bật: Edit, Delete. |
| Không built-in, đang dùng (`IN_USE`) | Disable toàn bộ field. Không có nút Edit/Delete. Backend reject update/delete khi `IN_USE`. |
| Không built-in, trạng thái `FAILED` (cluster không có node nào) | Disable toàn bộ field trên UI. **Backend không block** — `validateProfile()` chỉ reject `IN_USE`, không reject `FAILED`; profile vẫn có thể bị sửa/xoá. |

**MIG profile — chi tiết cấu hình:**
- `Setting Unit = ALL`: 1 slice pattern áp cho toàn bộ GPU card của node (VD `1g.5gb × 7`). Chỉ profile kiểu `ALL` mới được đánh dấu built-in.
- `Setting Unit = INDIVIDUAL`: admin nhập số GPU Card Count, cấu hình từng card index (0..N-1) — mỗi card phải được thiết lập rõ ràng (Activate/Deactivate), nếu Activate thì chọn MIG slice profile. **Validation bắt buộc:** phải thiết lập đủ tất cả card trước khi lưu.
- `GPU Product` tự động fill `GPU Memory` từ `OPT_CODE_ONE` của common code.
- **Profile Name:** chỉ chứa chữ thường (`a-z`), số (`0-9`), gạch ngang (`-`).

**TS profile — chi tiết cấu hình:**
- Chỉ cấu hình `replicas` (range: 2–8) và cờ `renameByDefault` (Y/N).
- `TS_MIG_STRATEGY` luôn cố định `NONE` — không hiển thị cho user.
- Resource type trên K8s: `renameByDefault = Y` → `nvidia.com/gpu.shared`; `renameByDefault = N` → `nvidia.com/gpu`.
- Bộ built-in TS: 14 profile (replicas 2–8 × renameByDefault true/false). Profile `default` **không** lưu trong DB.

### 2.2 GPU Virtualization Setting (cấp Node)

**Vị trí menu:** Admin Service → Cluster/System → Cluster → Node Management → (Xem thêm) → GPU Virtualization Setting. Chỉ bật với node có GPU status = "Yes".

| Chức năng | Mô tả |
|---|---|
| Xem trạng thái hiện tại | Đọc label node: loại virtualization (NONE/MIG/TS), profile đang gán, tên profile `default` cố định. |
| GPU Resource Status | Bảng phân bổ: resource type → allocatable/allocated, drill-down xem environment/pod đang chiếm. |
| Pod status | `migManagerPhase` và `devicePluginPhase` (AWX bổ sung, MLDL chưa có). |
| Chọn profile | Popup tra cứu, chỉ scope profile đã đẩy ConfigMap (`CM_APPLY_YN = 'Y'`). |
| Apply | Dialog xác nhận → gán label node. Backend **không** check `IN_USE` — gọi thẳng CM `updateNodeLabel`. UI có thể bổ sung guard phía client, nhưng server-side không có validation này. |
| Initialize/Reset | Đưa cả label MIG và TS về profile built-in `default` (không gỡ label, set về `default`). |
| Status Update | Refresh popup về trạng thái mới nhất. |
| Tra cứu môi trường gắn GPU | 2 chế độ: loại trừ unassigned / gồm cả unassigned (+Auto). |

**Ràng buộc thiết kế quan trọng:**
- **1 node chỉ chạy MIG hoặc TS — không bao giờ cả hai.** Backend chỉ update đúng label liên quan khi chuyển đổi.
- Profile `default` không phải row trong DB — tồn tại trong ConfigMap template, luôn có mặt trên cluster sau khi cài GPU Operator.
- Label key phải dùng prefix `awx.` (không dùng `dap.`): `awx.node.gpu.type`, `awx.node.gpu.count`.

---

## 3. Phân tích cơ chế

### 3.1. Tác động DB

#### 3.1.1. DDL

**Bảng `tae_gpu_virt_profile_mgmt`** — master profile:

| Column | Type | Size | Default | Not Null | Ghi chú |
|---|---|---|---|---|---|
| `PROFILE_ID` | INT | 10 | auto-increment | Y | PK |
| `CLUSTER_ID` | VARCHAR | 64 | | | Cluster sở hữu |
| `PROFILE_TYPE_CD` | VARCHAR | 32 | | | Common code: `MIG` / `TS` |
| `PROFILE_NM` | VARCHAR | 128 | | | Tên profile; chỉ `a-z`, `0-9`, `-` |
| `PROFILE_DESC` | VARCHAR | 1024 | | | Mô tả |
| `GPU_PRODUCT_CD` | VARCHAR | 32 | | | Common code: xem mục Common Code |
| `GPU_MEMORY` | INT | 10 | | | Tự fill từ `OPT_CODE_ONE` của GPU Product |
| `GPU_COUNT` | INT | 10 | | | Chỉ có ý nghĩa với MIG `INDIVIDUAL`; `null` khi `ALL` |
| `MIG_DEVICES_TYPE_CD` | VARCHAR | 32 | | | Common code: `ALL` / `INDIVIDUAL` |
| `TS_MIG_STRATEGY_CD` | VARCHAR | 32 | | | Common code: `NONE`/`SINGLE`/`MIXED`; luôn `NONE` trong AWX |
| `BUILTIN_PROFILE_YN` | CHAR | 1 | `'N'` | | Cờ built-in |
| `CM_APPLY_YN` | CHAR | 1 | `'N'` | | Đã đẩy lên ConfigMap chưa |
| `CM_APPLY_TIME` | DATETIME | 3 | | | Thời điểm đẩy ConfigMap gần nhất (dùng làm "last modified" thực tế — KHÔNG dùng `creationTimestamp` của CM) |
| `DEL_YN` | CHAR | 1 | `'N'` | | Soft delete |
| `FIRST_REG_USER` | VARCHAR | 64 | | | |
| `FIRST_REG_TIME` | DATETIME | 3 | | | |
| `LAST_UPD_USER` | VARCHAR | 64 | | | |
| `LAST_UPD_TIME` | DATETIME | 3 | | | |

**Bảng `tae_gpu_virt_profile_mig_detail`** — cấu hình per-card của MIG:

| Column | Type | Size | Default | Ghi chú |
|---|---|---|---|---|
| `MIG_DETAIL_ID` | INT | 10, PK, auto-increment | | |
| `PROFILE_ID` | INT | 10 | | FK → `tae_gpu_virt_profile_mgmt` |
| `DEVICE_NO` | VARCHAR | 10 | | `ALL` (Setting Unit=ALL) hoặc `0`,`1`,`2`... (card index khi INDIVIDUAL) |
| `MIG_ENABLED_YN` | CHAR | 1 | `'Y'` | MIG có được activate trên card/unit này không |
| `MIG_PROFILE_CD` | VARCHAR | 32 | | Common code (VD `MIGPROFILE00101` = `1g.5gb` cho A100_40GB) — KHÔNG phải FK profile |
| `MIG_VIRT_COUNT` | INT | 10 | | Số slice loại này |
| `FIRST_REG_USER` | VARCHAR | 64 | | |
| `FIRST_REG_TIME` | DATETIME | 3 | | |
| `LAST_UPD_USER` | VARCHAR | 64 | | |
| `LAST_UPD_TIME` | DATETIME | 3 | | |

**Bảng `tae_gpu_virt_profile_ts_detail`** — cấu hình Time-Slicing:

| Column | Type | Size | Default | Ghi chú |
|---|---|---|---|---|
| `TS_DETAIL_ID` | INT | 10, PK, auto-increment | | |
| `PROFILE_ID` | INT | 10 | | FK → `tae_gpu_virt_profile_mgmt` |
| `RENAME_BY_DEFAULT_YN` | CHAR | 1 | | `Y` → `nvidia.com/gpu.shared`; `N` → `nvidia.com/gpu` |
| `RESOURCE_NM` | VARCHAR | 128 | | Quản lý dạng common code theo từng GPU product |
| `RESOURCE_REPLICA` | INT | 10 | | Số replica (2–8) |
| `FIRST_REG_USER` | VARCHAR | 64 | | |
| `FIRST_REG_TIME` | DATETIME | 3 | | |
| `LAST_UPD_USER` | VARCHAR | 64 | | |
| `LAST_UPD_TIME` | DATETIME | 3 | | |

#### 3.1.2. Common Code cần thêm (`tbl_cmn_code`)

| `CODE_TYPE` | `CODE_ID` | `CODE_VALUE` | Ghi chú |
|---|---|---|---|
| `GPUPROFILETP` | `MIG` | `MIG` | Profile Type |
| `GPUPROFILETP` | `TS` | `Time-Slicing` | |
| `GPUPRODUCT` | `GPUPRODUCT001` | `A100_40GB` | `OPT_CODE_ONE = 40` (GPU Memory) |
| `GPUPRODUCT` | `GPUPRODUCT002` | `A100_80GB` | `OPT_CODE_ONE = 80` |
| `GPUPRODUCT` | `GPUPRODUCT003` | `A800_40GB` | `OPT_CODE_ONE = 40` |
| `GPUPRODUCT` | `GPUPRODUCT004` | `A800_80GB` | `OPT_CODE_ONE = 80` |
| `GPUPRODUCT` | `GPUPRODUCT005` | `A30_24GB` | `OPT_CODE_ONE = 24` |
| `GPUPRODUCT` | `GPUPRODUCT006` | `H200_141GB` | `OPT_CODE_ONE = 141` |
| `GPUPRODUCT` | `GPUPRODUCT007` | `H100_80GB` | `OPT_CODE_ONE = 80` |
| `GPUPRODUCT` | `GPUPRODUCT008` | `H100_94GB` | `OPT_CODE_ONE = 94` |
| `GPUPRODUCT` | `GPUPRODUCT009` | `H100_96GB` | `OPT_CODE_ONE = 96` |
| `GPUPRODUCT` | `GPUPRODUCT010` | `B200_180GB` | `OPT_CODE_ONE = 180` |
| `MIGDEVICESTP` | `ALL` | `ALL` | Setting Unit |
| `MIGDEVICESTP` | `INDIVIDUAL` | `INDIVIDUAL` | |
| `TSMIGSTR` | `NONE` | `none` | TS MIG Strategy |
| `TSMIGSTR` | `SINGLE` | `single` | |
| `TSMIGSTR` | `MIXED` | `mixed` | |
| `MIGPROFILE` | `MIGPROFILE00101` | `1g.5gb` | A100_40GB; max virt count = 7 |
| `MIGPROFILE` | `MIGPROFILE00102` | `1g.10gb` | A100_40GB; max = 4 |
| ... | ... | ... | Pattern tương tự cho 9 GPU product còn lại |

**Multilingual (`tbl_cmn_code_lang`):** thêm nhãn KO + EN cho `MIGDEVICESTP` (`ALL` → "Global GPU Settings" / "Individual GPU Settings").

#### 3.1.3. Init Data

- Port bộ built-in profile từ `mldl v3.23_initall_data.sql`.
- MLDL scope theo cluster template `HYB000` — AWX cần cluster template riêng tương đương.
- Chỉ tạo built-in cho MIG kiểu `ALL` (tất cả tổ hợp slice chuẩn theo từng GPU Product) và 14 profile TS (replicas 2–8 × renameByDefault true/false).
- Profile `default` (MIG + TS) **không** seed vào DB — chỉ tồn tại trong ConfigMap template.

---

### 3.2. Tác động API

**Module mới:** `business/cluster/gpu-virtual`  
**Controller:** `GpuVirtualController`  
**Base path:** `/v1/api/gpu-virtual`

---

#### API 1 — List Profile

| | |
|---|---|
| **Method** | `POST` |
| **Endpoint** | `/v1/api/gpu-virtual/profile/list` |
| **Mô tả** | Lấy danh sách profile của một cluster, hỗ trợ filter và phân trang. |

**Request Body:**
```json
{
  "clusterId": "HYB016",
  "page": 1,
  "sortNum": 10,
  "profileTypeCd": "MIG",
  "gpuProductCd": "",
  "profileNm": "",
  "builtinProfileYn": "",
  "configmapApplyYn": "",
  "migDevicesTypeCd": ""
}
```

| Field | Type | Required | Ràng buộc |
|---|---|---|---|
| `clusterId` | String | Y | Cluster ID cần query |
| `page` | Integer | Y | >= 1 |
| `sortNum` | Integer | Y | Số item mỗi trang; >= 1 |
| `profileTypeCd` | String | N | Enum: `MIG`, `TS`; bỏ trống = tất cả |
| `gpuProductCd` | String | N | Common code `GPUPRODUCT`; bỏ trống = tất cả |
| `profileNm` | String | N | Tìm theo LIKE; bỏ trống = không lọc |
| `builtinProfileYn` | String | N | Enum: `Y`, `N`; bỏ trống = tất cả |
| `configmapApplyYn` | String | N | Enum: `Y`, `N`; bỏ trống = tất cả |
| `migDevicesTypeCd` | String | N | Enum: `ALL`, `INDIVIDUAL`; bỏ trống = tất cả |

**Response:**
```json
{
  "resultCode": "200",
  "resultMessage": "Success",
  "page": 1,
  "sortNum": 10,
  "totalCount": 6,
  "result": [
    {
      "profileId": "10",
      "clusterId": "HYB016",
      "profileTypeCd": "MIG",
      "profileNm": "all-1g.5gb",
      "gpuProductCd": "GPUPRODUCT001",
      "gpuProductNm": "A100_40GB",
      "migDevicesTypeCd": "ALL",
      "tsMigStrategyCd": "",
      "tsMigStrategyNm": "-",
      "builtinProfileYn": "N",
      "configmapApplyYn": "Y",
      "configmapApplyTime": "2026-01-15 18:11:10",
      "migProfileExprList": "1g.5gb*7",
      "lastUpdTime": "2026-01-13 17:20:49",
      "lastUpdUserNm": "홍길동"
    }
  ]
}
```

| Field response | Type | Ghi chú |
|---|---|---|
| `profileId` | String | ID profile |
| `profileTypeCd` | String | `MIG` / `TS` |
| `profileNm` | String | Tên profile |
| `gpuProductNm` | String | Tên GPU product (từ common code) |
| `migDevicesTypeCd` | String | `ALL` / `INDIVIDUAL` / `""` (với TS) |
| `configmapApplyYn` | String | `Y` / `N` |
| `configmapApplyTime` | String | datetime hoặc `"-"` nếu chưa apply |
| `migProfileExprList` | String | Biểu thức ngắn gọn VD `"1g.5gb*7"`, `"4g.20gb*1, 3g.20gb*1"`; `"-"` với INDIVIDUAL hoặc TS |

**Logic backend:** Query `tae_gpu_virt_profile_mgmt` với `clusterId` và `DEL_YN = 'N'`, áp filter, phân trang.

---

#### API 2 — Get Profile Detail

| | |
|---|---|
| **Method** | `POST` |
| **Endpoint** | `/v1/api/gpu-virtual/profile/get` |
| **Mô tả** | Chi tiết 1 profile kèm trạng thái in-use của profile đó trên cluster. |

**Request Body:**
```json
{
  "clusterId": "HYB016",
  "profileId": "11",
  "profileTypeCd": "MIG"
}
```

| Field | Type | Required | Ràng buộc |
|---|---|---|---|
| `clusterId` | String | Y | |
| `profileId` | String | Y | |
| `profileTypeCd` | String | Y | Enum: `MIG`, `TS` |

**Response:**
```json
{
  "resultCode": "200",
  "resultMessage": "Success",
  "result": {
    "gpuProfileCommon": {
      "profileId": "11",
      "profileTypeCd": "MIG",
      "profileNm": "mig-mix-profile_01",
      "profileDesc": "4g.20gb *1, 3g.20gb * 1",
      "gpuProductCd": "GPUPRODUCT001",
      "gpuMemory": 40,
      "gpuCount": null,
      "migDevicesTypeCd": "ALL",
      "builtinProfileYn": "N",
      "configmapApplyYn": "Y",
      "configmapApplyTime": "2026-01-15 18:11:10"
    },
    "profileDetailList": [
      {
        "migDetailId": "22",
        "deviceNo": "ALL",
        "migEnabledYn": "Y",
        "migProfileCd": "MIGPROFILE00105",
        "migProfileNm": "4g.20gb",
        "migVirtCount": 1,
        "renameByDefaultYn": null,
        "tsDetailId": null,
        "resourceNm": null,
        "resourceReplica": null
      }
    ],
    "inUseStatus": "NOT_IN_USE"
  }
}
```

| Field response | Type | Ghi chú |
|---|---|---|
| `gpuProfileCommon.gpuCount` | Integer | `null` khi Setting Unit = `ALL` (DB trả null, không phải 0) |
| `profileDetailList[].migDetailId` | String | null với TS |
| `profileDetailList[].renameByDefaultYn` | String | null với MIG |
| `profileDetailList[].resourceNm` | String | null với MIG |
| `profileDetailList[].resourceReplica` | Integer | null với MIG |
| `inUseStatus` | String | Enum: `IN_USE`, `NOT_IN_USE`, `FAILED`. `FAILED` xảy ra khi CM trả về node list rỗng (cluster không có node nào), không phải khi CM call lỗi (lỗi CM → ApiException). |

**Logic backend:** 
1. Query DB lấy thông tin master và detail của profile.
2. Gọi CM `node/list` (qua `clusterService.retrieveNodeList`) để đọc label của tất cả node trong cluster. Duyệt label map từng node: nếu có node nào đang gán label MIG/TS khớp với tên profile → trả `IN_USE`; nếu không có node nào khớp → `NOT_IN_USE`.
3. `FAILED` khi node list trả về null hoặc rỗng (cluster chưa có node nào). Nếu CM call throw exception → ApiException được re-throw lên, không trả `FAILED`.

---

#### API 3 — Check Duplicate Profile Name

| | |
|---|---|
| **Method** | `POST` |
| **Endpoint** | `/v1/api/gpu-virtual/profile/duplicate` |
| **Mô tả** | Kiểm tra tên profile đã tồn tại trong cluster chưa. |

**Request Body:**
```json
{
  "clusterId": "HYB016",
  "profileNm": "all-1g.5gb",
  "profileTypeCd": "MIG"
}
```

| Field | Type | Required | Ràng buộc |
|---|---|---|---|
| `clusterId` | String | Y | |
| `profileNm` | String | Y | Tên profile cần kiểm tra |
| `profileTypeCd` | String | Y | Enum: `MIG`, `TS` |

**Response:**
```json
{
  "resultCode": "200",
  "resultMessage": "Success",
  "result": false
}
```

`result = true` → tên đã tồn tại (duplicate); `result = false` → tên chưa dùng (hợp lệ).

**Logic backend:** Đếm record trong `tae_gpu_virt_profile_mgmt` theo `CLUSTER_ID + PROFILE_TYPE_CD + PROFILE_NM + DEL_YN = 'N'`.

---

#### API 4 — Create Profile

| | |
|---|---|
| **Method** | `POST` |
| **Endpoint** | `/v1/api/gpu-virtual/profile/create` |
| **Mô tả** | Tạo mới profile MIG hoặc TS. |

**Request Body — MIG (Setting Unit = ALL):**
```json
{
  "clusterId": "HYB016",
  "profileTypeCd": "MIG",
  "profileNm": "all-1g.5gb",
  "profileDesc": "전체 GPU 5gb 균등 분할",
  "gpuProductCd": "GPUPRODUCT001",
  "gpuMemory": 40,
  "migDevicesTypeCd": "ALL",
  "gpuCount": null,
  "tsMigStrategyCd": null,
  "profileDetailList": [
    {
      "deviceNo": "ALL",
      "migEnabledYn": "Y",
      "migProfileCd": "MIGPROFILE00101",
      "migVirtCount": 7
    }
  ]
}
```

**Request Body — MIG (Setting Unit = INDIVIDUAL):**
```json
{
  "clusterId": "HYB016",
  "profileTypeCd": "MIG",
  "profileNm": "mig-individual-profile_01",
  "profileDesc": "GPU card별 분할 설정",
  "gpuProductCd": "GPUPRODUCT001",
  "gpuMemory": 40,
  "migDevicesTypeCd": "INDIVIDUAL",
  "gpuCount": 4,
  "tsMigStrategyCd": null,
  "profileDetailList": [
    { "deviceNo": "0", "migEnabledYn": "Y", "migProfileCd": "MIGPROFILE00101", "migVirtCount": 7 },
    { "deviceNo": "1", "migEnabledYn": "N", "migProfileCd": null, "migVirtCount": 0 },
    { "deviceNo": "2", "migEnabledYn": "Y", "migProfileCd": "MIGPROFILE00102", "migVirtCount": 4 },
    { "deviceNo": "3", "migEnabledYn": "N", "migProfileCd": null, "migVirtCount": 0 }
  ]
}
```

**Request Body — TS:**
```json
{
  "clusterId": "HYB016",
  "profileTypeCd": "TS",
  "profileNm": "ts-profile-4replicas",
  "profileDesc": "4 replicas time slicing",
  "gpuProductCd": "GPUPRODUCT001",
  "gpuMemory": 40,
  "migDevicesTypeCd": null,
  "gpuCount": null,
  "tsMigStrategyCd": "NONE",
  "profileDetailList": [
    {
      "renameByDefaultYn": "Y",
      "resourceNm": "nvidia.com/gpu.shared",
      "resourceReplica": 4
    }
  ]
}
```

| Field | Type | Required | Ràng buộc |
|---|---|---|---|
| `clusterId` | String | Y | |
| `profileTypeCd` | String | Y | Enum: `MIG`, `TS` |
| `profileNm` | String | Y | Chỉ `a-z`, `0-9`, `-`; maxLength: 128; unique trong scope cluster + type |
| `profileDesc` | String | N | maxLength: 1024 |
| `gpuProductCd` | String | Y | Common code `GPUPRODUCT` |
| `gpuMemory` | Integer | Y | Tự fill từ OPT_CODE_ONE; không cho phép user nhập tự do |
| `migDevicesTypeCd` | String | Y (MIG) / N (TS) | Enum: `ALL`, `INDIVIDUAL` |
| `gpuCount` | Integer | Y khi MIG+INDIVIDUAL | null khi ALL hoặc TS |
| `tsMigStrategyCd` | String | Y (TS) / N (MIG) | Fixed `NONE` với TS; null với MIG |
| `profileDetailList` | Array | Y | Tối thiểu 1 phần tử |
| `profileDetailList[].deviceNo` | String | Y (MIG) | `ALL` hoặc index `0`–`N-1` |
| `profileDetailList[].migEnabledYn` | String | Y (MIG) | Enum: `Y`, `N` |
| `profileDetailList[].migProfileCd` | String | Y khi MIG+Enabled=Y | Common code `MIGPROFILE`; null khi Enabled=N |
| `profileDetailList[].migVirtCount` | Integer | Y khi MIG+Enabled=Y | >= 1; null khi Enabled=N |
| `profileDetailList[].renameByDefaultYn` | String | Y (TS) | Enum: `Y`, `N` |
| `profileDetailList[].resourceNm` | String | Y (TS) | Common code; maxLength: 128 |
| `profileDetailList[].resourceReplica` | Integer | Y (TS) | Range: 2–8 |

**Validation bổ sung:**
- MIG + INDIVIDUAL: phải có đủ `gpuCount` phần tử trong `profileDetailList`, mỗi deviceNo từ `0` đến `gpuCount-1`.
- Gọi API duplicate check trước khi insert.

**Response:**
```json
{
  "resultCode": "200",
  "resultMessage": "Success",
  "result": "10"
}
```
`result` là `profileId` vừa tạo (String).

**Logic backend:** Insert `tae_gpu_virt_profile_mgmt` với `BUILTIN_PROFILE_YN='N'`, `CM_APPLY_YN='N'`, `DEL_YN='N'`; sau đó insert các record detail vào bảng tương ứng.

---

#### API 5 — Update Profile

| | |
|---|---|
| **Method** | `POST` |
| **Endpoint** | `/v1/api/gpu-virtual/profile/update` |
| **Mô tả** | Cập nhật detail của profile (không cho thay đổi Type/GPU Product/Setting Unit). |

**Request Body:**
```json
{
  "clusterId": "HYB016",
  "profileId": "11",
  "profileTypeCd": "MIG",
  "profileDesc": "Mô tả mới",
  "profileDetailList": [
    {
      "deviceNo": "ALL",
      "migEnabledYn": "Y",
      "migProfileCd": "MIGPROFILE00105",
      "migVirtCount": 1,
      "renameByDefaultYn": null,
      "resourceNm": null,
      "resourceReplica": null
    }
  ]
}
```

| Field | Type | Required | Ràng buộc |
|---|---|---|---|
| `clusterId` | String | Y | |
| `profileId` | String | Y | |
| `profileTypeCd` | String | Y | Enum: `MIG`, `TS` |
| `profileDesc` | String | N | maxLength: 1024 |
| `profileDetailList` | Array | Y | Cấu trúc giống Create |

**Điều kiện tiên quyết:** `inUseStatus` của profile phải là `NOT_IN_USE` — nếu `IN_USE`, trả về lỗi. Nếu `FAILED` (cluster không có node), backend **không** block — cho phép update.

> **Lưu ý về `profileNm`:** `UpdateGpuProfileInput` có field `profileNm` và SQL update dùng `COALESCE(:profileNm, PROFILE_NM)` — nghĩa là nếu request gửi kèm `profileNm`, tên profile **sẽ bị đổi**. Backend không tách biệt update tên vs update detail. FE cần quyết định: hoặc luôn gửi tên cũ, hoặc dùng field này để hỗ trợ đổi tên (nhưng phải chạy duplicate check trước).

**Response:**
```json
{
  "resultCode": "200",
  "resultMessage": "Success",
  "result": true
}
```

**Logic backend:** 
1. Gọi CM `node/list` kiểm tra `inUseStatus` → reject nếu `IN_USE`; `FAILED` không bị reject.
2. Update master row: `PROFILE_NM`, `PROFILE_DESC`, `GPU_PRODUCT_CD`, `GPU_MEMORY`, `GPU_COUNT`, `MIG_DEVICES_TYPE_CD`, `TS_MIG_STRATEGY_CD` (tất cả dùng `COALESCE` — null field giữ nguyên giá trị cũ); reset `CM_APPLY_YN = 'N'`, `CM_APPLY_TIME = NULL`.
3. Nếu `profileDetailList` không rỗng: delete toàn bộ detail row cũ theo `PROFILE_ID`, insert detail row mới.
4. Update `LAST_UPD_USER`, `LAST_UPD_TIME`.

---

#### API 6 — Delete Profile

| | |
|---|---|
| **Method** | `POST` |
| **Endpoint** | `/v1/api/gpu-virtual/profile/delete` |
| **Mô tả** | Soft delete profile. |

**Request Body:**
```json
{
  "clusterId": "HYB016",
  "profileId": "11",
  "profileTypeCd": "MIG"
}
```

| Field | Type | Required | Ràng buộc |
|---|---|---|---|
| `clusterId` | String | Y | |
| `profileId` | String | Y | |
| `profileTypeCd` | String | Y | Enum: `MIG`, `TS` |

**Điều kiện tiên quyết:** `inUseStatus` phải là `NOT_IN_USE`. Nếu `IN_USE` → reject. Nếu `FAILED` (cluster không có node) → **không** bị block, vẫn cho phép xoá.

**Response:**
```json
{
  "resultCode": "200",
  "resultMessage": "Success",
  "result": true
}
```

**Logic backend:** Kiểm tra built-in và `inUseStatus` → set `DEL_YN = 'Y'` trong `tae_gpu_virt_profile_mgmt`; đồng thời xoá luôn các record detail trong `tae_gpu_virt_profile_mig_detail` và `tae_gpu_virt_profile_ts_detail` theo `PROFILE_ID`.

---

#### API 7 — Init Built-in Profile Data

| | |
|---|---|
| **Method** | `POST` |
| **Endpoint** | `/v1/api/gpu-virtual/profile/init` |
| **Mô tả** | Seed dữ liệu profile built-in cho cluster. Chỉ gọi được với account `sAdmin`. Idempotent — gọi nhiều lần không lỗi. |

**Request Body:**
```json
{
  "clusterId": "HYB016"
}
```

| Field | Type | Required | Ràng buộc |
|---|---|---|---|
| `clusterId` | String | Y | |

**Response:**
```json
{
  "resultCode": "200",
  "resultMessage": "Success",
  "result": true
}
```

**Logic backend:** Copy bộ built-in profile từ cluster template vào cluster đích; check tồn tại trước khi insert (skip duplicate). Chỉ tạo: MIG kiểu `ALL` (theo từng GPU Product) + 14 profile TS.

---

#### API 8 — List ConfigMap Status

| | |
|---|---|
| **Method** | `POST` |
| **Endpoint** | `/v1/api/gpu-virtual/configmap/list` |
| **Mô tả** | Trả về trạng thái ConfigMap của cluster (MIG + TS) và cờ `updateRequired`. |

**Request Body:**
```json
{
  "clusterId": "HYB016"
}
```

| Field | Type | Required |
|---|---|---|
| `clusterId` | String | Y |

**Response:**
```json
{
  "resultCode": "200",
  "resultMessage": "Success",
  "result": [
    {
      "profileTypeCd": "MIG",
      "configmapNm": "mig-manager-profile-cm",
      "updateRequired": true,
      "lastUpdTime": "2026-01-13 09:47:48"
    },
    {
      "profileTypeCd": "TS",
      "configmapNm": "device-plugin-profile-cm",
      "updateRequired": false,
      "lastUpdTime": "2026-01-13 05:49:58"
    }
  ]
}
```

| Field response | Type | Ghi chú |
|---|---|---|
| `profileTypeCd` | String | `MIG` / `TS` |
| `configmapNm` | String | Tên ConfigMap — CM tự resolve, không đọc từ cluster property |
| `updateRequired` | Boolean | `true` khi `retrieveUpdateRequiredCount > 0` — tức là có profile `DEL_YN='N'` với `CM_APPLY_YN='N'` **hoặc** có profile đã xoá (`DEL_YN='Y'`) mà vẫn còn `CM_APPLY_YN='Y'` (đã push lên CM nhưng chưa được remove khỏi CM) |
| `lastApplyTime` | String | `creationTimestamp` của ConfigMap đọc từ CM — **không phải** MAX `CM_APPLY_TIME` trong DB |

**Logic backend:**
1. Gọi CM `readGpuVirtualConfigmap` để lấy thông tin ConfigMap (tên, data, `creationTimestamp`). Nếu CM trả về null/failed → bỏ qua loại này (không thêm vào result list).
2. Query `retrieveUpdateRequiredCount(clusterId, profileTypeCd)` với điều kiện: `(DEL_YN='N' AND CM_APPLY_YN='N') OR (DEL_YN='Y' AND CM_APPLY_YN='Y')` → count > 0 thì `updateRequired = true`.
3. `lastUpdTime` trong response = `configmap.getCreationTimestamp()` từ CM.
4. Nếu CM không tồn tại (cluster chưa có ConfigMap): type đó không được thêm vào result list → trả về mảng rỗng `[]` hoặc chỉ có 1 entry nếu 1 loại tồn tại.

---

#### API 9 — Get ConfigMap YAML

| | |
|---|---|
| **Method** | `POST` |
| **Endpoint** | `/v1/api/gpu-virtual/configmap/get` |
| **Mô tả** | Lấy raw YAML của ConfigMap hiện tại từ cluster. |

**Request Body:**
```json
{
  "clusterId": "HYB016",
  "profileTypeCd": "MIG",
  "viewType": "current"
}
```

| Field | Type | Required | Ràng buộc |
|---|---|---|---|
| `clusterId` | String | Y | |
| `profileTypeCd` | String | Y | Enum: `MIG`, `TS` |
| `viewType` | String | Y | Enum: `current` (YAML thực tế từ cluster), `expected` (YAML được generate từ DB — preview trước khi ConfigMap Update) |

**Response:**
```json
{
  "resultCode": "200",
  "resultMessage": "Success",
  "result": {
    "profileTypeCd": "MIG",
    "configmapNm": "mig-manager-profile-cm",
    "data": { "config.yaml": "..." },
    "configmapData": "apiVersion: v1\nkind: ConfigMap\n..."
  }
}
```

`result.configmapData` là chuỗi YAML đầy đủ. `result.data` là map key→content bên trong ConfigMap.

**Logic backend:**
- `viewType = current`: gọi `KubernetesClient.readGpuVirtualConfigmap` → trả về YAML thực tế đang chạy trên cluster.
- `viewType = expected`: render YAML từ Freemarker template với toàn bộ profile hiện có trong DB (`DEL_YN='N'`) → trả về bản preview, không push lên cluster. Hữu ích để admin xem trước thay đổi trước khi bấm ConfigMap Update.

---

#### API 10 — Update ConfigMap

| | |
|---|---|
| **Method** | `POST` |
| **Endpoint** | `/v1/api/gpu-virtual/configmap/update` |
| **Mô tả** | Đẩy toàn bộ profile set đã có trong DB lên ConfigMap của cluster. Thao tác **thủ công** — không tự động xảy ra khi CRUD profile. |

**Request Body:**
```json
{
  "clusterId": "HYB016",
  "profileTypeCd": "MIG"
}
```

| Field | Type | Required | Ràng buộc |
|---|---|---|---|
| `clusterId` | String | Y | |
| `profileTypeCd` | String | Y | Enum: `MIG`, `TS` |

**Response:**
```json
{
  "resultCode": "200",
  "resultMessage": "Success",
  "result": true
}
```

**Logic backend:**
1. Query toàn bộ profile `DEL_YN='N'` theo `CLUSTER_ID + PROFILE_TYPE_CD`, lấy kèm MIG detail / TS detail tương ứng.
2. Render YAML ConfigMap từ Freemarker template (`mig-configmap.ftl` hoặc `device-plugin-configmap.ftl`) với dữ liệu DB.
3. Gọi `KubernetesClient.updateGpuVirtualConfigmap(clusterId, profileTypeCd, replaceDataMap)` để replace ConfigMap trên cluster qua CM.
4. Cập nhật `CM_APPLY_YN='Y'`, `CM_APPLY_TIME=NOW()`, `LAST_UPD_TIME=NOW()` cho tất cả profile `CM_APPLY_YN='N'` trong danh sách đã render (chỉ update profile `DEL_YN='N'` — profile đã soft-delete không được update lại `CM_APPLY_YN`).

---

#### API 11 — Get Node GPU Virtualization Status

| | |
|---|---|
| **Method** | `POST` |
| **Endpoint** | `/v1/api/gpu-virtual/node/get` |
| **Mô tả** | Đọc trạng thái GPU virtualization hiện tại của một node, bao gồm pod-status của MIG Manager và Device Plugin. |

**Request Body:**
```json
{
  "clusterId": "HYB016",
  "nodeName": "worker-node-01"
}
```

| Field | Type | Required |
|---|---|---|
| `clusterId` | String | Y |
| `nodeName` | String | Y |

**Response — node chưa cấu hình:**
```json
{
  "resultCode": "200",
  "resultMessage": "Success",
  "result": {
    "gpuVirtualTypeCd": "NONE",
    "profileTypeCd": null,
    "gpuProfileName": null,
    "defaultMigProfileName": "default",
    "defaultTsProfileName": "default",
    "migManagerPhase": "Running",
    "devicePluginPhase": "Running"
  }
}
```

**Response — node đã cấu hình MIG:**
```json
{
  "resultCode": "200",
  "resultMessage": "Success",
  "result": {
    "gpuVirtualTypeCd": "MIG",
    "profileTypeCd": "MIG",
    "gpuProfileName": "all-1g.5gb",
    "defaultMigProfileName": "default",
    "defaultTsProfileName": "default",
    "migManagerPhase": "Running",
    "devicePluginPhase": "Running"
  }
}
```

| Field response | Type | Ghi chú |
|---|---|---|
| `gpuVirtualTypeCd` | String | Enum: `NONE`, `MIG`, `TS`, `MIXED` — suy ra từ label node (xem logic phân loại ở mục Backend) |
| `profileTypeCd` | String | null khi `NONE` hoặc `MIXED` |
| `gpuProfileName` | String | Tên profile đang gán trên label node; null khi `NONE` |
| `gpuProfileId` | String | profileId tra từ DB theo tên profile; null nếu không tìm thấy hoặc `NONE` |
| `defaultMigProfileName` | String | Luôn `"default"` |
| `defaultTsProfileName` | String | Luôn `"default"` |
| `migManagerPhase` | String | Phase của pod MIG Manager (`Running`/`Pending`/`Not Found`/`Unknown`); AWX bổ sung |
| `devicePluginPhase` | String | Phase của pod Device Plugin; AWX bổ sung |

**Logic backend:**
1. Gọi `KubernetesClient.readNodeLabelsByNodeName(clusterId, nodeName)` → đọc label map của node.
2. Đọc 2 label key: `GPU_NODE_LABEL_MIG_CONFIG` (tên profile MIG) và `GPU_NODE_LABEL_DEVICE_PLUGIN_CONFIG` (tên profile TS). Logic phân loại `gpuVirtualTypeCd`:
   - MIG profile ≠ `"default"` **và** TS profile = `GPU_MIXED_TIME_SLICING_PROFILE_NAME` → `MIG`
   - MIG profile = `"default"` **và** TS profile ≠ `"default"` → `TS`
   - MIG profile = `"default"` → `NONE`
   - Còn lại (cả 2 đều non-default, TS không phải mixed) → `MIXED`
3. Gọi `KubernetesClient.readGpuVirtualPodStatus(clusterId, profileTypeCd)` cho cả MIG và TS → lấy phase của pod list. Nếu tất cả pod `Running` → `"Running"`; có pod nào khác → trả phase đó. Nếu pod list rỗng → `"Not Found"`; lỗi → `"Unknown"`.
4. `defaultMigProfileName` và `defaultTsProfileName` luôn trả về chuỗi cố định `"default"`.
5. Response có thêm field `gpuProfileId` (String) — profileId tìm trong DB theo tên profile đang gán.

---

#### API 12 — Apply / Reset GPU Virtualization Setting

| | |
|---|---|
| **Method** | `POST` |
| **Endpoint** | `/v1/api/gpu-virtual/node/apply` |
| **Mô tả** | Gán hoặc reset profile GPU virtualization trên node. UI bắt buộc hiển thị dialog xác nhận trước khi gọi API này. |

**Request Body — Apply profile:**
```json
{
  "clusterId": "HYB016",
  "nodeName": "worker-node-01",
  "profileTypeCd": "MIG",
  "gpuProfileName": "all-1g.5gb",
  "gpuVirtualInitYn": false
}
```

**Request Body — Initialize/Reset:**
```json
{
  "clusterId": "HYB016",
  "nodeName": "worker-node-01",
  "profileTypeCd": "",
  "gpuProfileName": "",
  "gpuVirtualInitYn": true
}
```

| Field | Type | Required | Ràng buộc |
|---|---|---|---|
| `clusterId` | String | Y | |
| `nodeName` | String | Y | |
| `profileTypeCd` | String | Y khi Apply | Enum: `MIG`, `TS`; có thể `""` khi Reset |
| `gpuProfileName` | String | Y khi Apply | Tên profile; có thể `""` khi Reset |
| `gpuVirtualInitYn` | Boolean | Y | `true` = Initialize/Reset; `false` = Apply |

**Response:**
```json
{
  "resultCode": "200",
  "resultMessage": "Success",
  "result": true
}
```

**Logic backend:**
- **Apply MIG (`gpuVirtualInitYn = false`, `profileTypeCd = MIG`):** set label `GPU_NODE_LABEL_DEVICE_PLUGIN_CONFIG = GPU_MIXED_TIME_SLICING_PROFILE_NAME` trước, sau đó set label `GPU_NODE_LABEL_MIG_CONFIG = gpuProfileName`. Gọi 2 lần `KubernetesClient.updateNodeLabel`. **Không có check IN_USE** — gọi thẳng CM.
- **Apply TS (`gpuVirtualInitYn = false`, `profileTypeCd = TS`):** chỉ set label `GPU_NODE_LABEL_DEVICE_PLUGIN_CONFIG = gpuProfileName`. 1 lần gọi CM. Label MIG không bị thay đổi.
- **Initialize/Reset (`gpuVirtualInitYn = true`):** set cả `GPU_NODE_LABEL_MIG_CONFIG = "default"` và `GPU_NODE_LABEL_DEVICE_PLUGIN_CONFIG = "default"`. 2 lần gọi CM. Không gỡ label, chỉ đưa về `default`.
- **Không có server-side IN_USE guard** — backend apply ngay không kiểm tra trạng thái node hay profile. Nếu cần guard này, phải implement thêm.

---

#### API 13 — Get GPU Resource Type Assigned Environments

| | |
|---|---|
| **Method** | `POST` |
| **Endpoint** | `/v1/api/gpu-virtual/node/environments` |
| **Mô tả** | Lấy danh sách environment đang gắn với GPU resource của node. |

**Request Body:**
```json
{
  "clusterId": "HYB016",
  "nodeName": "worker-node-01",
  "includeUnassigned": false
}
```

| Field | Type | Required | Ràng buộc |
|---|---|---|---|
| `clusterId` | String | Y | |
| `nodeName` | String | Y | |
| `includeUnassigned` | Boolean | Y | `false` = loại trừ unassigned; `true` = gồm cả env dùng Auto |

**Response:**
```json
{
  "resultCode": "200",
  "resultMessage": "Success",
  "result": [
    {
      "envId": "ENV001",
      "envNm": "분석 환경 01",
      "envTypeCd": "ANALYSIS",
      "gpuResourceType": "nvidia.com/mig-1g.5gb",
      "gpuCount": 1,
      "projectNm": "Project A",
      "userNm": "홍길동",
      "statusCd": "RUNNING"
    }
  ]
}
```

| Field response | Type | Ghi chú |
|---|---|---|
| `envId` | String | ID environment |
| `envNm` | String | Tên environment |
| `envTypeCd` | String | Enum: `ANALYSIS`, `INFERENCE`, `TRAINING` |
| `gpuResourceType` | String | VD: `nvidia.com/gpu`, `nvidia.com/gpu.shared`, `nvidia.com/mig-1g.5gb` |
| `gpuCount` | Integer | Số GPU unit đang dùng |
| `statusCd` | String | Trạng thái environment |

**Logic backend:** Query DB tìm environment gắn với GPU của node. `includeUnassigned = true` → thêm env dùng `Auto` (không gắn cứng GPU cụ thể) vào kết quả.

---

### 3.3. Tác động UI

**Popup cấp Cluster — "GPU Virtualization Profile Management":**
- Thanh filter: Type, Profile Name, GPU Product, Built-in, Apply Status.
- Bảng kết quả: Type, Profile Name, GPU Product, Setting Unit, Setting Information (biểu thức ngắn), Built-in, Last Modifier/Date, Apply Status, Apply Date.
- Nút `Create` và `ConfigMap Update`.
- Màu nút `ConfigMap Update` thay đổi khi `updateRequired = true`.
- Nút `Create Initial Data` chỉ hiện với account `sAdmin`.

**Popup Create/Edit Profile:**
- Basic Info: Profile Name, Description, Type (lock), GPU Product, GPU Memory (tự fill, read-only).
- MIG: Setting Unit (lock sau khi tạo), GPU Card Count (chỉ khi INDIVIDUAL), bảng per-card (Activation + kính lúp MIG Profile).
- TS: `replicas` (2–8), toggle `renameByDefault`. Không có trường MIG Strategy (ẩn hoàn toàn).

**Popup Profile Detail:** layout giống Create, mở read-only. Nút Edit/Delete chỉ bật khi không built-in và `NOT_IN_USE`.

**Popup cấp Node — "GPU Virtualization Setting":**
- Basic Info: Node Name, GPU Product, GPU Count, MIG Status, MIG Type, Time Slice Type, `migManagerPhase`, `devicePluginPhase`.
- Bảng GPU Resource Status: resource type → allocatable/allocated.
- GPU Profile Setting: ô nhập profile + nút kính lúp, nút Reset.
- Nút `GPU Resource Type Assigned Environment`, `Status Update`, `Update` (trigger Apply).
- Trạng thái hiển thị đèn giao thông: xám (trước khi đổi) → xanh dương (đang đổi) → xanh lá (hoàn tất) → đỏ (lỗi).
- Toàn bộ label/message có bản dịch KO + EN.

---

## 4. Quyết định kiến trúc

**Route qua Cluster-manager:** Mọi lời gọi tới K8s đi qua CM — giữ portal không phải xử lý K8s client/credential, đúng kiến trúc AWX hiện tại. Hệ quả trực tiếp: không có cluster property `MIG_CONFIGMAP_NM` / `DEVICE_PLUGIN_CONFIGMAP_NM` trong portal; request gửi CM chỉ mang `profileType`.

**Tách ConfigMap push khỏi CRUD profile:** Sửa danh mục DB thì rẻ và thường xuyên; đẩy lên ConfigMap thật là hành động cố ý và thủ công — tránh admin vô tình làm mất ổn định workload GPU đang chạy giữa lúc đang chỉnh profile.

**Ràng buộc MIG/TS loại trừ nhau trên 1 node:** Tránh cả 1 lớp xung đột NVIDIA device-plugin. Khi chuyển MIG↔TS, backend chỉ update đúng label liên quan; UI hiển thị đủ ngữ cảnh để admin tự quyết an toàn.

**Profile `default` không nằm trong DB:** Tồn tại trong ConfigMap template đi kèm khi cài GPU Operator. Đảm bảo luôn có phương án fallback an toàn kể cả khi danh mục profile trong DB rỗng.

**Bổ sung `migManagerPhase`/`devicePluginPhase`:** Vượt ngoài baseline MLDL — AWX build sẵn từ đầu qua 1 CM API mới (`gpu-virtual/pod-status/list`). Admin cần thông tin này để xác nhận Apply đã thực sự có hiệu lực trên node.

---

## 5. Giới hạn

- Chỉ hỗ trợ cluster on-premise có cài NVIDIA GPU Operator (không áp dụng cho managed/scalable cloud Kubernetes).
- Yêu cầu Cluster-manager phiên bản đích phải có sẵn 3 API mới: `gpu-virtual/configmap GET`, `gpu-virtual/configmap/update POST`, `gpu-virtual/pod-status/list GET`.
- Số replica TS tối đa là 8.
- Chỉ profile MIG kiểu `ALL` mới được đánh dấu built-in.
- ConfigMap không bao giờ tự động cập nhật — admin phải bấm "ConfigMap Update" rõ ràng.
- Không hỗ trợ cấu hình đồng thời MIG + TS trên cùng 1 node.

---

## 6. Cần cân nhắc thêm

**Migration environment cũ:** Environment được tạo trước khi có tính năng này có thể dùng `nvidia.com/gpu` thô — cần xác nhận AWX có environment kiểu này không và nếu có thì cần đường hiển thị/migration riêng.

**Phụ thuộc provisioning cluster:** Cluster phải có sẵn ConfigMap GPU mặc định (tạo lúc cài GPU Operator) thì chức năng ConfigMap của portal mới có ý nghĩa — phối hợp với team infra khi rollout site mới.

**Quirk môi trường test:** MLDL từng ghi nhận MIG không có hiệu lực khi chỉ áp qua Node label trực tiếp — chỉ hoạt động khi gán qua Node Pool. Cần xác nhận vấn đề này không lặp lại trên cluster do CM quản lý trước release.

**History/audit:** Optional theo requirement gốc — scope chờ PM chốt.

**Concurrency:** 2 admin cùng sửa 1 profile — quyết định dùng optimistic lock (`LAST_UPD_TIME` mismatch) hay last-write-wins.

---

## 7. Tham chiếu

- Requirement gốc (MLDL): "[New] Added GPU virtualization settings feature" — Im Seung-ah, Manager/AI Platform Innovation Team; cập nhật 2026-03-16.
- CM API design (mới, cho AWX): https://wire.lgcns.com/confluence/spaces/BDP/pages/1568154720
- Init data tham chiếu: `mldl v3.23_initall_data.sql` (3 bảng `tae_gpu_virt_profile_mgmt`, `tae_gpu_virt_profile_mig_detail`, `tae_gpu_virt_profile_ts_detail`).

---

## Open Questions

| # | Câu hỏi | Raised By | Status |
|---|---|---|---|
| 1 | Contract CM `node/update` — 1 lần gọi có support chuyển đổi label MIG↔TS atomic không, hay portal cần gọi 2 lần (unset type cũ rồi set type mới)? | Dev | Open |
| 2 | AWX lấy ConfigMap template `default` (MIG + TS) từ đâu — bundle sẵn trong script provisioning cluster, hay Cluster-manager tự ship mặc định? | Dev | Open |
| 3 | History/audit log cho thay đổi profile có nằm trong scope ticket này không, hay defer? | Dev | Open |
| 4 | AWX hiện có environment nào đang dùng `nvidia.com/gpu` thô (tạo trước khi có GPU virtualization) cần đường migration/hiển thị riêng khi release không? | Dev | Open |
| 5 | Quirk MIG không có hiệu lực khi chỉ áp qua Node label trực tiếp (MLDL test ghi nhận) có lặp lại trên cluster AWX/CM không? Cần test riêng trước release. | Dev | Open |
| 6 | Cơ chế detect `inUseStatus` qua CM `node/list` có phân biệt tin cậy `NOT_IN_USE` và `FAILED` không? (False negative → khoá nhầm admin không cho sửa.) | Dev | Open |
