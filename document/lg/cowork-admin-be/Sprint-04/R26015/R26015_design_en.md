# R26015 — Menu Multilingual Design (Plan B)

> **This document is written for the pre-development phase** — describing the idea, design, and implementation plan. It is not a completion report.
> Audience: Dev, BA, Tester.

---

## Overview

R26015 requires applying multilingual support to the Menu management screen. The original doc from the dev team proposed **Plan A** (store the base language in both the main table and the multilingual table + two-way sync). After reviewing the actual code, the platform team proposed **Plan B** (main table = base language only, multilingual table = other languages) — simpler, aligned with the existing schema, and structurally resolves the list/detail inconsistency bug.

This document finalizes Plan B and describes how to implement it.

---

## 1. Terminology (Plan A vs Plan B)

| | Where base language is stored | Runtime sync |
|---|---|---|
| **Plan A** (original proposal) | Both main table + multilingual table | Update both tables |
| **Plan B** (finalized) | Main table only | Not needed (multilingual table never contains base language) |

**Base language** = the system's default language, configured per install country (Korea = `ko`, Japan = `ja`, ...). Stored in `tbl_configuration_mgmt` under key `system.default.language`.

---

## 2. Current code state (admin-be)

Each API has its own `menuNm` source → inconsistent behavior:

| API path | `menuNm` source | Fallback | Issue |
|---|---|---|---|
| `POST /list` | Main table | None | Always displays Korean even when user changes language |
| `GET /{menuId}` | Main table | None | Does not accept `lang` param |
| `POST /update` | Writes main table | — | (Correct — writes single table) |
| `POST /init` (permission menu) | Multilingual table | None | Bug: missing translation → `menuNm = null` |
| `GET /get-as-tree` | `COALESCE(lang, main)` | Yes | ✅ Already follows Plan B pattern |
| `POST /get-awx-menu-list` ⚠️ | Main table | None (row dup) | Language not applied + row-duplication risk. **Currently no admin-be UI screen calls this API** — could be legacy or used by another client. Needs confirmation before touching. |
| `POST /my-menu/*` | Main + lang override | Yes | ✅ Already follows Plan B pattern |
| `POST /*-multilingual` (CRUD) | Multilingual table | — | No guard for base language |

`CommonUtil.getLang()` hard-codes `"ko"` as the fallback when the Principal has no language set.

**Conclusion:** The main table `tbl_v3_menu_mgmt` **has no `LANG` column** → it is already a single-language canonical store. This fits Plan B naturally.

---

## 3. Why Plan B instead of Plan A

1. **Schema is already Plan-B-ready** — the main table has no `LANG`, so treating its value as the base language is natural.
2. **`updateMenu` currently writes only to the main table** — Plan A would force dual-write, adding pointless overhead. Plan B keeps the current behavior for base-language users.
3. **The list/detail inconsistency bug disappears by design** — because the base language exists in only one place, both list and detail read from the same source.
4. **No dual-write** → avoids race conditions and cross-table locks during updates.
5. **Two reference patterns already exist in the codebase**: `get-as-tree` and `MyMenu` both use `COALESCE(lang, main)`.

---

## 4. Plan B design

### 4.1. Invariants (must always hold)

- `tbl_v3_menu_mgmt` (main) = **base-language values** (MENU_NM, MENU_DESC).
- `tbl_v3_menu_mgmt_lang` = **only non-base languages**.
- **The multilingual table must not contain any record where `LANG = system.default.language`** in the steady state. (A patch DML file may temporarily create such a record, but the reconcile procedure must clean it up before the file ends.)

### 4.2. Data model (no schema change)

| Table | Key columns | Content |
|---|---|---|
| `tbl_v3_menu_mgmt` (entity `Menu`, PK `MENU_ID`) | MENU_NM, MENU_DESC, USE_FLAG, MENU_LEVEL, MENU_ORDER, UPPER_MENU_ID, URL_INFO, ... | Base-language values + all menu structural attributes |
| `tbl_v3_menu_mgmt_lang` (entity `MenuManagementLang`, PK `MENU_ID + LANG`) | MENU_NM, MENU_DESC, USE_FLAG | Values for languages other than the base language |

### 4.3. Read/display rules (based on user language)

**Menu list / detail / permission menu:**
`value = COALESCE(lang[user language], main)` → show in the user's language, fall back to the base language if missing.

**Multilingual admin screen:**
- Exclude the user's current language (they're editing it on the detail screen).
- The base language always appears in the list (when user ≠ base) — data sourced from the main table.
- Other languages sourced from the multilingual table.

Example with base = `ko`:

| User language | List/Detail shows | Multilingual admin shows (user excluded) |
|---|---|---|
| `ko` | `ko` (from main) | `en, ja, de` (from lang) |
| `en` | `en` (if present) or `ko` fallback | `ko` (from main), `ja, de` (from lang) |
| `ja` | `ja` (if present) or `ko` fallback | `ko` (from main), `en, de` (from lang) |

### 4.4. Per-API changes (AS-IS → TO-BE)

| API | AS-IS | TO-BE |
|---|---|---|
| `POST /menu/list` | menuNm = main | `COALESCE(lang[user], main)`; search LIKE also uses COALESCE |
| `GET /menu/{menuId}` | main, does not receive `lang` | Receives `lang` (from Principal); COALESCE fallback |
| `POST /menu/update` | UPDATE main | Branch: user = base → UPDATE main; otherwise → UPSERT lang |
| `POST /menu/init` | lang only (null if missing) | `COALESCE(lang, main)` — fixes the null bug |
| `POST /menu/get-awx-menu-list` ⚠️ | main + multi-lang join (dup rows) | `COALESCE(lang, main)` with `LANG = :userLang` (single join, dedup). **Admin-be UI does not call this — confirm scope before implementing.** |
| Multilingual CRUD (insert/update/delete) | Writes lang regardless of language | If `LANG = base` → route to UPDATE main (insert/update) or reject (delete) |
| `POST /menu/get-multilingual-list` | Returns all rows from lang | UNION ALL (main + lang), excludes user language |
| `POST /menu/get-multilingual` | Returns from lang | If `lang = base` → return from main; otherwise → from lang |

→ **Key insight:** because the base language exists only in main, when list and detail both read via the COALESCE pattern they always agree → **the list/detail inconsistency bug is eliminated at the design level, no code fix required.**

---

## 5. Implementation details

### 5.1. `system.default.language` (shared with common code)

**Storage:** `tbl_configuration_mgmt` (`CONFIG_KEY = 'system.default.language'`, `CONFIG_VALUE = 'ko' | 'ja' | 'en' | 'de'`, read-only, cannot be updated via UI).

**Read:** Component `SystemLanguageProvider` (already exists in the codebase) — caches in memory, exposes `getDefaultLanguage()`. No need to create new; just verify it's wired in the right places.

Shared with the Common Code Plan B design (parallel R26015 track) so both menu + code branches stay in sync.

### 5.2. Replace the hard-coded `"ko"`

The only place inside the Menu module: `CommonUtil.getLang()` falls back to `"ko"` → replace with `systemLanguageProvider.getDefaultLanguage()`. (Already wired — verify it works.)

### 5.3. Add COALESCE fallback for list/detail/init

**Standard pattern (JPQL):**
```
SELECT NEW Menu(
    m.menuId,
    COALESCE(ml.menuNm, m.menuNm),
    COALESCE(ml.menuDesc, m.menuDesc),
    ... (structural fields from m)
)
FROM Menu m
LEFT JOIN MenuManagementLang ml
       ON ml.menuId = m.menuId AND ml.menuLang = :lang
WHERE ...
  AND (:menuNm IS NULL OR COALESCE(ml.menuNm, m.menuNm) LIKE CONCAT('%', :menuNm, '%'))
```

**Apply to:**
- `MenuRepository.retrieveMenuPage` → `/list`
- `MenuRepository.retrieveMenuDetail` → `/{menuId}` (add `:lang` param)
- `MenuQueryDslRepositoryImpl.retrieveMenuList` → `/init` (use `Expressions.stringTemplate("COALESCE({0}, {1})", ...)` for QueryDSL; put `ml.menuLang = userLang` in the ON clause, not WHERE, so menus without a translation still appear)
- `MenuRepository.retrieveAwxMenuList` → `/get-awx-menu-list` (native SQL, add `SELECT DISTINCT`)

### 5.4. Multilingual admin screen = exclude user language

The query returns the list of translations **excluding the user's current language**. The base language (when ≠ user) is always present, sourced from the main table.

**Approach — UNION ALL native query** (following the existing pattern in `CodeLangRepository.retrieveCombinedCmlCmnCodeList`):

```
SELECT * FROM (
    -- Branch 1: base row synthesized from the main table
    SELECT M.MENU_ID AS menuId, :baseLang AS menuLang, ...
    FROM tbl_v3_menu_mgmt M
    WHERE M.MENU_ID = :menuId AND :baseLang <> :userLang

    UNION ALL

    -- Branch 2: languages from the multilingual table, excluding user language
    SELECT L.MENU_ID AS menuId, L.LANG AS menuLang, ...
    FROM tbl_v3_menu_mgmt_lang L
    WHERE L.MENU_ID = :menuId AND L.LANG <> :userLang
) combined
ORDER BY combined.menuLang
```

Ship with a matching `countQuery` UNION. Returns `Page<Tuple>` → the service layer maps to DTO.

**Benefit:** pagination is handled naturally by Spring `Page`, no need for prepend-base-row logic or offset shifting in the service layer, no page-size drift.

### 5.5. Handling user language on create/update/delete

Menus have **no runtime create/delete API** — new menus come through seed/patch DML. At runtime only updates and translation CRUD are exposed.

**API `/menu/update`** — branch by user language:

| User language | DB behavior |
|---|---|
| = base (e.g., `ko`) | `UPDATE tbl_v3_menu_mgmt SET MENU_NM=?, MENU_DESC=?` |
| ≠ base (`en`, `ja`, `de`) | `UPSERT tbl_v3_menu_mgmt_lang (MENU_ID, LANG=userLang, MENU_NM=?, MENU_DESC=?)`, main table untouched |

**APIs `/*-multilingual`** — base-language guard:

| API | If `LANG = base` | If `LANG ≠ base` |
|---|---|---|
| `/insert-multilingual` | Route to UPDATE main (do not insert into lang) | Normal insert into lang |
| `/update-multilingual` | Route to UPDATE main | Normal update on lang |
| `/delete-multilingual` | Reject (HTTP 400, `err.menu.baselang.deleteNotAllowed`) | Normal delete on lang |
| `/get-multilingual` | Return from main | Return from lang |

The guard ensures invariant 4.1 is never violated from a runtime endpoint.

---

## 6. Data migration & patch automation

### 6.1. Rules for new patch DML

- **Values (MENU_NM, MENU_DESC):** UPSERT **all languages, including the base language**, into `tbl_v3_menu_mgmt_lang`. Do not UPDATE the main table directly.
- **Structural columns** (MENU_LEVEL, MENU_ORDER, UPPER_MENU_ID, URL_INFO, USE_FLAG…) still go into the main table via UPSERT.
- **At the end of every patch file, call `CALL sp_reconcile_menu_base_lang();`** — the procedure promotes base values from lang to main and deletes base records from lang.

Rationale: the patch doesn't need to know what the base language is (it may differ per install country). The procedure detects the base from config and handles it.

### 6.2. Reconcile procedure (define once, CALL at the end of every patch)

**File:** create new, e.g. `sp_reconcile_menu_base_lang.sql`.

```sql
DELIMITER //
CREATE PROCEDURE sp_reconcile_menu_base_lang()
BEGIN
    DECLARE v_def VARCHAR(8);

    SELECT CONFIG_VALUE INTO v_def
    FROM tbl_configuration_mgmt
    WHERE CONFIG_TYPE='properties' AND CONFIG_KEY='system.default.language' LIMIT 1;

    IF v_def IS NULL THEN SET v_def='ko'; END IF;

    -- (1) Promote base-language values from lang to main
    UPDATE tbl_v3_menu_mgmt m
      JOIN tbl_v3_menu_mgmt_lang l ON l.MENU_ID = m.MENU_ID
       SET m.MENU_NM   = l.MENU_NM,
           m.MENU_DESC = l.MENU_DESC
     WHERE l.LANG = v_def
       AND l.MENU_NM IS NOT NULL
       AND l.MENU_NM <> '';

    -- (2) Preserve invariant: delete base-language rows from the multilingual table
    DELETE FROM tbl_v3_menu_mgmt_lang WHERE LANG = v_def;
END//
DELIMITER ;
```

**Characteristics:**
- **Idempotent** — safe to run multiple times (if nothing to promote/delete, UPDATE/DELETE affects 0 rows).
- **Does not promote `USE_FLAG`** — USE_FLAG in lang is a per-language attribute (whether a translation is displayed), which has different semantics from the structural USE_FLAG in main → main's value is preserved.

### 6.3. One-time migration for existing data

**File:** `R26015_migrate_existing_menu_data.sql`.

```sql
-- (1) Copy current base-language values from main into lang (if not already present)
INSERT INTO tbl_v3_menu_mgmt_lang
    (MENU_ID, LANG, MENU_NM, MENU_DESC, USE_FLAG,
     FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME)
SELECT MENU_ID, 'ko', MENU_NM, MENU_DESC, USE_FLAG,
       'SYSTEM', NOW(), 'SYSTEM', NOW()
  FROM tbl_v3_menu_mgmt m
 WHERE NOT EXISTS (
    SELECT 1 FROM tbl_v3_menu_mgmt_lang l
     WHERE l.MENU_ID = m.MENU_ID AND l.LANG = 'ko'
 );

-- (2) Consolidate base into main + remove base records from lang
CALL sp_reconcile_menu_base_lang();
```

After this step, the data is in Plan B's canonical state (invariant 4.1 preserved).

### 6.4. Patch DML writing rules (current → Plan B)

**Case 1 — Edit a menu name (multiple languages):**
```sql
-- AS-IS (writes main + lang directly)
UPDATE tbl_v3_menu_mgmt      SET MENU_NM='환경설정'       WHERE MENU_ID='M0001';
UPDATE tbl_v3_menu_mgmt_lang SET MENU_NM='Settings'      WHERE MENU_ID='M0001' AND LANG='en';
UPDATE tbl_v3_menu_mgmt_lang SET MENU_NM='設定'           WHERE MENU_ID='M0001' AND LANG='ja';
UPDATE tbl_v3_menu_mgmt_lang SET MENU_NM='Einstellungen' WHERE MENU_ID='M0001' AND LANG='de';

-- TO-BE (UPSERT all languages into lang, do not touch main directly)
INSERT INTO tbl_v3_menu_mgmt_lang (MENU_ID, LANG, MENU_NM, USE_FLAG) VALUES
    ('M0001', 'ko', '환경설정',      'Y'),
    ('M0001', 'en', 'Settings',      'Y'),
    ('M0001', 'ja', '設定',          'Y'),
    ('M0001', 'de', 'Einstellungen', 'Y')
ON DUPLICATE KEY UPDATE MENU_NM=VALUES(MENU_NM), USE_FLAG=VALUES(USE_FLAG);
```

**Case 2 — Edit Korean only (base language):**
```sql
INSERT INTO tbl_v3_menu_mgmt_lang (MENU_ID, LANG, MENU_NM, USE_FLAG) VALUES
    ('M0001', 'ko', '환경설정', 'Y')
ON DUPLICATE KEY UPDATE MENU_NM=VALUES(MENU_NM);
```

**Case 3 — New menu (structure into main, multi-language values into lang):**
```sql
-- Structure into main (no name/desc value — reconcile will fill it in)
INSERT INTO tbl_v3_menu_mgmt
    (MENU_ID, MENU_NM, MENU_LEVEL, MENU_ORDER, UPPER_MENU_ID, URL_INFO, USE_FLAG)
VALUES ('M9999', '(temp)', 2, 10, 'M0001', '/x', 'Y')
ON DUPLICATE KEY UPDATE
    MENU_LEVEL=VALUES(MENU_LEVEL),
    MENU_ORDER=VALUES(MENU_ORDER),
    USE_FLAG  =VALUES(USE_FLAG);

-- All-language values into lang (including ko)
INSERT INTO tbl_v3_menu_mgmt_lang (MENU_ID, LANG, MENU_NM, USE_FLAG) VALUES
    ('M9999', 'ko', '새 메뉴',      'Y'),
    ('M9999', 'en', 'New Menu',    'Y'),
    ('M9999', 'ja', '新メニュー',   'Y'),
    ('M9999', 'de', 'Neues Menü',  'Y')
ON DUPLICATE KEY UPDATE MENU_NM=VALUES(MENU_NM), USE_FLAG=VALUES(USE_FLAG);
```

**End of every patch file (MANDATORY):**
```sql
CALL sp_reconcile_menu_base_lang();
```

### 6.5. Safety net & verification

- **Safety net:** at app boot, run reconcile once (with a DB advisory lock for multi-instance deployments) as a fallback in case a patch forgot the `CALL`.
- **Post-patch verification:**
  - `SELECT COUNT(*) FROM tbl_v3_menu_mgmt_lang WHERE LANG = @base` must equal 0.
  - Random spot-check a few menuIds: main.MENU_NM equals the latest base value from the patch.

---

## 7. Development plan by priority

| Priority | Work item | Notes |
|---|---|---|
| **P0** (base=ko, no impact) | (1) Init the `system.default.language` config. (2) Verify `CommonUtil.getLang()` reads from `SystemLanguageProvider`. | Safe to deploy — behavior unchanged when base=`ko`. |
| **P1** (core) | (1) Add COALESCE for `/list`, `/{menuId}`, `/init` (5.3). (2) Update branch in `/update` (5.5). (3) Base guard on the 3 `/-multilingual` APIs (5.5). (4) UNION ALL for `/get-multilingual-list` (5.4). | Fixes the `/init` null bug at the same time. |
| **P1 (DB)** | (1) Create `sp_reconcile_menu_base_lang`. (2) One-time migration. (3) Update patch DML writing rules (6.4). | |
| **P2** (international) | Verify with deployments where base ≠ ko (Japan, Germany…). Dashboard/log for missing translations. | |
| **P3** (verify) | Verify that user language changes (`/user/update-language`) refresh the session immediately. | Existing gap. |
| **P3** (pending confirmation) | `/get-awx-menu-list` — COALESCE + dedup. **Deferred** until we confirm which client(s) still use this API (see Open Question 4). If legacy → deprecate instead of fixing. | No admin-be UI screen calls it → not a user-visible path. |

---

## 8. Test checklist

- [ ] Base = `ko`: after P0 deployment, menu list/tree/sidebar are unchanged from before.
- [ ] User switches to `en` → menu list, detail, `/init` all render in `en`, falling back to `ko` when missing.
- [ ] `/init`: a menu with no `en` translation returns `menuNm != null` (falls back to main).
- [ ] Multilingual admin: the user's current language is excluded from the list; the base language is present (data from main).
- [ ] Insert/update multilingual with `LANG = base` → routed to main; the lang table has no base-language record.
- [ ] Delete multilingual with `LANG = base` → HTTP 400.
- [ ] `/get-awx-menu-list`: one row per menu; language matches user.
- [ ] New patch DML: after running → `SELECT COUNT lang WHERE LANG=@base = 0`; re-running → no error (idempotent).
- [ ] One-time migration: after running, `LANG=ko` is gone from lang; the Korean values are preserved in main.
- [ ] Deploy with base = `ja` (Japan customer simulation): system uses `ja` as base, no hard-coded `ko` anywhere.

---

## 9. Open questions for PM/team

| # | Question | Raised by | Status |
|---|---|---|---|
| 1 | Do we need a UI for SAdmin to trigger the reconcile procedure, or is `CALL` at the end of every patch enough? | Dev | Open |
| 2 | What does `USE_FLAG` in the multilingual table mean (hide a menu per language?) — need confirmation to avoid mishandling it in reconcile. | Dev | Open |
| 3 | Is changing `system.default.language` after the system has gone live (e.g., upgrading a Korean install to a Japanese install) in scope? If yes → we need a re-migration flow. | Dev | Open |
| 4 | `/get-awx-menu-list` — **no admin-be UI screen currently calls it.** Please confirm: (a) is this API still used by other clients (portal, external…)? (b) if legacy → can it be deprecated instead of fixed? (c) if still used → is any screen intentionally relying on multiple rows per language? | Dev | Open |
| 5 | Should `GET /menu/{menuId}` receive `lang` via query param, header, or Principal? Standardize the convention. | Dev | Open |
| 6 | Does the Multilingual screen allow non-base-language users to edit the base-language row? (5.5 routes to main, but does the UI show an Edit button on the base row?) | Dev | Open |

---

## 10. Related files/code

**Backend files:**
- `interfaces/menu/controller/MenuController.java` — the 10 listed endpoints.
- `business/menu/service/MenuServiceImpl.java`, `MenuService.java` — branch + guard logic.
- `business/mymenu/service/MyMenuServiceImpl.java` — reference COALESCE pattern.
- `domain/menu/repository/MenuRepository.java`, `MenuLangRepository.java`, `MenuQueryDslRepositoryImpl.java` — where COALESCE + UNION ALL go.
- `domain/menu/entity/Menu.java`, `MenuManagementLang.java` — no DDL change.
- `common/config/SystemLanguageProvider.java` — verify wiring.
- `foundation/framework/common/util/CommonUtil.java` — replace hard-coded `"ko"`.
- `domain/code/repository/CodeLangRepository.java` (`retrieveCombinedCmlCmnCodeList`) — reference UNION ALL pattern.

**DB/Patch files:**
- `portal-backend/schema/awx/latest/*_dml_*.sql` — target patch DML location.
- Create 3 new files: config init, reconcile procedure, one-time migration.

---

## Parallel note

R26015 also has a parallel track applying multilingual support to **Common Code** — same Plan B design. Recommend keeping the two tracks in sync: share `system.default.language`, share the reconcile pattern, share the patch DML writing rules. Consult the Common Code design doc (if available) before starting implementation.
