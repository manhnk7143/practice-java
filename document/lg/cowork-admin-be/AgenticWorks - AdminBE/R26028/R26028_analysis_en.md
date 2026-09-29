# R26028 — SKU CPU/Memory Decimal Input Support

## 1. Overview

### 1.1. Applicable Versions
TBD

### 1.2. Summary
The SKU management screen currently restricts CPU input to integers only, while Memory already accepts decimal values. This ticket enables CPU and Memory to accept up to 1 decimal place, and fixes a bug where GPU incorrectly accepts decimal values (should be integer only). No DB schema change is required as all spec values are stored as VARCHAR.

---

## 2. Requirements

1. **CPU decimal support**: `cpuVal` in SKU create accepts up to 1 decimal place (e.g. `0.5`, `1.5`). Input with 2+ decimal places is rejected.
2. **Memory decimal support**: `memoryVal` in SKU create accepts up to 1 decimal place. Input with 2+ decimal places is rejected.
3. **GPU integer enforcement (bug fix)**: `gpuVal` must be restricted to integers only. Decimal input is currently accepted — this is a bug that must be fixed.
4. **List / Detail display**: SKU list and detail correctly display CPU/Memory values in decimal format (no change needed — values are stored as VARCHAR and returned as-is).

---

## 3. Mechanism Analysis

### 3.1. DB Impact

#### 3.1.1. DDL (optional)
No schema changes required. `SKU_CPU_VAL`, `SKU_MEM_VAL`, `SKU_GPU_VAL` in `tae_sku_mgmt` are already `VARCHAR` — decimal strings (e.g. `"1.5"`) can be stored without modification.

| Table | Change |
|---|---|
| `tae_sku_mgmt` | No change |

#### 3.1.2. Init Data (optional)
No data initialization required.

---

### 3.2. API Impact

| Method | Endpoint | Change |
|---|---|---|
| POST | /v1/api/resource/sku/create | Add `@Pattern` validation on `cpuVal`, `memoryVal` (max 1 decimal place) and `gpuVal` (integer only) in `InsertSkuRequest` |
| POST | /v1/api/resource/sku/list | No change — returns stored VARCHAR value as-is |
| GET | /v1/api/resource/sku/{skuId} | No change — returns stored VARCHAR value as-is |
| POST | /v1/api/resource/sku/update | No change — `UpdateSkuRequest` does not expose cpu/gpu/mem fields |

**Validation rules to add on `InsertSkuRequest`:**
- `cpuVal`: pattern `^\d+(\.\d)?$` — integer or 1 decimal place, positive number
- `memoryVal`: pattern `^\d+(\.\d)?$` — same as above
- `gpuVal`: pattern `^\d+$` — integer only (bug fix)

### 3.3. UI Impact (optional)
No backend UI changes. FE should apply matching input validation on the SKU create/edit form fields.

---

## 4. Architecture Decision

Backend validation via `@Pattern` on `InsertSkuRequest` is the appropriate enforcement layer. Since values are stored as VARCHAR, no type conversion or DB migration is needed. The validation is minimal and non-breaking for existing valid data.

---

## 5. Restrictions

| No | Item | Decision |
|---|---|---|
| 1 | Decimal precision | Max 1 decimal place for CPU and Memory. Pattern `^\d+(\.\d)?$` enforces this. |
| 2 | GPU integer-only | Pattern `^\d+$` enforces integer-only for `gpuVal`. This is a bug fix — existing GPU values with decimals in DB are out of scope. |
| 3 | Update API scope | `UpdateSkuRequest` does not include cpu/gpu/mem fields — no validation change needed there. |

---

## 6. Further Considerations

| Case | Behavior |
|---|---|
| Existing SKU with decimal CPU/Memory | Already stored correctly as VARCHAR — no migration needed |
| Existing SKU with decimal GPU (bug data) | Out of scope for this ticket — only prevent future invalid input |
| Portal module decimal support | Separate ticket planned for next Sprint — admin-be changes are independent |

---

## 7. References

- Requirement: https://wire.lgcns.com/confluence/spaces/BDP/pages/1564058612/R26028
- Entity: `SkuMgmt.java` → `tae_sku_mgmt`
- Request: `ResourceSkuRequest.java` — `InsertSkuRequest`
- Controller: `ResourceSkuController.java` — `POST /v1/api/resource/sku/create`

## 8. Other
N/A
