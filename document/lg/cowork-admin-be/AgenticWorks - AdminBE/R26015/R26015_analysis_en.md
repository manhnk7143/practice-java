# R26015 — Menu Multilingual (Plan B: Main = Base Language / Multilingual = Base Language Excluded)

## 1. Overview

### 1.1. Applicable Versions
_TBD — not specified in the requirement._

### 1.2. Summary
**Actual:** menu name (`menuNm`) is served inconsistently across endpoints — some read only the main table (always Korean), some read only the multilingual table (null risk if not translated), and multilingual CRUD accepts any language including the base language, causing duplication with the main table. `CommonUtil.getLang()` hardcodes `"ko"` as fallback.

**Expected:** every menu read path returns the user's language with a safe fallback to the system base language, the multilingual table never stores the base language, and the base language is sourced from `tbl_configuration_mgmt (system.default.language)` instead of being hardcoded.

**Solution:** adopt **Plan B** — `tbl_v3_menu_mgmt` is the single source of truth for the base language; `tbl_v3_menu_mgmt_lang` stores non-base-language values only. Add `COALESCE(lang[user], main)` fallback on the read paths, guard multilingual writes/selectors against the base language, standardize patch DML via a reconciliation stored procedure, and run a one-time migration to seed existing Korean values into the `_lang` table then remove them (invariant enforcement).

## 2. Requirements

1. **Language-aware read paths (with fallback):** `POST /v1/api/menu/list`, `GET /v1/api/menu/{menuId}`, `POST /v1/api/menu/init`, `POST /v1/api/menu/get-awx-menu-list` must return `menuNm`/`menuDesc` = `COALESCE(ml[user], main)`. `/{menuId}` must accept a `lang` parameter.
2. **`/init` null bug fix:** untranslated menus currently return `menuNm = null`; must fall back to main via `COALESCE`.
3. **`get-awx-menu-list` dedupe:** rows currently split per language; must join with `LANG = :lang` and coalesce, so each menu appears once.
4. **Base-language guard for multilingual writes:** `insertMenuLang`, `updateMenuLang`, Excel upload entry point, and the selector list must reject / hide `lang = system.default.language`. Throw `BusinessException("err.xxxx.defaultLangNotAllowedInMultilingual")` on violation.
5. **Central base-language source:** replace `CommonUtil.getLang()` hardcoded `"ko"` fallback with `SystemLanguageProvider.getDefaultLanguage()` reading `tbl_configuration_mgmt (CONFIG_KEY='system.default.language')`.
6. **Data invariant:** `tbl_v3_menu_mgmt_lang` must have **0 rows** where `LANG = system.default.language`. Enforced by reconciliation SP called at the end of every patch DML.
7. **One-time transition migration:** seed existing main-table Korean values into `tbl_v3_menu_mgmt_lang` (LANG='ko') where missing, then call the reconciliation SP.
8. **Patch DML guidelines:** all menu name/desc changes go through `_lang` UPSERT (including base language); main table receives only structure columns (order, parent, URL, USE_FLAG).
9. **No functional regression** when base language = ko.

## 3. Mechanism Analysis

### 3.1. DB Impact

#### 3.1.1. DDL
No schema change required. `tbl_v3_menu_mgmt` and `tbl_v3_menu_mgmt_lang` structure is unchanged.
**To confirm:** column DDL of `tbl_v3_menu_mgmt_lang.USE_FLAG` — is it a per-language attribute or a copy? Determines whether it must be synced to main.

#### 3.1.2. Init Data
- **Stored procedure `sp_reconcile_menu_base_lang()`** — new. Reads `system.default.language` from `tbl_configuration_mgmt`, copies base-language values from `_lang` back into main, then deletes base-language rows from `_lang`. Called at the end of every patch DML (and optionally on app boot).
- **One-time migration:** insert existing main-table values into `_lang` with `LANG='ko'` where not already present, then `CALL sp_reconcile_menu_base_lang();`.
- **New error code:** `err.xxxx.defaultLangNotAllowedInMultilingual` in the message resource bundle.

### 3.2. API Impact

| Method | Endpoint | Change |
|---|---|---|
| POST | `/v1/api/menu/list` (`retrieveMenuPage`) | JPQL rewritten: `menuNm/menuDesc = COALESCE(ml.*, m.*)` via `LEFT JOIN MenuManagementLang ml ON ml.menuId = m.menuId AND ml.menuLang = :lang`. Search predicate updated so `:menuNm` filter uses `COALESCE(ml.menuNm, m.menuNm)`. **Input:** no change. **Output:** same fields, values now reflect user language with fallback. |
| GET | `/v1/api/menu/{menuId}` (`retrieveMenuDetail`) | **Input:** add `lang` query parameter (falls back to `CommonUtil.getLang()` if absent). **Output:** `menuNm`/`menuDesc` become `COALESCE(ml, m)`. |
| POST | `/v1/api/menu/update` (`updateMenu`) | **No change** — base language = main, so single-table update stays. |
| POST | `/v1/api/menu/init` (`retrieveMenuList`, `MenuQueryDslRepositoryImpl:53`) | Replace `tblMenuManagementLang.menuNm` projection with `Expressions.stringTemplate("COALESCE({0}, {1})", ml.menuNm, m.menuNm).as("menuNm")`. Fixes null bug. |
| POST | `/v1/api/menu/get-awx-menu-list` (native SQL) | Add `ML.LANG = :lang` predicate on the join, select `COALESCE(ML.MENU_NM, MAIN.MENU_NM)`. Removes per-language row duplication. |
| GET | `/v1/api/menu/get-as-tree` | **No change** — already uses `COALESCE(ml, m)` (reference model). |
| GET | `/v1/api/my-menu/list`, `/v1/api/my-menu/{menuId}` | **No change** — `MyMenuServiceImpl.getMenuInfo` already uses main + multilingual override (reference model). |
| POST | `/v1/api/menu/insert-multilingual` | Add guard at entry: reject if `lang == systemLanguageProvider.getDefaultLanguage()`. |
| POST | `/v1/api/menu/update-multilingual` | Same guard. |
| POST | `/v1/api/menu/delete-multilingual` | Add guard (defense-in-depth). |
| POST | `/v1/api/menu/get-multilingual-list` | Filter `WHERE lang <> :baseLanguage` — base language never returned. |
| POST | `/v1/api/menu/get-multilingual` | Reject request if requested `lang` is base language. |
| — | Language selector dropdown (menu-multilingual screen) | Exclude base language from options. |
| — | Excel upload for multilingual | Same base-language guard at entry point. |

### 3.3. UI Impact
- Menu multilingual management screen: language selector must exclude the base language (whichever is configured as `system.default.language`).
- No other UI-visible change is expected — behaviour changes are read-through fallback (transparent) or write-time rejection (error dialog with the new message key).

## 4. Architecture Decision

**Chose Plan B (main = base language, multilingual excludes base language) over Plan A (dual-write both tables).**

Rationale:
- `tbl_v3_menu_mgmt` already has **no `LANG` column** — the schema is inherently single-language for the main table. Plan A would require introducing dual-write for a table that already carries the base-language semantics implicitly, adding failure modes for no structural gain.
- `updateMenu` today already writes only to main; Plan A would add sync logic just to keep the multilingual table consistent with what is already authoritative.
- Plan B **structurally eliminates the duplication/consistency problem** ("Issue 2") — because the base language row does not exist in `_lang`, there is nothing to disagree with main.
- Patch DML can be written idempotently with a single UPSERT-to-`_lang` + main reconciliation — simpler than tracking two writes across two tables.

**Base-language source:** shared with the common-code module via `SystemLanguageProvider` reading `tbl_configuration_mgmt`. Same design as §5.1 of the common-code page — avoids divergence across modules.

## 5. Restrictions

- **No runtime CRUD on individual menus** — menu rows are provisioned via seed/patch DML. All create/delete work goes through DML files at `portal-backend/schema/awx/latest/*_dml_*.sql` and must follow §6.4 writing rules.
- **Base language is a system-wide setting** — changing `system.default.language` at runtime requires re-running the reconciliation SP (main-table values will be overwritten by the new base language's `_lang` rows).
- **Reconciliation SP must be idempotent** — safe to call at end of every patch and on app boot without data loss.
- **Multi-instance app boot:** if reconciliation also runs on boot, DB-level locking must prevent concurrent execution across instances.
- **USE_FLAG semantics** on `_lang` are not synced — main's value is authoritative for the menu-visibility flag.

## 6. Further Considerations

- **Untranslated menus (overseas installs):** with fallback to main, non-base-language deployments see base-language text instead of nulls. Track a report of missing translations for seed maintenance.
- **Language change at runtime:** when the user changes language, `Principal.lang` must be updated immediately so the next `CommonUtil.getLang()` call reflects it.
- **`get-awx-menu-list` per-language rows:** confirm whether any consumer intentionally relies on per-language rows before applying dedupe.
- **Selector exclusion:** confirm the multilingual screen form — is it "pick 1 language" (selector) or "grid of all languages" (filter row)? Determines where the exclusion is enforced.
- **Reconciliation trigger location:** patch-end `CALL` only, versus patch-end + app-boot fail-safe. Second option is safer but needs concurrency handling.
- **First transition migration** must run exactly once; guard with `NOT EXISTS` on `LANG='ko'`.

## 7. References

- Requirement: R26015 – Menu Multilingual, Plan B design (Confluence)
- Related development ticket: AWF-AN-06 R26015 – Improved Menu Multilingual (Plan A, superseded)
- Common-code shared design: `SystemLanguageProvider` §5.1
- Source files:
  - `interfaces/menu/controller/MenuController.java`
  - `business/menu/service/MenuServiceImpl.java`
  - `business/menu/mymenu/service/MyMenuServiceImpl.java` (fallback reference)
  - `domain/menu/repository/MenuRepository.java`, `MenuLangRepository.java`, `MenuQueryDslRepositoryImpl.java`
  - `domain/menu/entity/Menu.java`, `MenuManagementLang.java`
  - `domain/system/configuration/…`, `foundation/framework/common/util/CommonUtil.java`
  - Patch DML: `portal-backend/schema/awx/latest/*_dml_*.sql`

## 8. Other

**Development priorities (from §7 of the requirement):**

| Priority | Task |
|---|---|
| P0 | `SystemLanguageProvider` + accessor (shared), replace `CommonUtil.getLang()` `"ko"` fallback |
| P1 (core) | `/list` / `/{menuId}` / `/init` fallback (§5.3), multilingual guard + selector exclude (§5.4), reconciliation SP (§6.2) |
| P1 (DB) | Patch script rule change (§6.4) + first transition migration (§6.3) — portal-backend DML |
| P1.5 | `get-awx-menu-list` fallback + row dedupe |
| P2 | Overseas install verification, untranslated report |
| P3 | Language change → session `Principal.lang` immediate reflection verification |

---

## Open Questions

| # | Question | Raised By | Status |
|---|---|---|---|
| 1 | `tbl_v3_menu_mgmt_lang.USE_FLAG` — is this a per-language display flag or a copy of main? Determines sync policy. | Dev | Open |
| 2 | Multilingual screen form — one-language selector or all-languages grid? Determines where the base-language exclusion is applied (selector vs. filter). | Dev | Open |
| 3 | Does any consumer of `get-awx-menu-list` intentionally rely on per-language rows before we apply COALESCE + dedupe? | Dev | Open |
| 4 | Reconciliation trigger — patch-end `CALL` only, or add app-boot fail-safe (needs DB-lock for multi-instance)? | Dev | Open |
| 5 | Exact error code / message key for base-language write rejection (`err.xxxx.defaultLangNotAllowedInMultilingual`) — confirm final naming with the i18n owner. | Dev | Open |
| 6 | If `system.default.language` is changed post-deployment, is a manual re-run of `sp_reconcile_menu_base_lang()` acceptable, or must the change be blocked / automated? | Dev | Open |
