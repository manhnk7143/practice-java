## 1. Overview
### 1.1. Applicable Versions
Not determined yet.

### 1.2. Summary
Improve the **Service Authentication Key** screen: change the auth type value/label to "Bearer" to match the new Auth-Manager, fix the default radio, re-enable Keycloak Client creation, and extend selectable services to the KL module.

- **Actual:** Users can always choose either `Header Key` or `Header Key & Bearer Auth`; selectable services are Hub module only; the displayed label is "Header Key & Bearer Auth"; the default radio selection on Create is currently `Header Key` (incorrect); Keycloak Client creation is currently commented out in code.
- **Expected:** Auth type is correctly displayed as "Bearer"; the default radio on Create is `Bearer`; creating a Service Auth Key also creates the Keycloak Client; the service list to choose from includes both Hub and KL.
- **Solution:** Change the `inferAuthType` value and label "Header Key & Bearer Auth" → "Bearer" (matching the new Auth-Manager, which only accepts `HeaderKey`/`Bearer`); fix the default radio on Create; re-enable Keycloak Client create/update/delete; integrate KL module services into the selectable list.

## 2. Requirements

**R1. Change the `inferAuthType` value "HeaderKey&BearerAuth" → "Bearer"** (not just a UI label change)
- The newest Auth-Manager version only accepts `HeaderKey` or `Bearer`, and no longer accepts `HeaderKey&BearerAuth`. Since the `inferAuthType` value stored in DB is sent directly to Auth-Manager (no conversion), **the stored DB/API value must change to `Bearer`**, not just the UI display label as initially assessed.
- The UI display label also changes to "Bearer" (in sync with the new value) — applies everywhere it is shown (Create, Update, List, Detail).
- Old records storing `inferAuthType = HeaderKey&BearerAuth` will be incompatible when calling Auth-Manager (update/delete/refresh/sync-upsert) unless migrated — see Open Questions.

**R2. Fix the default radio selection on the Create screen** — currently defaults to `Header Key` (incorrect), should be `Bearer`. Both `Header Key` and `Bearer` options are always shown and selectable (no cluster-based restriction).

**R3. Create a Keycloak Client when creating a Service Auth Key**
- The code is currently commented out in the source and needs to be re-enabled correctly.
- If creation fails → roll back the entire create operation.

**R4. Add KL module services to the selectable list**
- The "Related Inference Service" popup must be able to search and select KL module services, not only Hub. Data source is an External API — not yet available, needs to be provided by the KL team (see Open Questions).

**R5. Note** — the requirement carries a warning about a past incident: the auth method was once changed unintentionally. R2 must not reproduce this — the auth type of existing records must not change automatically.

**R6. Display the field matching the selected Authentication Type** (raised in reviewer discussion)
- `Authentication Type = Header Key`: only show the "Authentication Key" field (the raw key value used in the auth header).
- `Authentication Type = Bearer`: only show the "Client Secret" field (the Keycloak Client's secret used for Bearer auth), hide "Authentication Key".
- Applies to every screen currently showing this field (Create, Detail/Update).

## 3. Mechanism Analysis
### 3.1. DB Impact
#### 3.1.1. DDL
No schema change.

#### 3.1.2. Init Data
- **Migrate old data**: `tae_infer_auth_key_mgmt` records currently storing `INFER_AUTH_TYPE = 'HeaderKey&BearerAuth'` need to be updated to `'Bearer'` to match the new value accepted by Auth-Manager (see Open Questions #4).

### 3.2. API Impact

| Method | Endpoint | Change |
|---|---|---|
| POST | `/v1/api/inference/auth-keys/create` | **Changed** — re-enables Keycloak Client creation |
| POST | `/v1/api/inference/auth-keys/{inferAuthKeyId}/update` | Unchanged |
| POST | `/v1/api/inference/serving/list` | **Changed** — additionally returns KL module services |

`create` input (fields unchanged, only the valid values of `inferAuthType` change):
```json
{
  "clusterId": "cluster-001",
  "inferAuthKeyNm": "ML-Model-API-Key",
  "inferAuthType": "HeaderKey | Bearer",
  "relatedInferences": ["inference-service-001"],
  "expiryDateTime": "2025-12-31 23:59:59",
  "useYn": "Y"
}
```

`serving/list` needs an added field to distinguish module (`HUB`/`KL`) in the response; KL data is sourced via an External API — endpoint not yet defined, needs the KL team to provide it.

### 3.3. UI Impact
- The default radio on the Create screen is `Bearer`; both `Header Key`/`Bearer` options are shown and selectable normally (no cluster-based restriction).
- The "Authentication Key"/"Client Secret" field is shown based on Authentication Type: `Header Key` → show "Authentication Key" only; `Bearer` → show "Client Secret" only (hide "Authentication Key"). Applies to both Create and Update.
- Service panel (the "Module" column already exists): the "+ Add" popup needs to also return KL services.
- List screen, "Sync" button, and the "API Auth Key (Deprecated)" screen: out of scope, unchanged.

## 4. Architecture Decision
No new configuration mechanism for restricting Auth Type — Auth Type is always freely selectable between `Header Key` and `Bearer` on every cluster. Focus is limited to: value/label change, default radio, Keycloak Client creation, KL service extension, and field display per Auth Type.

## 5. Restrictions
- Must not automatically change the `inferAuthType` of existing records between `HeaderKey`/`Bearer` (different from the `HeaderKey&BearerAuth` → `Bearer` value migration in R1, which is a rename, not a change of authentication type).
- Must not affect CRUD for services currently using `Header Key`.

## 6. Further Considerations
- Roll back the Keycloak Client if creation fails (the rollback structure already exists in code, needs thorough testing).
- Ensure Client IDs do not collide.
- Policy for deleting the Keycloak Client when a service auth key is deleted, or when the Auth Manager call fails — not yet defined (Open Questions #2).
- Add a dedicated test case for the past incident (R5) to ensure it does not recur.

## 7. References
- Original requirement file: `R26034_서비스 인증키 화면 개선(9월).html`
- Related: `[AWX] Admin - Keycloak client 관리 화면` (the previous sprint's auth type improvement requirement page).

## 8. Other
None.

---

## Open Questions
| # | Question | Raised By | Status |
|---|---|---|---|
| 1 | API to list/retrieve KL module service details — not yet available, needs the KL team to confirm the endpoint | Dev | Open |
| 2 | Policy for deleting/rolling back the Keycloak Client when a service auth key is deleted or the Auth Manager call fails? | Dev | Open |
| 3 | Does the KL service list in the selection popup need a label distinguishing Hub/KL? | Dev | Open |
| 4 | Migrating old data `HeaderKey&BearerAuth` → `Bearer`: run once for all existing records, or let the system convert them gradually as each record is updated/refreshed? Before migration, do update/delete/refresh/sync operations on old records fail when calling the new Auth-Manager? | Dev | Open |
| 5 | Is the "Sync" button on the List screen affected by this change? | Dev | Open |

---

## Change Note
- (2026-09-17) BA requested fully removing the Auth Type restriction logic based on the cluster property `ENV_SYSAUTH_INFER` (Y/N) — deemed unnecessary. Code and data have been rolled back, see `R26034_rollback_ENV_SYSAUTH_INFER.sql`.
