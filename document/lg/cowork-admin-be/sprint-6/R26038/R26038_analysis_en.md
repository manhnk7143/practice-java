# R26038 — Notice: apply Multi-Tenant by company

## 1. Overview
### 1.1. Applicable Versions
Not determined.

### 1.2. Summary
The system runs multi-tenant on multi-cluster, so notices must be distinguished by company (`compCd`).

| Actual | Expected | Solution |
|---|---|---|
| A notice is shared by all companies | A notice is shown only to the selected companies | Add a Notice–Company relation table; Admin selects multiple companies when registering/editing; add a company search condition to the list |

Scope: Admin Portal only (Board > Notice). The Portal side (filtering by the `compCd` the user selects at login) is handled by another team.

## 2. Requirements
- **List:** add a **Company** search condition (combo: All by default + the companies), add a company column to the grid and to the Excel file of the download API.
- **Detail (register/edit/view):** add a company area at the top with an **All / Individual** radio. Selecting Individual allows selecting multiple `compCd` with chips.
- **DB:** add table `tbl_notice_comp_rel`.
- The company list comes from common code `COMP`; FE calls `/v1/api/code/list` with `codeType = 'COMP'` by itself, BE adds no API.

## 3. Mechanism Analysis
### 3.1. DB Impact
#### 3.1.1. DDL
Add table `tbl_notice_comp_rel`:

| Column | Type | Key |
|---|---|---|
| NOTICE_ID | varchar(64) | PK, FK → `tbl_notice_mgmt.NOTICE_ID` |
| COMP_CD | varchar(128) | PK, logical FK → `tbl_cmn_code.CODE_ID` (code_type = `COMP`) |

System columns (first_reg_user…) are omitted as in the ERD. A hard FK to `tbl_cmn_code` cannot be created because that table's PK is (`CODE_TYPE`, `CODE_ID`) while the new table only has `COMP_CD`.

#### 3.1.2. Init Data
None.

### 3.2. API Impact

| Method | Endpoint | Change |
|---|---|---|
| POST | `/v1/api/board/notice/list` | **Changed**<br>- Input: add `compCd` (String), `null`/empty = All (no filter). With `compCd`, returns only notices that contain that company (notices for All are not included)<br>- Output per notice: add `compCdList` (List, empty if All) and `compNm` (company names joined by comma, `null` if All) |
| POST | `/v1/api/board/notice/download-list` | **Changed**<br>- Input: add `compCd`, same as `/list`<br>- Excel: add a Company column (`compNm`), left blank for notices for All |
| GET | `/v1/api/board/notice/{noticeId}` | **Changed**<br>- Output `noticeInfo`: add `compCdList` (List, empty if All) |
| POST | `/v1/api/board/notice/create` | **Changed**<br>- Input: add `compCdList` (List), `null`/empty = All, no row is stored<br>- Each company is stored as 1 row in `tbl_notice_comp_rel`<br>- `compCd` not in code `COMP` → 400, `err.13.isInvalid` |
| POST | `/v1/api/board/notice/update` | **Changed**<br>- Input: add `compCdList`, handled like `create`<br>- Delete the notice's old rows, then save the new list |
| POST | `/v1/api/board/notice/delete` | Unchanged |

`compCd` is the `CODE_ID` of code `COMP` (e.g. `LGE`, `DAP`).

### 3.3. UI Impact
- List: **Company** combo (All + the companies) next to the other search conditions, same as the Company combo on the User screen; add a company column to the grid.
- Detail: All/Individual radio + chips to select multiple companies at the top of the form. Selecting All hides/disables the chips.

## 4. Architecture Decision
- **All = no relation row** (instead of storing every company): existing notices automatically become All, and companies added later still see All notices without migration.
- Filter with `EXISTS` (not JOIN) so a notice is not duplicated when it has multiple companies.

## 5. Restrictions
- Save the notice and its relation rows in the same transaction (create/update).
- There is no hard FK to `tbl_cmn_code` (see 3.1.1), so `compCd` must be validated against code `COMP` in the service layer (same source as `/v1/api/code/list`); an invalid value returns `err.13.isInvalid`.

## 6. Further Considerations
- The company condition must be added to **both** `retrieveNoticeList` and `retrieveNoticeListCount` (two functions with duplicated filter logic), otherwise the total count differs from the list.
- Table `tbl_notice_mgmt` already has a `PLATFORM_CODE` column (filtered by the user's `platformCode`). Confirm it does not overlap with `compCd`.
- Deleting a notice is a soft delete, so the relation rows are kept and have no effect.

## 7. References
- Confluence: `R26038_공지사항 개선` (pageId 1640892440)

---

## Open Questions
| # | Question | Raised By | Status | Answer |
|---|---|---|---|---|
| 1 | Are existing notices (no relation row) treated as All, or must they be migrated to every company? | Dev | ✅ Resolved | Treated as All, no migration |
| 2 | Is "All" stored as no relation row, or as every `compCd`? | Dev | ✅ Resolved | For All, FE sends `compCdList` as null or empty, BE stores nothing in `tbl_notice_comp_rel` |
| 3 | Do the notice list and the Excel file of the download API need a company column? | Dev | ✅ Resolved | Yes, both the grid and the Excel header |
| 4 | What is the English UI label of the company field on the Notice screen? | Dev | ✅ Resolved | "Company", same as the Company combo on the User screen |
| 5 | Which companies does the Company combo contain? | Dev | ✅ Resolved | FE calls `/v1/api/code/list` with `codeType = 'COMP'` by itself |
| 6 | If a notice's `compCd` differs from the logged-in Admin's company, can the Admin edit/delete it? | Dev | ✅ Resolved | Admin can manage (view/edit/delete) all notices, no company restriction |
