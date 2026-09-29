# R26025 — Requirement Analysis (VI)

## 1. Overview

### 1.1. Applicable Versions

- admin-be sprint hiện tại; FE Admin Portal AWX.
- k8s stack: NVIDIA GPU Operator ≥ v23.6 (MIG-Manager + Device Plugin).

### 1.2. Summary

| Actual | Expected | Solution |
|---|---|---|
| SAU chưa có UI cấu hình GPU virtualization. Chia GPU thủ công qua SSH sửa ConfigMap + node label → dễ sai, không audit. | 1 UI thống nhất để tạo/sửa/xoá profile MIG/TS, preview YAML, apply lên ConfigMap và node label. | Cung cấp module `gpuvirtual` trong Admin Portal. Backend chịu trách nhiệm CRUD profile trong DB + render YAML ConfigMap + gọi Cluster-Manager để thao tác trên k8s (update ConfigMap + set node label). |

## 2. Requirements

- **[R1]** SAU quản lý Profile MIG/TS: tạo, sửa, xoá, khởi tạo built-in. Tên profile unique trong 1 cluster + type.
- **[R2]** SAU xem YAML `current` / `expected` và apply xuống ConfigMap NVIDIA GPU Operator (`mig-manager-profile-cm`, `device-plugin-profile-cm`).
- **[R3]** SAU chọn 1 GPU node → apply profile (MIG hoặc TS) → NVIDIA GPU Operator set label `nvidia.com/mig.config` + `nvidia.com/device-plugin.config`. Có option Reset về default.
- **[R4]** SAU xem trạng thái GPU virtualization của node: NONE / MIG / TS / MIXED + tên profile + phase pod mig-manager / device-plugin.
- **[R5]** SAU tra env AI-Platform (AE/IS/SC/IW) đang dùng GPU trên 1 node trước khi reset/switch.

## 3. Mechanism Analysis

### 3.1. Infra Prerequisites (BẮT BUỘC trước khi enable feature)

Trạng thái infra phải sẵn sàng, thiếu 1 thứ là feature không hoạt động:

| Thành phần | Trạng thái yêu cầu | Cách check |
|---|---|---|
| GPU node vật lý | Ít nhất 1 node có card NVIDIA. Test MIG cần A100/A30/H100/H200. TS chạy được trên T4/V100/RTX. | `kubectl describe node <name> \| grep nvidia.com/gpu` |
| NVIDIA GPU Operator | Đã cài trong namespace `gpu-operator`, các DaemonSet Running | `kubectl get pods -n gpu-operator` |
| ConfigMap `mig-manager-profile-cm` | Đã pre-provision. Chưa có → API update sẽ fail (chỉ replace, không create) | `kubectl get cm mig-manager-profile-cm -n gpu-operator` |
| ConfigMap `device-plugin-profile-cm` | Đã pre-provision | `kubectl get cm device-plugin-profile-cm -n gpu-operator` |
| Cluster-Manager (CM) API `/v1/api/k8s/gpu-virtual/*` | CM đã build + deploy, tất cả node k8s reachable qua CM | Curl CM health endpoint |
| Init data `tbl_cmn_code` | 4 code_type `TSMIGSTR` / `MIGPROFILE` / `MIGDEVICESTP` / `GPUPRODUCT` có row (đặc biệt `TSMIGSTR` code_value phải lowercase: none/single/mixed) | `SELECT code_type, code_id, code_value FROM tbl_cmn_code WHERE code_type IN (...)` |

### 3.2. DB Impact

#### 3.2.1. DDL

Thêm mới 3 bảng vào DB `awx_portal`:

**Bảng 1: `tae_gpu_virt_profile_mgmt`** — master profile MIG/TS

| Column | Data Type | PK | Nullable | Note |
|---|---|---|---|---|
| PROFILE_ID | BIGINT | Y | NOT NULL | AUTO_INCREMENT |
| CLUSTER_ID | VARCHAR(64) | | NOT NULL | FK logic → `tae_cluster_mgmt.CLUSTER_ID` |
| PROFILE_TYPE_CD | VARCHAR(32) | | NOT NULL | Enum: MIG / TS |
| PROFILE_NM | VARCHAR(128) | | NOT NULL | Unique trong cùng cluster + type |
| PROFILE_DESC | VARCHAR(1024) | | NULL | |
| GPU_PRODUCT_CD | VARCHAR(32) | | NULL | FK logic → `tbl_cmn_code` (code_type=GPUPRODUCT) |
| GPU_MEMORY | INT | | NULL | Đơn vị GB |
| GPU_COUNT | INT | | NULL | Số card GPU, dùng cho MIG INDIVIDUAL |
| MIG_DEVICES_TYPE_CD | VARCHAR(32) | | NULL | Enum: ALL / INDIVIDUAL. Chỉ dùng khi PROFILE_TYPE_CD=MIG |
| TS_MIG_STRATEGY_CD | VARCHAR(32) | | NULL | Enum: NONE / SINGLE / MIXED. Chỉ dùng khi PROFILE_TYPE_CD=TS |
| BUILTIN_PROFILE_YN | CHAR(1) | | NOT NULL | Default 'N'. Y=không cho sửa/xoá |
| CM_APPLY_YN | CHAR(1) | | NOT NULL | Default 'N'. Y=đã apply xuống ConfigMap |
| CM_APPLY_TIME | DATETIME | | NULL | Thời điểm apply thành công |
| DEL_YN | CHAR(1) | | NOT NULL | Default 'N'. Soft-delete flag |
| FIRST_REG_USER | VARCHAR(64) | | NOT NULL | Audit |
| FIRST_REG_TIME | DATETIME | | NOT NULL | Audit |
| LAST_UPD_USER | VARCHAR(64) | | NULL | Audit |
| LAST_UPD_TIME | DATETIME | | NULL | Audit |

**Bảng 2: `tae_gpu_virt_profile_mig_detail`** — detail cho MIG profile (n row / profile)

| Column | Data Type | PK | Nullable | Note |
|---|---|---|---|---|
| MIG_DETAIL_ID | BIGINT | Y | NOT NULL | AUTO_INCREMENT |
| PROFILE_ID | BIGINT | | NOT NULL | FK → `tae_gpu_virt_profile_mgmt.PROFILE_ID` |
| DEVICE_NO | VARCHAR(10) | | NOT NULL | Số thứ tự card (0, 1, 2...) hoặc "ALL" khi INDIVIDUAL |
| MIG_ENABLED_YN | CHAR(1) | | NOT NULL | Default 'Y' |
| MIG_PROFILE_CD | VARCHAR(32) | | NULL | FK logic → `tbl_cmn_code` (code_type=MIGPROFILE) |
| MIG_VIRT_COUNT | INT | | NULL | Số MIG instance của profile này |
| FIRST_REG_USER | VARCHAR(64) | | NOT NULL | Audit |
| FIRST_REG_TIME | DATETIME | | NOT NULL | Audit |
| LAST_UPD_USER | VARCHAR(64) | | NULL | Audit |
| LAST_UPD_TIME | DATETIME | | NULL | Audit |

**Bảng 3: `tae_gpu_virt_profile_ts_detail`** — detail cho TS profile (1 row / profile)

| Column | Data Type | PK | Nullable | Note |
|---|---|---|---|---|
| TS_DETAIL_ID | BIGINT | Y | NOT NULL | AUTO_INCREMENT |
| PROFILE_ID | BIGINT | | NOT NULL | FK → `tae_gpu_virt_profile_mgmt.PROFILE_ID` |
| RENAME_BY_DEFAULT_YN | CHAR(1) | | NULL | Y → resource `nvidia.com/gpu.shared`, N → `nvidia.com/gpu` |
| RESOURCE_NM | VARCHAR(128) | | NULL | Tên resource k8s |
| RESOURCE_REPLICA | INT | | NULL | Số replica time-slicing (2..8) |
| FIRST_REG_USER | VARCHAR(64) | | NOT NULL | Audit |
| FIRST_REG_TIME | DATETIME | | NOT NULL | Audit |
| LAST_UPD_USER | VARCHAR(64) | | NULL | Audit |
| LAST_UPD_TIME | DATETIME | | NULL | Audit |

#### 3.2.2. Init Data

_(để trống — sẽ viết sau)_

### 3.3. API Impact

#### 3.3.1. Profile & ConfigMap

**1. `POST /v1/api/gpu-virtual/configmap/list`** — List ConfigMap MIG + TS

_Request:_

| Field | Type | Constraint |
|---|---|---|
| clusterId | String | NotBlank |

_Response `data`:_ `List<{profileTypeCd:String, configmapNm:String, updateRequired:Boolean, lastUpdTime:String}>`

---

**2. `POST /v1/api/gpu-virtual/configmap/get`** — Xem YAML ConfigMap (current hoặc expected)

_Request:_

| Field | Type | Constraint |
|---|---|---|
| clusterId | String | NotBlank |
| configmapNm | String | NotBlank |
| profileTypeCd | String | NotBlank, Pattern `^(MIG\|TS)$` |
| viewType | String | Pattern `^(current\|expected)?$` |

_Response `data`:_ `String` (YAML content)

---

**3. `POST /v1/api/gpu-virtual/configmap/update`** — Đẩy expected YAML xuống k8s + set `cm_apply_yn=Y`

_Request:_

| Field | Type | Constraint |
|---|---|---|
| clusterId | String | NotBlank |
| configmapNm | String | NotBlank |
| profileTypeCd | String | NotBlank, Pattern `^(MIG\|TS)$` |

_Response `data`:_ `Boolean`

---

**4. `POST /v1/api/gpu-virtual/profile/list`** — List profile phân trang

_Request:_

| Field | Type | Constraint |
|---|---|---|
| clusterId | String | NotBlank |
| profileTypeCd | String | Pattern `^(MIG\|TS)?$` |
| gpuProductCd | String | Optional |
| profileNm | String | Optional (LIKE search) |
| builtinProfileYn | String | Pattern `^[YN]?$` |
| configmapApplyYn | String | Pattern `^[YN]?$` |
| migDevicesTypeCd | String | Pattern `^(ALL\|INDIVIDUAL)?$` |
| page | int | ≥ 1 |
| sortNum | int | ≥ 1 |

_Response `data`:_ `Page<{profileId:String, profileNm, profileTypeCd, gpuProductCd, gpuProductNm, migDevicesTypeCd, migDeviceTypeNm, tsMigStrategyCd, tsMigStrategyNm, builtinProfileYn, configmapApplyYn, configmapApplyTime:String, migProfileExprList:String, lastUpdUserNm, lastUpdTime:String}>`

---

**5. `POST /v1/api/gpu-virtual/profile/get`** — Xem detail 1 profile

_Request:_

| Field | Type | Constraint |
|---|---|---|
| clusterId | String | NotBlank |
| profileId | String | NotBlank |
| profileTypeCd | String | NotBlank, Pattern `^(MIG\|TS)$` |

_Response `data`:_

```
{
  gpuProfileCommon: {profileId, profileTypeCd, profileNm, profileDesc, gpuProductCd, gpuMemory:String, gpuCount:Integer, migDevicesTypeCd, builtinProfileYn},
  profileDetailList: [{migDetailId, deviceNo, migEnabledYn, migProfileCd, migProfileNm, migVirtCount, renameByDefaultYn, tsDetailId, resourceNm, resourceReplica:String}],
  inUseStatus: NOT_IN_USE | IN_USE | FAILED
}
```

---

**6. `POST /v1/api/gpu-virtual/profile/duplicate`** — Check trùng tên

_Request:_

| Field | Type | Constraint |
|---|---|---|
| clusterId | String | NotBlank |
| profileNm | String | NotBlank, Size(max=128) |
| profileTypeCd | String | NotBlank, Pattern `^(MIG\|TS)$` |

_Response `data`:_ `Boolean` (true = đã tồn tại)

---

**7. `POST /v1/api/gpu-virtual/profile/create`** — Tạo profile mới

_Request:_

| Field | Type | Constraint |
|---|---|---|
| clusterId | String | NotBlank |
| profileTypeCd | String | NotBlank, Pattern `^(MIG\|TS)$` |
| profileNm | String | NotBlank, Size(max=128) |
| profileDesc | String | Size(max=1024) |
| gpuProductCd | String | Size(max=32) |
| gpuMemory | String | Numeric |
| gpuCount | Integer | ≥ 1 |
| migDevicesTypeCd | String | Pattern `^(ALL\|INDIVIDUAL)?$` |
| tsMigStrategyCd | String | Optional |
| profileDetailList | List | NotNull, size ≥ 1 |
| profileDetailList[].deviceNo | String | NotBlank, Size(max=10) |
| profileDetailList[].migEnabledYn | String | Pattern `^[YN]?$` |
| profileDetailList[].migProfileCd | String | Size(max=32) |
| profileDetailList[].migVirtCount | Integer | ≥ 1 |
| profileDetailList[].renameByDefaultYn | String | Pattern `^[YN]?$` |
| profileDetailList[].resourceNm | String | Size(max=128) |
| profileDetailList[].resourceReplica | String | 2..8 |

_Response `data`:_ `String` (profileId mới)

---

**8. `POST /v1/api/gpu-virtual/profile/update`** — Cập nhật profile

_Request:_ giống create + `profileId` (String, NotBlank).

_Response `data`:_ `Boolean`

---

**9. `POST /v1/api/gpu-virtual/profile/delete`** — Soft-delete profile

_Request:_

| Field | Type | Constraint |
|---|---|---|
| clusterId | String | NotBlank |
| profileId | String | NotBlank |

_Response `data`:_ `Boolean`

---

**10. `POST /v1/api/gpu-virtual/profile/init`** — Seed built-in profile cho cluster mới

_Request:_

| Field | Type | Constraint |
|---|---|---|
| clusterId | String | NotBlank |

_Response `data`:_ `Boolean`

#### 3.3.2. Node Setting

**11. `POST /v1/api/gpu-virtual/node/apply`** — Apply profile lên node hoặc reset

_Request:_

| Field | Type | Constraint |
|---|---|---|
| clusterId | String | NotBlank |
| nodeName | String | NotBlank |
| profileTypeCd | String | Pattern `^(MIG\|TS)?$`. Bỏ qua khi `gpuVirtualInitYn=true` |
| gpuProfileName | String | Bỏ qua khi `gpuVirtualInitYn=true` |
| gpuVirtualInitYn | Boolean | true = reset về default |

_Response `data`:_ `Boolean`

---

**12. `POST /v1/api/gpu-virtual/node/get`** — Xem trạng thái GPU virtualization của node

_Request:_

| Field | Type | Constraint |
|---|---|---|
| clusterId | String | NotBlank |
| nodeName | String | NotBlank |

_Response `data`:_

```
{
  gpuVirtualTypeCd: NONE | MIG | TS | MIXED,
  profileTypeCd: MIG | TS | null,
  gpuProfileName: String,
  gpuProfileId: String,
  defaultMigProfileName: "default",
  defaultTsProfileName: "default",
  migManagerPhase: Running | Not Found | Unknown | <other>,
  devicePluginPhase: Running | Not Found | Unknown | <other>
}
```

---

**13. `POST /v1/api/gpu-virtual/node/environments`** — Tra env AI đang dùng GPU trên node

_Request:_

| Field | Type | Constraint |
|---|---|---|
| clusterId | String | NotBlank |
| nodeName | String | NotBlank |
| paramType | String | NotBlank (VD: GPU_RESOURCE_TYPE) |
| paramValueList | List<String> | NotNull, size ≥ 1 |
| envTypeCode | String | Pattern `^(AE\|IS\|SC\|IW)?$` (rỗng = tất cả) |
| includeAuto | boolean | true = include env không pin cứng hostname |
| projectId | String | Optional filter |
| ownerId | String | Optional filter |
| statusCode | String | Optional filter |
| page | int | ≥ 1 |
| sortNum | int | ≥ 1 |

_Response `data`:_ `Page<{envTypeCode, envTypeName, envId, envName, projectId, projectNm, clusterId, clusterName, ownerId, ownerName, statusCode, reqStatusCode, createTime:String, paramVal, hostname}>`

### 3.4. UI Impact

_(để trống — sẽ viết sau)_

## 4. Architecture Decision

- **JPA + native query**: complex query (join tbl_cmn_code, UNION ALL 4 nguồn env AE/IS/SC/IW) dùng `@Query(nativeQuery=true)` + `Tuple` để 1-1 với SQL viết tay. Simple CRUD dùng JPA derived query.
- **Không thao tác k8s trực tiếp**: admin-be không import k8s client SDK. Mọi thao tác k8s (read/update ConfigMap, update node label, list pod status) đi qua Cluster-Manager API `/v1/api/k8s/gpu-virtual/*`.
- **POST + `@RequestBody` cho mọi endpoint**: theo convention admin-be, không dùng path variable / query string.
- **Gộp list + count → `Page<T>`**: FE chỉ cần 1 API call cho list phân trang.
- **FreeMarker render YAML**: dùng 2 template `.ftl` (mig-configmap.ftl, device-plugin-configmap.ftl) đặt ở `src/main/resources/gpuprofile/` để build YAML ConfigMap, không nối chuỗi Java.
- **1 entity + `@Transient`**: dùng `GpuVirtualProfileMgmt` cho cả search param, insert param, và result mapping. Field JOIN từ query (`gpuProductNm`, `tsMigStrategyNm`, ...) khai `@Transient`.
- **Soft-delete profile mgmt, hard-delete detail**: khi delete 1 profile, row `_mgmt` set `del_yn='Y'`, row trong 2 bảng detail (`_mig_detail`, `_ts_detail`) hard-delete để tránh rác.
- **`inUseStatus` compute runtime**: khi get profile detail, compare label của tất cả node trong cluster với `profile_nm` để phát hiện profile đang được apply.

## 5. Restrictions

- Chỉ role `SAU` truy cập được (`@PreAuthorize`).
- MIG chỉ hoạt động thực trên card A100/A30/H100/H200. Card khác apply MIG label sẽ "success" ở tầng label nhưng `migManagerPhase` sẽ fail.
- 1 node — 1 state (NONE/MIG/TS). NVIDIA device plugin chỉ đăng ký 1 loại resource cho scheduler tại 1 thời điểm.
- Built-in profile (`builtin_profile_yn='Y'`) không xoá/sửa được.
- Profile đang in-use (áp dụng lên ≥1 node) không xoá được.
- `/configmap/update` là REPLACE-ALL: ghi đè toàn bộ ConfigMap trên k8s bằng expected YAML. Sửa tay ConfigMap ngoài luồng sẽ mất.
- `/node/environments` chỉ dựa vào DB metadata, KHÔNG query k8s runtime → không phản ánh 100% pod thực tế đang chạy.

## 6. Further Considerations

- **Race MIXED state**: `applyGpuProfileToNode` chạy 2 lệnh update label tuần tự → không atomic. Nếu step 2 fail hoặc query state ở khoảng giữa → node kẹt state MIXED. Best practice: FE luôn Reset trước khi switch MIG↔TS. Fix triệt để cần CM support patch 2 label atomic trong 1 API call.
- **N+1 query trong render ConfigMap**: `buildConfigmapRenderResult` loop từng profileId để fetch detail. OK với <20 profile; nếu lên tới 100+ cần optimize thành `WHERE profile_id IN (...)`.
- **Pod status cluster-wide, không per-node**: `retrievePodStatusByProfileType` trả worst phase của mig-manager/device-plugin trên toàn cluster, không phản ánh phase riêng của 1 node cụ thể.
- **`tsMigStrategyCd` phụ thuộc init data `tbl_cmn_code`**: query resolve code → display name qua `tbl_cmn_code TSMIGSTR`. Thiếu row nào → YAML render sai.

## 7. References

- CM API doc: WIRE-Wiki `/v1/api/k8s/gpu-virtual/*`
- NVIDIA: [MIG User Guide](https://docs.nvidia.com/datacenter/tesla/mig-user-guide/) · [GPU Operator](https://docs.nvidia.com/datacenter/cloud-native/gpu-operator/latest/) · [Device Plugin Time-Slicing](https://github.com/NVIDIA/k8s-device-plugin#shared-access-to-gpus)
- Tài liệu nội bộ: `R26025_infra_flow_vi.md`, `R26025_e2e_flow_overview.md`, `R26025_implementation_summary.md`, `R26025_error_message_keys.md`, `R26025_postman_collection.json`, `R26025_TC.xlsx`.

## 8. Other

- Dependency mới: `org.freemarker:freemarker:2.3.32` trong `build.gradle` + exclude `FreeMarkerAutoConfiguration` trong `application.yml`.
- Cluster + node test cố định: **GEN003**, node **cns-bmai-07**.

---

## Open Questions

| # | Question | Raised By | Status |
|---|---|---|---|
| 1 | 2 label `nvidia.com/mig.config` + `nvidia.com/device-plugin.config` có khớp tài liệu gốc (đang nhắc `awx.node.gpu.type`/`awx.node.gpu.count`)? | Dev | Open — chờ PM/infra |
| 2 | CM có API patch atomic 2 label không (fix race MIXED)? | Dev | Open — chờ CM team |
| 3 | ConfigMap `mig-manager-profile-cm` + `device-plugin-profile-cm` có pre-provision cho mọi cluster mới không? Nếu không, cần API tạo mới. | Dev | Open — chờ infra |
| 4 | Nhánh IW của `/node/environments` cần join `tae_inference_schedule_mgmt` lấy STATUS_CODE — bảng có trên DB AWX không? | Dev | Open — verify DB |
| 5 | 10 message key mới có bản dịch chính thức từ PM chưa? | Dev | Open — chờ PM approve |
