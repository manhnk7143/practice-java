# R26033 — Mô tả nhanh cho Dev

## BA muốn gì & tại sao
Đây là bước chuẩn bị cho "시스템 인증 2차" (Auth Phase 2). Hiện tại các Cluster trong hệ thống hoạt động độc lập, chưa có cách nào để Cluster A gọi API sang Cluster B một cách có kiểm soát. BA muốn thêm tính năng **Inbound Rule**: Admin cấu hình "Cluster nào được phép gọi vào Cluster nào" (theo tenant, một chiều), hệ thống tự động dựng hạ tầng xác thực (Keycloak IDP/Client) để việc gọi chéo đó thực sự chạy được.

## Cần làm/update/phát triển mới cái gì
- Tạo mới bảng `tae_cluster_inbound_mgmt` để lưu quan hệ Caller → Callee + trạng thái thiết lập (COMPLETED/FAILED + bước fail).
- Xây API mới cho Inbound Rule: list (Caller đang được phép gọi 1 Callee), create (thêm Caller), delete (gỡ Caller), retry (chạy lại rule bị fail).
- Xây mới Keycloak Identity Provider client (tạo/tra cứu/xóa External IDP) — Keycloak Client CRUD thì đã có sẵn (`KeycloakClientApiClient`), tái sử dụng được.
- Thêm menu "Inbound Rule" vào context menu màn Cluster List + popup chọn Caller (chỉ cluster `useYn=Y` chọn được).
- Ghi lịch sử xóa Inbound Rule vào bảng `tae_delete_log` sẵn có (`target_type = CLST`).

## Logic/context liên quan cần biết trước khi code
- Việc thiết lập 1 Inbound Rule chạm 3 hệ thống từ xa (Callee Keycloak x2, Caller Auth Manager x1) và **không có transaction phân tán**. Bắt buộc thiết kế theo kiểu idempotent: mỗi bước GET-check tồn tại trước rồi mới tạo/xóa (retry an toàn), fail giữa chừng thì **không rollback** các bước đã tạo, chỉ đánh dấu `FAILED` + bước lỗi để lần sau Retry tiếp tục đúng chỗ. Local record phải commit ngay sau mỗi bước bằng transaction riêng (`REQUIRES_NEW`) để không bị cuốn theo rollback của request cha — tránh tạo xong ở Keycloak/Auth Manager nhưng hệ thống "quên" mất (orphan, rất khó dọn).
- Các mảnh hạ tầng đã có sẵn, tái dùng được: `KeycloakClusterAuthService` (lấy access token theo clusterId), `KeycloakClientApiClient` (CRUD Keycloak Client cross-cluster), `KubernetesClient.readIssuerUrl` (đã gọi `GET /v1/api/k8s/info/issuer`), cột `Cluster.kubeIssuerUrl` (đã lưu sẵn issuer URL local, không cần gọi lại).
- Phần thật sự mới hoàn toàn: Keycloak Identity Provider CRUD (chưa có client tương tự trong code hiện tại).
- Nhiều điểm BA chưa chốt (xử lý fail khi xóa, nơi lưu lịch sử thay đổi, cách gỡ 1 caller khỏi rule...) — xem bảng Open Questions.

> Chi tiết đầy đủ (API/DB impact, AC, edge case...) xem tại `R26033_analysis_vi.md`.
