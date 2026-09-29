# R26034 — Mô tả nhanh cho Dev

## BA muốn gì & tại sao
Theo thiết kế xác thực hệ thống giai đoạn 2, BA muốn khách hàng mới (hoặc chưa từng dùng service auth key) chỉ được tạo auth key kiểu `HeaderKey&BearerAuth` (bỏ `HeaderKey` thuần), còn khách hàng cũ đang dùng `HeaderKey` thì vẫn dùng bình thường, không bị đổi ngược. Đồng thời BA muốn mở rộng phạm vi chọn service sang cả module KL (hiện chỉ có Hub).

## Cần làm/update/phát triển mới cái gì
- **Đổi label hiển thị**: option đang ghi "Header Key & Bearer Auth" đổi tên hiển thị thành **"Bearer"** — áp dụng ở **mọi nơi** (Create, Update, List, Detail...), đã confirm với BA từ Screen Sketch (chú thích đỏ "Changed authentication method from HeaderKey & Bearer to Bearer-only").
- Thêm 1 cluster property mới `ENV_SYSAUTH_INFER` (Y/N) để bật/tắt việc cho chọn `Header Key` **ở màn tạo mới** service auth key (không đụng màn Update). `Y` → chỉ còn `Bearer` (Header Key bị ẩn/disable); `N` → hiện đủ 2 lựa chọn `Header Key` / `Bearer` như hiện tại.
- **Sửa default radio "Authentication Type" ở màn Create**: hiện tại UI đang default chọn sẵn `Header Key` (sai) — cần đổi thành `Bearer` theo đúng requirement.
- Viết init data: set `Y` cho cluster mới, backfill `Y`/`N` cho cluster hiện có dựa theo việc hệ thống đã có service auth key hay chưa.
- Bật lại (uncomment) đoạn code tạo Keycloak Client khi tạo auth key trong `InferAuthKeyServiceImpl.createInferAuthKey` — hiện đang bị comment sẵn, cần verify hoạt động đúng + rollback đúng khi lỗi.
- Bổ sung service module KL vào danh sách service để chọn khi tạo/sửa auth key (hiện API search chỉ trả service Hub từ `tae_infer_service_mgmt`) — UI đã có sẵn cột "Module" trong khung Service, chỉ cần đổ đúng dữ liệu. Cần tích hợp thêm nguồn dữ liệu từ KL (qua external API, chưa có sẵn, cần KL team cung cấp).

## Logic/context liên quan cần biết trước khi code
- Phần "인증 타입 개선" (hỗ trợ 2 loại auth type, quy tắc Client ID `{inferAuthKeyId}`) **đã code từ sprint trước** — sprint này chỉ cần verify lại, KHÔNG phải làm mới, ngoại trừ 2 điểm: (1) tạo Keycloak Client đang bị comment cần bật lại, (2) default radio đang sai cần sửa.
- File liên quan: `InferAuthKeyServiceImpl.java` (business/inference/key/service), `InferAuthKeyRequest.java` (validate `inferAuthType`), `ClusterPropertyRepository` (cách đọc cluster property theo pattern có sẵn, dùng lại được cho `ENV_SYSAUTH_INFER`).
- `ENV_SYSAUTH_INFER` được đọc theo `Cluster` chọn trên form Create — nếu FE cho đổi Cluster sau khi đã chọn Authentication Type thì phải re-check lại trạng thái radio.
- Requirement gốc có cảnh báo đỏ về sự cố cũ: auth method từng bị đổi ngoài ý muốn từ "HeaderKey & Bearer" sang "Bearer-only" — cần cẩn thận không để logic mới gây lại tình trạng tương tự (auth type bản ghi cũ không được tự đổi).
- Còn 1 số điểm chưa rõ cần hỏi lại BA (cách backfill theo cluster hay toàn hệ thống, API service KL, ẩn hẳn hay chỉ disable radio Header Key, chính sách xoá Keycloak Client...) — xem mục Open Questions trong file analysis. Riêng câu hỏi về phạm vi áp dụng label "Bearer" đã Resolved (áp dụng mọi nơi).

> Chi tiết đầy đủ (API/DB impact, AC, edge case...) xem tại `R26034_analysis_vi.md`.
