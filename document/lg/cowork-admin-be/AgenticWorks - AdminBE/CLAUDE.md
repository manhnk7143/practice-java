# CLAUDE.md — admin-be

## Tổng quan
Tài liệu này sinh ra để nhằm mục đích phân tích những việc cần làm của backend, note lại những Impact liên quan đến requirement của BA Hàn Quốc. 
Đọc tài liệu này để có thể nắm được yêu cầu chi tiết của requirement, biết được backend đã thực hiện nâng cấp/phát triển mới như thế nào, ảnh hưởng đến flow cũ như thế nào. 

## Quy tắc chung
Khi yêu cầu phân tích, bắt buộc claude phải hỏi user xem đây là sprint mấy để còn lưu file vào đúng vị trí t đã mô tả bên dưới.

### Output path
Tất cả file output lưu tại:
`C:\Users\R40369\Desktop\work\cowork-admin-be\sprint-[No]\[ticket_id]\`

Ví dụ với R26024 trong sprint 4 thì lưu file với đường dẫn như sau:
- `C:\Users\R40369\Desktop\work\cowork-admin-be\sprint-04\R26024\R26024_analysis_en.md`
- `C:\Users\R40369\Desktop\work\cowork-admin-be\sprint-04\R26024\R26024_analysis_vi.md`

---

## Workflow: Requirement → Analysis Doc

### Bước 1 — Sinh Jira Story Content
Sinh **1 file**:
- `C:\Users\R40369\Desktop\work\cowork-admin-be\sprint-[No]\[ticket_id]\[ticket_id]_jira_story.md` — tiếng Anh

Sinh nội dung để tạo/update ticket Jira sau đó lưu vào file trên.

**Quy tắc: ngắn gọn nhất có thể nhưng đủ ý, không viết quá nhiều từ ngữ liên quan kỹ thuật, viết theo kiểu cho user đọc.**

```
## Title jira
Sinh title jira để phục vụ việc tạo ticket, title viết ko dài quá.

## Story Description
As a [role]
I want to [action/feature]
So that I can [benefit/goal]

## Acceptance Criteria
- [điều kiện 1 — mô tả hành vi cụ thể, có thể verify được]
- [điều kiện 2]
- ...

## Specification(Phần này bỏ qua, nếu yêu cầu thì làm)
- [điểm kỹ thuật/nghiệp vụ quan trọng cần dev biết — 1 dòng mỗi điểm]
- [edge case quan trọng]
- [ràng buộc nếu có]
```

Hướng dẫn viết:
- **Story Description**: role = đối tượng dùng chức năng (vd: System Administrator), action = chức năng cụ thể, benefit = lợi ích nghiệp vụ.
- **Acceptance Criteria**: mỗi dòng là 1 điều kiện verify được (Given/When/Then hoặc dạng bullet). Không viết quá 6 dòng.
- **Specification**: các điểm kỹ thuật/business rule cần dev biết mà không nằm trong AC. Không viết quá 5 dòng.

Lưu ý: nội dung Jira story viết ngắn gọn, xúc tích không dài dòng

---

### Bước 2 — Sinh Requirement Analysis Doc

Sinh **2 file**:
- `C:\Users\R40369\Desktop\work\cowork-admin-be\sprint-[No]\[ticket_id]\[ticket_id]_analysis_en.md` — tiếng Anh
- `C:\Users\R40369\Desktop\work\cowork-admin-be\sprint-[No]\[ticket_id]\[ticket_id]_analysis_vi.md` — tiếng Việt

Lưu ý: gen file tiếng Việt để review trước, sau khi review xong, xác nhận gen EN thì mới gen.

**Quy tắc đọc source code:**
- Đọc file `context\repo_map.md` để nắm tổng quan hệ thống
- Dựa vào nội dung requirement, xác định các API/DB liên quan từ repo_map
- Đọc sâu vào đúng file controller/service/entity/repository liên quan để fill thông tin chính xác
- Không đọc lại toàn bộ repo nếu repo_map.md đã tồn tại

**Quy tắc viết document:**
- **Không viết code** vào tài liệu — chỉ viết logic, hướng xử lý bằng ngôn ngữ tự nhiên.
- Nếu có điểm chưa rõ trong requirement → liệt kê vào bảng "Open Questions" để developer trao đổi với PM.
- Tài liệu này sẽ có cấu trúc tổng quan như bên dưới
- Nếu requirement cần có thêm nhiều hơn chỉ mục để mô tả chi tiết hơn thì có thể thêm mục mới vào cấu trúc này.

Cấu trúc tổng quan của document (áp dụng cho cả EN và VI):
```
## 1. Overview
### 1.1. Applicable Versions
Phiên bản áp dụng (nếu biết), hoặc để trống.

### 1.2. Summary
Mô tả ngắn gọn requirement làm gì, tại sao cần làm. Đoạn này cần viết ngắn gọn xúc tích dễ hiểu cho người đọc.
Thêm phần thể mô tả theo dạng Actual | Expected | Solution ở bên dưới.

## 2. Requirements
List các yêu cầu cụ thể từ requirement, bao gồm user scenario. Viết ngắn gọn, mô tả so cho dev nhìn vào là hiểu phải làm gì luôn!

## 3. Mechanism Analysis
### 3.1. DB Impact
#### 3.1.1. DDL (optional)
Mô tả thay đổi schema nếu có (thêm/sửa/xóa bảng, column). Không viết SQL — chỉ mô tả.

#### 3.1.2. Init Data (optional)
Mô tả data cần khởi tạo nếu có.

### 3.2. API Impact
- List API bị ảnh hưởng: method, endpoint, thay đổi input/output/logic (mô tả bằng chữ, không viết code, thể hiện được thêm/xóa field trên tài liệu), Input/output thể hiện dưới dạng JSON cho dễ nhìn.
- Nếu có thay đổi input/output thì thể hiện rõ ra là thay đổi những cái gì.

### 3.3. UI Impact (optional)
Mô tả thay đổi hiển thị phía FE nếu có (popup, disable button, show/hide...).

## 4. Architecture Decision
Mô tả quyết định thiết kế, lý do chọn hướng xử lý này thay vì các hướng khác.

## 5. Restrictions
Các ràng buộc, giới hạn của implementation (performance, security, business rule...).

## 6. Further Considerations
Các trường hợp đặc biệt, edge case, điều kiện biên cần lưu ý.

## 7. References
Link requirement gốc, tài liệu liên quan.

## 8. Other
Thông tin bổ sung khác nếu có.

---

## Open Questions
Bảng liệt kê các điểm chưa rõ — developer cần trao đổi với PM để làm rõ trước khi implement.

| # | Question | Raised By | Status |
|---|---|---|---|
| 1 | [câu hỏi chưa rõ] | Dev | Open |
```

---

### Bước 3 — Tính Function Point (chỉ áp dụng nếu requirement là "New Feature")

**Điều kiện thực thi:** chỉ chạy bước này nếu requirement được phân loại là **New Feature**. Nếu là bug fix, technical task, refactor, cleanup... thì bỏ qua bước này (không tính FP).

Sinh **1 file**:
- `C:\Users\R40369\Desktop\work\cowork-admin-be\sprint-[No]\[ticket_id]\[ticket_id]_fp.md`

**Công thức:** `FP = Basic FP × (1 + UI Factor + Engine Factor)` — 1 FP = 4.85h. Quy đổi: `MD = FP × 4.85 / 8`

#### 1. Basic FP

| Type | FP | Khi nào dùng |
|------|----:|------|
| EI  | 4.0 | Create / Update / Delete / Upload / Approve — thao tác làm thay đổi dữ liệu (ILF) |
| EQ  | 3.9 | Đọc thuần túy, không tính toán/tổng hợp (search, view detail, lookup, history) |
| EO  | 5.2 | Đọc có tính toán/aggregation/dashboard/report/chart/statistic |
| ILF | 7.5 | Dữ liệu do hệ thống hiện tại sở hữu & quản lý (User, Project, Policy...) |
| EIF | 5.4 | Dữ liệu thuộc hệ thống khác nhưng được dùng (Keycloak, SAP, Payment Gateway...) |

> Chỉ tính 1 FP type cho mỗi chức năng, không tính trùng (một màn hình chỉ là EQ hoặc EO, không cả hai).

#### 2. UI Factor
> Chỉ cộng khi UI thực sự phức tạp, cần justify rõ ràng.

| Factor | Weight |
|--------|-------:|
| Block/Card Layout | 0.20 |
| Master Detail | 0.40 |
| Tab | 0.23 |
| Editable Table | 0.50 |
| Infinite Scroll | 0.60 |
| Pinning Column | 0.45 |
| Table Drag Drop | 0.50 |
| Tree Table | 0.45 |
| Tree View | 0.70 |
| Tree Drag Drop | 0.50 |

#### 3. Engine Factor
> Chỉ cộng khi backend xử lý logic thực sự phức tạp.

| Engine | Weight |
|--------|-------:|
| API Aggregator (gọi nhiều API, merge/normalize dữ liệu) | 0.50 |
| Score Calculator | 0.50 |
| Cross System Rule | 0.50 |
| Rule Pipeline | 0.20 |
| Context Passing | 0.20 |
| Dynamic Router | 0.50 |
| State Checkpoint | 0.20 |
| DAG Scheduler | 0.50 |

#### 4. Điều kiện Requirement hợp lệ (Unit Process)
Chỉ tính FP nếu requirement:
- Có ý nghĩa với business
- User thực sự sử dụng
- Hoàn thành một nghiệp vụ trọn vẹn
- Không phải bước trung gian, không tách nhỏ vô lý

#### 5. Quy trình tính
1. Tách requirement thành các Unit Process (VD: Search / View / Create / Update / Delete).
2. Gán FP Type cho từng Unit Process (mục 1).
3. Cộng UI Factor nếu UI đặc biệt (mục 2).
4. Cộng Engine Factor nếu backend phức tạp (mục 3).
5. Tính: `FP = Basic FP × (1 + UI + Engine)`, cộng dồn theo sprint.

**Ví dụ:** Tree Permission (EQ + Tree View) = 3.9 × (1 + 0.7) = **6.63 FP**
