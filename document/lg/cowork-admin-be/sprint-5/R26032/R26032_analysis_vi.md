# R26032 — 권한관리 개선(9월) / Cải tiến quản lý phân quyền (tháng 9)

## 1. Overview

### 1.1. Applicable Versions
Chưa xác định rõ trong requirement gốc (để trống).

### 1.2. Summary
Admin Portal hiện có màn hình **인증/권한 (Authentication/Authorization)** cho phép cấu hình quyền thao tác (`category` + `subCategory` + `action`), nhưng người dùng phản ánh việc cấu hình quyền theo cách này **khó hiểu/khó thao tác**. Yêu cầu lần này là cải tiến màn hình quản lý quyền sang hướng **cấu hình quyền theo Menu (màn hình) + Action (hành động trên màn hình đó)** — đơn vị mà admin thực sự nhận biết được (menu), thay vì các mã category/subCategory trừu tượng như hiện tại. Đồng thời bổ sung khái niệm **COMP_CD (mã công ty/tenant)** vào phạm vi quyền, và liên kết mỗi cặp Menu+Action với **danh sách API** mà nó chi phối.

| | Actual (hiện trạng) | Expected (mong muốn) | Solution (hướng xử lý) |
|---|---|---|---|
| Đơn vị cấu hình quyền | `category` + `subCategory` + `action` (mã tự do, không gắn với menu thật, không có `COMP_CD`) | Menu (lấy từ menu thật đang có trên hệ thống) + Action, theo từng `COMP_CD` | Xây dựng bảng dữ liệu quyền mới theo khoá `COMP_CD + MENU_ID + ACTION`, danh sách Module/Menu/Action lấy từ `tbl_v3_menu_mgmt` |
| Liên kết API | Không có — bảng quyền hiện tại không biết nó chi phối API nào | Mỗi Menu+Action hiển thị được danh sách API liên quan | Thêm bảng liên kết `Menu+Action → API_PATH` |
| Đa ngôn ngữ tên Action/API | Tên Category/SubCategory/Action tra qua hàm DB dùng chung bảng `tbl_cmn_code` | Tên Action và tên API hiển thị đa ngôn ngữ riêng theo Menu+Action | Thêm bảng đa ngôn ngữ riêng cho Action và cho API |

## 2. Requirements

- **[R1]** Màn hình danh sách quyền (List) đổi điều kiện tìm kiếm sang 3 dropdown cascading: **모듈 (Module)** → **메뉴명 (Menu name)** → **액션명 (Action name)**, chọn Module thu hẹp danh sách Menu, chọn Menu thu hẹp danh sách Action. Có nút Search và nút Reset (icon vòng tròn cạnh Search).
- **[R2]** Danh sách kết quả hiển thị cột: **모듈, 메뉴명, 액션명, Owner, Project Member Role, User Auth Level**. Click vào tên Action (giá trị ở cột 액션명) → mở màn hình chi tiết (Detail).
- **[R3]** Màn hình chi tiết (**Authorization Detail**):
  - Hiển thị (không cho sửa) 3 thông tin định danh: Module, 메뉴명, 액션명 — lấy từ dòng vừa click.
  - Có icon info (i) cạnh nhãn "권한설정" — khi hover/click hiển thị hướng dẫn cấu hình quyền (guide text) cho admin.
  - 3 trường cho phép chỉnh sửa (bắt buộc, đánh dấu `*`): **Owner**, **Project Member Role**, **User Auth Level** — đều là dropdown chọn từ danh sách giá trị chuẩn hoá (common code).
  - Panel bên phải **API 목록 (API List)**: hiển thị danh sách API thuộc về quyền (Menu+Action) đang xem — chỉ hiển thị thông tin, không cho sửa trên màn hình này.
  - Nút **Cancel** (huỷ, quay lại List) và **Update** (lưu thay đổi Owner/Project Member Role/User Auth Level).
- **[R4]** Action có giá trị `"DEFAULT"` **không hiển thị** trên màn hình List/Detail (loại khỏi kết quả tìm kiếm và danh sách).
- **[R5]** Dữ liệu quyền được quản lý/tra cứu theo `COMP_CD` của user đang đăng nhập (mỗi công ty/tenant có tập cấu hình quyền riêng theo Menu+Action).

## 3. Mechanism Analysis

### 3.1. DB Impact

#### 3.1.1. DDL

Theo ERD trong requirement, cần bổ sung các bảng mới sau (đối chiếu source code hiện tại xác nhận **toàn bộ các bảng này đều chưa tồn tại** — không có entity/repository/migration nào tham chiếu đến chúng):

- **`tbl_v3_menu_auth_mgmt`** (bảng quyền chính, thay thế vai trò của `tbl_v3_authorization_mgmt` hiện tại cho phạm vi menu-level)
  - Khoá chính: `COMP_CD`, `MENU_ID`, `ACTION`
  - Cột dữ liệu: `REG_USE_YN`, `MEMBER_ROLE_LEVEL`, `USER_AUTH_LEVEL`, `FIRST_REG_USER`, `FIRST_REG_TIME`, `LAST_UPD_USER`, `LAST_UPD_TIME`
  - Quan hệ: N-1 tới `tbl_v3_menu_mgmt` (qua `MENU_ID`), 1-N tới `tbl_v3_menu_auth_api_list` (qua `MENU_ID` + `ACTION`)
  - *Lưu ý:* Trường **Owner** hiển thị trên UI (List/Detail) không thấy map trực tiếp tên cột trong ERD — nhiều khả năng `Owner` chính là tên hiển thị (qua `tbl_cmn_code`) của cột `REG_USE_YN` (tương tự field `regUserYn`/`regUserLevelNm` ở bảng quyền hiện tại) → cần xác nhận lại với BA (xem Open Questions).
- **`tbl_v3_menu_auth_lang`**: đa ngôn ngữ cho tên Action — khoá `MENU_ID` + `ACTION` + `LANG`, cột `ACTION_NM`, `USE_FLAG`, `FIRST_REG_USER`, `FIRST_REG_TIME`, `LAST_UPD_USER`, `LAST_UPD_TIME`.
- **`tbl_v3_menu_auth_api_list`**: danh sách API gắn với 1 quyền — khoá `COMP_CD` + `MENU_ID` + `ACTION` + `API_PATH`, cột `FIRST_REG_USER`, `FIRST_REG_TIME`, `LAST_UPD_USER`, `LAST_UPD_TIME`.
- **`tbl_v3_menu_auth_api_lang`**: đa ngôn ngữ cho tên API — khoá `MENU_ID` + `ACTION` + `API_PATH` + `LANG`, cột `API_NM`, `USE_FLAG`, `FIRST_REG_USER`, `FIRST_REG_TIME`, `LAST_UPD_USER`, `LAST_UPD_TIME`.

Các bảng dùng lại, **không thay đổi schema**:
- `tbl_v3_menu_mgmt` (đã có — entity `Menu`): nguồn dữ liệu Module/Menu cho 2 dropdown đầu và validate `MENU_ID`.
- `tbl_cmn_code` / `tbl_cmn_code_lang` (đã có — entity `Code`/`CodeLang`): dùng làm nguồn danh sách giá trị dropdown cho Owner/Project Member Role/User Auth Level (theo đúng pattern common-code đang dùng cho màn hình quyền hiện tại) — chỉ cần thêm dữ liệu `CODE_TYPE`/`CODE_ID` mới, không cần đổi cấu trúc bảng.

#### 3.1.2. Init Data
- Cần seed dữ liệu ban đầu cho `tbl_v3_menu_auth_mgmt` (Menu × Action × COMP_CD hiện có) — khối lượng dữ liệu này lớn nếu suy ra tự động từ toàn bộ menu/action hệ thống theo từng company, cần làm rõ nguồn dữ liệu migrate ban đầu (xem Open Questions).
- Cần seed `CODE_TYPE`/`CODE_ID` mới cho Owner, Project Member Role, User Auth Level (nếu các `CODE_TYPE` này chưa trùng với `CODE_TYPE` hiện có là `USERAUTH`/`MEMBERAUTH`/`REGUSERAUTH` của màn hình quyền cũ — cần đối chiếu giá trị cũ để tái sử dụng nếu ý nghĩa tương đương).
- Cần seed dữ liệu `tbl_v3_menu_auth_api_list` — mapping Menu+Action ↔ danh sách API endpoint thực tế của hệ thống (khối lượng lớn, cần rà soát toàn bộ API hiện có).

### 3.2. API Impact

Hệ thống hiện có API quyền cũ tại `POST /v1/api/security/authorization/list|get|update` (controller `AuthorizationController`, entity `AuthorizationMgmt` bảng `tbl_v3_authorization_mgmt`, khoá `category+subCategory+action`). Theo yêu cầu mới, cần API tương đương nhưng làm việc trên khoá `COMP_CD+MENU_ID+ACTION` — có 2 hướng: (a) thêm bộ API mới riêng cho menu-auth, giữ nguyên API cũ; hoặc (b) thay thế API cũ. Đề xuất **thêm mới**, giữ API cũ cho tới khi xác nhận toàn bộ chỗ gọi runtime (`AuthorizationService.authorize()`) đã migrate xong (xem mục 4 và Open Questions).

Đề xuất API mới (module `menu-auth`, tương tự pattern `security/authorization`):

- **`POST /v1/api/menu-auth/module/list`** — lấy danh sách Module (dropdown 1).
  - Output: `[{ "moduleCode": "BUILDER", "moduleNm": "Builder" }, ...]`
- **`POST /v1/api/menu-auth/menu/list`** — lấy danh sách Menu theo Module đã chọn (dropdown 2, cascading).
  - Input: `{ "moduleCode": "BUILDER" }` (hoặc rỗng/`ALL` = tất cả)
  - Output: `[{ "menuId": "...", "menuNm": "MCP" }, ...]`
- **`POST /v1/api/menu-auth/action/list`** — lấy danh sách Action theo Menu đã chọn (dropdown 3, cascading).
  - Input: `{ "menuId": "..." }` (hoặc rỗng/`ALL`)
  - Output: `[{ "action": "CREATE", "actionNm": "Studio 생성" }, ...]` — **loại bỏ action `DEFAULT`** khỏi kết quả (theo mục 5 Considerations).
- **`POST /v1/api/menu-auth/list`** — danh sách quyền (màn List), có phân trang.
  - Input: `{ "moduleCode": "...", "menuId": "...", "action": "...", "page": 1, "sortNum": 20 }` (điều kiện tìm kiếm optional, không truyền = All)
  - Output (từng dòng): `{ "moduleCode", "moduleNm", "menuId", "menuNm", "action", "actionNm", "owner", "ownerNm", "projectMemberRole", "projectMemberRoleNm", "userAuthLevel", "userAuthLevelNm" }`
  - Lọc theo `COMP_CD` của user đăng nhập hiện tại (tương tự cách API cũ resolve `userId` để tra tên hiển thị, nhưng ở đây `COMP_CD` dùng để lọc phạm vi dữ liệu chứ không chỉ tra tên).
  - **Loại bỏ các dòng có `action = "DEFAULT"`.**
- **`POST /v1/api/menu-auth/get`** — lấy chi tiết 1 quyền (màn Detail), kèm danh sách API liên quan.
  - Input: `{ "menuId": "...", "action": "..." }`
  - Output: `{ "moduleCode", "moduleNm", "menuId", "menuNm", "action", "actionNm", "owner", "projectMemberRole", "userAuthLevel", "apiList": [{ "apiPath": "...", "apiNm": "..." }, ...] }`
- **`POST /v1/api/menu-auth/update`** — cập nhật quyền (Update button), cập nhật `Owner`/`Project Member Role`/`User Auth Level` cho 1 dòng `MENU_ID+ACTION` (theo `COMP_CD` hiện tại).
  - Input: `{ "menuId": "...", "action": "...", "owner": "...", "projectMemberRole": "...", "userAuthLevel": "..." }`
  - Output: `boolean` (thành công/thất bại) — theo đúng pattern API update hiện tại.
  - `menuId`/`action` là khoá, không cho đổi (tương tự `category/subCategory/action` không đổi được ở API cũ).

*Ghi chú:* Danh sách field input/output ở trên là đề xuất dựa theo cấu trúc UI (Screen Sketch) + pattern code hiện có của `AuthorizationController`/`AuthorizationOutput`, **chưa có đặc tả field chính xác từ BA** — cần review lại với BA/FE trước khi triển khai (xem Open Questions).

### 3.3. UI Impact

- Màn hình List: đổi bố cục điều kiện tìm kiếm từ (cấu trúc cũ theo category/subCategory) sang 3 dropdown cascading Module/Menu/Action; đổi cột danh sách sang Module/Menu/Action/Owner/Project Member Role/User Auth Level.
- Màn hình Detail: đổi tên gọi/label sang "Authorization Detail"; thêm icon info (i) cạnh "권한설정" hiển thị hướng dẫn (nội dung guide text cần BA cung cấp — xem Open Questions); thêm panel "API 목록" chỉ đọc bên phải form; 3 field Owner/Project Member Role/User Auth Level là dropdown bắt buộc.
- Action có giá trị `DEFAULT` không hiển thị ở bất kỳ đâu trên UI (dropdown Action lẫn danh sách kết quả).

## 4. Architecture Decision

- Xây dựng **module mới** (`menu-auth`) tách biệt với module `security/authorization` hiện tại thay vì sửa trực tiếp `AuthorizationMgmt`/`AuthorizationController`, vì:
  - Khoá dữ liệu thay đổi hoàn toàn (`category+subCategory+action` → `COMP_CD+MENU_ID+ACTION`), không thể migrate tại chỗ (in-place) mà không đổi ý nghĩa dữ liệu.
  - `AuthorizationService.authorize()` hiện đang được gọi tại runtime ở nơi khác trong hệ thống (ví dụ `ServingController` gọi `authorize("INFERENCE", "SERVING", "DETAIL", ...)`), dù hiện tại là stub luôn trả `true`. Nếu sửa thẳng bảng/khoá cũ sẽ ảnh hưởng tới các call site này mà chưa rõ kế hoạch migrate.
  - Giữ module cũ chạy song song cho tới khi xác nhận rõ có cần migrate toàn bộ cơ chế kiểm tra quyền runtime sang model Menu+Action+COMP_CD hay không.
- Tái sử dụng `tbl_v3_menu_mgmt` và `tbl_cmn_code`/`tbl_cmn_code_lang` thay vì tạo bảng Module/Menu/CommonCode riêng, theo đúng pattern hiện có trong hệ thống (tránh trùng lặp nguồn dữ liệu Menu, tránh tạo thêm 1 bảng common-code thứ hai).

## 5. Restrictions

- ERD requirement không mô tả rõ ràng buộc unique/NOT NULL/kiểu dữ liệu chi tiết từng cột — cần bổ sung khi viết DDL thật.
- Dữ liệu quyền phải được lọc theo đúng `COMP_CD` của user đăng nhập — không được cho phép xem/sửa quyền của company khác.
- Action `DEFAULT` là action ẩn hệ thống, không quản lý qua UI này.

## 6. Further Considerations

- Cần làm rõ mối quan hệ giữa bảng `tbl_v3_menu_user_auth` hiện có (quản lý user/group nào được thấy menu-group nào — mức thô, không theo action) với bảng mới `tbl_v3_menu_auth_mgmt` (quản lý theo action, theo COMP_CD): hai bảng có tiếp tục tồn tại song song với 2 mục đích khác nhau (menu-group visibility vs action-level permission), hay bảng mới sẽ dần thay thế?
- Trường hợp 1 Menu chưa có Action nào được cấu hình quyền (menu mới thêm) → UI Detail/List cần xử lý thế nào (rỗng, hay tự sinh dòng mặc định)?
- Việc xoá/vô hiệu hoá 1 Menu hoặc Action ở màn hình quản lý Menu khác thì các dòng quyền tương ứng trong `tbl_v3_menu_auth_mgmt`/`tbl_v3_menu_auth_api_list` cần được xử lý ra sao (xoá theo, hay giữ lại/soft-delete)?
- API list hiển thị trong panel bên phải Detail là read-only theo Screen Sketch — cần xác nhận có màn hình/API riêng nào để **thêm/sửa/xoá** mapping Menu+Action → API_PATH, hay dữ liệu này chỉ được quản lý/seed từ phía dev (không có UI quản trị)?

## 7. References

- File requirement gốc: `requirement-sprint-05/R26032_권한관리 개선(9월).html`
- Trang Confluence: "R26032_권한관리 개선(9월) - DAP 플랫폼 - WIRE-Wiki", tạo bởi 김태희 책임/AI플랫폼Core팀, cập nhật lần cuối 2026-08-31.

## 8. Other

- Tiêu đề trang requirement có ghi chú của tác giả: **"김태희책임님께 확인필요"** (cần xác nhận lại với 책임 김태희) — cho thấy chính BA cũng đánh dấu tài liệu này chưa hoàn thiện/cần review thêm. Nên ưu tiên confirm lại toàn bộ Open Questions bên dưới trước khi bắt tay code.

---

## Open Questions
| # | Question | Raised By | Status |
|---|---|---|---|
| 1 | Trường **Owner** trên UI (List/Detail) tương ứng với cột nào trong ERD? Có phải là tên hiển thị của `REG_USE_YN` (giống `regUserYn` ở màn hình quyền hiện tại), hay là 1 khái niệm hoàn toàn mới? | Dev | Open |
| 2 | Bảng quyền mới `tbl_v3_menu_auth_mgmt` có **thay thế hoàn toàn** `tbl_v3_authorization_mgmt` hiện tại không, hay 2 bảng tồn tại song song cho 2 mục đích khác nhau? Nếu thay thế, cơ chế kiểm tra quyền runtime hiện đang gọi `AuthorizationService.authorize(category, subCategory, action, ...)` (ví dụ tại `ServingController`) cần migrate sang gọi theo `MENU_ID+ACTION+COMP_CD` như thế nào? | Dev | Open |
| 3 | Dữ liệu khởi tạo (init data) cho `tbl_v3_menu_auth_mgmt` và `tbl_v3_menu_auth_api_list` lấy từ nguồn nào — tự động sinh từ toàn bộ Menu×Action×COMP_CD hiện có, hay BA/dev cung cấp danh sách cụ thể? | Dev | Open |
| 4 | Nội dung "가이드" (hướng dẫn) hiển thị khi bấm icon info (i) cạnh "권한설정" ở màn Detail — nội dung cụ thể là gì? | Dev | Open |
| 5 | Panel "API 목록" ở màn Detail là read-only theo Screen Sketch. Việc thêm/sửa/xoá mapping Menu+Action ↔ API có màn hình/API riêng không, hay chỉ quản lý phía dev (seed data, không qua UI)? | Dev | Open |
| 6 | Quan hệ giữa `tbl_v3_menu_user_auth` (menu-group visibility hiện có) và `tbl_v3_menu_auth_mgmt` (action-level permission mới) — có tiếp tục dùng song song không? | Dev | Open |
| 7 | Danh sách giá trị dropdown cho **Project Member Role** và **User Auth Level** ở màn mới có trùng/kế thừa từ `CODE_TYPE` `MEMBERAUTH`/`USERAUTH` đang dùng ở màn quyền hiện tại không, hay cần `CODE_TYPE` mới hoàn toàn? | Dev | Open |
