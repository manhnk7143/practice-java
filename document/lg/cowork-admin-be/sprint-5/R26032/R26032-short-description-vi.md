# R26032 — Mô tả nhanh cho Dev

## BA muốn gì & tại sao
Màn hình quản lý phân quyền hiện tại (Admin > 인증/권한) cấu hình quyền theo `category/subCategory/action` — các mã trừu tượng, admin khó hình dung đang cấp quyền cho cái gì. BA muốn đổi sang cấu hình quyền theo **Menu + Action** (đơn vị admin nhìn thấy được trên hệ thống thật), có phân biệt theo từng công ty (`COMP_CD`), và cho biết mỗi quyền đang chi phối những API nào.

## Cần làm/update/phát triển mới cái gì
- Xây **module mới hoàn toàn** (đề xuất `menu-auth`) — không sửa trực tiếp module `security/authorization` hiện có, vì khoá dữ liệu đổi hẳn.
- Tạo mới 4 bảng DB: `tbl_v3_menu_auth_mgmt` (quyền chính, khoá `COMP_CD+MENU_ID+ACTION`), `tbl_v3_menu_auth_lang` (tên Action đa ngôn ngữ), `tbl_v3_menu_auth_api_list` (API gắn với 1 quyền), `tbl_v3_menu_auth_api_lang` (tên API đa ngôn ngữ). Tái dùng `tbl_v3_menu_mgmt` và `tbl_cmn_code` có sẵn, không đổi schema.
- Làm mới API list/get/update cho quyền (3 dropdown cascading Module→Menu→Action ở màn List, panel API list read-only ở màn Detail).
- Ẩn action `"DEFAULT"` khỏi mọi nơi trên UI/API.

## Logic/context liên quan cần biết trước khi code
- Hệ thống hiện có sẵn `AuthorizationController` (`/v1/api/security/authorization/*`) quản lý quyền theo `category+subCategory+action`, dùng chung pattern common-code (`tbl_cmn_code`) để tra tên hiển thị — module mới nên theo đúng pattern này (list/get/update, mapper, `@PreAuthorize("hasAnyAuthority('SAU')")`).
- `AuthorizationService.authorize(category, subCategory, action, ...)` hiện đang được **gọi thật** ở nơi khác (ví dụ `ServingController`), dù bản thân hàm này đang là stub luôn trả `true`. Cần làm rõ với BA liệu module mới có thay thế cơ chế kiểm tra quyền này không, vì ảnh hưởng runtime nhiều nơi.
- Có 1 bảng khác dễ nhầm lẫn: `tbl_v3_menu_user_auth` (đang dùng để quyết định user/group nào thấy menu-group nào — mức thô, không theo action). Đây là bảng khác, mục đích khác với yêu cầu lần này — không nhầm lẫn khi implement.
- Còn nhiều điểm requirement chưa rõ (mapping field "Owner", nguồn init data, nội dung guide text...) — xem bảng Open Questions trong `R26032_analysis_vi.md` trước khi code.

> Chi tiết đầy đủ (API/DB impact, AC, edge case...) xem tại `R26032_analysis_vi.md`.
