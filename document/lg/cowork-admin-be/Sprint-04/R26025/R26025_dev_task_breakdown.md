# R26025 — Dev Task Breakdown (giả định prerequisite infra đã Pass hết)

> Base: `R26025_analysis_vi.md`, `R26025_problem_statement.md`, source MLDL (`com.lgcns.mldl.interfaces.admin.gpuvirtual.*`).

## Phase 0 — Setup nền tảng (làm trước, chặn mọi việc sau)

| # | Việc | Output |
|---|---|---|
| 0.1 | Tạo module `business/cluster/gpu-virtual` trong admin-be (package theo chuẩn AWX) | Skeleton package |
| 0.2 | Thống nhất với team Cluster-manager: contract 3 API mới (`gpu-virtual/configmap` GET, `gpu-virtual/configmap/update` POST, `gpu-virtual/pod-status/list` GET) — request/response schema | API contract doc, confirm timeline CM team |
| 0.3 | Xác nhận `node/list`, `node/update` hiện có của CM đủ trả `labelMap` cho node — verify field | Note kỹ thuật, không phải build mới |

## Phase 1 — DB & Common Code

| # | Việc | Chi tiết |
|---|---|---|
| 1.1 | DDL `tae_gpu_virt_profile_mgmt` | Port từ MLDL, đổi tên cột theo chuẩn AWX nếu khác |
| 1.2 | DDL `tae_gpu_virt_profile_mig_detail` | FK → `PROFILE_ID` |
| 1.3 | DDL `tae_gpu_virt_profile_ts_detail` | FK → `PROFILE_ID` |
| 1.4 | Common code `PROFILE_TYPE_CD` (MIG, TS) | Insert `tbl_cmn_code` + `_lang` (KO/EN) |
| 1.5 | Common code `GPU_PRODUCT_CD` (10 GPU Product), mang `GPU_MEMORY` trong `OPT_CODE_ONE` | Insert + lang |
| 1.6 | Common code `MIG_DEVICES_TYPE_CD` (ALL, INDIVIDUAL) | Insert + lang |
| 1.7 | Common code `TS_MIG_STRATEGY_CD` (NONE/SINGLE/MIXED — chỉ NONE dùng thật) | Insert + lang |
| 1.8 | Common code `MIG_PROFILE_CD` — 1 code / (GPU Product × slice size), cho cả 10 GPU Product | Insert + lang, số lượng lớn nhất trong Phase 1 |
| 1.9 | Đổi tên node label key `dap.node.gpu.type` → `awx.node.gpu.type`, `dap.node.gpu.count` → `awx.node.gpu.count`; rà soát mọi chỗ đọc key cũ | Grep toàn repo AWX |
| 1.10 | Init data built-in profile (port từ `v3.23_initall_data.sql`) — cần cluster template tương đương `HYB000` cho AWX | Seed script + xác nhận cluster template ID |

## Phase 2 — Backend API cấp Cluster (Profile Management)

| # | Endpoint | Việc chính | Ghi chú |
|---|---|---|---|
| 2.1 | `GET profile/list` | Query + filter (Type, Name, GPU Product, Built-in, Apply Status), tính `migProfileExprList` | Join detail, format `"1g.5gb*7"` |
| 2.2 | `GET profile/get` | Detail + `inUseStatus` (gọi CM `node/list` quét label) | Logic `IN_USE/NOT_IN_USE/FAILED` |
| 2.3 | `GET profile/duplicate` | Check trùng tên, scope cluster+type | |
| 2.4 | `POST profile/create` | Insert master + detail (transaction), validate `PROFILE_NM` regex | MIG: list per-device; TS: 1 row |
| 2.5 | `POST profile/update` | Chặn nếu `inUseStatus ≠ NOT_IN_USE`; replace toàn bộ detail | Transaction |
| 2.6 | `POST profile/delete` | Soft delete, chặn nếu in-use | |
| 2.7 | `GET profile/init` | Copy built-in từ template, idempotent, chỉ `sAdmin` | Dùng `checkExistingProfileByClusterId` |
| 2.8 | `GET configmap/list` | Gọi CM lấy trạng thái 2 ConfigMap, tính `updateRequired` | So `CM_APPLY_TIME` DB vs cluster |
| 2.9 | `GET configmap/get` | View YAML `current` (fetch thật) / `expected` (render FreeMarker) | Cần port 2 template `.ftl` |
| 2.10 | `POST configmap/update` | Generate YAML từ toàn bộ profile DB theo type, gọi CM replace, update `CM_APPLY_YN/TIME` | Request CM chỉ mang `{profileType}` |

## Phase 3 — Backend API cấp Node (GPU Virtualization Setting)

| # | Endpoint | Việc chính | Ghi chú |
|---|---|---|---|
| 3.1 | `GET node/get` | Đọc label node qua CM, suy luận `gpuVirtualTypeCd` theo 4-case rule | Case MIXED = cảnh báo, không phải state hỗ trợ |
| 3.2 | `GET node/get` (bổ sung AWX) | Gọi CM `pod-status/list` lấy `migManagerPhase`/`devicePluginPhase` | Điểm khác biệt so MLDL gốc |
| 3.3 | `POST node/apply` | Set label theo `profileTypeCd` — MIG: set kèm TS=`mig-mixed`; TS: chỉ set 1 label | Enforce MIG XOR TS ở code, không phải DB constraint |
| 3.4 | `POST node/apply` (Initialize) | `gpuVirtualInitYn=true` → set cả 2 label về `default` | Không phải gỡ label |
| 3.5 | `POST node/environments` | Query env đã bind GPU resource theo node, filter `envTypeCode`, `includeUnassigned` | Join nhiều bảng env (`AE/IS/IW/SC`) |

## Phase 4 — Frontend

| # | Màn/Popup | Việc chính |
|---|---|---|
| 4.1 | Profile List (Cluster) | Search bar (5 filter) + table + nút Create/ConfigMap Update |
| 4.2 | Popup Create/Edit Profile | Form Basic Info + Detail (MIG: Setting Unit ALL/Individual, bảng per-card, kính lúp MIG Profile filter built-in+ALL+GPU Product; TS: replicas + rename toggle) |
| 4.3 | Popup Profile Detail | Read-only theo rule disable (built-in / in-use / not-in-use) |
| 4.4 | Popup ConfigMap List + YAML Viewer | Toggle current/expected, nút Update từng row |
| 4.5 | Popup Node — GPU Virtualization Setting | Basic Info, bảng GPU Resource Status (allocatable/allocated + drill-down pod), badge trạng thái đèn giao thông cho `migManagerPhase`/`devicePluginPhase` |
| 4.6 | Popup Node — Apply/Reset | Confirm dialog, kính lúp Profile (filter `configmapApplyYn=Y`) |
| 4.7 | Popup Node — Assigned Environment | Toggle include/exclude unassigned |
| 4.8 | Menu entry point | Cluster (Xem thêm) → Profile Mgmt; Node (Xem thêm) → GPU Virtualization Setting, chỉ enable khi node GPU=Yes |

## Phase 5 — Đa ngôn ngữ (KO/EN)

| # | Việc |
|---|---|
| 5.1 | Label/message cho toàn bộ field, button, dialog confirm |
| 5.2 | Common code lang (đã tính trong Phase 1) |
| 5.3 | Error message theo `ApiException` (VD `gpu.profile.message.cannotDeleteBuiltInProfile`) |

## Phase 6 — Test & Verify hạ tầng thật

| # | Việc | Phụ thuộc |
|---|---|---|
| 6.1 | Test CRUD profile (validate trùng tên, khoá field theo rule) | Phase 2 xong |
| 6.2 | Test ConfigMap Update — verify YAML sinh ra đúng, K8s API replace thành công | Cần cluster TS pass (đã có) |
| 6.3 | Test Apply/Reset trên node thật — verify label + `migManagerPhase` | **Chặn bởi MIG-capable node** (theo prerequisite check trước) — chỉ test được nhánh TS trước |
| 6.4 | Test in-use blocking (IN_USE/FAILED chặn Save/Delete) | Cần ≥2 node để tạo tình huống thật |
| 6.5 | Test env lookup (`node/environments`) | Cần dữ liệu env mẫu trong DB |
| 6.6 | Test nhánh MIG đầy đủ | **Blocked** — chờ infra cấp node MIG-capable |

---

## Thứ tự khuyến nghị

```
Phase 0 (setup) → Phase 1 (DB/CC) → Phase 2 (API Cluster) → Phase 3 (API Node)
→ Phase 4 (FE) → Phase 5 (i18n, làm song song Phase 2-4) → Phase 6 (test)
```

**Rủi ro tiến độ lớn nhất**: Phase 0.2 (chốt contract CM API mới) và Phase 6.3/6.6 (test MIG) phụ thuộc bên ngoài (team CM, team infra) — nên trigger sớm nhất có thể, không để cuối.
