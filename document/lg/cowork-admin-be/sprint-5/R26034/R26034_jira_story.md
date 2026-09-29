## Title jira
[R26034] Improve Service Authentication Key screen: rename to Bearer, fix default radio & add KL module services

---

## VI

**Story Description**
As a System Administrator
I want đổi "Header Key & Bearer Auth" thành "Bearer", mặc định chọn "Bearer" khi tạo mới, tự tạo Client Keycloak tương ứng, và chọn được service module KL
So that I can đồng bộ đúng với Auth-Manager mới và quản lý được service auth key cho cả module KL

**Acceptance Criteria**
- [ ] "Header Key & Bearer Auth" đổi tên và giá trị lưu trữ thành **"Bearer"**, áp dụng mọi nơi (Create, Update, List, Detail).
- [ ] Màn Create mặc định chọn "Bearer"; cả "Header Key" và "Bearer" luôn hiển thị, chọn được.
- [ ] Field hiển thị theo Authentication Type: "Header Key" → "Authentication Key"; "Bearer" → "Client Secret".
- [ ] Tạo Service Authentication Key thành công thì tự tạo Client trên Cluster Keycloak; tạo Client fail thì cả thao tác tạo fail theo.
- [ ] Popup "Related Service" (Create/Update) tìm/chọn được cả service module KL.

**Specification**
- Bật lại tạo/sửa/xoá Keycloak Client trong `InferAuthKeyServiceImpl` (đang comment).
- Service KL lấy qua External API — chờ KL team xác nhận endpoint.
- Record cũ `inferAuthType = HeaderKey&BearerAuth` cần migrate sang `Bearer`.

---

## EN

**Story Description**
As a System Administrator
I want to rename "Header Key & Bearer Auth" to "Bearer", default to "Bearer" on create, auto-create the corresponding Keycloak Client, and select services from the KL module
So that I can stay in sync with the new Auth-Manager and manage auth keys for KL module services too

**Acceptance Criteria**
- [ ] "Header Key & Bearer Auth" is renamed and its stored value changed to **"Bearer"**, applied everywhere (Create, Update, List, Detail).
- [ ] Create screen defaults to "Bearer"; both "Header Key" and "Bearer" are always shown and selectable.
- [ ] Displayed field depends on Authentication Type: "Header Key" → "Authentication Key"; "Bearer" → "Client Secret".
- [ ] Successful creation auto-creates the Client on the Cluster Keycloak; if Client creation fails, the whole create fails too.
- [ ] "Related Service" popup (Create/Update) can search/select KL module services.

**Specification**
- Re-enable Keycloak Client create/update/delete in `InferAuthKeyServiceImpl` (currently commented out).
- KL services come via an External API — pending endpoint confirmation from the KL team.
- Old records with `inferAuthType = HeaderKey&BearerAuth` need migrating to `Bearer`.
