# R26025 — Feature Design: GPU Virtualization Configuration

## 1. Overview

### 1.1. Applicable Version
AWX v3.x. Ported from DAP MLDL v3.23.

### 1.2. Summary

**Actual:** The admin portal has no screen for managing GPU virtualization. Admin/DevOps must SSH into the cluster, manually write ConfigMap YAML, and run `kubectl label` to assign profiles to nodes — there is no way to check "what profile is this node running?" or "is this profile still in use?". Accidentally editing or deleting a profile that is in use silently kills workloads on that node.

**Expected:** Admins perform all operations through the UI portal without needing kubectl. Two main screens:
- **GPU Virtualization Profile Management** (cluster-level): create/edit/delete MIG or Time-Slicing profiles, with a separate **ConfigMap Update** button that is triggered manually.
- **GPU Virtualization Setting** (node-level): select a profile, Apply, or Initialize/Reset to `default`, with real-time GPU pod status display.

**Solution:** Add a `business/cluster/gpu-virtual` module to admin-be with 3 new DB tables and 13 APIs under `POST /v1/api/gpu-virtual/**`. Key difference from the original MLDL: AWX routes all cluster calls through the **Cluster-manager (CM)** — the portal does not call K8s directly and does not store ConfigMap names as cluster properties. CM resolves ConfigMap names internally; requests sent to CM only need `profileType`.

| | MLDL (origin) | AWX (implementation) |
|---|---|---|
| K8s calls | Direct | Via Cluster-manager |
| ConfigMap name | Stored as cluster property | CM resolves internally, no property needed |
| Pod status | Not available | Added `migManagerPhase`/`devicePluginPhase` |

---

## 2. Requirements

### 2.1 GPU Virtualization Profile Management (Cluster-level)

**Menu location:** Admin Service → Cluster/System → Cluster → (More) → GPU Virtualization Profile Management

| Feature | Description |
|---|---|
| Profile list | List/search with filters: Type (MIG/TS), Profile Name, GPU Product, Built-in (Y/N), Apply Status (Y/N). |
| Create profile | Enter profile info (MIG or TS), saved to DB with `CM_APPLY_YN = 'N'`. |
| View detail | Detail popup; fields disabled according to in-use rules. |
| Edit profile | Only allowed when `inUseStatus = NOT_IN_USE`. |
| Delete profile | Soft delete; only allowed when `inUseStatus = NOT_IN_USE`. |
| Duplicate name check | Before create/update, scoped by `clusterId + profileTypeCd`. |
| Create initial data | Seed built-in profiles for a cluster; idempotent; only visible to `sAdmin` account. |
| ConfigMap Update | Manual, separate from CRUD — admin must explicitly click after modifying profiles. |
| View ConfigMap YAML | Raw YAML viewer from the actual cluster. |

**Detail popup disable rules:**

| Profile state | Rule |
|---|---|
| Built-in | All fields disabled. No Edit/Delete buttons. |
| Not built-in, not in use | Locked: Type, GPU Memory, Built-in, Setting Unit. Enabled: Edit, Delete. |
| Not built-in, in use (`IN_USE`) | All fields disabled. No Edit/Delete buttons. Backend rejects update/delete when `IN_USE`. |
| Not built-in, `FAILED` state (cluster has no nodes) | All fields disabled on UI. **Backend does NOT block** — `validateProfile()` only rejects `IN_USE`, not `FAILED`; profile can still be edited/deleted. |

**MIG profile — configuration detail:**
- `Setting Unit = ALL`: one slice pattern applied to all GPU cards on the node (e.g. `1g.5gb × 7`). Only `ALL`-type profiles can be marked as built-in.
- `Setting Unit = INDIVIDUAL`: admin specifies GPU Card Count and configures each card index (0..N-1) — every card must be explicitly set (Activate/Deactivate); if Activated, a MIG slice profile must be selected. **Required validation:** all cards must be configured before saving.
- `GPU Product` auto-fills `GPU Memory` from `OPT_CODE_ONE` in the common code table.
- **Profile Name:** lowercase letters (`a-z`), digits (`0-9`), and hyphens (`-`) only.

**TS profile — configuration detail:**
- Only configures `replicas` (range: 2–8) and the `renameByDefault` flag (Y/N).
- `TS_MIG_STRATEGY` is always fixed to `NONE` — not shown to the user.
- K8s resource type: `renameByDefault = Y` → `nvidia.com/gpu.shared`; `renameByDefault = N` → `nvidia.com/gpu`.
- Built-in TS set: 14 profiles (replicas 2–8 × renameByDefault true/false). The `default` profile is **not** stored in DB.

### 2.2 GPU Virtualization Setting (Node-level)

**Menu location:** Admin Service → Cluster/System → Cluster → Node Management → (More) → GPU Virtualization Setting. Only enabled for nodes with GPU status = "Yes".

| Feature | Description |
|---|---|
| View current state | Read node label: virtualization type (NONE/MIG/TS), assigned profile, fixed `default` profile name. |
| GPU Resource Status | Allocation table: resource type → allocatable/allocated, drill-down to view environments/pods consuming it. |
| Pod status | `migManagerPhase` and `devicePluginPhase` (added by AWX, not in MLDL). |
| Select profile | Lookup popup, scoped to profiles already pushed to ConfigMap (`CM_APPLY_YN = 'Y'`). |
| Apply | Confirmation dialog → assign node label. Backend does **NOT** check `IN_USE` — calls CM `updateNodeLabel` directly. UI may add a client-side guard, but there is no server-side validation. |
| Initialize/Reset | Sets both MIG and TS labels to the built-in `default` profile (labels are not removed, only reset to `default`). |
| Status Update | Refreshes the popup to the latest state. |
| Environment GPU lookup | Two modes: exclude unassigned / include unassigned (+Auto). |

**Key design constraints:**
- **One node runs either MIG or TS — never both simultaneously.** Backend only updates the relevant label during type switching.
- The `default` profile is not a DB row — it exists in the ConfigMap template and is always present on the cluster after GPU Operator installation.
- Label keys must use the `awx.` prefix (not `dap.`): `awx.node.gpu.type`, `awx.node.gpu.count`.

---

## 3. Mechanism Analysis

### 3.1. DB Impact

#### 3.1.1. DDL

**Table `tae_gpu_virt_profile_mgmt`** — profile master:

| Column | Type | Size | Default | Not Null | Notes |
|---|---|---|---|---|---|
| `PROFILE_ID` | INT | 10 | auto-increment | Y | PK |
| `CLUSTER_ID` | VARCHAR | 64 | | | Owning cluster |
| `PROFILE_TYPE_CD` | VARCHAR | 32 | | | Common code: `MIG` / `TS` |
| `PROFILE_NM` | VARCHAR | 128 | | | Profile name; `a-z`, `0-9`, `-` only |
| `PROFILE_DESC` | VARCHAR | 1024 | | | Description |
| `GPU_PRODUCT_CD` | VARCHAR | 32 | | | Common code: see Common Code section |
| `GPU_MEMORY` | INT | 10 | | | Auto-filled from `OPT_CODE_ONE` of GPU Product |
| `GPU_COUNT` | INT | 10 | | | Only meaningful for MIG `INDIVIDUAL`; `null` when `ALL` |
| `MIG_DEVICES_TYPE_CD` | VARCHAR | 32 | | | Common code: `ALL` / `INDIVIDUAL` |
| `TS_MIG_STRATEGY_CD` | VARCHAR | 32 | | | Common code: `NONE`/`SINGLE`/`MIXED`; always `NONE` in AWX |
| `BUILTIN_PROFILE_YN` | CHAR | 1 | `'N'` | | Built-in flag |
| `CM_APPLY_YN` | CHAR | 1 | `'N'` | | Whether pushed to ConfigMap |
| `CM_APPLY_TIME` | DATETIME | 3 | | | Timestamp of most recent ConfigMap push (used as DB-side "last modified" — do NOT use CM `creationTimestamp`) |
| `DEL_YN` | CHAR | 1 | `'N'` | | Soft delete flag |
| `FIRST_REG_USER` | VARCHAR | 64 | | | |
| `FIRST_REG_TIME` | DATETIME | 3 | | | |
| `LAST_UPD_USER` | VARCHAR | 64 | | | |
| `LAST_UPD_TIME` | DATETIME | 3 | | | |

**Table `tae_gpu_virt_profile_mig_detail`** — per-card MIG configuration:

| Column | Type | Size | Default | Notes |
|---|---|---|---|---|
| `MIG_DETAIL_ID` | INT | 10, PK, auto-increment | | |
| `PROFILE_ID` | INT | 10 | | FK → `tae_gpu_virt_profile_mgmt` |
| `DEVICE_NO` | VARCHAR | 10 | | `ALL` (Setting Unit=ALL) or `0`,`1`,`2`... (card index when INDIVIDUAL) |
| `MIG_ENABLED_YN` | CHAR | 1 | `'Y'` | Whether MIG is activated on this card/unit |
| `MIG_PROFILE_CD` | VARCHAR | 32 | | Common code (e.g. `MIGPROFILE00101` = `1g.5gb` for A100_40GB) — NOT a FK to profile |
| `MIG_VIRT_COUNT` | INT | 10 | | Number of slices of this type |
| `FIRST_REG_USER` | VARCHAR | 64 | | |
| `FIRST_REG_TIME` | DATETIME | 3 | | |
| `LAST_UPD_USER` | VARCHAR | 64 | | |
| `LAST_UPD_TIME` | DATETIME | 3 | | |

**Table `tae_gpu_virt_profile_ts_detail`** — Time-Slicing configuration:

| Column | Type | Size | Default | Notes |
|---|---|---|---|---|
| `TS_DETAIL_ID` | INT | 10, PK, auto-increment | | |
| `PROFILE_ID` | INT | 10 | | FK → `tae_gpu_virt_profile_mgmt` |
| `RENAME_BY_DEFAULT_YN` | CHAR | 1 | | `Y` → `nvidia.com/gpu.shared`; `N` → `nvidia.com/gpu` |
| `RESOURCE_NM` | VARCHAR | 128 | | Managed as a common code per GPU product |
| `RESOURCE_REPLICA` | INT | 10 | | Replica count (2–8) |
| `FIRST_REG_USER` | VARCHAR | 64 | | |
| `FIRST_REG_TIME` | DATETIME | 3 | | |
| `LAST_UPD_USER` | VARCHAR | 64 | | |
| `LAST_UPD_TIME` | DATETIME | 3 | | |

#### 3.1.2. Common Codes to Add (`tbl_cmn_code`)

| `CODE_TYPE` | `CODE_ID` | `CODE_VALUE` | Notes |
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
| ... | ... | ... | Same pattern for the remaining 9 GPU products |

**Multilingual (`tbl_cmn_code_lang`):** Add KO + EN labels for `MIGDEVICESTP` (`ALL` → "Global GPU Settings" / "Individual GPU Settings").

#### 3.1.3. Init Data

- Port the built-in profile set from `mldl v3.23_initall_data.sql`.
- MLDL scopes by cluster template `HYB000` — AWX needs an equivalent dedicated cluster template.
- Only create built-in profiles for MIG type `ALL` (all standard slice combinations per GPU Product) and 14 TS profiles (replicas 2–8 × renameByDefault true/false).
- The `default` profile (MIG + TS) is **not** seeded into DB — it only exists in the ConfigMap template.

---

### 3.2. API Impact

**New module:** `business/cluster/gpu-virtual`  
**Controller:** `GpuVirtualController`  
**Base path:** `/v1/api/gpu-virtual`

---

#### API 1 — List Profiles

| | |
|---|---|
| **Method** | `POST` |
| **Endpoint** | `/v1/api/gpu-virtual/profile/list` |
| **Description** | Returns the profile list for a cluster with filter and pagination support. |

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

| Field | Type | Required | Constraint |
|---|---|---|---|
| `clusterId` | String | Y | Cluster ID to query |
| `page` | Integer | Y | >= 1 |
| `sortNum` | Integer | Y | Items per page; >= 1 |
| `profileTypeCd` | String | N | Enum: `MIG`, `TS`; empty = all |
| `gpuProductCd` | String | N | Common code `GPUPRODUCT`; empty = all |
| `profileNm` | String | N | LIKE search; empty = no filter |
| `builtinProfileYn` | String | N | Enum: `Y`, `N`; empty = all |
| `configmapApplyYn` | String | N | Enum: `Y`, `N`; empty = all |
| `migDevicesTypeCd` | String | N | Enum: `ALL`, `INDIVIDUAL`; empty = all |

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

| Response field | Type | Notes |
|---|---|---|
| `profileId` | String | Profile ID |
| `profileTypeCd` | String | `MIG` / `TS` |
| `profileNm` | String | Profile name |
| `gpuProductNm` | String | GPU product display name (from common code) |
| `migDevicesTypeCd` | String | `ALL` / `INDIVIDUAL` / `""` (for TS) |
| `configmapApplyYn` | String | `Y` / `N` |
| `configmapApplyTime` | String | Datetime string or `"-"` if never applied |
| `migProfileExprList` | String | Short expression e.g. `"1g.5gb*7"`, `"4g.20gb*1, 3g.20gb*1"`; `"-"` for INDIVIDUAL or TS |

**Backend logic:** Query `tae_gpu_virt_profile_mgmt` by `clusterId` and `DEL_YN = 'N'`, apply filters, paginate.

---

#### API 2 — Get Profile Detail

| | |
|---|---|
| **Method** | `POST` |
| **Endpoint** | `/v1/api/gpu-virtual/profile/get` |
| **Description** | Returns full detail of one profile including its in-use status on the cluster. |

**Request Body:**
```json
{
  "clusterId": "HYB016",
  "profileId": "11",
  "profileTypeCd": "MIG"
}
```

| Field | Type | Required | Constraint |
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

| Response field | Type | Notes |
|---|---|---|
| `gpuProfileCommon.gpuCount` | Integer | `null` when Setting Unit = `ALL` (DB returns null, not 0) |
| `profileDetailList[].migDetailId` | String | null for TS |
| `profileDetailList[].renameByDefaultYn` | String | null for MIG |
| `profileDetailList[].resourceNm` | String | null for MIG |
| `profileDetailList[].resourceReplica` | Integer | null for MIG |
| `inUseStatus` | String | Enum: `IN_USE`, `NOT_IN_USE`, `FAILED`. `FAILED` occurs when CM returns an empty node list (cluster has no nodes), not when the CM call itself fails (CM exception → ApiException is re-thrown). |

**Backend logic:**
1. Query DB for master and detail info of the profile.
2. Call CM `node/list` (via `clusterService.retrieveNodeList`) to read labels of all nodes in the cluster. Iterate each node's label map: if any node has a MIG/TS label matching this profile name → return `IN_USE`; if no node matches → `NOT_IN_USE`.
3. `FAILED` when node list is null or empty (cluster has no nodes). If CM call throws an exception → ApiException is re-thrown, `FAILED` is not returned.

---

#### API 3 — Check Duplicate Profile Name

| | |
|---|---|
| **Method** | `POST` |
| **Endpoint** | `/v1/api/gpu-virtual/profile/duplicate` |
| **Description** | Checks whether a profile name already exists in the cluster. |

**Request Body:**
```json
{
  "clusterId": "HYB016",
  "profileNm": "all-1g.5gb",
  "profileTypeCd": "MIG"
}
```

| Field | Type | Required | Constraint |
|---|---|---|---|
| `clusterId` | String | Y | |
| `profileNm` | String | Y | Profile name to check |
| `profileTypeCd` | String | Y | Enum: `MIG`, `TS` |

**Response:**
```json
{
  "resultCode": "200",
  "resultMessage": "Success",
  "result": false
}
```

`result = true` → name already exists (duplicate); `result = false` → name is available (valid).

**Backend logic:** Count records in `tae_gpu_virt_profile_mgmt` by `CLUSTER_ID + PROFILE_TYPE_CD + PROFILE_NM + DEL_YN = 'N'`. Name comparison is case-insensitive and ignores spaces (`UPPER(REPLACE(PROFILE_NM, ' ', ''))`).

---

#### API 4 — Create Profile

| | |
|---|---|
| **Method** | `POST` |
| **Endpoint** | `/v1/api/gpu-virtual/profile/create` |
| **Description** | Creates a new MIG or TS profile. |

**Request Body — MIG (Setting Unit = ALL):**
```json
{
  "clusterId": "HYB016",
  "profileTypeCd": "MIG",
  "profileNm": "all-1g.5gb",
  "profileDesc": "Evenly split all GPUs into 5gb slices",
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
  "profileNm": "mig-individual-profile-01",
  "profileDesc": "Per-card GPU split configuration",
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

| Field | Type | Required | Constraint |
|---|---|---|---|
| `clusterId` | String | Y | |
| `profileTypeCd` | String | Y | Enum: `MIG`, `TS` |
| `profileNm` | String | Y | `a-z`, `0-9`, `-` only; maxLength: 128; unique within cluster + type scope |
| `profileDesc` | String | N | maxLength: 1024 |
| `gpuProductCd` | String | Y | Common code `GPUPRODUCT` |
| `gpuMemory` | Integer | Y | Auto-filled from OPT_CODE_ONE; not user-editable |
| `migDevicesTypeCd` | String | Y (MIG) / N (TS) | Enum: `ALL`, `INDIVIDUAL` |
| `gpuCount` | Integer | Y when MIG+INDIVIDUAL | null when ALL or TS |
| `tsMigStrategyCd` | String | Y (TS) / N (MIG) | Fixed `NONE` for TS; null for MIG |
| `profileDetailList` | Array | Y | Minimum 1 element |
| `profileDetailList[].deviceNo` | String | Y (MIG) | `ALL` or index `0`–`N-1` |
| `profileDetailList[].migEnabledYn` | String | Y (MIG) | Enum: `Y`, `N` |
| `profileDetailList[].migProfileCd` | String | Y when MIG+Enabled=Y | Common code `MIGPROFILE`; null when Enabled=N |
| `profileDetailList[].migVirtCount` | Integer | Y when MIG+Enabled=Y | >= 1; null when Enabled=N |
| `profileDetailList[].renameByDefaultYn` | String | Y (TS) | Enum: `Y`, `N` |
| `profileDetailList[].resourceNm` | String | Y (TS) | Common code; maxLength: 128 |
| `profileDetailList[].resourceReplica` | Integer | Y (TS) | Range: 2–8 |

**Additional validation:**
- MIG + INDIVIDUAL: `profileDetailList` must contain exactly `gpuCount` elements, with deviceNo from `0` to `gpuCount-1`.
- Run duplicate name check before insert.

**Response:**
```json
{
  "resultCode": "200",
  "resultMessage": "Success",
  "result": "10"
}
```
`result` is the `profileId` of the newly created profile (String).

**Backend logic:** Insert into `tae_gpu_virt_profile_mgmt` with `BUILTIN_PROFILE_YN='N'`, `CM_APPLY_YN='N'`, `DEL_YN='N'`; then insert detail records into the corresponding detail table.

---

#### API 5 — Update Profile

| | |
|---|---|
| **Method** | `POST` |
| **Endpoint** | `/v1/api/gpu-virtual/profile/update` |
| **Description** | Updates profile detail (Type/GPU Product/Setting Unit cannot be changed). |

**Request Body:**
```json
{
  "clusterId": "HYB016",
  "profileId": "11",
  "profileTypeCd": "MIG",
  "profileDesc": "Updated description",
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

| Field | Type | Required | Constraint |
|---|---|---|---|
| `clusterId` | String | Y | |
| `profileId` | String | Y | |
| `profileTypeCd` | String | Y | Enum: `MIG`, `TS` |
| `profileDesc` | String | N | maxLength: 1024 |
| `profileDetailList` | Array | Y | Same structure as Create |

**Prerequisite:** Profile `inUseStatus` must be `NOT_IN_USE` — if `IN_USE`, returns an error. If `FAILED` (cluster has no nodes), backend does **NOT** block — update is allowed.

> **Note on `profileNm`:** `UpdateGpuProfileInput` includes a `profileNm` field and the SQL update uses `COALESCE(:profileNm, PROFILE_NM)` — meaning if a `profileNm` is included in the request, the profile name **will be changed**. Backend does not separate name update from detail update. FE must decide: either always send the existing name, or use this field to support renaming (but must run a duplicate check first).

**Response:**
```json
{
  "resultCode": "200",
  "resultMessage": "Success",
  "result": true
}
```

**Backend logic:**
1. Call CM `node/list` to check `inUseStatus` → reject if `IN_USE`; `FAILED` is not rejected.
2. Update master row: `PROFILE_NM`, `PROFILE_DESC`, `GPU_PRODUCT_CD`, `GPU_MEMORY`, `GPU_COUNT`, `MIG_DEVICES_TYPE_CD`, `TS_MIG_STRATEGY_CD` (all use `COALESCE` — null fields retain existing values); reset `CM_APPLY_YN = 'N'`, `CM_APPLY_TIME = NULL`.
3. If `profileDetailList` is not empty: delete all existing detail rows by `PROFILE_ID`, then insert new detail rows.
4. Update `LAST_UPD_USER`, `LAST_UPD_TIME`.

---

#### API 6 — Delete Profile

| | |
|---|---|
| **Method** | `POST` |
| **Endpoint** | `/v1/api/gpu-virtual/profile/delete` |
| **Description** | Soft-deletes a profile. |

**Request Body:**
```json
{
  "clusterId": "HYB016",
  "profileId": "11",
  "profileTypeCd": "MIG"
}
```

| Field | Type | Required | Constraint |
|---|---|---|---|
| `clusterId` | String | Y | |
| `profileId` | String | Y | |
| `profileTypeCd` | String | Y | Enum: `MIG`, `TS` |

**Prerequisite:** `inUseStatus` must be `NOT_IN_USE`. If `IN_USE` → rejected. If `FAILED` (cluster has no nodes) → **not blocked**, deletion is allowed.

**Response:**
```json
{
  "resultCode": "200",
  "resultMessage": "Success",
  "result": true
}
```

**Backend logic:** Validates built-in flag and `inUseStatus` → sets `DEL_YN = 'Y'` in `tae_gpu_virt_profile_mgmt`; also deletes associated detail records from `tae_gpu_virt_profile_mig_detail` and `tae_gpu_virt_profile_ts_detail` by `PROFILE_ID`.

---

#### API 7 — Init Built-in Profile Data

| | |
|---|---|
| **Method** | `POST` |
| **Endpoint** | `/v1/api/gpu-virtual/profile/init` |
| **Description** | Seeds built-in profile data for a cluster. Only callable by `sAdmin` account. Idempotent — multiple calls do not cause errors. |

**Request Body:**
```json
{
  "clusterId": "HYB016"
}
```

| Field | Type | Required | Constraint |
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

**Backend logic:** Copies the built-in profile set from the cluster template into the target cluster; checks for existence before insert (skips duplicates). Creates only: MIG type `ALL` (per GPU Product) + 14 TS profiles.

---

#### API 8 — List ConfigMap Status

| | |
|---|---|
| **Method** | `POST` |
| **Endpoint** | `/v1/api/gpu-virtual/configmap/list` |
| **Description** | Returns the ConfigMap status for a cluster (MIG + TS) along with the `updateRequired` flag. |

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

| Response field | Type | Notes |
|---|---|---|
| `profileTypeCd` | String | `MIG` / `TS` |
| `configmapNm` | String | ConfigMap name — resolved by CM, not read from a cluster property |
| `updateRequired` | Boolean | `true` when `retrieveUpdateRequiredCount > 0` — i.e. there is a profile with `DEL_YN='N'` and `CM_APPLY_YN='N'` **or** a soft-deleted profile (`DEL_YN='Y'`) that still has `CM_APPLY_YN='Y'` (was pushed to CM but not yet removed from it) |
| `lastUpdTime` | String | `creationTimestamp` of the ConfigMap read from CM — **not** the MAX `CM_APPLY_TIME` from DB |

**Backend logic:**
1. Call CM `readGpuVirtualConfigmap` to retrieve ConfigMap info (name, data, `creationTimestamp`). If CM returns null/failed → skip this type (do not add to result list).
2. Query `retrieveUpdateRequiredCount(clusterId, profileTypeCd)` with condition: `(DEL_YN='N' AND CM_APPLY_YN='N') OR (DEL_YN='Y' AND CM_APPLY_YN='Y')` → count > 0 means `updateRequired = true`.
3. `lastUpdTime` in response = `configmap.getCreationTimestamp()` from CM.
4. If a ConfigMap does not exist for a type → that type is not added to the result list. Returns `[]` or only 1 entry if only one type exists.

---

#### API 9 — Get ConfigMap YAML

| | |
|---|---|
| **Method** | `POST` |
| **Endpoint** | `/v1/api/gpu-virtual/configmap/get` |
| **Description** | Retrieves the ConfigMap YAML. Supports two view modes: current state from the cluster, or expected state generated from DB (preview). |

**Request Body:**
```json
{
  "clusterId": "HYB016",
  "profileTypeCd": "MIG",
  "viewType": "current"
}
```

| Field | Type | Required | Constraint |
|---|---|---|---|
| `clusterId` | String | Y | |
| `profileTypeCd` | String | Y | Enum: `MIG`, `TS` |
| `viewType` | String | Y | Enum: `current` (actual YAML from cluster), `expected` (YAML generated from DB — preview before ConfigMap Update) |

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

`result.configmapData` is the full YAML string. `result.data` is a map of key→content inside the ConfigMap.

**Backend logic:**
- `viewType = current`: calls `KubernetesClient.readGpuVirtualConfigmap` → returns the YAML currently running on the cluster.
- `viewType = expected`: renders YAML from a Freemarker template using all current DB profiles (`DEL_YN='N'`) → returns a preview, does not push to the cluster. Useful for admins to preview changes before clicking ConfigMap Update.

---

#### API 10 — Update ConfigMap

| | |
|---|---|
| **Method** | `POST` |
| **Endpoint** | `/v1/api/gpu-virtual/configmap/update` |
| **Description** | Pushes the full profile set from DB to the cluster's ConfigMap. This is a **manual** operation — it does not happen automatically on profile CRUD. |

**Request Body:**
```json
{
  "clusterId": "HYB016",
  "profileTypeCd": "MIG"
}
```

| Field | Type | Required | Constraint |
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

**Backend logic:**
1. Query all `DEL_YN='N'` profiles by `CLUSTER_ID + PROFILE_TYPE_CD`, including their MIG / TS detail records.
2. Render the ConfigMap YAML from a Freemarker template (`mig-configmap.ftl` or `device-plugin-configmap.ftl`) using DB data.
3. Call `KubernetesClient.updateGpuVirtualConfigmap(clusterId, profileTypeCd, replaceDataMap)` to replace the ConfigMap on the cluster via CM.
4. Update `CM_APPLY_YN='Y'`, `CM_APPLY_TIME=NOW()`, `LAST_UPD_TIME=NOW()` for all rendered profiles that had `CM_APPLY_YN='N'` (only updates `DEL_YN='N'` profiles — soft-deleted profiles are not updated).

---

#### API 11 — Get Node GPU Virtualization Status

| | |
|---|---|
| **Method** | `POST` |
| **Endpoint** | `/v1/api/gpu-virtual/node/get` |
| **Description** | Reads the current GPU virtualization state of a node, including MIG Manager and Device Plugin pod status. |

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

**Response — node not configured:**
```json
{
  "resultCode": "200",
  "resultMessage": "Success",
  "result": {
    "gpuVirtualTypeCd": "NONE",
    "profileTypeCd": null,
    "gpuProfileName": null,
    "gpuProfileId": null,
    "defaultMigProfileName": "default",
    "defaultTsProfileName": "default",
    "migManagerPhase": "Running",
    "devicePluginPhase": "Running"
  }
}
```

**Response — node configured with MIG:**
```json
{
  "resultCode": "200",
  "resultMessage": "Success",
  "result": {
    "gpuVirtualTypeCd": "MIG",
    "profileTypeCd": "MIG",
    "gpuProfileName": "all-1g.5gb",
    "gpuProfileId": "10",
    "defaultMigProfileName": "default",
    "defaultTsProfileName": "default",
    "migManagerPhase": "Running",
    "devicePluginPhase": "Running"
  }
}
```

| Response field | Type | Notes |
|---|---|---|
| `gpuVirtualTypeCd` | String | Enum: `NONE`, `MIG`, `TS`, `MIXED` — inferred from node labels (see classification logic below) |
| `profileTypeCd` | String | null when `NONE` or `MIXED` |
| `gpuProfileName` | String | Profile name currently assigned on the node label; null when `NONE` |
| `gpuProfileId` | String | profileId looked up from DB by profile name; null if not found or `NONE` |
| `defaultMigProfileName` | String | Always `"default"` |
| `defaultTsProfileName` | String | Always `"default"` |
| `migManagerPhase` | String | MIG Manager pod phase (`Running`/`Pending`/`Not Found`/`Unknown`); added by AWX |
| `devicePluginPhase` | String | Device Plugin pod phase; added by AWX |

**Backend logic:**
1. Call `KubernetesClient.readNodeLabelsByNodeName(clusterId, nodeName)` → read the node's label map.
2. Read two label keys: `GPU_NODE_LABEL_MIG_CONFIG` (MIG profile name) and `GPU_NODE_LABEL_DEVICE_PLUGIN_CONFIG` (TS profile name). Classification logic for `gpuVirtualTypeCd`:
   - MIG profile ≠ `"default"` **and** TS profile = `GPU_MIXED_TIME_SLICING_PROFILE_NAME` → `MIG`
   - MIG profile = `"default"` **and** TS profile ≠ `"default"` → `TS`
   - MIG profile = `"default"` → `NONE`
   - Otherwise (both non-default, TS is not the mixed value) → `MIXED`
3. Call `KubernetesClient.readGpuVirtualPodStatus(clusterId, profileTypeCd)` for both MIG and TS → get phase from pod list. If all pods are `Running` → `"Running"`; if any pod is not → return that phase. If pod list is empty → `"Not Found"`; on error → `"Unknown"`.
4. `defaultMigProfileName` and `defaultTsProfileName` always return the fixed string `"default"`.
5. `gpuProfileId` is looked up in DB by profile name for the current cluster.

---

#### API 12 — Apply / Reset GPU Virtualization Setting

| | |
|---|---|
| **Method** | `POST` |
| **Endpoint** | `/v1/api/gpu-virtual/node/apply` |
| **Description** | Assigns or resets a GPU virtualization profile on a node. UI must show a confirmation dialog before calling this API. |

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

| Field | Type | Required | Constraint |
|---|---|---|---|
| `clusterId` | String | Y | |
| `nodeName` | String | Y | |
| `profileTypeCd` | String | Y when Apply | Enum: `MIG`, `TS`; may be `""` when Reset |
| `gpuProfileName` | String | Y when Apply | Profile name; may be `""` when Reset |
| `gpuVirtualInitYn` | Boolean | Y | `true` = Initialize/Reset; `false` = Apply |

**Response:**
```json
{
  "resultCode": "200",
  "resultMessage": "Success",
  "result": true
}
```

**Backend logic:**
- **Apply MIG (`gpuVirtualInitYn = false`, `profileTypeCd = MIG`):** sets label `GPU_NODE_LABEL_DEVICE_PLUGIN_CONFIG = GPU_MIXED_TIME_SLICING_PROFILE_NAME` first, then sets label `GPU_NODE_LABEL_MIG_CONFIG = gpuProfileName`. Makes 2 calls to `KubernetesClient.updateNodeLabel`. **No IN_USE check** — calls CM directly.
- **Apply TS (`gpuVirtualInitYn = false`, `profileTypeCd = TS`):** only sets label `GPU_NODE_LABEL_DEVICE_PLUGIN_CONFIG = gpuProfileName`. 1 CM call. The MIG label is not changed.
- **Initialize/Reset (`gpuVirtualInitYn = true`):** sets both `GPU_NODE_LABEL_MIG_CONFIG = "default"` and `GPU_NODE_LABEL_DEVICE_PLUGIN_CONFIG = "default"`. 2 CM calls. Labels are not removed — only reset to `default`.
- **No server-side IN_USE guard** — backend applies immediately without checking node or profile state. If this guard is needed, it must be implemented separately.

---

#### API 13 — Get GPU Resource Type Assigned Environments

| | |
|---|---|
| **Method** | `POST` |
| **Endpoint** | `/v1/api/gpu-virtual/node/environments` |
| **Description** | Returns a list of environments currently consuming GPU resources on the node. |

**Request Body:**
```json
{
  "clusterId": "HYB016",
  "nodeName": "worker-node-01",
  "includeUnassigned": false
}
```

| Field | Type | Required | Constraint |
|---|---|---|---|
| `clusterId` | String | Y | |
| `nodeName` | String | Y | |
| `includeUnassigned` | Boolean | Y | `false` = exclude unassigned; `true` = include environments using Auto (not pinned to a specific GPU) |

**Response:**
```json
{
  "resultCode": "200",
  "resultMessage": "Success",
  "result": [
    {
      "envId": "ENV001",
      "envName": "Analysis Environment 01",
      "envTypeCode": "AE",
      "envTypeName": "Analysis Environment",
      "projectNm": "Project A",
      "ownerId": "user01",
      "ownerName": "Hong Gil-dong",
      "statusCode": "RUNNING",
      "paramVal": "nvidia.com/mig-1g.5gb",
      "hostname": "worker-node-01"
    }
  ]
}
```

| Response field | Type | Notes |
|---|---|---|
| `envId` | String | Environment ID |
| `envName` | String | Environment name |
| `envTypeCode` | String | Internal code: `AE` (Analysis), `IS` (Inference Serving), `SC` (Training), `IW` (Inference Workflow) |
| `envTypeName` | String | Display name mapped from `envTypeCode` |
| `paramVal` | String | GPU resource type currently used, e.g. `nvidia.com/gpu`, `nvidia.com/gpu.shared`, `nvidia.com/mig-1g.5gb` |
| `statusCode` | String | Environment status |
| `hostname` | String | Node hostname the environment is bound to |

**Backend logic:** Queries DB for environments bound to GPU resources of the node. `includeUnassigned = true` → additionally includes environments using `Auto` (not pinned to a specific GPU).

---

### 3.3. UI Impact

**Cluster-level popup — "GPU Virtualization Profile Management":**
- Filter bar: Type, Profile Name, GPU Product, Built-in, Apply Status.
- Result table: Type, Profile Name, GPU Product, Setting Unit, Setting Information (short expression), Built-in, Last Modifier/Date, Apply Status, Apply Date.
- `Create` and `ConfigMap Update` buttons.
- `ConfigMap Update` button changes color when `updateRequired = true`.
- `Create Initial Data` button is only visible to `sAdmin` account.

**Create/Edit Profile popup:**
- Basic Info: Profile Name, Description, Type (locked), GPU Product, GPU Memory (auto-filled, read-only).
- MIG: Setting Unit (locked after creation), GPU Card Count (only when INDIVIDUAL), per-card table (Activation toggle + MIG Profile lookup).
- TS: `replicas` (2–8), `renameByDefault` toggle. MIG Strategy field is hidden entirely.

**Profile Detail popup:** Same layout as Create, opened read-only. Edit/Delete buttons are only enabled when not built-in and `NOT_IN_USE`.

**Node-level popup — "GPU Virtualization Setting":**
- Basic Info: Node Name, GPU Product, GPU Count, MIG Status, MIG Type, Time Slice Type, `migManagerPhase`, `devicePluginPhase`.
- GPU Resource Status table: resource type → allocatable/allocated.
- GPU Profile Setting: profile input field + lookup button, Reset button.
- Buttons: `GPU Resource Type Assigned Environment`, `Status Update`, `Update` (triggers Apply).
- Traffic-light status indicator: grey (before change) → blue (changing) → green (complete) → red (error).
- All labels/messages support KO + EN translation.

---

## 4. Architecture Decisions

**Route through Cluster-manager:** All K8s calls go through CM — keeps the portal free from K8s client/credential handling, consistent with the current AWX architecture. Direct consequence: no `MIG_CONFIGMAP_NM` / `DEVICE_PLUGIN_CONFIGMAP_NM` cluster properties in the portal; requests to CM only carry `profileType`.

**Separate ConfigMap push from profile CRUD:** Editing the DB catalog is cheap and frequent; pushing to the actual ConfigMap is a deliberate and irreversible action — prevents admins from accidentally destabilizing GPU workloads while adjusting profiles.

**MIG/TS mutually exclusive on one node:** Avoids an entire class of NVIDIA device-plugin conflicts. When switching MIG↔TS, backend only updates the relevant label; UI provides enough context for admins to make the change safely.

**`default` profile not stored in DB:** Lives in the ConfigMap template bundled during GPU Operator installation. Ensures a safe fallback always exists even when the DB profile catalog is empty.

**Added `migManagerPhase`/`devicePluginPhase`:** Beyond the MLDL baseline — AWX builds this in from the start via a new CM API (`gpu-virtual/pod-status/list`). Admins need this to confirm that an Apply has actually taken effect on the node.

---

## 5. Limitations

- Only supports on-premise clusters with NVIDIA GPU Operator installed (not applicable to managed/scalable cloud Kubernetes).
- Requires the target Cluster-manager version to expose 3 new APIs: `gpu-virtual/configmap GET`, `gpu-virtual/configmap/update POST`, `gpu-virtual/pod-status/list GET`.
- Maximum TS replica count is 8.
- Only MIG profiles of type `ALL` can be marked as built-in.
- ConfigMap is never updated automatically — admin must explicitly click "ConfigMap Update".
- Simultaneous MIG + TS configuration on the same node is not supported.

---

## 6. Further Considerations

**Legacy environment migration:** Environments created before this feature may use raw `nvidia.com/gpu` — confirm whether such environments exist in AWX and, if so, whether a dedicated display/migration path is needed at release.

**Cluster provisioning dependency:** A cluster must have the default GPU ConfigMap present (created during GPU Operator installation) for the portal's ConfigMap features to be meaningful — coordinate with the infra team when rolling out to a new site.

**Test environment quirk:** MLDL testing noted that MIG does not take effect when applied solely via a Node label directly — it only worked when assigned through a Node Pool. Confirm this issue does not recur on clusters managed by CM before release.

**History/audit:** Optional per the original requirement — scope pending PM decision.

**Concurrency:** Two admins editing the same profile simultaneously — decide whether to use optimistic locking (`LAST_UPD_TIME` mismatch) or last-write-wins.

---

## 7. References

- Original requirement (MLDL): "[New] Added GPU virtualization settings feature" — Im Seung-ah, Manager/AI Platform Innovation Team; updated 2026-03-16.
- CM API design (new, for AWX): https://wire.lgcns.com/confluence/spaces/BDP/pages/1568154720
- Reference init data: `mldl v3.23_initall_data.sql` (3 tables: `tae_gpu_virt_profile_mgmt`, `tae_gpu_virt_profile_mig_detail`, `tae_gpu_virt_profile_ts_detail`).

---

## Open Questions

| # | Question | Raised By | Status |
|---|---|---|---|
| 1 | CM `node/update` contract — does a single call support atomic MIG↔TS label switching, or does the portal need to call twice (unset old type then set new type)? | Dev | Open |
| 2 | Where does AWX source the `default` ConfigMap template (MIG + TS) — bundled in the cluster provisioning script, or does Cluster-manager ship a default? | Dev | Open |
| 3 | Is history/audit logging for profile changes in scope for this ticket, or deferred? | Dev | Open |
| 4 | Does AWX currently have environments using raw `nvidia.com/gpu` (created before GPU virtualization existed) that need a dedicated migration/display path at release? | Dev | Open |
| 5 | Does the MIG-not-taking-effect-when-applied-via-Node-label quirk (observed in MLDL testing) reproduce on AWX/CM-managed clusters? Needs dedicated testing before release. | Dev | Open |
| 6 | Does the `inUseStatus` detection via CM `node/list` reliably distinguish `NOT_IN_USE` from `FAILED`? (False negative → incorrectly blocks admin from editing.) | Dev | Open |

---

## Appendix: API Summary Table (Confluence Format)

> Compact reference table for pasting into Confluence. Columns follow the standard AS-IS → TO-BE migration convention.

| API Function | Method / URL | Request Params | Response Fields | Request (example) | Response (example) | Remarks |
|---|---|---|---|---|---|---|
| **List Profiles** | AS-IS: *(none)*<br>**TO-BE (REST)**<br>• `POST /v1/api/gpu-virtual/profile/list` | `clusterId` string **required**<br>`page` integer optional<br>`sortNum` integer optional<br>`profileTypeCd` string optional<br>`gpuProductCd` string optional<br>`profileNm` string optional<br>`builtinProfileYn` string optional<br>`configmapApplyYn` string optional<br>`migDevicesTypeCd` string optional | `page` integer<br>`sortNum` integer<br>`totalCount` integer<br>`resultCode` string<br>`resultMessage` string<br>`result` object array<br>↳ `profileId` string<br>↳ `profileTypeCd` string<br>↳ `profileNm` string<br>↳ `gpuProductNm` string<br>↳ `migDevicesTypeCd` string<br>↳ `configmapApplyYn` string<br>↳ `configmapApplyTime` string<br>↳ `migProfileExprList` string<br>↳ `lastUpdTime` string<br>↳ `lastUpdUserNm` string | `{ "clusterId": "HYB016", "page": 1, "sortNum": 10, "profileTypeCd": "MIG" }` | `{ "resultCode": "200", "resultMessage": "Success", "page": 1, "sortNum": 10, "totalCount": 6, "result": [{ "profileId": "10", "profileNm": "all-1g.5gb", "profileTypeCd": "MIG", "gpuProductNm": "A100_40GB", "migDevicesTypeCd": "ALL", "configmapApplyYn": "Y", "configmapApplyTime": "2026-01-15 18:11:10", "migProfileExprList": "1g.5gb*7", "lastUpdTime": "2026-01-13 17:20:49" }] }` | |
| **Get Profile Detail** | AS-IS: *(none)*<br>**TO-BE (REST)**<br>• `POST /v1/api/gpu-virtual/profile/get` | `clusterId` string **required**<br>`profileId` string **required**<br>`profileTypeCd` string **required** | `resultCode` string<br>`resultMessage` string<br>`result` object<br>↳ `gpuProfileCommon` object<br>&nbsp;&nbsp;• `profileId` string<br>&nbsp;&nbsp;• `profileTypeCd` string<br>&nbsp;&nbsp;• `profileNm` string<br>&nbsp;&nbsp;• `gpuMemory` integer<br>&nbsp;&nbsp;• `gpuCount` integer (null when ALL)<br>&nbsp;&nbsp;• `migDevicesTypeCd` string<br>&nbsp;&nbsp;• `builtinProfileYn` string<br>&nbsp;&nbsp;• `configmapApplyYn` string<br>↳ `profileDetailList` object array<br>↳ `inUseStatus` string | `{ "clusterId": "HYB016", "profileId": "11", "profileTypeCd": "MIG" }` | `{ "resultCode": "200", "resultMessage": "Success", "result": { "gpuProfileCommon": { "profileId": "11", "profileNm": "mig-mix-profile_01", "gpuMemory": 40, "gpuCount": null, "migDevicesTypeCd": "ALL", "builtinProfileYn": "N", "configmapApplyYn": "Y" }, "profileDetailList": [{ "deviceNo": "ALL", "migProfileCd": "MIGPROFILE00105", "migVirtCount": 1 }], "inUseStatus": "NOT_IN_USE" } }` | `gpuCount` is null (not 0) when Setting Unit = ALL |
| **Check Duplicate Name** | AS-IS: *(none)*<br>**TO-BE (REST)**<br>• `POST /v1/api/gpu-virtual/profile/duplicate` | `clusterId` string **required**<br>`profileNm` string **required**<br>`profileTypeCd` string **required** | `resultCode` string<br>`resultMessage` string<br>`result` boolean | `{ "clusterId": "HYB016", "profileNm": "all-1g.5gb", "profileTypeCd": "MIG" }` | `{ "resultCode": "200", "resultMessage": "Success", "result": false }` | `true` = duplicate exists; `false` = name available |
| **Create Profile** | AS-IS: *(none)*<br>**TO-BE (REST)**<br>• `POST /v1/api/gpu-virtual/profile/create` | `clusterId` string **required**<br>`profileTypeCd` string **required** (MIG/TS)<br>`profileNm` string **required**<br>`profileDesc` string optional<br>`gpuProductCd` string **required**<br>`gpuMemory` integer **required**<br>`migDevicesTypeCd` string (MIG only)<br>`gpuCount` integer (INDIVIDUAL only)<br>`tsMigStrategyCd` string (TS only)<br>`profileDetailList` array **required** | `resultCode` string<br>`resultMessage` string<br>`result` string (new profileId) | `{ "clusterId": "HYB016", "profileTypeCd": "MIG", "profileNm": "all-1g.5gb", "gpuProductCd": "GPUPRODUCT001", "gpuMemory": 40, "migDevicesTypeCd": "ALL", "gpuCount": null, "profileDetailList": [{ "deviceNo": "ALL", "migEnabledYn": "Y", "migProfileCd": "MIGPROFILE00101", "migVirtCount": 7 }] }` | `{ "resultCode": "200", "resultMessage": "Success", "result": "10" }` | |
| **Update Profile** | AS-IS: *(none)*<br>**TO-BE (REST)**<br>• `POST /v1/api/gpu-virtual/profile/update` | `clusterId` string **required**<br>`profileId` string **required**<br>`profileTypeCd` string **required**<br>`profileNm` string optional (COALESCE — updates name if sent)<br>`profileDesc` string optional<br>`profileDetailList` array **required** | `resultCode` string<br>`resultMessage` string<br>`result` boolean | `{ "clusterId": "HYB016", "profileId": "11", "profileTypeCd": "MIG", "profileDesc": "Updated description", "profileDetailList": [{ "deviceNo": "ALL", "migEnabledYn": "Y", "migProfileCd": "MIGPROFILE00105", "migVirtCount": 1 }] }` | `{ "resultCode": "200", "resultMessage": "Success", "result": true }` | Rejected if `inUseStatus = IN_USE`. `FAILED` does NOT block. `profileNm` uses COALESCE — FE must send existing name to avoid unintended rename. |
| **Delete Profile** | AS-IS: *(none)*<br>**TO-BE (REST)**<br>• `POST /v1/api/gpu-virtual/profile/delete` | `clusterId` string **required**<br>`profileId` string **required**<br>`profileTypeCd` string **required** | `resultCode` string<br>`resultMessage` string<br>`result` boolean | `{ "clusterId": "HYB016", "profileId": "11", "profileTypeCd": "MIG" }` | `{ "resultCode": "200", "resultMessage": "Success", "result": true }` | Soft delete (`DEL_YN='Y'`). Detail records also deleted. Blocked only when `IN_USE`. |
| **Init Built-in Profile Data** | AS-IS: *(none)*<br>**TO-BE (REST)**<br>• `POST /v1/api/gpu-virtual/profile/init` | `clusterId` string **required** | `resultCode` string<br>`resultMessage` string<br>`result` boolean | `{ "clusterId": "HYB016" }` | `{ "resultCode": "200", "resultMessage": "Success", "result": true }` | sAdmin only. Idempotent. |
| **List ConfigMap Status** | AS-IS: *(none)*<br>**TO-BE (REST)**<br>• `POST /v1/api/gpu-virtual/configmap/list` | `clusterId` string **required** | `resultCode` string<br>`resultMessage` string<br>`result` object array<br>↳ `profileTypeCd` string<br>↳ `configmapNm` string<br>↳ `updateRequired` boolean<br>↳ `lastUpdTime` string | `{ "clusterId": "HYB016" }` | `{ "resultCode": "200", "resultMessage": "Success", "result": [{ "profileTypeCd": "MIG", "configmapNm": "mig-manager-profile-cm", "updateRequired": true, "lastUpdTime": "2026-01-13 09:47:48" }] }` | `lastUpdTime` = CM `creationTimestamp`, not DB `CM_APPLY_TIME`. `updateRequired` true when any profile has `CM_APPLY_YN≠DEL_YN` mismatch. |
| **Get ConfigMap YAML** | AS-IS: *(none)*<br>**TO-BE (REST)**<br>• `POST /v1/api/gpu-virtual/configmap/get` | `clusterId` string **required**<br>`profileTypeCd` string **required** (MIG/TS)<br>`viewType` string **required** (current/expected) | `resultCode` string<br>`resultMessage` string<br>`result` object<br>↳ `profileTypeCd` string<br>↳ `configmapNm` string<br>↳ `data` object (key→content map)<br>↳ `configmapData` string (full YAML) | `{ "clusterId": "HYB016", "profileTypeCd": "MIG", "viewType": "current" }` | `{ "resultCode": "200", "resultMessage": "Success", "result": { "profileTypeCd": "MIG", "configmapNm": "mig-manager-profile-cm", "data": { "config.yaml": "..." }, "configmapData": "apiVersion: v1\nkind: ConfigMap\n..." } }` | `current` = live YAML from cluster; `expected` = preview generated from DB (Freemarker template), not pushed. |
| **Update ConfigMap** | AS-IS: *(none)*<br>**TO-BE (REST)**<br>• `POST /v1/api/gpu-virtual/configmap/update` | `clusterId` string **required**<br>`profileTypeCd` string **required** (MIG/TS) | `resultCode` string<br>`resultMessage` string<br>`result` boolean | `{ "clusterId": "HYB016", "profileTypeCd": "MIG" }` | `{ "resultCode": "200", "resultMessage": "Success", "result": true }` | Manual push only — not triggered by profile CRUD. Renders Freemarker template from DB, calls CM, then sets `CM_APPLY_YN='Y'` for all active profiles. |
| **Get Node GPU Virtualization Status** | AS-IS: *(none)*<br>**TO-BE (REST)**<br>• `POST /v1/api/gpu-virtual/node/get` | `clusterId` string **required**<br>`nodeName` string **required** | `resultCode` string<br>`resultMessage` string<br>`result` object<br>↳ `gpuVirtualTypeCd` string (NONE/MIG/TS/MIXED)<br>↳ `profileTypeCd` string<br>↳ `gpuProfileName` string<br>↳ `gpuProfileId` string<br>↳ `defaultMigProfileName` string<br>↳ `defaultTsProfileName` string<br>↳ `migManagerPhase` string<br>↳ `devicePluginPhase` string | `{ "clusterId": "HYB016", "nodeName": "worker-node-01" }` | `{ "resultCode": "200", "resultMessage": "Success", "result": { "gpuVirtualTypeCd": "MIG", "profileTypeCd": "MIG", "gpuProfileName": "all-1g.5gb", "gpuProfileId": "10", "defaultMigProfileName": "default", "defaultTsProfileName": "default", "migManagerPhase": "Running", "devicePluginPhase": "Running" } }` | `gpuProfileId` looked up from DB by profile name. `migManagerPhase`/`devicePluginPhase` new in AWX. `MIXED` type = both MIG and TS labels are non-default and TS is not the mixed marker value. |
| **Apply / Reset GPU Virtualization Setting** | AS-IS: *(none)*<br>**TO-BE (REST)**<br>• `POST /v1/api/gpu-virtual/node/apply` | `clusterId` string **required**<br>`nodeName` string **required**<br>`profileTypeCd` string (required when Apply)<br>`gpuProfileName` string (required when Apply)<br>`gpuVirtualInitYn` boolean **required** | `resultCode` string<br>`resultMessage` string<br>`result` boolean | Apply: `{ "clusterId": "HYB016", "nodeName": "worker-node-01", "profileTypeCd": "MIG", "gpuProfileName": "all-1g.5gb", "gpuVirtualInitYn": false }`<br><br>Reset: `{ "clusterId": "HYB016", "nodeName": "worker-node-01", "profileTypeCd": "", "gpuProfileName": "", "gpuVirtualInitYn": true }` | `{ "resultCode": "200", "resultMessage": "Success", "result": true }` | **No server-side IN_USE check.** Apply MIG = 2 CM label calls (TS-mixed + MIG profile). Apply TS = 1 CM label call. Reset = set both labels to `"default"`. |
| **Get GPU Resource Type Assigned Environments** | AS-IS: *(none)*<br>**TO-BE (REST)**<br>• `POST /v1/api/gpu-virtual/node/environments` | `clusterId` string **required**<br>`nodeName` string **required**<br>`includeUnassigned` boolean **required** | `resultCode` string<br>`resultMessage` string<br>`result` object array<br>↳ `envId` string<br>↳ `envName` string<br>↳ `envTypeCode` string<br>↳ `envTypeName` string<br>↳ `projectNm` string<br>↳ `ownerId` string<br>↳ `ownerName` string<br>↳ `statusCode` string<br>↳ `paramVal` string<br>↳ `hostname` string | `{ "clusterId": "HYB016", "nodeName": "worker-node-01", "includeUnassigned": false }` | `{ "resultCode": "200", "resultMessage": "Success", "result": [{ "envId": "ENV001", "envName": "Analysis Environment 01", "envTypeCode": "AE", "envTypeName": "Analysis Environment", "projectNm": "Project A", "ownerId": "user01", "paramVal": "nvidia.com/mig-1g.5gb", "statusCode": "RUNNING", "hostname": "worker-node-01" }] }` | `envTypeCode` mapping: AE→Analysis Environment, IS→Inference Serving, SC→Training, IW→Inference Workflow. `includeUnassigned=true` adds Auto-assigned envs. |
