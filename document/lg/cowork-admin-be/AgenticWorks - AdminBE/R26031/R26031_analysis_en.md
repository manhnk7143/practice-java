## 1. Overview

### 1.1. Applicable Versions
TBD

### 1.2. Summary
`mail.authentication.password` in System Config was stored and displayed as plain text. This change encrypts it with AES256 on save and decrypts it on read, so the DB never holds a readable password. (Implemented in commit `SVBPP049-2607`.)

## 2. Requirements

- Encrypt `mail.authentication.password` with `AES256Util` before saving (System Config `update`).
- Decrypt it when returning to the screen (System Config `list`). If a stored value isn't valid ciphertext (legacy plaintext), fall back to showing it as-is instead of erroring.
- Decrypt it in admin-be's own `MailConfigurator` bean too, so it doesn't silently break if SMTP auth is enabled there later.
- `INPUT_TYPE = password` and real SMTP auth using the decrypted value are handled by the Portal team, out of admin-be's scope.
- No active data migration job — legacy plaintext values keep working via the decrypt fallback above; they become encrypted the next time an Admin re-saves them.

## 3. Mechanism Analysis

### 3.1. DB Impact

#### 3.1.1. DDL (optional)
None. Reuses the existing `CONFIG_VALUE` column (`tbl_configuration_mgmt`).

#### 3.1.2. Init Data (optional)
None. Legacy plaintext rows are handled by the decrypt fallback, not a migration script.

### 3.2. API Impact
- `POST /v1/api/system/configuration/update` — encrypts `mail.authentication.password` before persisting. No field changes.
- `POST /v1/api/system/configuration/list` — decrypts `mail.authentication.password` before returning. No field changes.
- `POST /v1/api/system/configuration/get-value`, `POST /v1/api/system/configuration/map` — not touched; would currently return ciphertext for this key (see Open Questions).

### 3.3. UI Impact (optional)
Field masked by default, revealed via eye icon (same pattern as "Client Secret" on External API Key).

## 4. Architecture Decision
- Reuse existing `AES256Util` + `link.login.secretkey` — no new crypto or config key.
- Scope encrypt/decrypt to this one key only, in `SystemConfigurationServiceImpl` (+ `MailConfigurator`), not all `password`-type configs.
- No plaintext fallback storage — DB only ever holds ciphertext going forward.

## 5. Restrictions
- Secret key must be identical wherever this value is encrypted/decrypted (admin-be, portal-backend).
- Decrypt must tolerate non-ciphertext input (legacy data) without failing the request.

## 6. Further Considerations
- Portal-backend already ships the matching decrypt fix in its own `MailConfigurator.java` (commit `7491d8d1`), using the same `link.login.secretkey` and same fallback pattern — confirms this approach is compatible cross-repo.
- `get-value` / `map` APIs still expose the raw (ciphertext) value for this key — open item, not yet fixed.

## 7. References
- Requirement: https://wire.lgcns.com/confluence/spaces/BDP/pages/1571109017/R26031_%EC%8B%9C%EC%8A%A4%ED%85%9CConfig+-+mail.authentication.password+%EC%95%94%EB%B3%B5%ED%98%B8%ED%99%94+%EC%B2%98%EB%A6%AC
- Portal-backend reference commit (decrypt + INPUT_TYPE): https://gitlab.dap.lgcns.com/agenticworks/portal/portal-backend/-/commit/7491d8d1f500745d2f3d9a773575c3e3b63cbb7e
- admin-be implementation commit: `017438a7`, `SVBPP049-2607`

## 8. Other
None.

---

## Open Questions

| # | Question | Raised By | Status |
|---|---|---|---|
| 1 | Should `get-value` / `map` also decrypt `mail.authentication.password`, or exclude this key entirely? | Dev | Open |
| 2 | Deploy sequencing with portal-backend's INPUT_TYPE update — any risk window to confirm? | Dev | Open |
