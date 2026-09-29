# R26025 — GPU Virtualization Setting

## 1. Overview

### 1.1. Applicable Versions
AWX v3.x. Ported from DAP MLDL v3.23 ("[New] Added GPU virtualization settings feature", originally built for Mirae Asset Securities). This document uses the MLDL implementation as the reference design and calls out every point where AWX must deviate.

### 1.2. Summary

**Background for BA/Tester (plain language):**
On the DAP/AWX platform, a "workload" is any GPU-consuming AI job — three kinds: **training jobs** (model training, running from hours to days), **inference services** (a trained model deployed as a predict API, running 24/7), and **analysis environments** (Jupyter notebooks for data scientists to experiment). All of them need a GPU because deep-learning computations are too slow on CPU — GPUs run them 10–100× faster in parallel.

The problem: a single GPU card (e.g. NVIDIA A100) is powerful and expensive (~$15,000, 40–80GB memory). Many small workloads only use ~10% of the compute + 5GB of memory — giving each workload its own card wastes 90% of the resource. NVIDIA offers two ways to share one card among multiple workloads:
- **MIG (Multi-Instance GPU):** physically slices one card into several independent "pieces", each with its own GPU memory and compute — similar to partitioning a hard drive. Isolation is real: one Pod crashing does not affect another Pod on a different slice.
- **Time-Slicing:** multiple Pods share the same whole card, taking turns over time — similar to several users sharing one computer on rotating time slots. No isolation: Pods compete for the same memory and compute.

Each sharing arrangement is described by a **profile** — a named, reusable configuration (e.g. "slice A100 into 7 × 5GB pieces", or "share among 4 workloads"). A GPU is attached to exactly one Kubernetes **node** (server); the profile is applied to that node's label, and Kubernetes then schedules **Pods** (the actual workloads) onto the node according to however many virtual GPU units the profile exposes.

**Actual:** The Admin portal has no screen for GPU virtualization. Admin/DevOps has to SSH into the cluster, hand-write ConfigMap YAML, run `kubectl label` to bind profiles to each node, and manually check whether the required pods are Ready. There is no place to see "what profile is this node running" or "is this profile still in use". Editing or deleting a profile that is actually in use silently breaks the workloads on affected nodes. This exact feature was already built and proven on the DAP MLDL platform for Mirae Asset Securities — AWX does not need to design it from scratch, only port it.

**Expected:** Admin does everything on the portal UI, without touching kubectl — mirroring the MLDL screens: a cluster-level **Profile Management** catalog (create/edit/delete MIG or Time-Slicing profiles, with duplicate-name check and a manual **ConfigMap Update** action), and a node-level **GPU Virtualization Setting** popup (pick a profile, Apply it, or Initialize/Reset it back to the built-in `default` profile), with GPU pod status visible on screen.

**Solution:** Add the "GPU Virtualization Profile Management" (cluster-level) and "GPU Virtualization Setting" (node-level) screens under the existing Cluster/Node menus; introduce 3 DB tables ported from MLDL and 12+ new backend endpoints `POST /v1/api/gpu-virtual/**`. Unlike MLDL — which calls Kubernetes directly and stores the ConfigMap name as a cluster property — AWX routes every cluster-facing call through **Cluster-manager (CM)**: CM already knows the ConfigMap name and resolves it internally, so the portal never manages `MIG_CONFIGMAP_NM` / `DEVICE_PLUGIN_CONFIGMAP_NM` itself; the request to CM carries only `profileType` (MIG or TS). AWX also adds one thing MLDL doesn't have yet: live `migManagerPhase` / `devicePluginPhase` pod status on the node screen.

## 2. Requirements

**Cluster-level Profile Catalog** (menu: Admin Service → Cluster/System → Cluster → (More) → GPU Virtualization Profile Management):
- List/search profiles with filters: Type (MIG/TS), Profile Name, GPU Product, Built-in (Y/N), Apply/ConfigMap status (Y/N).
- Create / view detail / update / delete (soft delete). Duplicate-name check before create/update, scoped per cluster + profile type.
- "Create Initial Data" button (built-in profile seeding) — visible to `sAdmin` account only, idempotent.
- Built-in profiles: everything is read-only/disabled in the detail popup. Non-built-in + not in use: only Type / GPU memory / Built-in / Setting Unit are locked (Delete/Edit still enabled). Non-built-in + in use: everything is disabled.

**MIG profile detail:**
- `Setting Unit = ALL`: one slice pattern applies to every GPU card on the node (e.g. `1g.5gb × 7`). Only `ALL`-type profiles are eligible to be marked built-in / used as reusable slice templates.
- `Setting Unit = INDIVIDUAL`: admin sets a `GPU Card Count`, then configures each card index (0..N-1) independently — Activate/Deactivate MIG per card, and if activated, pick a MIG slice profile (looked up via a magnifier that filters built-in `ALL`-type templates for the same GPU Product). Every card index must be explicitly set (even "Deactivated") before saving — this is a required validation.
- `GPU Product` (A100_40GB, A100_80GB, A800_40GB, A800_80GB, A30_24GB, H200_141GB, H100_80GB, H100_94GB, H100_96GB, B200_180GB) auto-fills `GPU Memory` from the common code.
- Profile Name: lowercase letters, digits, hyphens only (`a-z`, `0-9`, `-`).

**TS profile detail:**
- Only `replicas` (2–8) and a `renameByDefault` flag (Y/N) are user-configurable. "MIG Strategy" is always fixed to `NONE` and hidden from the user (a schema field exists but is never exposed).
- Built-in TS set = 14 profiles (replicas 2–8 × renameByDefault true/false) + 1 non-DB `default` profile.
- Resource type on Kubernetes: `renameByDefault = Y` → `nvidia.com/gpu.shared`; `renameByDefault = N` → `nvidia.com/gpu`.

**ConfigMap management:**
- List MIG and TS ConfigMap status together with an `updateRequired` flag — comparing the DB profile set's last apply/update time against the ConfigMap's actual state on the cluster (NOT the ConfigMap's `creationTimestamp`, which never changes after creation).
- "ConfigMap Update" is a **separate, manual action** — profile CRUD never auto-pushes to the ConfigMap. Admin must click Update explicitly after profile changes for them to take effect on the cluster.
- View raw ConfigMap YAML on demand.

**Node-level GPU Virtualization Setting** (menu: Cluster → Node Management → (More) → GPU Virtualization Setting; only enabled for nodes where GPU = Yes):
- Show current state derived from the node's labels: `gpuVirtualTypeCd` (NONE/MIG/TS), `profileTypeCd`, `gpuProfileName`, plus the fixed `default` profile names for MIG and TS.
- Show GPU resource allocation (`nvidia.com/gpu`, `nvidia.com/gpu.shared`, `nvidia.com/mig-*`: allocatable vs. allocated, and which environments/pods are consuming each unit).
- Show **`migManagerPhase` / `devicePluginPhase`** pod status (AWX addition, not in MLDL baseline) so the admin can tell whether the Apply actually took effect on the node.
- Profile picker (magnifier), scoped to profiles already pushed to the ConfigMap (`configmapApplyYn = Y`).
- **Apply**: confirmation dialog ("Do you want to apply GPU virtualization settings?") → sets the node label to the chosen MIG or TS profile. Blocked with an error if the profile (or the node's current GPU allocation) is in use.
- **Initialize/Reset**: reverts **both** MIG and TS labels to the built-in `default` profile — this profile is not a DB row; it is defined directly inside the ConfigMap template and always exists.
- A node runs **MIG or TS, never both** at the same time — this is an enforced design constraint, not just a UI convenience. When switching between MIG↔TS, the backend only updates the relevant label; the UI surfaces enough context (current labels, ConfigMap/TS config info, resource allocation, pod status) for the admin to decide safely.
- "GPU Resource Type Assigned Environment" lookup: shows which environments are bound to the node's GPU resources before a change is made, in two modes — "unassigned excluded" (only environments explicitly bound to a GPU) and "unassigned included" (+ environments using `Auto` GPU assignment).
- "Status Update" button refreshes the whole popup to current cluster state.

**In-use guard (`inUseStatus`):** tri-state — `IN_USE`, `NOT_IN_USE`, `FAILED` (node-label lookup failed / unknown). The Save button on profile update is disabled when `IN_USE` **or** `FAILED` — an unknown state is treated as blocking, not as safe-to-proceed.

**Multilingual:** menu, common code, UI labels, and messages inserted for both KO and EN.

**Out of scope / explicitly excluded by design** (carried over from the MLDL decision log, not open for re-debate unless PM says otherwise):
- Configuring MIG and TS simultaneously on the same node.
- Validating that a profile's `GPU Product` matches the node's actual GPU type — only a filter hint is provided, no hard block.
- Managing MIG/TS node-label values as a cluster property — the label is always read live from the node.

## 3. Mechanism Analysis

### 3.1. DB Impact

#### 3.1.1. DDL

**`tae_gpu_virt_profile_mgmt`** (profile master):

| Column | Type | Description |
|---|---|---|
| `PROFILE_ID` | INT(10), PK, auto-increment | Profile ID |
| `CLUSTER_ID` | VARCHAR(64) | Owning cluster |
| `PROFILE_TYPE_CD` | VARCHAR(32) | Common code: `MIG` / `TS` |
| `PROFILE_NM` | VARCHAR(128) | Profile name (lowercase/digits/hyphen only) |
| `PROFILE_DESC` | VARCHAR(1024) | Description |
| `GPU_PRODUCT_CD` | VARCHAR(32) | Common code: A100_40GB, A100_80GB, A800_40GB, A800_80GB, A30_24GB, H200_141GB, H100_80GB, H100_94GB, H100_96GB, B200_180GB |
| `GPU_MEMORY` | INT(10) | Auto-filled from GPU Product's opt-code |
| `GPU_COUNT` | INT(10) | Only meaningful for MIG `INDIVIDUAL`; `null` when `ALL` |
| `MIG_DEVICES_TYPE_CD` | VARCHAR(32) | Common code: `ALL` / `INDIVIDUAL` |
| `TS_MIG_STRATEGY_CD` | VARCHAR(32) | Common code: `NONE`/`SINGLE`/`MIXED` — always `NONE` in practice, not exposed to users |
| `BUILTIN_PROFILE_YN` | CHAR(1), default `N` | Built-in flag |
| `CM_APPLY_YN` | CHAR(1), default `N` | Whether pushed to the cluster ConfigMap |
| `CM_APPLY_TIME` | DATETIME(3) | Last ConfigMap push time — used as the real "last modified" signal (ConfigMap's own `creationTimestamp` never changes) |
| `DEL_YN` | CHAR(1), default `N` | Soft delete |
| audit columns | | `FIRST_REG_USER/TIME`, `LAST_UPD_USER/TIME` |

**`tae_gpu_virt_profile_mig_detail`** (MIG per-card detail):

| Column | Type | Description |
|---|---|---|
| `MIG_DETAIL_ID` | INT(10), PK, auto-increment | |
| `PROFILE_ID` | INT(10), FK | |
| `DEVICE_NO` | VARCHAR(10) | `ALL` (for Setting Unit = ALL) or `0,1,2...` (card index, for INDIVIDUAL) |
| `MIG_ENABLED_YN` | CHAR(1), default `Y` | Whether MIG is activated on this card/unit |
| `MIG_PROFILE_CD` | VARCHAR(32) | **Common code reference** (e.g. `MIGPROFILE00101` = `1g.5gb` for A100_40GB) — NOT a foreign key to another profile row |
| `MIG_VIRT_COUNT` | INT(10) | Number of slices of this type |
| audit columns | | |

**`tae_gpu_virt_profile_ts_detail`** (Time-Slicing detail):

| Column | Type | Description |
|---|---|---|
| `TS_DETAIL_ID` | INT(10), PK, auto-increment | |
| `PROFILE_ID` | INT(10), FK | |
| `RENAME_BY_DEFAULT_YN` | CHAR(1) | Controls resource-type suffix |
| `RESOURCE_NM` | VARCHAR(128) | Managed as a common code, per-GPU-configurable |
| `RESOURCE_REPLICA` | INT(10) | Replica count (2–8) |
| audit columns | | |

**Common codes to add (`tbl_cmn_code` / `tbl_cmn_code_lang`):**
- `PROFILE_TYPE_CD`: `MIG`, `TS`.
- `GPU_PRODUCT_CD`: 10 built-in products above, each carrying its GPU memory in `OPT_CODE_ONE`.
- `MIG_DEVICES_TYPE_CD`: `ALL` ("Global GPU Settings"), `INDIVIDUAL` ("Individual GPU Settings") — with KO/EN labels.
- `TS_MIG_STRATEGY_CD`: `NONE`, `SINGLE`, `MIXED` (schema completeness only; UI never exposes anything but `NONE`).
- `MIG_PROFILE_CD`: one code per (GPU Product × slice size), e.g. for A100_40GB — `1g.5gb`×7, `1g.10gb`×4, `2g.10gb`×3, `3g.20gb`×2, `4g.20gb`×1, `7g.40gb`×1 (max count per slice type stored as an opt-code). Same pattern repeats for the other 9 GPU products with their own slice sizes/max counts.

Node label keys are renamed on integration: `dap.node.gpu.type` → `awx.node.gpu.type`, `dap.node.gpu.count` → `awx.node.gpu.count` — update every reader of the old keys.

**Deviation from MLDL:** MLDL stores `MIG_CONFIGMAP_NM` and `DEVICE_PLUGIN_CONFIGMAP_NM` as cluster properties so the portal knows which ConfigMap to call on K8s directly. **AWX does not add these** — Cluster-manager resolves the ConfigMap identity internally; the portal's request to CM only carries `profileType`.

#### 3.1.2. Init Data
Port built-in profile rows from MLDL `v3.23_initall_data.sql` (three tables above), scoped to a template cluster ID in MLDL (`HYB000`) — AWX needs its own equivalent seed/template source per cluster. Built-in profiles are provided **per GPU product** for `ALL`-type MIG profiles (all standard slice combinations); `INDIVIDUAL`-type profiles are never built-in. TS built-in set = 14 profiles (replicas 2–8 × rename true/false). The `default` profile (both MIG and TS) is **not a DB row** — it lives only inside the ConfigMap template shipped with the GPU operator install; the portal must not try to seed it into the profile table. Multilingual rows for common codes, menu, and messages (KO + EN).

### 3.2. API Impact

New module: `business/cluster/gpu-virtual`. All endpoints `POST /v1/api/gpu-virtual/**`, adapted from MLDL's `/v3/api/gpuvirtual/**` contract (business rules preserved; transport changed from direct K8s calls to Cluster-manager calls).

| # | Endpoint | Purpose | Backend logic | Notes / deviation from MLDL |
|---|---|---|---|---|
| 1 | `profile/list` | Profile catalog list | Query `tae_gpu_virt_profile_mgmt` by `clusterId`, `profileTypeCd`, `del_yn='N'`, plus filters (`gpuProductCd`, `profileNm`, `builtinProfileYn`, `configmapApplyYn`, `migDevicesTypeCd`) | Same shape as MLDL; response includes a human-readable `migProfileExprList` (e.g. `"1g.5gb*7"`, `"4g.20gb*1, 3g.20gb*1"`) |
| 2 | `profile/get` | Profile detail + in-use check | DB detail + CM `node/list` scan → `inUseStatus`: `IN_USE` / `NOT_IN_USE` / `FAILED` | UI disables Save when `IN_USE` or `FAILED` |
| 3 | `profile/duplicate` | Name duplicate check | DB only, scoped by cluster + `profileTypeCd` | |
| 4 | `profile/create` | Create profile | Insert master + detail rows (MIG: per-device list; TS: single detail row) | `gpuCount` is only set for MIG `INDIVIDUAL`; left `null` for `ALL` |
| 5 | `profile/update` | Update profile | Replace detail rows; **blocked** if `inUseStatus ≠ NOT_IN_USE` | |
| 6 | `profile/delete` | Delete profile | Soft delete (`DEL_YN='Y'`); **blocked** if `inUseStatus ≠ NOT_IN_USE` | |
| 7 | `profile/init` | Seed built-in profiles | Copies built-in profile template into the target cluster; idempotent (checks existence before insert) | sAdmin-only in UI |
| 8 | `configmap/list` | ConfigMap status (MIG + TS) | Call CM once per `profileType`; compare DB's max `CM_APPLY_TIME` vs. ConfigMap actual state → `updateRequired` | AWX: no cluster property for ConfigMap name — CM resolves it |
| 9 | `configmap/get` | Raw YAML | Pass-through from CM | |
| 10 | `configmap/update` | Push profile set to ConfigMap | Generates ConfigMap YAML from DB profile set, calls CM to replace the ConfigMap | Request to CM carries only `{ profileType }`; **manual, decoupled from profile CRUD** |
| 11 | `node/get` | Node's current virtualization state | Reads node labels via CM `node/list` → `gpuVirtualTypeCd` (NONE/MIG/TS), `profileTypeCd`, `gpuProfileName`, `defaultMigProfileName`, `defaultTsProfileName`. **AWX addition**: also calls CM pod-status API for `migManagerPhase` / `devicePluginPhase` | Pod-status call is new vs. MLDL baseline |
| 12 | `node/apply` | Apply or Reset profile on node | `{ profileTypeCd, gpuProfileName, gpuVirtualInitYn }` → CM `node/update` (setNodeLabel). `gpuVirtualInitYn = true` → **Initialize**: sets both MIG and TS labels to the built-in `default` profile (not a label removal) | Confirmation dialog required in UI before calling |
| 13 | `node/environments` | Environments bound to node's GPU | DB query, two modes: unassigned-excluded / unassigned-included (+Auto) | |

**No changes** to existing endpoints (`ClusterController.listNode/getNode`, etc.) — this feature adds a new service layer on top of the same CM `node/list` / `node/update` primitives.

### 3.3. UI Impact
- **Cluster-level popup — "GPU Virtualization Profile Management"**: opened from Cluster row's "More" menu. Search bar (Type, Profile Name, GPU Product, Built-in, Apply Status) + result table (Type, Profile Name, GPU Product, Setting Unit, Setting Information, Built-in, Last Modifier/Date, Apply Status, Apply Date) + `Create` and `ConfigMap Update` buttons.
- **Create/Edit Profile popup**: Basic Information (Profile Name, Description, Type — locked to MIG or TS depending on entry point, GPU Product, GPU Memory auto-filled) + Detailed Information. For MIG: Setting Unit (ALL/Individual), GPU Card Count (Individual only), and a per-card table (Activation Status dropdown + MIG Profile magnifier, magnifier filtered to built-in `ALL` templates of the same GPU Product). For TS: replicas + rename toggle only (no per-card table).
- **Profile Detail popup**: same layout as Create, opened read-only/disabled per the built-in/in-use rules in §2. Edit/Delete buttons enabled only when not built-in and not in use.
- **ConfigMap YAML popup**: raw YAML viewer, opened from the ConfigMap list/profile screen.
- **Node-level popup — "GPU Virtualization Setting"**: Basic Information (Node Name, GPU Product, GPU Count, MIG Status, MIG Type, Time Slice Type, MIG Manager status, Device Plugin status), GPU Resource Status table (resource type → allocatable/allocated, with drill-down to consuming environment/pod), GPU Profile Setting (profile picker + Reset button), top buttons "GPU Resource Type Assigned Environment" and "Status Update", bottom `Update` button that triggers the Apply confirmation dialog.
- Status indicators use a traffic-light scheme (gray / blue / green / red) reflecting Apply progress: before change → changing → complete → error.
- All labels/messages localized KO + EN.

## 4. Architecture Decision
- **Route every cluster-facing call through Cluster-manager**, unlike MLDL's direct K8s calls — keeps the portal free of K8s client/credential handling and matches AWX's existing architecture (`node/list`, `node/update` already go through CM). Consequence: no `*_CONFIGMAP_NM` cluster property in the portal; the CM request carries only `profileType`.
- **Decouple ConfigMap push from profile CRUD** (carried over from MLDL's own resolved design decision) — editing the DB catalog is cheap and frequent; pushing to the live cluster ConfigMap is a deliberate, visible, manual action so admins don't accidentally destabilize running GPU workloads mid-edit.
- **Enforce MIG/TS mutual exclusivity per node** (carried over) — avoids an entire class of NVIDIA device-plugin conflicts that MLDL's team already ruled out supporting.
- **Keep a non-DB "default" profile inside the ConfigMap template** for Reset/Initialize — guarantees a safe fallback always exists on the cluster even if the DB profile catalog is empty or corrupted.
- **Add pod-status visibility (`migManagerPhase`/`devicePluginPhase`)** beyond the MLDL baseline — MLDL's own team flagged this as a wanted follow-up improvement that was never implemented; AWX builds it in from day one via a new CM API.

## 5. Restrictions
- Only supported for on-premise clusters with the NVIDIA GPU Operator installed (not for managed/scalable cloud Kubernetes) — same restriction as MLDL.
- Requires the target Cluster-manager version to expose the 3 new APIs (`gpu-virtual/configmap` GET, `gpu-virtual/configmap/update` POST, `gpu-virtual/pod-status/list` GET).
- TS replica count capped at 8 (matches MLDL's built-in set: 14 profiles total).
- Only `ALL`-type MIG profiles can be flagged built-in.
- ConfigMap changes never happen automatically — an admin who forgets to click "ConfigMap Update" after editing profiles will not see the effect on the cluster.
- Multilingual (KO + EN) test coverage required.

## 6. Further Considerations
- **Legacy environment migration**: MLDL flagged an unresolved need to identify the GPU resource type of environments created *before* this feature existed (they may still reference plain `nvidia.com/gpu` instead of a `mig-*`/`gpu.shared` type). Confirm whether AWX's existing install base has such environments; if so, a lookup/migration path is needed.
- **Cluster provisioning dependency**: a default GPU ConfigMap must exist on the cluster (created at GPU Operator install time) before the portal's ConfigMap features are meaningful — coordinate with the infra/patch process for new site rollouts.
- **Environment-specific quirk observed during MLDL testing**: on at least one test cluster, MIG splitting did not take effect when the profile was applied only via a direct Node label — it only worked when the node was also assigned to a Node Pool. Verify this does not reproduce on AWX/Cluster-manager-managed clusters before sign-off.
- **History/audit**: still optional per the original requirement; scope pending PM confirmation.
- **Concurrency**: two admins editing the same profile — decide whether to adopt optimistic locking (`LAST_UPD_TIME` mismatch) or accept last-write-wins.
- **MIG↔TS switch UX**: the backend intentionally does not block switching a node from MIG to TS (or back) — it only updates the relevant label and leaves the decision to the admin based on the info shown on screen. Make sure the UI surfaces enough context (current labels, resource allocation, pod status) for this to be safe in practice.

## 7. References
- Requirement: <https://wire.lgcns.com/confluence/spaces/BDP/pages/1564050820/R26025_GPU+%EA%B0%80%EC%83%81%ED%99%94+%EC%84%A4%EC%A0%95>
- CM API design (new, for AWX): <https://wire.lgcns.com/confluence/spaces/BDP/pages/1568154720/%EC%8B%A0%EA%B7%9C+GPU+%EA%B0%80%EC%83%81%ED%99%94+%EC%84%A4%EC%A0%95+%EA%B4%80%EB%A0%A8+CM+API>
- **Reference implementation (source of truth for schema/API/business rules)**: DAP MLDL Wiki — *"[New] Added GPU virtualization settings feature"* (Im Seung-ah, Manager/AI Platform Innovation Team; last updated 2026-03-16), including its DB design, API design, UI design, dev decision log (comments), and test cases.
- Init data: `mldl v3.23_initall_data.sql`, tables `tae_gpu_virt_profile_mgmt`, `tae_gpu_virt_profile_mig_detail`, `tae_gpu_virt_profile_ts_detail`.

## 8. Other
Decisions already resolved by the MLDL team — do not re-litigate unless the PM explicitly wants AWX to diverge:
- MIG + TS configured simultaneously on one node: **excluded by design**.
- ConfigMap regeneration on every profile CRUD: **rejected by design** — kept as a separate manual action.
- Validating a profile's GPU Product against the node's actual GPU type: **not implemented** — only a filter hint on the lookup screen.
- MIG/TS node-label values as a cluster property: **rejected** — always read live from the node label.

---

## Open Questions

| # | Question | Raised By | Status |
|---|---|---|---|
| 1 | AWX's CM contract for `node/update` — does a single call support an atomic MIG↔TS label switch, or does the portal need two calls (unset old type, then set new type)? | Dev | Open |
| 2 | Where does AWX source the built-in `default` ConfigMap template (MIG + TS) from — bundled in cluster provisioning scripts, or something Cluster-manager ships by default? Relevant since AWX (unlike MLDL) doesn't store the ConfigMap name as a cluster property. | Dev | Open |
| 3 | Is history/audit logging for profile changes in scope for this ticket, or deferred? Source marks it optional; MLDL never implemented it either. | Dev | Open |
| 4 | Does AWX's current install base include any pre-existing environments with plain `nvidia.com/gpu` allocation that would need a migration/visibility path once GPU virtualization ships? | Dev | Open |
| 5 | MLDL QA observed MIG splitting not applying correctly via direct Node label on one test cluster (only worked via Node Pool assignment) — does this reproduce on AWX/CM-managed clusters? Needs a dedicated test pass before release. | Dev | Open |
| 6 | Confirm AWX's `inUseStatus` detection (via CM `node/list`) can reliably distinguish `NOT_IN_USE` from `FAILED` — a `FAILED` (unknown) result blocks Save just like `IN_USE`, so false negatives here would incorrectly lock admins out of editing. | Dev | Open |
