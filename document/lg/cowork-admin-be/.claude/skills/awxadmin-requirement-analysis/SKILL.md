---
name: awxadmin-requirement-analysis
description: Sinh Requirement Analysis Doc (bản VI trước, review xong mới sinh bản EN) kèm 1 file mô tả nhanh tiếng Việt cho dev (short-description-vi), từ 1 file requirement .html HOẶC 1 link/key ticket Jira HOẶC 1 link trang Confluence — luôn trích xuất và đọc toàn bộ ảnh/diagram (kể cả drawio Screen Sketch, attachment Jira) trước khi phân tích — dựa vào context/repo_map.md và source code backend liên quan. Dùng khi user yêu cầu phân tích requirement / phân tích impact của backend / hỏi requirement này ảnh hưởng gì tới flow cũ.
---

# Requirement Analysis Doc Generator

## Input
Nhận 1 trong 3 dạng (tự nhận diện, không hỏi lại user chọn dạng nào):

**Dạng A — file `.html`** (Confluence "export as HTML")
- `ticket_id` = phần prefix của tên file, lấy trước dấu `_` đầu tiên.
  Ví dụ: `R26042_권한관리 개선(9월) - Permission Management Improvement (September).html` → `ticket_id = R26042`.
- Xử lý ảnh theo mục "Trích xuất ảnh — dạng A" bên dưới.

**Dạng B — link hoặc key ticket Jira** (vd `https://wire.lgcns.com/jira/browse/SVBPP049-2954` hoặc `SVBPP049-2954`)
- Chạy `node "<skill-root>/scripts/fetch-jira.mjs" --ticket "<link-hoặc-key>" --out "<thư-mục-scratchpad-tạm>"` → sinh `ticket.md` (summary, description, comment, linked issue, remote link) và tải attachment ảnh/PDF. Token lấy từ `.testcase-automation\jira.local.json` (cùng file skill `awxadmin-testcase-sync` dùng); nếu chưa có thì báo user tạo theo format trong skill đó. **Không in token ra output.**
- Đọc `ticket.md` + toàn bộ attachment bằng Read tool trước khi phân tích.
- Nếu description/remote link trỏ tới trang requirement Confluence → xử lý tiếp như dạng C bên dưới. Nếu ticket Jira đã tự chứa đủ requirement thì dùng luôn.

**Dạng C — link trang Confluence** (vd `https://wire.lgcns.com/confluence/spaces/BDP/pages/1640892440/R26038_...`)
- Chạy `node "<skill-root>/scripts/fetch-confluence.mjs" --page "<link-hoặc-pageId>" --out "<thư-mục-scratchpad-tạm>"` → sinh `page.txt` (text), `page.html` và tải attachment ảnh/PDF (diagram drawio có sẵn PNG preview kèm chú thích). Token lấy từ `.testcase-automation\confluence.local.json` (key `personalAccessToken`). **Không in token ra output.**
- Đọc `page.txt` + toàn bộ attachment bằng Read tool trước khi phân tích. Không cần trích xuất ảnh kiểu dạng A.
- `ticket_id` = mã `R\d+` ở đầu title trang (vd `R26038_공지사항 개선` → `R26038`).
- Lỗi HTTP 401/403 hoặc không lấy được → báo user, xin file `.html` export (dạng A), không đoán nội dung.
- `ticket_id`: ưu tiên mã `R\d+` xuất hiện trong summary/description/remote link; không có thì dùng Jira key làm `ticket_id` và nói rõ cho user. Ghi cả Jira key + link vào mục "7. References".

**Không rõ input là gì** (vd chỉ gửi text/ảnh rời): hỏi user gửi link Jira, link Confluence hoặc file `.html`.

## Xác định sprint
**Quy ước đường dẫn:** mọi đường dẫn trong skill là **tương đối so với thư mục gốc `cowork-admin-be`** (thư mục cha chứa `.claude`, đang là working directory), không dùng đường dẫn tuyệt đối để copy skill sang máy khác vẫn chạy.

Hỏi lại user requirement này thuộc sprint nào. Gợi ý mặc định = số lớn nhất trong các folder `sprint-[No]` hiện có ngay dưới thư mục gốc.

## Bắt buộc — trích xuất & đọc toàn bộ ảnh trong requirement trước khi phân tích

(Dạng B — Jira: ảnh đã được `fetch-jira.mjs` tải về, chỉ cần Read hết. Nếu sau đó có thêm file `.html` Confluence thì áp dụng tiếp phần dưới.)

### Trích xuất ảnh — dạng A

File requirement `.html` (Confluence "export as HTML") thường chứa hình quan trọng (Screen Sketch, flow diagram...) nhúng theo **2 kiểu khác nhau**, và text-extraction thông thường (strip tag lấy chữ) **bỏ sót cả 2 kiểu này**:
1. `<img src="data:image/...;base64,...">` — ảnh nhúng thường.
2. `<div class="drawio-macro">...<svg>...<image xlink:href="data:...">...</svg></div>` — diagram drawio (vd Screen Sketch). Loại này đặc biệt nguy hiểm nếu bỏ sót: phần chú thích (khung đỏ, chữ ghi chú, mũi tên...) thường được vẽ trực tiếp bằng **SVG vector đè lên ảnh screenshot nền**, không phải ảnh riêng — nếu chỉ lấy ảnh nền base64 mà không render cả khối `<svg>` thì sẽ **mất toàn bộ phần chú thích quan trọng nhất** (rất hay chứa câu hỏi/lưu ý của chính BA).

**Quy trình bắt buộc, luôn chạy trước khi đọc nội dung chữ:**
```bash
node "<skill-root>/scripts/extract-images.mjs" --html "<đường-dẫn-file-requirement.html>" --out "<thư-mục-scratchpad-tạm>"
```
Script tự tìm cả 2 kiểu nhúng, tự bỏ qua icon/logo nhỏ (< 2000 ký tự base64, thường là logo Confluence không có giá trị), và **tự render diagram drawio ra PNG bằng Playwright** (đã cài sẵn local trong `cowork-admin-be`, không cần cài thêm gì) để không bị mất phần chú thích vector.

**Sau khi script chạy xong, dùng Read tool đọc TOÀN BỘ ảnh output** (kể cả khi tưởng chỉ là mockup đơn giản) trước khi viết bất kỳ phần nào của analysis doc — nhiều khi phần quan trọng nhất (câu hỏi mở, ràng buộc UI, luồng thao tác thật) chỉ nằm trong hình, không có trong text.

## Quy tắc đọc source code
- Đọc file `AgenticWorks - AdminBE\context\repo_map.md` để nắm tổng quan hệ thống (module, package, API endpoints).
- **Nếu repo_map.md chưa có thông tin mới nhất** (module/API/entity liên quan đến requirement không có trong repo_map hoặc đã outdated): tìm kiếm trực tiếp trong source code (root path đọc từ `AgenticWorks - AdminBE\SOURCE_PATH.txt`) rồi **append phần thông tin mới vào chính file repo_map.md** để lần sau dùng lại được, không tạo file map riêng.
- Dựa vào nội dung requirement, xác định các API/DB liên quan từ repo_map.
- Đọc sâu vào đúng file controller/service/entity/repository liên quan để fill thông tin chính xác.
- Không đọc lại toàn bộ repo nếu repo_map.md đã có đủ thông tin cần thiết.

## Output
3 file:
- `sprint-[No]\[ticket_id]\[ticket_id]_analysis_vi.md`
- `sprint-[No]\[ticket_id]\[ticket_id]_analysis_en.md`
- `sprint-[No]\[ticket_id]\[ticket_id]-short-description-vi.md`

Sinh cùng lúc `_analysis_vi.md` và `-short-description-vi.md` trước, chờ user review/confirm rồi mới sinh `_analysis_en.md`. File `short-description-vi` chỉ có 1 bản tiếng Việt, không cần dịch EN.

**Nếu file đã tồn tại:** hỏi user muốn update vào file cũ hay tạo file mới, không tự ý ghi đè.

## LUÔN viết ngắn gọn, súc tích — mọi requirement, không ngoại lệ

**Đây là quy tắc quan trọng nhất, áp dụng cho CẢ 3 file output, cho MỌI requirement dù đơn giản hay phức tạp.**

Requirement phức tạp **không** đồng nghĩa với tài liệu dài dòng. Phức tạp chỉ làm **tăng số lượng ý cần nêu**, không làm tăng độ dài diễn giải của từng ý. Mỗi ý vẫn phải viết cô đọng đúng như tài liệu của `R26037` — đó là chuẩn văn phong cần bám theo, không phải ngoại lệ dành cho bug fix đơn giản.

Viết dài hơn mức cần thiết không làm tài liệu "đầy đủ hơn" — nó khiến người đọc không nắm được vấn đề.

**Cách viết bắt buộc:**
- **Bỏ hẳn mục không có nội dung thật** thay vì ghi "N/A"/"không thay đổi" — gộp lại thành 1 câu (vd "Không đổi DB, API, UI").
- **Ưu tiên bảng, gạch đầu dòng, block diff ngắn** thay cho văn xuôi nhiều đoạn. Một bảng 3 dòng thường thay được cả trang chữ.
- **Mỗi thông tin chỉ xuất hiện đúng 1 chỗ.** Không nhắc lại cùng một ý ở nhiều mục khác nhau.
- **Nêu thẳng kết luận trước**, bỏ phần dẫn dắt. Không giải thích dài dòng các phương án đã loại trừ — 1 câu là đủ.
- **Không bịa data mẫu/edge case để lấp đầy mục.** Chỉ viết cái thật sự có trong requirement hoặc thật sự đọc được từ source code.
- Cắt hết chữ thừa: bỏ trạng từ, bỏ câu mở đầu kiểu "Trong phần này chúng ta sẽ...", bỏ lặp lại tên mục trong nội dung mục.

Nếu đang phân vân giữa viết thêm hay cắt bớt → **cắt bớt**. User luôn có thể yêu cầu bổ sung chi tiết, nhưng không có thời gian đọc lại tài liệu dài để tìm ý chính.

**Tự kiểm trước khi giao file:** đọc lại từng đoạn và hỏi "bỏ đoạn này đi thì dev có thiếu thông tin để code không?". Nếu không thiếu → xoá.

## Quy tắc viết document
- **Không viết code** vào tài liệu — chỉ viết logic, hướng xử lý bằng ngôn ngữ tự nhiên (ngoại lệ: được phép kèm 1 block diff ngắn ở mục "cách sửa" nếu nó thay thế được cả đoạn giải thích dài).
- Nếu có điểm chưa rõ trong requirement → liệt kê vào bảng "Open Questions" để developer trao đổi với PM.
- Nếu requirement cần thêm mục để mô tả chi tiết hơn cấu trúc chuẩn bên dưới thì có thể thêm mục mới.
- **Không trích dẫn nguyên văn chữ tiếng Hàn (hoặc bất kỳ ngôn ngữ gốc nào của requirement) vào file `_analysis_vi.md`/`_analysis_en.md`** — phải diễn giải lại bằng tiếng Việt/Anh. Nếu thấy cần trích dẫn nguyên văn (vd để làm bằng chứng cho 1 quyết định, hoặc đối chiếu với BA) thì đưa phần trích dẫn đó vào file `short-description-vi.md`, không đưa vào file analysis.
  - Ngoại lệ: **tên file requirement gốc và tên trang/tài liệu liên quan** ở mục "7. References" được phép giữ nguyên (kể cả có chữ tiếng Hàn) vì đây là định danh dùng để truy vết nguồn, không phải trích dẫn nội dung.
- **Mục Summary (1.2) và Requirements (2) phải viết ngắn gọn, súc tích** — ưu tiên để Dev/BA/Tester đọc lướt là hình dung ngay được thay đổi cần làm, không diễn giải dài dòng hay liệt kê lại chi tiết như các mục Mechanism Analysis phía sau.

## Cấu trúc tài liệu (áp dụng cho cả EN và VI)

Cấu trúc dưới đây là **khung tham chiếu, không phải checklist bắt buộc điền đủ**. Bỏ hẳn mục nào không có nội dung thật — tài liệu 6 mục có nội dung tốt hơn 8 mục trong đó 3 mục ghi "N/A". Requirement càng phức tạp thì càng nhiều mục có nội dung, nhưng **mỗi mục vẫn viết cô đọng như nhau**.

```markdown
## 1. Overview
### 1.1. Applicable Versions
Phiên bản áp dụng (nếu biết), hoặc để trống.

### 1.2. Summary
Mô tả ngắn gọn requirement làm gì, tại sao cần làm. Ngắn gọn, xúc tích, dễ hiểu.
Thêm mô tả dạng Actual | Expected | Solution.

## 2. Requirements
List các yêu cầu cụ thể từ requirement, bao gồm user scenario. Ngắn gọn, để dev nhìn vào là hiểu phải làm gì luôn.

## 3. Mechanism Analysis
### 3.1. DB Impact
#### 3.1.1. DDL (optional)
Mô tả thay đổi schema nếu có (thêm/sửa/xóa bảng, column). Không viết SQL — chỉ mô tả.

#### 3.1.2. Init Data (optional)
Mô tả data cần khởi tạo nếu có.

### 3.2. API Impact
- List API bị ảnh hưởng: method, endpoint, thay đổi input/output/logic (mô tả bằng chữ, không viết code, thể hiện rõ thêm/xóa field). Input/output thể hiện dưới dạng JSON cho dễ nhìn.
- Nếu có thay đổi input/output thì thể hiện rõ thay đổi những gì.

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
| # | Question | Raised By | Status |
|---|---|---|---|
| 1 | [câu hỏi chưa rõ] | Dev | Open |
```

## Cấu trúc file `[ticket_id]-short-description-vi.md`

Mục đích: cho dev backend đọc lướt (khoảng 30 giây - 1 phút) là nắm được **BA muốn gì, tại sao, và cần làm/update/phát triển mới cái gì** — không phải bản tóm tắt của analysis doc, mà là bản mô tả nhanh giúp dev có context trước khi đọc chi tiết. Ngắn gọn, rõ ràng, đủ ý — không liệt kê lại toàn bộ AC/API impact/DB impact (những cái đó đã có trong `_analysis_vi.md`).

```markdown
# [ticket_id] — Mô tả nhanh cho Dev

## BA muốn gì & tại sao
[1-3 câu: vấn đề/nhu cầu thực tế BA đang gặp, lý do đưa ra requirement này]

## Cần làm/update/phát triển mới cái gì
- [Gạch đầu dòng ngắn gọn: tạo mới / sửa / xóa chức năng gì, ở khu vực nào của hệ thống]
- [Tối đa 5-6 dòng, mỗi dòng 1 ý rõ ràng]

## Logic/context liên quan cần biết trước khi code
[1 đoạn ngắn hoặc vài gạch đầu dòng: flow hiện tại đang hoạt động thế nào, điểm nào sẽ bị đụng tới — chỉ nêu đủ để dev hình dung, không đi sâu như Mechanism Analysis]

> Chi tiết đầy đủ (API/DB impact, AC, edge case...) xem tại `[ticket_id]_analysis_vi.md`.
```

Quy tắc viết:
- Không dùng thuật ngữ kỹ thuật khó hiểu nếu không cần thiết; ưu tiên viết sao cho dev mới join cũng hiểu ngay.
- Không copy nguyên văn từ file requirement gốc — phải diễn giải lại theo cách ngắn gọn, dễ hiểu.
- **20-25 dòng là mức trần, không phải mức cần đạt.** Đủ ý trong 8 dòng thì dừng ở 8 dòng, kể cả requirement phức tạp.
- Được phép bỏ bớt mục nếu requirement không có nội dung cho mục đó (vd bug fix 1 chỗ thì không cần tách riêng "Logic/context liên quan" — gộp luôn vào phần mô tả vấn đề).

## File scenario (tuỳ chọn)

**Chỉ sinh khi user yêu cầu rõ**, hoặc khi đọc analysis doc vẫn khó hình dung luồng thật. Mặc định không sinh — analysis doc đã đủ.

Đặt tại `sprint-[No]\[ticket_id]\[ticket_id]_scenario-vi.md`. Nguyên tắc:
- Mở đầu bằng 1 mục ngắn nêu **lỗi/nghiệp vụ là gì** để đọc phát hiểu ngay, trước khi vào các kịch bản.
- Chỉ giữ những kịch bản **thật sự khác nhau về mặt logic**. Gộp các case cùng bản chất, bỏ hẳn case chỉ khác giá trị input.
- Mỗi kịch bản ưu tiên trình bày bằng bảng ngắn (điều kiện → kết quả), không viết văn xuôi dài.
- **Không bịa data mẫu.** Nếu chưa có dữ liệu thật từ UI/DB, hỏi user hoặc dùng placeholder (`Cluster A`, `Image X`) thay vì tự nghĩ ra giá trị nghe có vẻ hợp lý — data bịa sai (sai mã code, sai enum) làm người đọc hiểu nhầm hệ thống.

## Nhãn UI trong tài liệu

Requirement gốc viết bằng tiếng Hàn nhưng **UI thật của hệ thống là tiếng Anh**. Luôn dùng đúng nhãn hiển thị trên UI (`Init Data Load`, `Use Y/N`, `Unused`, `Basic Information > Framework Image`...), không dùng nhãn tiếng Hàn từ requirement.

Nếu chưa chắc nhãn tiếng Anh tương ứng là gì → **hỏi user xin ảnh chụp màn hình hoặc tên nhãn chính xác**, không tự dịch từ tiếng Hàn sang rồi đoán.

## Sau khi hoàn thành
Nếu requirement được xác định là **New Feature** (không phải bug fix/technical task/refactor/cleanup), gợi ý user chạy tiếp skill `awxadmin-function-point` để tính FP.
