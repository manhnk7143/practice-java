# R26032 — Framework Image: add hermes service ports to Init Data & validate Connection Solution Custom Key (Task 1)

**New Feature** · Admin (admin-be) · System Administrator

## 1. Overview

### 1.1. Screens (Admin)

| Item | Screen | Action |
|---|---|---|
| Init Data Load | **Basic Information > Framework** | `Init Data Load` button → popup, tick Platform → `Create` → calls `POST /v1/api/analysis/framework/initialize` |
| Custom Key | **Basic Information > Framework Image** → Create / Edit form | Connection Solution table: `Add` a row, Key = `Custom` → enter `Custom Key` → `Create` / `Update` calls `framework-image/create` / `/update` |

### 1.2. Summary

| | Actual | Expected | Solution |
|---|---|---|---|
| Init Data Load | Catalog has no hermes image | `Init Data Load` creates the hermes image with its default service ports | Insert catalog data (script provided by the AI Platform Core team), no code change |
| Custom Key | Any string is accepted (`1111`, `11111111111111111`... exist in DB) → fails when used as a port name | Reject invalid strings on save | BE validates the format (create/update); FE validates + shows a message describing the rule |

## 2. Requirements

**R1 — Init Data Load hermes**: click `Init Data Load` → the hermes image is created on the clusters with its default service ports → hermes test serving works.

**R2 — Validate Custom Key** (only rows with Key = `Custom`):

| Rule | Value |
|---|---|
| Allowed characters | `a-z`, `0-9`, `-` (no uppercase, no `_` or other special characters) |
| Length | max 15 |
| First character | letter |
| Last character | letter or digit |
| Not digits only | (covered by the first-character rule) |
| No consecutive `--` | **Added by Dev** (not in the requirement) — K8s forbids it in container port names |

Equivalent: regex `^[a-z](-?[a-z0-9])*$` + length ≤ 15. FE and BE use the same rule. Portal sends the Custom Key to Cluster Manager (`servicePorts[].name`) and it becomes the **port name** in K8s (Service/container port), not the Pod name. K8s limits port names to 15 characters → root cause of the error.

## 3. Mechanism Analysis

### 3.1. DB Impact

#### 3.1.2. Init Data
- `tae_framework_img_init_mgmt`: add the hermes image row; `PARAMETER_DATA.connectSolutionList` holds the default service ports. May come with a `tae_framework_init_mgmt` row if hermes is a new framework type (see OQ#2).

No DDL change, no new message (`tbl_dctnr_mgmt`).

### 3.2. API Impact

| API | Input/Output | Logic change |
|---|---|---|
| `POST /v1/api/analysis/framework-image/create` | Unchanged | Invalid Custom Key → `400 err.13.isInvalid` |
| `POST /v1/api/analysis/framework-image/update` | Unchanged | Same as above |
| `POST /v1/api/analysis/framework/initialize` | Unchanged | No code change; goes through the same `insertAnalysisImage`, so catalog custom keys are validated too |

Details:
- Location: `AnalysisImageServiceImpl.validateCustomConnectSolution` (the method that sets `customYn`). Rows that are Custom (`connectSolutionCd` not in code `CNTSLT`) → check the R2 regex.
- Message: `{0} is invalid.` with `{0}` = `Custom Key: <value>`.
- Validation runs before any DB write → no partial data.

```json
// rejected connectSolutionList item
{ "connectSolutionCd": "C_8000", "internalPort": "8000", "probePortYn": "N", "randomPortYn": "N" }
```

### 3.3. UI Impact
Framework Image form > Connection Solution, `Custom Key` column: FE validates per R2 before calling the API and shows a message describing the rule. BE is the last line of defense.

## 4. Architecture Decision
- Validation lives in `validateCustomConnectSolution` — the only place that already distinguishes Standard/Custom, shared by create, update and Init Data Load.
- Standard keys (`CNTSLT`) are not validated: managed by admins via Common Code, some existing codes do not follow the rule (e.g. `ZZ`).
- BE reuses `err.13.isInvalid`; the rule-describing message is FE's job → no new dictionary entry.

## 5. Restrictions
- The hermes script must follow R2, otherwise `Init Data Load` fails with 400 and rolls back entirely (`initializeFramework` is `@Transactional`, affecting all platforms/clusters). Current catalog checked: all custom keys are valid (`flow`, `simulation`, `prod`, `server`, `router8000`, `litellm4000`, `custom8080`...).

## 6. Further Considerations
- Images with an invalid custom key (local DB has: `1`, `2`, `11`, `1111`, `11111111111111111`) → no migration; updating them is blocked until the user fixes the key on the Edit form. Existing images can still be viewed/used.
- Values are not trimmed — any whitespace is rejected.

## 7. References
- Requirement: [R26032_프레임워크이미지 서비스포트 항목 및 접속솔루션 Custom Key Validation 추가(1차 TASK)](https://wire.lgcns.com/confluence/spaces/BDP/pages/1571107905) (v7)
- Jira: SVBPP049-3095
- Code: `AnalysisImageServiceImpl.validateCustomConnectSolution` (line ~781), `insertAnalysisImage` (~181), `updateAnalysisImage` (~217); `FrameworkServiceImpl.initializeFrameworkImage` (~248), `parseBuiltinImageInfo` (~331).

---

## Open Questions

| # | Question | Answer | Raised By | Status |
|---|---|---|---|---|
| 1 | Hermes script (image URL, image usage, service port list) — when will the AI Platform Core team deliver it? The requirement says it must be confirmed with their contact. | No need to wait: Dev implements the validation independently; the script is data provided and run by the AI Platform Core team. It only needs to follow R2 (see section 5). | Dev | Closed |
| 2 | Which platform/framework type does hermes belong to? DB has a test entry `[TEST] FW_hermes_260716_001` under `HUB / USER_IMAGE` (ports `gateway` 8642, `webhook` 8644, `dashboard` 9119, `webdav` 8080), but `USER_IMAGE` is not in `tae_framework_init_mgmt`. Is a new framework needed? | No impact on Dev — the platform/framework type is included in the hermes script. | Dev | Closed |
| 3 | Existing images with an invalid custom key (`1`, `1111`, `11111111111111111`...): block updates until the user fixes it, or provide a migration script? | Block updates until the user fixes the key. No migration. | Dev | Closed |
| 4 | Error message: reuse `{0} is invalid.` or add a rule-describing message (new key in 5 languages in `tbl_dctnr_mgmt`)? | FE shows a clear rule-describing message; BE only returns `err.13.isInvalid` (`{0} is invalid.`). | Dev | Closed |
| 5 | The 2 attached "Service Port" table images (Service / Internal Port / Internal HTTPS Port / Probe) are not embedded in the page — are they in scope? | Not related; this task focuses on validation. | Dev | Closed |
| 6 | R2 allows consecutive `--` (e.g. `my--port`), but K8s forbids `--` in container port names → passes validation yet fails on deploy. Add a rule? | Yes — also reject `--` (added to R2). Inform BA/FE to align. | Dev | Closed |
