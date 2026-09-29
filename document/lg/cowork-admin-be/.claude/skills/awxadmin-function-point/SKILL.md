---
name: awxadmin-function-point
description: Tính Function Point (FP) và effort (MD) cho requirement được phân loại là New Feature, sinh bảng breakdown chi tiết theo Unit Process. Dùng khi user yêu cầu tính FP / estimate effort cho 1 ticket, chỉ áp dụng cho New Feature (bỏ qua bug fix/technical task/refactor/cleanup).
---

# Function Point Calculator

## Điều kiện thực thi
Chỉ chạy skill này nếu requirement được phân loại là **New Feature**. Nếu là bug fix, technical task, refactor, cleanup... thì không tính FP — báo lại cho user là bỏ qua bước này.

## Xác định ticket & sprint
- `ticket_id`: lấy từ file requirement .html (prefix trước dấu `_`) hoặc từ folder ticket đã có sẵn (nếu đã chạy `awxadmin-jira-story`/`awxadmin-requirement-analysis` trước đó cho ticket này).
- Sprint number: nếu ticket đã có folder `sprint-[No]\[ticket_id]\` từ bước trước thì dùng lại luôn, không hỏi lại. Nếu chưa rõ, hỏi user (gợi ý mặc định = số lớn nhất trong các folder `sprint-[No]` hiện có).

## Output
`C:\Users\R40369\Desktop\work\cowork-admin-be\sprint-[No]\[ticket_id]\[ticket_id]_fp.md`

**Nếu file đã tồn tại:** hỏi user muốn update vào file cũ hay tạo file mới, không tự ý ghi đè.

## Công thức
`FP = Basic FP × (1 + UI Factor + Engine Factor)` — 1 FP = 4.85h. Quy đổi: `MD = FP × 4.85 / 8`

### 1. Basic FP

| Type | FP | Khi nào dùng |
|------|----:|------|
| EI  | 4.0 | Create / Update / Delete / Upload / Approve — thao tác làm thay đổi dữ liệu (ILF) |
| EQ  | 3.9 | Đọc thuần túy, không tính toán/tổng hợp (search, view detail, lookup, history) |
| EO  | 5.2 | Đọc có tính toán/aggregation/dashboard/report/chart/statistic |
| ILF | 7.5 | Dữ liệu do hệ thống hiện tại sở hữu & quản lý (User, Project, Policy...) |
| EIF | 5.4 | Dữ liệu thuộc hệ thống khác nhưng được dùng (Keycloak, SAP, Payment Gateway, Cluster-Manager...) |

> Chỉ tính 1 FP type cho mỗi Unit Process, không tính trùng (một màn hình/flow chỉ là EQ hoặc EO, không cả hai). EIF/ILF của cùng 1 nhóm dữ liệu dùng chung ở nhiều Unit Process chỉ đếm 1 lần.

### 2. UI Factor
> Chỉ cộng khi UI thực sự phức tạp, cần justify rõ ràng. Backend-only change → UI Factor = 0.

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

### 3. Engine Factor
> Chỉ cộng khi backend xử lý logic thực sự phức tạp, cần justify rõ ràng.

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

### 4. Điều kiện Unit Process hợp lệ
Chỉ tính FP nếu Unit Process:
- Có ý nghĩa với business
- User thực sự sử dụng
- Hoàn thành một nghiệp vụ trọn vẹn
- Không phải bước trung gian / helper / cache / call phụ trợ (không tách nhỏ vô lý). Các bước trung gian này nêu rõ trong "Ghi chú tính toán" là đã absorb vào Unit Process chính qua Engine Factor.

### 5. Quy trình tính
1. Tách requirement thành các Unit Process (VD: Search / View / Create / Update / Delete), dựa trên `[ticket_id]_analysis_vi.md` (hoặc `_en.md`) nếu đã có.
2. Gán FP Type cho từng Unit Process (mục 1).
3. Cộng UI Factor nếu UI đặc biệt (mục 2).
4. Cộng Engine Factor nếu backend phức tạp (mục 3).
5. Tính: `FP = Basic FP × (1 + UI + Engine)`, cộng dồn toàn ticket.

## Cấu trúc file output

```markdown
# [ticket_id] — FP Breakdown (New Feature)

## Checklist
- [ ] Đã loại code/common table khỏi ILF/EIF
- [ ] ILF/EIF không trùng lặp
- [ ] Mỗi function chỉ 1 trong EO/EQ
- [ ] Không đếm intermediate step
- [ ] Áp dụng UI/Engine factor chỉ khi thực sự phức tạp và có justify

## FP Breakdown

| ①App Name | ②Detailed Business | ③Unit Process | ④Description | Story | ⑤FP Type | ⑥UI Factor | ⑦Engine Factor | ⑧Basic FP | ⑨UI Weight | ⑩Engine Weight | ⑪Total FP | ⑫Note |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Admin BE | ... | ... | ... | [ticket_id] | ... | | | ... | ... | ... | ... | ... |

**Tổng: X FP ≈ Yh ≈ Z MD → làm tròn MD**

> FP × 4.85 / 8 = ...

## Ghi chú tính toán
- Giải thích các quyết định gộp/tách Unit Process, lý do chọn FP Type, Engine Factor.

## Rủi ro & Adjustment
- Các phần chưa in-scope / cần confirm thêm, có thể làm tăng FP nếu mở rộng scope.
```

**Ví dụ:** Tree Permission (EQ + Tree View) = 3.9 × (1 + 0.7) = **6.63 FP**
