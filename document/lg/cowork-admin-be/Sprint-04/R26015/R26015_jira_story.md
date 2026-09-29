# R26015 — Improved Menu Multilingual (Plan B)

## Title jira
R26015 — Apply multilingual to Menu screen (Base language in main table only, fallback via COALESCE)

## Story Description
As a System Administrator / end user of AgenticWorks Admin
I want the Menu list, detail and left-side menu to display in my current UI language, with a fallback to the base language when translation is missing
So that I can operate the system in my preferred language without seeing null values or hard-coded Korean labels

## Acceptance Criteria
- Menu list (`/v1/api/menu/list`), detail (`/v1/api/menu/{menuId}`), permission menu (`/v1/api/menu/init`) and menu tree (`/v1/api/menu/get-as-tree`) return `menuNm`/`menuDesc` = `COALESCE(lang[userLang], main)`; no more null and no more forced Korean.
- All read queries LEFT JOIN on `tbl_v3_menu_mgmt_lang` MUST include `ml.useFlag = 'Y'` in the ON clause — a lang record with `USE_FLAG='N'` is treated as "translation hidden" and triggers fallback to main.
- Response field `menuLang` MUST be non-null in every menu row (coalesce with the request's user language) so the FE does not accidentally hide rows when a translation is missing.
- Update menu (`/v1/api/menu/update`): if user language = `system.default.language` → update `tbl_v3_menu_mgmt`; otherwise UPSERT into `tbl_v3_menu_mgmt_lang` only, main stays intact.
- Multilingual CRUD (`/insert-multilingual`, `/update-multilingual`): if user picks the base language → route the write to `tbl_v3_menu_mgmt` (main); otherwise write to `tbl_v3_menu_mgmt_lang`. The base-language row therefore never exists in the lang table.
- Multilingual admin grid excludes the user's current UI language (base language sourced from main, other rows from lang).
- `system.default.language` is read from `tbl_configuration_mgmt` (view-only) and replaces the hard-coded `"ko"` fallback in `CommonUtil.getLang()`.
- Idempotent reconciliation procedure `sp_reconcile_menu_base_lang` exists; running it (or the one-time migration script) leaves 0 rows in `tbl_v3_menu_mgmt_lang` with `LANG = system.default.language`.

## Specification
- Adopted design: **Plan B** — main table = base language single source of truth; lang table stores non-base languages only. Do NOT dual-write.
- No DDL change on `tbl_v3_menu_mgmt` / `tbl_v3_menu_mgmt_lang`; only add config row + stored procedure.
- Menu rows are seeded/patched (no runtime create/delete API), so patch DML must UPSERT all languages into `_lang` then `CALL sp_reconcile_menu_base_lang()` at file end.
- `MyMenuServiceImpl` already uses the target COALESCE + `useFlag='Y'` pattern — reuse it as the reference.
- Existing bugs fixed by this ticket:
  - `/init` returns `menuNm = null` when the translation is missing.
  - `/get-as-tree` returns the lang value even when the lang record is hidden (`USE_FLAG='N'`).
  - `/init` FE hides menus whose `menuLang` comes back as null.
- **Out of scope / deferred:**
  - `/delete-multilingual`: current admin UI has no delete button — endpoint remains guarded (delete of base language rejected) but no end-user flow uses it. Confirm with PM whether to deprecate.
  - `/get-awx-menu-list`: no admin UI currently calls it (see Open Question 4 in design doc). Fix deferred to P3 until scope confirmed.
