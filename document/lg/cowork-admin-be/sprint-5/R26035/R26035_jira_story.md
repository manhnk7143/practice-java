## Title jira

R26035 Cải thiện cơ chế quản lý Gateway API Listener / Gateway API Listener Management Improvement

---

## VI

**Story Description**

As a System Administrator
I want to khai báo rõ mỗi Gateway listener hỗ trợ kiểu địa chỉ nào (tên miền con, đường dẫn, hoặc cả hai)
So that I can tránh khách hàng bị lỗi certificate khi dùng lẫn 2 kiểu, và tránh xoá nhầm listener đang được sử dụng

**Acceptance Criteria**

- [ ] Đăng ký listener bắt buộc chọn 1 trong 3 kiểu: chỉ tên miền con / chỉ đường dẫn / dùng chung. Hiển thị ở màn danh sách và chi tiết.
- [ ] Host Name mới chỉ nhận tên miền cố định (không `*`, không `http://`, không port, không đường dẫn).
- [ ] Trùng Host Name với listener đang hoạt động thì từ chối (kể cả khác hoa/thường, khác Gateway/cluster), kèm hướng dẫn mở rộng listener cũ sang dùng chung.
- [ ] Listener có đường dẫn không được trùng địa chỉ môi trường đang chạy trong cùng cluster, và không dùng tên dành riêng của hệ thống.
- [ ] Kiểu đã chọn chỉ được mở rộng sang dùng chung; không thu hẹp, không đổi ngang giữa 2 kiểu riêng.
- [ ] Không xoá được listener/Gateway khi còn Route hoặc môi trường đang dùng. Listener cũ dạng `*.domain` vẫn xem và sửa port bình thường.

**Specification**

- Cột `tae_gateway_listener.LISTENER_ROUTE_CAPABILITY` (`SUBDOMAIN_ONLY`/`PATH_ONLY`/`SHARED`) do đội common DB migration thêm + backfill `SHARED`. **Chạy DB trước, deploy code sau.**
- 4 API listener thêm field `listenerRouteCapability`: list/detail (output), create (bắt buộc), update (chỉ để mở rộng). Giữ nguyên path và quyền `SAU`.
- Check xung đột: ghép `tae_http_route.HOST_PREFIX` + `HOST_NAME`, so exact, chỉ xét Route `DEFAULT`/`CUSTOM` cùng cluster.
- Check tham chiếu khi xoá: `tae_route_mgmt.LISTENER_ID`, `tae_anly_env_create_mgmt.HTTP_SUBDOMAIN_LISTENER_ID`, `tae_infer_env_network.HTTP_SUBDOMAIN_LISTENER_ID` + `HTTP_PATH_LISTENER_ID`.
- Code ở `ClusterServiceImpl`; dev HQ đã làm trước ở branch `feature/gateway-api-listener-improve` (cả BE và FE).

---

## EN

**Story Description**

As a System Administrator
I want to declare which address type each Gateway listener supports (subdomain, path, or both)
So that I can prevent certificate errors when both types are mixed, and avoid deleting listeners still in use

**Acceptance Criteria**

- [ ] Listener registration requires one of three types: subdomain only / path only / shared. Shown in the list and detail screens.
- [ ] A new Host Name accepts only a fixed domain (no `*`, no `http://`, no port, no path).
- [ ] A Host Name duplicating an active listener is rejected (even across letter case, Gateway, or cluster), with guidance to expand the existing listener to shared.
- [ ] A path-capable listener must not reuse a running environment's address in the same cluster, nor a system-reserved name.
- [ ] The selected type can only be expanded to shared; no narrowing, no switching between the two dedicated types.
- [ ] A listener/Gateway cannot be deleted while a Route or environment still uses it. Existing `*.domain` listeners remain viewable and their ports editable.

**Specification**

- Column `tae_gateway_listener.LISTENER_ROUTE_CAPABILITY` (`SUBDOMAIN_ONLY`/`PATH_ONLY`/`SHARED`) is added and backfilled to `SHARED` by the common DB migration team. **Apply DB first, then deploy code.**
- Four listener APIs gain `listenerRouteCapability`: list/detail (output), create (required), update (expansion only). Paths and `SAU` authority unchanged.
- Conflict check: concatenate `tae_http_route.HOST_PREFIX` + `HOST_NAME`, exact match, only `DEFAULT`/`CUSTOM` routes in the same cluster.
- Reference check on delete: `tae_route_mgmt.LISTENER_ID`, `tae_anly_env_create_mgmt.HTTP_SUBDOMAIN_LISTENER_ID`, `tae_infer_env_network.HTTP_SUBDOMAIN_LISTENER_ID` + `HTTP_PATH_LISTENER_ID`.
- Code in `ClusterServiceImpl`; HQ dev already implemented on branch `feature/gateway-api-listener-improve` (BE and FE).
