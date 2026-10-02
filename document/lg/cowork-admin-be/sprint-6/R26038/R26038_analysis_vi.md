# R26038 — Notice: áp dụng Multi-Tenant theo công ty

## 1. Overview
### 1.1. Applicable Versions
Chưa xác định.

### 1.2. Summary
Hệ thống chạy multi-tenant trên multi-cluster nên Notice cần phân biệt theo công ty (`compCd`).

| Actual | Expected | Solution |
|---|---|---|
| Notice dùng chung cho mọi công ty | Mỗi Notice chỉ hiển thị cho công ty được chọn | Thêm bảng quan hệ Notice–Company; Admin chọn nhiều công ty khi đăng ký/sửa; thêm điều kiện lọc theo công ty ở danh sách |

Phạm vi: chỉ Admin Portal (Board > Notice). Phía Portal (lọc theo `compCd` user chọn khi login) do team khác làm.

## 2. Requirements
- **Danh sách:** thêm điều kiện tìm kiếm **Company** (combo: All mặc định + các công ty), thêm cột công ty trên grid và trong file Excel của API download.
- **Chi tiết (đăng ký/sửa/xem):** thêm khu vực công ty ở trên cùng, radio **All / Individual**. Chọn Individual → chọn nhiều `compCd` bằng chip.
- **DB:** thêm bảng `tbl_notice_comp_rel`.
- Danh sách công ty lấy từ common code `COMP`; FE tự gọi `/v1/api/code/list` với `codeType = 'COMP'`, BE không thêm API.

## 3. Mechanism Analysis
### 3.1. DB Impact
#### 3.1.1. DDL
Thêm bảng `tbl_notice_comp_rel`:

| Column | Type | Key |
|---|---|---|
| NOTICE_ID | varchar(64) | PK, FK → `tbl_notice_mgmt.NOTICE_ID` |
| COMP_CD | varchar(128) | PK, FK logic → `tbl_cmn_code.CODE_ID` (code_type = `COMP`) |

Bỏ các cột system (first_reg_user…) theo ERD. Không tạo được FK cứng sang `tbl_cmn_code` vì PK bảng đó là (`CODE_TYPE`, `CODE_ID`) mà bảng mới chỉ có `COMP_CD`.

#### 3.1.2. Init Data
None.

### 3.2. API Impact

| Method | Endpoint | Change |
|---|---|---|
| POST | `/v1/api/board/notice/list` | **Changed**<br>- Input: thêm `compCd` (String), `null`/rỗng = All (không lọc). Có `compCd` thì chỉ trả Notice có công ty trùng `compCd` (không kèm Notice dành cho All)<br>- Output mỗi Notice: thêm `compCdList` (List, rỗng nếu All) và `compNm` (tên công ty nối bằng dấu phẩy, `null` nếu All) |
| POST | `/v1/api/board/notice/download-list` | **Changed**<br>- Input: thêm `compCd`, giống `/list`<br>- Excel: thêm cột Company (`compNm`), Notice dành cho All để trống |
| GET | `/v1/api/board/notice/{noticeId}` | **Changed**<br>- Output `noticeInfo`: thêm `compCdList` (List, rỗng nếu All) |
| POST | `/v1/api/board/notice/create` | **Changed**<br>- Input: thêm `compCdList` (List), `null`/rỗng = All, không lưu dòng nào<br>- Mỗi công ty lưu 1 dòng vào `tbl_notice_comp_rel`<br>- `compCd` không thuộc code `COMP` → 400, `err.13.isInvalid` |
| POST | `/v1/api/board/notice/update` | **Changed**<br>- Input: thêm `compCdList`, xử lý như `create`<br>- Xoá dòng cũ của Notice rồi lưu lại theo danh sách mới |
| POST | `/v1/api/board/notice/delete` | Unchanged |

`compCd` là `CODE_ID` của code `COMP` (vd `LGE`, `DAP`).

### 3.3. UI Impact
- List: combo **Company** (All + các công ty) cạnh các điều kiện tìm kiếm, giống combo Company ở màn User; thêm cột công ty trên grid.
- Detail: radio All/Individual + chip chọn nhiều công ty ở đầu form. Chọn All thì ẩn/disable chip.

## 4. Architecture Decision
- **All = không có dòng rel** (thay vì lưu đủ mọi công ty): Notice cũ tự thành All, công ty mới thêm sau vẫn thấy Notice All mà không cần migrate.
- Lọc bằng `EXISTS` (không JOIN) để không nhân đôi dòng Notice khi có nhiều công ty.

## 5. Restrictions
- Lưu Notice + dòng rel trong cùng 1 transaction (create/update).
- Không có FK cứng sang `tbl_cmn_code` (xem 3.1.1), cần validate `compCd` thuộc code `COMP` ở tầng service (cùng nguồn với `/v1/api/code/list`), sai thì trả `err.13.isInvalid`.

## 6. Further Considerations
- Điều kiện công ty phải thêm ở **cả** `retrieveNoticeList` và `retrieveNoticeListCount` (2 hàm trùng logic filter), nếu không tổng số bản ghi lệch với danh sách.
- Bảng `tbl_notice_mgmt` đã có cột `PLATFORM_CODE` (lọc theo `platformCode` của user). Cần xác nhận không trùng vai trò với `compCd`.
- Xoá Notice là soft delete nên dòng rel giữ nguyên, không ảnh hưởng.

## 7. References
- Confluence: `R26038_공지사항 개선` (pageId 1640892440)

---

## Open Questions
| # | Question | Raised By | Status | Answer |
|---|---|---|---|---|
| 1 | Notice cũ (chưa có dòng rel) xem là All, hay cần migrate thành đủ các công ty? | Dev | ✅ Resolved | Là All, không cần migrate |
| 2 | "All" lưu bằng không có dòng rel hay lưu đủ mọi `compCd`? | Dev | ✅ Resolved | All: FE truyền `compCdList` null hoặc rỗng, BE không lưu gì vào `tbl_notice_comp_rel` |
| 3 | Danh sách Notice và file Excel của API download có cần cột công ty không? | Dev | ✅ Resolved | Có, cả grid lẫn header Excel |
| 4 | Nhãn UI tiếng Anh của trường công ty (affiliated company) trên màn Notice? | Dev | ✅ Resolved | "Company", làm giống combo Company ở màn User |
| 5 | Combo Company gồm những công ty nào? | Dev | ✅ Resolved | FE tự gọi `/v1/api/code/list` với `codeType = 'COMP'` |
| 6 | Notice có `compCd` ≠ công ty của Admin đang đăng nhập thì Admin có được sửa/xoá không? | Dev | ✅ Resolved | Admin được quản lý (xem/sửa/xoá) tất cả Notice, không giới hạn theo công ty |
