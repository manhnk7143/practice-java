## Title jira
[R26038] Notice: apply multi-tenant by company

---

## VI

**Story Description**
As a System Administrator
I want to chọn công ty áp dụng cho từng Notice
So that mỗi công ty chỉ thấy Notice dành cho mình

**Acceptance Criteria**
- [ ] Danh sách Notice có điều kiện tìm kiếm Company (mặc định All) và cột Company (cả trong file Excel).
- [ ] Màn đăng ký/sửa/xem chi tiết có khu vực Company: chọn All hoặc Individual (chọn nhiều công ty).
- [ ] Notice cũ được xem là All.

**Specification**
- Thêm bảng `tbl_notice_comp_rel`; chọn All thì không lưu dòng nào.
- Phần hiển thị Notice trên Portal do team khác làm.

---

## EN

**Story Description**
As a System Administrator
I want to choose which companies each notice applies to
So that each company only sees the notices meant for it

**Acceptance Criteria**
- [ ] The notice list has a Company search condition (default All) and a Company column (also in the Excel file).
- [ ] The register/edit/detail screen has a Company area: choose All or Individual (multiple companies).
- [ ] Existing notices are treated as All.

**Specification**
- Add table `tbl_notice_comp_rel`; choosing All stores no rows.
- Showing notices on the Portal is handled by another team.
