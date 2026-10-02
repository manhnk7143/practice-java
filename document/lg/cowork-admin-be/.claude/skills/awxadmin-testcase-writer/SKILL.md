---
name: awxadmin-testcase-writer
description: Viết test case chi tiết (Excel, sheet VI trước để duyệt, sau đó mới sinh sheet EN) coverage toàn bộ 1 requirement, dựa vào git diff code backend admin-be và mô tả UI (mặc định hỏi user, hoặc tự vào UI thật bằng Playwright nếu user yêu cầu), có trích dẫn nguồn requirement cho từng case. Dùng khi user yêu cầu viết testcase / test case / TC cho 1 ticket, đặc biệt sau khi backend đã thay đổi và cần tester verify.
---

# Test Case Writer

Sinh test case chi tiết đến mức tester đọc step là làm được ngay, không cần đoán. Không dùng browser automation — phần ánh xạ UI (menu path, tên field/button) luôn hỏi user, trừ khi user tự nguyện cung cấp file/mô tả UI.

## Bước 1 — Xác định ticket & lấy context thay đổi backend

- `ticket_id`: từ tên file requirement `.html` (prefix trước `_`), hoặc user cung cấp trực tiếp.
- Xác định sprint: nếu ticket đã có folder `sprint-[No]\[ticket_id]\` (từ `awxadmin-jira-story`/`awxadmin-requirement-analysis`/`awxadmin-function-point`) thì dùng lại luôn. Nếu chưa có, hỏi user (gợi ý mặc định = số lớn nhất trong các folder `sprint-[No]` hiện có tại `C:\Users\R40369\Desktop\work\cowork-admin-be\`).

**Ưu tiên lấy thông tin thay đổi theo thứ tự — code luôn là nguồn sự thật, vì code có thể đã update thêm sau khi analysis doc đã viết xong:**
1. **Luôn chạy `git diff` trước** trên repo `C:\Users\R40369\Desktop\work\admin-be` để lấy đúng trạng thái code hiện tại:
   - Tìm branch liên quan ticket: `git branch -a | grep -i [ticket_id_hoặc_jira_key]` (project dùng pattern `feature/<JIRA-KEY>`, `bugfix/<JIRA-KEY>` — nếu ticket_id dạng `R260xx` không khớp trực tiếp tên branch, hỏi user JIRA key tương ứng, vd `SVBPP049-xxxx`).
   - So diff: `git diff <base_branch>...<feature_branch> -- <path liên quan>` (base branch thường là `develop` hoặc `release/*` — hỏi user nếu không chắc).
   - Đọc kỹ từng file thay đổi: controller (endpoint, param), service (business logic, validation, side-effect), entity/repository (field, DB impact) để hiểu **input/output thay đổi gì, case nào mới, case nào bị ảnh hưởng**.
2. Nếu có `[ticket_id]_analysis_vi.md`/`_analysis_en.md` (từ skill `awxadmin-requirement-analysis`) → chỉ dùng để tham khảo bối cảnh/lý do nghiệp vụ (why), **không lấy làm căn cứ chính cho phạm vi thay đổi** — nếu doc và git diff lệch nhau (vd: code có thêm field/case mà doc chưa nhắc), báo cho user biết điểm lệch và ưu tiên viết testcase theo code thực tế.
3. Nếu chưa có branch/PR nào (code chưa bắt đầu implement) → hỏi user mô tả trực tiếp thay đổi dự kiến.

## Bước 2 — Ánh xạ sang UI

**Mặc định: hỏi user**, không tự đoán, không tự vào browser. Với mỗi thay đổi backend đã xác định, hỏi:
- Màn hình nào (menu path, vd: `System > Cluster/System > Cluster`)?
- Field/button nào liên quan đến thay đổi (tên hiển thị chính xác trên UI)?
- Có case nào chỉ verify được qua công cụ khác không (vd `kubectl get pv,pvc`, DB query, log)? Nếu có, ghi rõ trong Step.

Nếu user không rành/không có thời gian mô tả từng field, có thể hỏi gộp 1 lần: *"Cho t biết menu path + field/button liên quan đến thay đổi này"* rồi tự suy luận step chi tiết từ đó.

### Chỉ khi user yêu cầu rõ ràng ("tự vào check đi", "tự verify UI giúp t"...) → tự vào UI thật bằng Playwright

Playwright + Chromium được cài **riêng, độc lập hoàn toàn** trong `cowork-admin-be` (không dùng chung gì với `fe-manual-writer`/`agenticworks-docs`):
- `C:\Users\R40369\Desktop\work\cowork-admin-be\package.json` khai `playwright` là devDependency, đã `npm install` + `npx playwright install chromium` sẵn.

Config `url`/`username`/`password` cũng nằm **riêng** tại (3 file — theo môi trường/quyền — đã tạo sẵn, đã test login OK):
- `C:\Users\R40369\Desktop\work\cowork-admin-be\.testcase-automation\config.local.json` — môi trường **staging** (`admin-stg.awx.lgcns.com`)
- `C:\Users\R40369\Desktop\work\cowork-admin-be\.testcase-automation\config.dev.local.json` — môi trường **dev** (`awxadmindev.awx.lgcns.com`)
- `C:\Users\R40369\Desktop\work\cowork-admin-be\.testcase-automation\config.dev.admin.local.json` — môi trường **dev, account sAdmin** — **chỉ dùng khi test case bắt buộc phải có quyền admin** (xem rule bên dưới)

Credentials không bao giờ in ra console/log/file output; cả 2 file đã được `.gitignore`. Có sẵn `config.example.json` cùng thư mục làm template. Nếu user không nói rõ môi trường nào, hỏi lại (mặc định gợi ý staging). Nếu login báo sai username/password, dừng lại và hỏi user cung cấp lại — **không tự đoán, không thử nhiều mật khẩu**.

Dùng script `scripts/verify-ui.mjs` của chính skill này. **Luôn prefix `MSYS_NO_PATHCONV=1`** khi chạy qua Git Bash — nếu không, Git Bash sẽ tự convert route bắt đầu bằng `/` thành path Windows và phá route:

```bash
# Xem toàn bộ element tương tác được (button/link/input/label...) trên 1 route để tự suy ra tên field/button chính xác
MSYS_NO_PATHCONV=1 node "<skill-root>/scripts/verify-ui.mjs" snapshot \
  --config "C:\Users\R40369\Desktop\work\cowork-admin-be\.testcase-automation\config.local.json" \
  --route "/awx/cluster/list"

# Verify 1 field/button cụ thể có tồn tại đúng như dự đoán không (kèm steps điều hướng nếu cần, vd click mở popup trước)
MSYS_NO_PATHCONV=1 node "<skill-root>/scripts/verify-ui.mjs" check \
  --config "C:\Users\R40369\Desktop\work\cowork-admin-be\.testcase-automation\config.local.json" \
  --route "/awx/cluster/list" \
  --steps '[{"action":"click","target":{"kind":"role","role":"button","name":"Create"}}]' \
  --locators '[{"kind":"role","role":"button","name":"Submit"},{"kind":"label","value":"User ID"}]'
```

**Xem trực tiếp thao tác trên trình duyệt thật:** mặc định script chạy `headless: true` (không hiện cửa sổ). Nếu user muốn tự mắt xem Claude thao tác, set trong `config.local.json`:
```json
"browser": { "headless": false, "channel": "chrome" }
```
`headless: false` sẽ bật 1 cửa sổ trình duyệt thật hiện lên màn hình máy user trong lúc script chạy. `channel` là tùy chọn: bỏ trống/`null` = dùng Chromium đi kèm Playwright, đặt `"chrome"` hoặc `"msedge"` = dùng đúng Chrome/Edge đã cài sẵn trên máy (cả 2 đều có sẵn trên máy này).

Nguyên tắc khi dùng chế độ này (giống rule của `fe-manual-writer`):
- Không thêm `data-testid`/id/script vào app đích, chỉ đọc/quan sát.
- Chỉ chạy trên môi trường dev/staging (`baseUrl` trong config), không phải production.
- Nếu chưa biết route chính xác, hỏi user route hoặc dùng `snapshot` ở trang chủ/menu trước để dò dần.
- Nếu Playwright/Chromium chưa sẵn sàng (script báo lỗi not found), báo lại cho user, không tự ý cài thêm package/browser khi chưa được đồng ý.
- Dùng kết quả verify (tên field/button chính xác) để viết Step/TestData/Expected Result chính xác hơn, không thay thế cho việc hỏi user về nghiệp vụ/ý nghĩa màn hình.

### Rule bắt buộc khi tự vào UI test (rút ra từ các lần chạy thực tế)

**1. Tài khoản: mặc định dùng user thường, KHÔNG dùng sAdmin.**
Chỉ dùng `config.dev.admin.local.json` (sAdmin) khi chính test case yêu cầu quyền admin (vd nút "Init Data Load", "Initial Data Creation"). Các trường hợp còn lại dùng `config.local.json` (STG) / `config.dev.local.json` (DEV). Luôn nói rõ đang test bằng account nào trước khi chạy.

**2. Giữ 1 phiên trình duyệt duy nhất, không login/tắt lại từng case.**
Chạy 1 process nền login 1 lần rồi expose HTTP endpoint local, mỗi bước test gửi snippet JS vào cùng `page` đó (`run/session.mjs` + `run/step.sh` trong scratchpad). Login đi login lại vừa chậm vừa khó theo dõi. Khi user muốn tự xem kết quả thì **không đóng trình duyệt** sau khi chạy xong.

**3. Không phá dữ liệu môi trường chung.**
- Trước khi sửa/bật bất kỳ bản ghi dùng chung nào (vd Operator IP sang `Use`, System Config toàn hệ thống), **hỏi user trước** — thao tác kiểu này có thể chặn cả team.
- Dữ liệu tự tạo: tạo ở trạng thái an toàn (`Unused`), test xong **xoá sạch**; nếu không xoá được (màn không có Delete) thì báo user và ghi vào Remark.
- Ghi lại giá trị gốc trước khi đổi để khôi phục (vd `portal.admin.url`).
- **STG không có quyền xem DB** → mọi Pre-condition/verify của test case phải kiểm tra được trên UI hoặc qua response API (DEV có thể query DB qua MCP mariadb để đối chiếu, nhưng test case viết ra không được phụ thuộc vào DB).

**4. Popup confirm: bấm dứt điểm.**
Gặp popup confirm thì click luôn nút chính (Create/Update/Delete) hoặc Cancel — không scroll lên xuống dò dẫm, không để popup treo chặn các thao tác sau (luôn đóng popup còn sót trước khi làm bước tiếp).

**5. Báo tiến độ theo từng bước, không chạy 1 script dài im lặng.**
Tách script nhỏ theo bước để còn báo kết quả cho user; nếu 1 bước lâu (vòng lặp nhiều click) thì nói trước.

**6. Sau khi test, ghi kết quả ngược vào test case.**
Mỗi case gắn nhãn `[PASS]` / `[FAIL]` / `[NOT RUN]` ở đầu cột **Nguồn Requirement/Remark**, kèm 1 dòng lý do (môi trường, data, bug). Bug phát hiện được thì mô tả: hiện trạng vs mong đợi + API/mã lỗi thật quan sát được.

**7. Test validate input: mô phỏng đúng thao tác người dùng.**
- `locator.fill()` và paste giả lập (dispatch `ClipboardEvent`/`setRangeText`) **bỏ qua bộ lọc ký tự + `maxlength` của FE** → kết quả sai. Gõ phím dùng `page.keyboard.type()`; paste dùng clipboard thật: `context.grantPermissions(['clipboard-read','clipboard-write'])` → `navigator.clipboard.writeText(v)` → `Control+V`.
- Phân biệt 2 loại chặn và ghi vào Expected: **chặn lúc nhập** (ký tự bị bỏ/cắt — ghi rõ `nhập → giá trị còn lại`) và **chặn lúc lưu** (message lỗi dưới field — ghi đúng nguyên văn message).
- Lỗi validate của form thường hiện **ngay dưới ô input, không có popup** → không dò popup bằng `innerText()`/`waitFor` không timeout (mỗi lần chờ 30s). Dùng `locator.count()` hoặc timeout ngắn.

**8. Test giá trị sai mà không tạo/sửa dữ liệu.**
- Case "giá trị sai bị chặn": chạy trên form **Create để trống các field bắt buộc khác** → bấm lưu chỉ hiện lỗi, không có bản ghi nào được tạo.
- Case cần Edit/lưu thật: chỉ dùng bản ghi user chỉ định; **ghi lại giá trị gốc → test → khôi phục → mở lại xác nhận đã khôi phục**. Vòng lặp test giá trị sai phải **dừng ngay** nếu 1 giá trị không bị chặn (tránh lưu nhầm dữ liệu sai).
- Giá trị test có thể đụng ràng buộc khác của chính bản ghi (vd trùng key với dòng khác trong cùng image) → ghi điều kiện vào TestData (`khác các ... khác của Image X`).

**9. Test qua UI chỉ chứng minh FE.** Nếu thay đổi BE chưa deploy lên môi trường test (code còn ở local/branch chưa merge), FE luôn chặn trước nên request sai không tới BE → khi báo kết quả phải nói rõ "PASS phần FE; BE chỉ được unit test cover", không ngầm hiểu BE đã verify.

## Bước 3 — Thiết kế test case coverage đầy đủ requirement

Với mỗi Unit Process / thay đổi (tương tự cách chia ở skill `awxadmin-function-point`), viết ít nhất:
- 1 case **positive/happy path** cho case chính.
- Case cho **từng nhánh logic thay đổi** (vd: có mapping / không có mapping, field required / optional).
- Case **regression** cho hành vi cũ không được ảnh hưởng (nếu requirement có nguy cơ phá vỡ flow cũ).
- Case **edge case / validation** nếu requirement đề cập ràng buộc (required field, format, giới hạn).

Không viết case thừa (không liên quan đến thay đổi trong requirement) — chỉ coverage đúng phạm vi requirement.

**Step phải đủ chi tiết để tester làm ngay không cần hỏi lại:**
- Đánh số từng bước thao tác cụ thể (`1. Vào ... 2. Click ... 3. Nhập ...`).
- TestData ghi rõ **loại dữ liệu và điều kiện chọn**, không viết chung chung kiểu "nhập dữ liệu hợp lệ".
- Expected Result mô tả kết quả quan sát được cụ thể, verify được (không viết "hoạt động đúng").
- Description: 1 dòng nêu mục đích của case.

**KHÔNG hard-code giá trị dữ liệu có sẵn trong hệ thống vào Step/TestData/Expected Result.**

Test case phải chạy được trên **cả dev lẫn STG**, mà 2 môi trường này có dữ liệu khác nhau — cluster ID, tên image, tên framework, user ID, mã cluster property... trên dev thường không tồn tại trên STG. Ghi cứng 1 giá trị cụ thể sẽ làm test case chết trên môi trường còn lại.

**Cách viết đúng — dùng placeholder + điều kiện chọn:**
- Trong Step: gọi chung `Cluster A`, `Image X`, `Framework Y`, `User Z`... thay vì `AWX004`, `AWX Refiner Common Inference`.
- Trong TestData: mô tả **cách tester tự chọn ra giá trị đó trên môi trường của họ**, kèm điều kiện ràng buộc nếu có.
  - Đúng: `Cluster A: cluster bất kỳ đang hoạt động trong dropdown.` / `Image X: built-in image thuộc Cluster A, Class = Common.`
  - Sai: `Cluster: AWX004` / `Image: AWX Refiner Common Inference`
- Nếu giá trị thật giúp tester hình dung nhanh hơn, đưa vào dạng **ví dụ tham khảo** chứ không phải giá trị bắt buộc: `(vd: AWX Refiner Common Inference)`.
- Nếu Step cần dùng lại giá trị đã chọn ở bước trước, thêm bước ghi chú rõ ràng (vd: `Chọn 1 image (Image X), note lại Platform ở cột F/W Image` → bước sau dùng `tick Platform đã note ở bước 3`).

**Ngoại lệ được phép ghi cứng:** giá trị là hằng số của hệ thống, giống nhau ở mọi môi trường — mã lỗi (`err.17.alreadyExist`), endpoint API, HTTP status, nhãn UI/tên field/button, giá trị enum/code cố định (`USE_YN = 'Y'`, `Class = Common`), hoặc dữ liệu do chính tester tạo mới trong Step.

**Cột "Nguồn Requirement" (bắt buộc cho mỗi case) — ghi rõ case này từ đâu ra:**
- Nếu case bám sát 1 ý cụ thể trong file requirement `.html` gốc: nêu rõ vị trí (mục/đoạn nào trong tài liệu) + **trích nguyên văn đoạn đó** vào cột, để user review nhanh không cần mở lại file gốc. Format: `Trích từ requirement [vị trí]: "<nguyên văn>"`.
- Nếu case do Claude tự suy luận từ code (không có trong requirement gốc, vd: case sinh ra từ nhánh logic/validation phát hiện qua git diff): ghi `Suy luận từ <lý do ngắn gọn — file/logic nào>`.
- Không được để trống cột này.

### Rule khi review / gộp lại bộ test case có sẵn (Integration Test Scenarios của sprint)

Áp dụng khi user đưa 1 bộ TC đã viết sẵn và yêu cầu "review lại", "gộp lại", "viết lại cho ngắn":

- **Ngắn gọn là yêu cầu bắt buộc.** Step và Expected Result viết cực gọn, mỗi ý 1 dòng, không giải thích dài dòng, không văn phong AI. Tester đọc 5 giây phải hiểu phải làm gì.
- **Gộp case trùng lặp.** Nhiều case chỉ khác nhau 1 tham số (ngôn ngữ, loại code, field validate) → gộp thành 1 case, liệt kê các biến thể trong Input Data. Đặc biệt: các case check đa ngôn ngữ gộp chung 1 case cho tất cả ngôn ngữ.
- **1 Scenario ID — nhiều Case ID.** Các case cùng nghiệp vụ nằm chung 1 Scenario ID (merge cell cột Scenario), tách nhau bằng Case ID (`IT_AP_501_01`, `_02`...).
- **Input Data phải "mềm".** Mô tả điều kiện chọn thay vì giá trị cứng: `node thuộc cluster có GPU Y/N = Yes` thay vì `node = cns-bnai-07`; `account không có quyền SAU` thay vì tên account cụ thể.
- **Viết theo hướng tích hợp: tạo ra rồi dùng nó.** Không dừng ở "tạo thành công" — phải có bước dùng đối tượng vừa tạo ở hệ thống/màn hình khác (vd: tạo External API Key → lấy token → gọi API `/extapi`; tạo Node Label → dùng khi tạo Node Group → dùng khi tạo project bên portal).
- **Luôn đối chiếu cả code backend lẫn UI thật trước khi viết** — không suy đoán hành vi. Ghi logic mấu chốt vào Expected Result để tester hiểu vì sao kết quả như vậy (vd vì sao list 16 bản ghi mà detail chỉ hiện 14).
- **Case do Claude tự nghĩ ra thêm** (không có trong bộ gốc) → đánh dấu `****` ở đầu tên case để user review; **xoá hết `****` trước khi bàn giao bản cuối**.
- **Trình tự bắt buộc: gộp/viết lại xong → đưa user review → được duyệt mới bắt đầu test.** Không tự ý test trước khi user duyệt bộ case mới.

## Bước 4 — Sinh file Excel (2 giai đoạn: VI trước → duyệt → EN)

Build 1 JSON spec theo format dưới đây rồi gọi script `scripts/xlsx-writer.mjs` để sinh file — **không tự viết XML/Excel tay**.

**Format TestCase ID (`id` trong spec, cột "TestCase ID" trong Excel) — bắt buộc theo đúng pattern:**
```
UT-AWF-[jira_ticket_id]-TC[No]-[title]
```
- `jira_ticket_id`: mã ticket Jira do dev tạo story (vd `SVBPP049-2954`), **khác** với `ticket_id` dạng `R260xx` lấy từ tên file requirement. Nếu chưa biết mã Jira này (chưa từng được cung cấp trong hội thoại/không có file liên quan ghi rõ), **phải hỏi lại user** trước khi sinh file, không tự đoán hay bỏ trống.
- `No`: số thứ tự tăng dần từ `01`, khớp với cột "No." của chính row đó.
- `title`: do Claude tự đặt, ngắn gọn, PascalCase không dấu, mô tả đúng nội dung case (vd `CreateAuthKey-ClusterY-DefaultBearer`).
- Ví dụ đầy đủ: `UT-AWF-SVBPP049-2954-TC01-CreateAuthKey-ClusterY-DefaultBearer`.
- ID giống nhau cho cả 2 sheet VI/EN (không dịch phần ID).

```json
{
  "testCases": [
    {
      "no": "01",
      "labels": "",
      "source": "Trích từ requirement mục 2.3: \"...\" (hoặc \"Suy luận từ ...\")",
      "en": { "id": "TC01-...", "step": "1. ...\n2. ...", "testData": "...", "expected": "...", "description": "..." },
      "vi": { "id": "TC01-...", "step": "1. ...\n2. ...", "testData": "...", "expected": "...", "description": "..." }
    }
  ]
}
```

`source` dùng chung cho cả 2 sheet (không dịch, giữ nguyên trích dẫn gốc để dễ đối chiếu).

**Giai đoạn 1 — Draft VI (mặc định, luôn làm trước):**
```bash
node "<skill-root>/scripts/xlsx-writer.mjs" --spec <spec.json> --sheets vi --out "C:\Users\R40369\Desktop\work\cowork-admin-be\sprint-[No]\[ticket_id]\[ticket_id]_TC.xlsx"
```
File chỉ có 1 sheet `VI`. Báo cho user số lượng test case, tóm tắt coverage, rồi **dừng lại chờ user review/chỉnh sửa và xác nhận**. Không tự động sinh bản EN.

**Giai đoạn 2 — Chỉ khi user xác nhận đã duyệt xong (yêu cầu tạo bản EN):**
- Nếu user đã tự sửa trực tiếp trong file Excel VI, đọc lại nội dung đã sửa để đồng bộ vào spec trước khi dịch sang EN (không dịch lại từ bản nháp cũ của Claude).
- Chạy lại script với `--sheets both`, ghi đè cùng file, giờ có cả 2 sheet `EN` + `VI`:
```bash
node "<skill-root>/scripts/xlsx-writer.mjs" --spec <spec.json> --sheets both --out "C:\Users\R40369\Desktop\work\cowork-admin-be\sprint-[No]\[ticket_id]\[ticket_id]_TC.xlsx"
```

Script tự build 8 cột: No. | TestCase ID | Step | TestData | Expected Result | Description | Labels | Nguồn Requirement, đúng style (header bold nền xanh nhạt, border, wrap text, freeze header row) theo đúng format các file TC.xlsx hiện có trong project. Không cần cài thêm package nào (Node built-in only).

**Toàn bộ cell (header lẫn data) phải để number format là Text (`@`), không phải General** — tránh Excel tự ý format lại các giá trị dạng số/ngày trong Step, TestData, TestCase ID (vd No. bị hiểu thành số, hoặc chuỗi kiểu ngày bị Excel tự đổi định dạng). Đã set sẵn trong `STYLES_XML` của `xlsx-writer.mjs` (`numFmtId="49"` — built-in Text format — cho toàn bộ `cellXfs` áp cho header/data). Nếu sửa lại style trong script, phải giữ nguyên `numFmtId="49"` cho các xf áp dụng cho cell (không trả về `numFmtId="0"`/General).

**Nếu file output đã tồn tại:** hỏi user muốn update (viết đè theo spec mới) hay tạo file mới, không tự ý ghi đè.

Việc sửa/thêm test case trực tiếp vào 1 file Excel test scenario **có sẵn từ trước** (không phải file `[ticket_id]_TC.xlsx` do skill này sinh ra) thuộc phạm vi skill `awxadmin-testcase-sync`.

## Rule về file Excel bàn giao (áp dụng cho cả file TC do skill sinh ra lẫn file scenario chung của sprint)

1. **Không bao giờ sửa trực tiếp sheet gốc của user.** Mọi nội dung review/gộp lại ghi vào **sheet mới** trong cùng file (đặt tên kiểu `IT_AP_405_new`), user tự merge vào sheet final. Chỉ dùng **1 file output duy nhất** cho cả sprint, tránh sinh nhiều bản `_v2`, `_v3` làm user không biết file nào là mới nhất — xong việc thì dọn file tạm.
2. **All Borders cho toàn bộ ô** của sheet sinh ra (kể cả ô rỗng trong vùng dữ liệu). Khi tự sinh sheet bằng OOXML: thêm 1 `<border>` đủ 4 cạnh `thin` vào `<borders>`, clone `cellXf` gốc và đổi `borderId` + `applyBorder="1"` cho mọi cell.
3. **Ghi kết quả test vào cột Remark** theo format: `[PASS]` / `[FAIL]` / `[NOT RUN]` + 1 câu lý do (môi trường, ngày test, bug liên quan, vì sao chưa chạy được).
4. **Sheet bug riêng (`BUGS_for_dev`)** để bàn giao cho dev:
   - Case ID trong sheet bug **phải là Case ID thật** của TC phát hiện ra bug — không được tự bịa mã mới.
   - Tiêu đề bug gắn tag chủ thể: `[FE]`, `[BE]`, hoặc `[FE + BE]`.
   - Nội dung theo đúng khuôn: **Expected** (mong đợi) → **Actual** (thực tế quan sát được, kèm API/HTTP status/mã lỗi thật) → **Root cause** (nếu đã trace được code) → Remark ghi môi trường + ngày verify + trạng thái dữ liệu đã dọn hay chưa.
   - Văn phong ngắn, đi thẳng vấn đề, không diễn giải vòng vo.
5. **Trước khi bàn giao:** xoá hết marker `****`, rà lại 1 lượt toàn bộ case, và báo user file đã đóng/chưa (file đang mở trong Excel sẽ ghi đè lỗi — hỏi user close trước khi ghi).

## Sau khi push TC lên Jira (qua skill `awxadmin-testcase-sync`)

- **Trước khi push:** `spec.json` phải khớp file Excel đã duyệt (so mtime; nếu Excel mới hơn → đọc lại Excel), sheet EN đã sinh, tên nút/label đã đối chiếu UI thật.
- **Cột Nguồn Requirement (kết quả `[PASS]`/`[FAIL]`, trích requirement) không được push lên Jira** → kết quả test chỉ nằm trong file Excel. Nhắc user nếu cần ghi kết quả lên Jira thì phải execute test cycle/đổi status thủ công.
- **Test issue mới tạo ở status mặc định (To Do)** — không tự chuyển status; nhắc user tự chuyển (story mẫu của user để Done sau khi test PASS).
- **Đọc lại từ phía story** (`issuelinks` của story) để xác nhận đủ issue con, đúng chiều link `contains`, mỗi issue đúng 1 teststep với nội dung EN mới nhất.
- **Tài liệu khác đã sửa trong lúc test** (vd tên nút thật khác với analysis doc) → sửa luôn analysis doc VI/EN cho khớp trước khi push analysis lên Confluence.
