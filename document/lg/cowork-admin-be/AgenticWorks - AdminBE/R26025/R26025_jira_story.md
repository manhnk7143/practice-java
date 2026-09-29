## Story Description
As a System Administrator
I want to manage GPU virtualization (MIG / Time-Slicing) profiles and apply them to cluster nodes from the Admin UI
So that I can safely share physical GPUs across multiple training / inference / analysis workloads without manual kubectl operations, porting the proven design from the DAP MLDL platform (Mirae Asset Securities) into AWX

## Acceptance Criteria
- [ ] Cluster-level Profile catalog: list (filter by Type, Profile Name, GPU Product, Built-in, Apply/ConfigMap status), create, view detail, update, delete (soft delete), duplicate-name check, init built-in data (sAdmin only).
- [ ] MIG profile: Setting Unit = `ALL` (one slice pattern for the whole GPU, e.g. `1g.5gb×7`) or `INDIVIDUAL` (per GPU-card slice pattern, card count required); only `ALL`-type profiles can be built-in/reusable templates. TS profile: `replicas` (2–8) + `renameByDefault` flag; MIG Strategy is fixed to `NONE` and hidden from the user.
- [ ] Profile update/delete is blocked when `inUseStatus` = `IN_USE` or `FAILED` (unknown state also blocks, not just confirmed in-use).
- [ ] "ConfigMap Update" is a separate, manual action from profile CRUD — profile changes do NOT auto-push to the cluster's MIG/TS ConfigMap.
- [ ] Node GPU Virtualization screen shows current label-derived state (`gpuVirtualTypeCd`, `profileTypeCd`, `gpuProfileName`), GPU resource allocation table, a profile picker (only profiles already pushed to ConfigMap are selectable), Apply, and Initialize/Reset (reverts both MIG and TS labels to the built-in `default` profile — never simply removes labels). Additionally show `migManagerPhase` / `devicePluginPhase` pod status (new vs. MLDL baseline).
- [ ] A node can only run MIG or TS at a time — never both simultaneously.
- [ ] Menu, common code, UI labels, and messages are inserted for both KO and EN.

## Specification
- Tables ported 1:1 from MLDL: `tae_gpu_virt_profile_mgmt`, `tae_gpu_virt_profile_mig_detail`, `tae_gpu_virt_profile_ts_detail`. `MIG_PROFILE_CD` in the detail table is a **common code reference** (e.g. `MIGPROFILE00101` = `1g.5gb` for `A100_40GB`), not a self-referencing FK.
- 12+ new APIs under `/v1/api/gpu-virtual/**`, adapted from MLDL's `/v3/api/gpuvirtual/**` contract — same business rules, different transport: AWX calls Cluster-manager instead of K8s directly.
- **Deviation from MLDL**: no `MIG_CONFIGMAP_NM` / `DEVICE_PLUGIN_CONFIGMAP_NM` cluster property in the portal — Cluster-manager owns the ConfigMap name/lookup; the portal's ConfigMap-update request to CM carries only `profileType` (MIG/TS).
- **Deviation from MLDL (enhancement)**: node/get additionally returns `migManagerPhase` / `devicePluginPhase` via a new CM pod-status API — this was only a proposed future improvement in MLDL, not implemented there.
- Node label keys: `dap.node.gpu.type` / `dap.node.gpu.count` → `awx.node.gpu.type` / `awx.node.gpu.count`.
- GPU→K8s resource-type mapping (carried over from MLDL): MIG → `nvidia.com/mig-{slice}`; TS → `nvidia.com/gpu.shared` (rename=Y) or `nvidia.com/gpu` (rename=N).
- Init data source: MLDL `v3.23_initall_data.sql` (built-in profiles per GPU product + 14 built-in TS profiles + multilingual labels).
