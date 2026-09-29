# R26035 — Mô tả nhanh cho Dev

## BA muốn gì & tại sao
Hiện 1 Gateway listener (bản ghi trong `tae_gateway_listener`, là "listener logic" chứ không phải listener vật lý của K8s) đang được dùng bừa cho cả Route kiểu Host (`aer00010.awx.lgcns.com`) lẫn Route kiểu Path (`awx.lgcns.com/path0001`), hệ thống không kiểm soát — khách hàng có thể phải chuẩn bị certificate cho cả 2 dạng URL mà không được cảnh báo. BA muốn mỗi listener phải khai báo rõ **nó hỗ trợ kiểu Route nào**, để Portal chỉ gắn được đúng loại Route tương ứng. Đồng thời siết lại validate HOST_NAME và validate tham chiếu khi xoá.

## Cần làm/update/phát triển mới cái gì
- Thêm cột `LISTENER_ROUTE_CAPABILITY` vào `tae_gateway_listener` (3 giá trị: `SUBDOMAIN_ONLY` / `PATH_ONLY` / `SHARED`); migration set toàn bộ dữ liệu cũ = `SHARED`. Cột này do **đội common DB migration** làm, không phải Admin BE.
- Thêm field `listenerRouteCapability` vào 4 API listener: list + detail (output), create (input **bắt buộc**), update (input, chỉ dùng để mở rộng).
- Viết bộ validate mới ở `createGatewayListener`: format HOST_NAME (không `*`, không scheme/port/path), trùng HOST_NAME theo chuẩn canonical (lowercase, bỏ dấu chấm cuối khi so sánh) trên **toàn hệ thống**, và — chỉ với listener có cung cấp Path — check xung đột hostname Route Host cùng cluster + check reserved host name của Default Route.
- Viết quy tắc đổi capability ở `updateGatewayListener`: chỉ cho `SUBDOMAIN_ONLY`→`SHARED` và `PATH_ONLY`→`SHARED`; cấm thu hẹp và cấm chuyển ngang. Không cho sửa HOST_NAME/protocol/port/tên listener.
- Mở rộng check tham chiếu khi xoá listener và xoá Gateway: ngoài `tae_route_mgmt` hiện có, thêm `tae_anly_env_create_mgmt.HTTP_SUBDOMAIN_LISTENER_ID` và `tae_infer_env_network.HTTP_SUBDOMAIN_LISTENER_ID` / `HTTP_PATH_LISTENER_ID`.
- Sửa bug sẵn có: API detail đang dùng `findById` không lọc `DEL_YN` → listener đã xoá mềm vẫn trả về, cần đổi thành trả `404`.

## Logic/context liên quan cần biết trước khi code
- Toàn bộ code nằm ở `ClusterController` (~dòng 1020–1128) và `ClusterServiceImpl` (các method `*GatewayListener*` + `deleteGateway`). Check trùng HOST_NAME hiện tại là `findFirstByHostNameAndDelYn` — **so sánh chuỗi nguyên văn**, khác hoa/thường là lọt, phải thay bằng so sánh canonical.
- **Rất quan trọng — không được áp validate mới lên dữ liệu cũ:** listener cũ có HOST_NAME dạng wildcard (`*.awx.lgcns.com`) vẫn phải xem chi tiết và sửa external port bình thường. Validate format chỉ chạy ở luồng create, tuyệt đối không đặt ở DTO dùng chung hay ở entity.
- **Điểm chặn lớn nhất:** requirement yêu cầu so sánh với "hostname thực tế của Route Host", nhưng `tae_route_mgmt` phía Admin BE **không có cột hostname** (chỉ có route name/namespace/type/listener id) → chưa rõ lấy dữ liệu này ở đâu. Tương tự, "reserved host name của Default Route" cũng không tìm thấy trong source. Phải hỏi BA/Portal team trước khi code phần này.
- Các cột `HTTP_SUBDOMAIN_LISTENER_ID` / `HTTP_PATH_LISTENER_ID` hiện **chưa được map** trong entity `AnlyEnvCreateMgmt` và `InferEnvNetwork` — cần bổ sung field + query `exists`.
- Repo đã có branch remote `feature/gateway-api-listener-improve` — check trước xem có ai làm rồi không.
- Còn 10 điểm chưa rõ (nguồn hostname Route, reserved host name, IDN/punycode, xử lý field `domainType` đang null...) — xem Open Questions trong file analysis.

> Chi tiết đầy đủ (API/DB impact, AC, edge case...) xem tại `R26035_analysis_vi.md`.
