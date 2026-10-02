---
name: awxadmin-testcase-sync
description: Đồng bộ nội dung testcase đã viết/chỉnh sửa (từ file Excel/spec.json của skill awxadmin-testcase-writer) vào các nơi lưu testcase đã có sẵn — Test issue trên Jira, hoặc 1 file Excel test scenario chung của sprint (vd Integration Test Scenarios) — theo đúng rule review màu: case thêm mới bôi xanh (green), case update bôi xanh dương (blue), case không còn hiệu lực bôi đen (black, chờ user tự xoá). Dùng khi user yêu cầu "sync testcase lên jira/story", "update lại test case trên jira", hoặc "sửa lại testcase trong file Excel/Integration Test Scenarios theo requirement mới".
---

# Testcase Sync

Đồng bộ nội dung testcase đã chốt (qua skill `awxadmin-testcase-writer`) vào 1 nơi lưu trữ testcase đã tồn tại từ trước — có 2 target khác nhau, chọn đúng theo yêu cầu user:

- **Target Jira**: các Test issue con của 1 Story (workflow ở phần A).
- **Target Excel có sẵn**: 1 file test scenario chung của sprint không do skill này sinh ra, vd `Integration Test Scenarios_*.xlsx` (workflow ở phần B).

## Bước 0 — LUÔN đọc testcase liên quan trước, đánh giá còn hiệu lực hay không

Trước khi sync vào bất kỳ target nào, đọc toàn bộ case hiện có liên quan đến requirement/màn hình đang xử lý (case cũ trên Jira, hoặc case cũ trong file Excel đích), rồi phân loại từng case:

1. **Case không còn hiệu lực** (hành vi/logic case đó mô tả đã bị bỏ/thay đổi hoàn toàn, không thể sửa lại cho khớp) → **bôi đen (black fill)** để đánh dấu, **không tự xoá** — user sẽ tự vào xoá sau khi review.
2. **Case còn hiệu lực nhưng nội dung đã lệch** (step/data/expected cần sửa lại cho khớp requirement mới, nhưng ý nghĩa/phạm vi case vẫn còn) → **update trực tiếp vào case đó**.
3. **Case mới hoàn toàn chưa có** (requirement mới phát sinh case chưa được coverage) → **thêm case mới**.

Không tự quyết định 1 case "không còn hiệu lực" nếu chỉ cần sửa nhẹ là dùng lại được — ưu tiên update (mục 2) hơn bôi đen (mục 1), vì bôi đen nghĩa là case đó sẽ bị xoá.

## Quy ước màu (áp dụng cho cả 2 target — Jira dùng label/comment tương đương nếu Jira không hỗ trợ tô màu ô, Excel dùng fill màu thật)

| Hành động | Màu |
|---|---|
| Case **thêm mới** | Xanh lá (**green**) |
| Case **update** nội dung | Xanh dương (**blue**) |
| Case **không còn hiệu lực**, chờ user xoá | Đen (**black**) |

---

# Phần A — Target: Jira (Test issue con của Story)

## A1 — Xác thực Jira

Đọc token tại `C:\Users\R40369\Desktop\work\cowork-admin-be\.testcase-automation\jira.local.json`:
```json
{ "baseUrl": "https://wire.lgcns.com/jira", "token": "..." }
```
Nếu file chưa tồn tại, báo user tạo file theo format trên (token dạng Bearer PAT của Jira). **Không bao giờ in token ra console/log/output cho user thấy.** Gọi API bằng header `Authorization: Bearer <token>`.

## A2 — Xác định nguồn dữ liệu

- Lấy `spec.json` tại `sprint-[No]\[ticket_id]\spec.json` (sinh bởi `awxadmin-testcase-writer`).
- **Nếu user đã tự sửa trực tiếp trong file Excel sau lần sinh `spec.json` gần nhất, phải đọc lại Excel (đọc XML thật trong file .xlsx, không đoán) để đồng bộ vào `spec.json` trước khi sync lên Jira** — không sync theo bản nháp cũ.
- Mặc định sync theo sheet **EN** (`en` block trong mỗi test case của spec) trừ khi user nói rõ muốn sync theo VI.

## A3 — Tìm đúng Jira Test issue cho từng testcase (thực hiện Bước 0 ở đây)

- `jira_ticket_id` (mã Story, vd `SVBPP049-2954`) đã biết từ context hoặc hỏi user.
- Gọi `GET /rest/api/2/issue/{jira_ticket_id}?fields=issuelinks` để lấy danh sách issue con qua `issuelinks` có `type.name = "Hierarchy link (WBSGantt)"` (outward `"contains"`).
- Với mỗi issue con, gọi `GET /rest/api/2/issue/{key}?fields=summary,issuetype` để lọc ra những issue có `issuetype.name = "Test"`.
- **Map theo số thứ tự TC (`TC01`, `TC02`, ...) trong Summary hiện tại trên Jira** — không map theo tên đầy đủ cũ (vì title case có thể đã đổi sau khi requirement thay đổi). Trích số `TC[0-9]+` từ summary Jira và khớp với `no` trong spec.json.
- Test issue có trên Jira nhưng **không còn khớp case nào trong spec mới** (requirement đã bỏ logic đó) → case loại 1 (không còn hiệu lực): Jira không tô màu ô được như Excel, nên **thêm comment rõ ràng vào issue** dạng `[Claude] Case này không còn hiệu lực theo requirement mới nhất — đề nghị xem xét đóng/xoá.` và **gắn thêm label `outdated`** vào issue (không tự chuyển status/xoá issue).
- Case trong spec chưa có Test issue tương ứng trên Jira → case loại 3 (thêm mới): báo user danh sách case cần tạo mới trên Jira (skill này không tự tạo issue mới qua API trừ khi user xác nhận muốn vậy).
- **Khi user đồng ý tạo mới** (đã làm thực tế ở SVBPP049-3095, mẫu do user tự up: SVBPP049-3088 → 3091..3094):
  1. Đọc 1 Test issue mẫu user đã tự up (cùng sprint) để bám format: Summary = TestCase ID, Description = 1 dòng, đúng 1 teststep EN.
  2. `POST /rest/api/2/issue` chỉ với `project: {key: "SVBPP049"}`, `issuetype: {id: "10100"}` (Test), `summary`, `description`. **Không set `customfield_14804` (Test type)** — API báo "not on the appropriate screen"; Jira tự gán `단위테스트`.
  3. Link: `POST /rest/api/2/issueLink` với `type.name = "Hierarchy link (WBSGantt)"`, **`inwardIssue = Story`, `outwardIssue = Test`** → story "contains" test.
  4. Teststep: `POST /rest/zapi/latest/teststep/{issueId numeric}` với `{step, data, result}`.
  5. Tạo **từng issue một**, verify chiều link từ phía story ngay sau issue đầu tiên rồi mới tạo tiếp; lỗi ở bước nào thì dừng, kiểm tra xem đã sinh issue thừa chưa.
  6. Không tự chuyển status (để To Do) trừ khi user yêu cầu.

## A4 — Update từng Test issue còn hiệu lực (case loại 2)

**Chỉ sync các field sau, đúng ánh xạ:**

| Cột trong spec.json (`en`/`vi`) | Field Jira |
|---|---|
| `id` (TestCase ID) | Summary (issue title) |
| `description` | Description |
| `step` | Zephyr teststep — field `step` |
| `testData` | Zephyr teststep — field `data` |
| `expected` | Zephyr teststep — field `result` |

**Không bao giờ push `no`, `labels`, `source` (Nguồn Requirement)** — các cột này không có mapping tương ứng trên Jira, giữ nguyên trên Jira theo cấu hình sẵn có của issue.

Cách gọi:
1. Update Summary + Description: `PUT /rest/api/2/issue/{key}` với `{ "fields": { "summary": "<id>", "description": "<description>" } }`.
2. Lấy teststep hiện có: `GET /rest/zapi/latest/teststep/{issueId}` (issueId là numeric id, lấy qua `GET /rest/api/2/issue/{key}?fields=id`).
3. Nếu issue có đúng **1** teststep (trường hợp phổ biến): update bằng `PUT /rest/zapi/latest/teststep/{issueId}/{stepId}` với `{ "step": ..., "data": ..., "result": ... }`.
4. Nếu issue có **nhiều hơn 1** teststep hoặc **0** teststep — dừng lại, báo user (không tự ý gộp/xoá/tạo thêm step).

## A5 — Báo cáo kết quả

Liệt kê 3 nhóm rõ ràng cho user: **Đã update** (Jira key | Summary mới), **Đã đánh dấu outdated** (Jira key | lý do), **Cần tạo mới** (danh sách case chưa có issue) — không chỉ nói "đã xong".

---

# Phần B — Target: File Excel test scenario có sẵn (vd Integration Test Scenarios)

Áp dụng khi user đưa 1 file Excel test case/scenario **đã tồn tại từ trước**, không do skill `awxadmin-testcase-writer` sinh ra, và yêu cầu sửa/thêm case theo 1 requirement cụ thể.

## B1 — Đọc & phân loại case hiện có (Bước 0)

Đọc toàn bộ case trong nhóm liên quan đến requirement (vd cùng 1 `IT_AP_xxx` group hoặc cùng 1 màn hình), đối chiếu với testcase mới trong `spec.json`/Excel `[ticket_id]_TC.xlsx` đã chốt, phân loại theo 3 nhóm ở Bước 0.

## B2 — Sửa XML trực tiếp

File này có style/format riêng phức tạp (font, border, merge cell nhiều tầng) — **không dùng `xlsx-writer.mjs`**, phải sửa trực tiếp XML bên trong `.xlsx` (unzip → sửa `xl/worksheets/sheetN.xml` + `xl/sharedStrings.xml` + `xl/styles.xml` nếu cần style mới → zip lại bằng `System.IO.Compression.ZipArchive` với entry name dùng `/` — không dùng `Compress-Archive`/`ZipFile.CreateFromDirectory` vì tạo entry path bằng `\`, sai chuẩn OPC), giữ nguyên style gốc của từng cell/dòng xung quanh.

Khi **thêm dòng mới** (insert giữa các dòng đang có): phải tự shift toàn bộ `r=` của các row/cell phía sau, cập nhật lại `mergeCells`, `hyperlinks` (ref theo cell), formula range (vd `COUNTA(...)`), và `<dimension>` cho khớp — không được để lệch thứ tự row (OOXML yêu cầu row tăng dần).

## B3 — Tô màu theo đúng quy ước (xem bảng quy ước màu ở trên)

- **Case thêm mới** → fill xanh lá (green).
- **Case update nội dung** → fill xanh dương (blue).
- **Case không còn hiệu lực** → fill đen (black); chữ trong ô nên đổi màu trắng/sáng để vẫn đọc được (font color trắng) — không xoá nội dung, không xoá dòng.

**Phạm vi tô màu: chỉ tô các cột nội dung của case, từ cột C đến cột I** (Case ID → Actual Result), **không tô cả dòng**. Các cột ngoài phạm vi (A/B scenario merge, J trở đi là Pass/Fail & Bug Ticket của từng tester, cột phụ bên phải) giữ nguyên style gốc — kể cả với dòng thêm mới.

Cách làm: tìm fill màu tương ứng đã có sẵn trong `xl/styles.xml` của file đó nếu có (nhiều file QA đã có sẵn convention riêng, tái dùng cho nhất quán); nếu chưa có, thêm `<fill>` mới vào `<fills>` cho từng màu cần dùng (green/blue/black). Với mỗi cell trong phạm vi C→I của dòng cần tô, tạo 1 `cellXf` mới = clone `cellXf` gốc của cell đó (giữ nguyên font/border/numFmt/alignment) nhưng đổi `fillId` sang màu tương ứng (riêng case black, đổi thêm `fontId` sang biến thể chữ trắng nếu có sẵn, hoặc thêm `font` chữ trắng mới), rồi áp style mới đó cho các cell C→I — không đổi border/font gốc khác ngoài phần cần thiết.

## B4 — Xuất file & báo cáo

- **Luôn xuất ra file mới** (thêm hậu tố vào tên file, vd `_updated`), **không ghi đè lên file gốc** user đưa — trừ khi user nói rõ được phép ghi đè trực tiếp.
- Báo cáo rõ 3 nhóm: **case nào thêm mới** (xanh lá), **case nào đã update** (xanh dương), **case nào bôi đen chờ xoá** (kèm lý do vì sao không còn hiệu lực) — không chỉ nói "đã xong".

---

## Ràng buộc chung (cả 2 phần)

- Luôn thực hiện Bước 0 trước khi sync — không sync mù nội dung mới đè lên mà không kiểm tra case cũ còn hiệu lực hay không.
- Không tự sync khi chưa xác nhận đúng `jira_ticket_id`/đúng file Excel đích.
- Không sync nếu `spec.json` chưa phản ánh đúng bản Excel mới nhất đã chốt.
- Không log/in token ra bất kỳ đâu trong output.
- Nếu 1 request/thao tác lỗi, dừng lại báo user rõ chỗ lỗi, không tiếp tục im lặng bỏ qua.
