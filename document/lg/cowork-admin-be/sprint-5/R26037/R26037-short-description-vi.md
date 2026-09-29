# R26037 — Mô tả nhanh cho Dev

## BA muốn gì & tại sao
Chức năng "Init Data Load" ở màn hình Basic Information > Framework dùng để nạp bộ built-in image của platform vào từng cluster, và chạy lại được nhiều lần để cập nhật image mới. Nhưng nếu site đã chuyển một built-in image sang **Unused**, thì lần initialize sau sẽ báo lỗi "image này đã tồn tại" và **dừng toàn bộ**. BA muốn fix: image đã bị đánh dấu Unused thì coi như đã có sẵn, bỏ qua, không insert lại và cũng không tự bật lại.

## Cần làm/update/phát triển mới cái gì
- Bug fix, không có màn hình mới, không đổi DB, không đổi input/output API.
- Sửa logic ở luồng `POST /v1/api/analysis/framework/initialize`.
- Điểm sửa chính: câu query `BuiltinImageRepository.retrieveAnalysisImageListByCluster` — đang lọc `useYn = 'Y'` ở phía bảng image đã đăng ký, cần bỏ để image Unused vẫn được nhận diện là "đã tồn tại".
- Giữ nguyên điều kiện `useYn = 'Y'` ở phía framework và phía bảng danh mục built-in image — đó là chuyện khác.
- Tuyệt đối không ghi đè trạng thái Use Y/N của image đang có tại site.
- Nên thêm unit test cho case image Unused + chạy initialize nhiều lần.

## Logic/context liên quan cần biết trước khi code
Flow hiện tại trong `FrameworkServiceImpl.initializeFrameworkImage`: lấy danh sách cluster đang dùng → lấy danh sách built-in image cần init → với mỗi cặp (cluster, image) kiểm tra cờ `isExist` bằng cách đối chiếu với danh sách image đã đăng ký; nếu chưa có thì gọi `AnalysisImageServiceImpl.insertAnalysisImage`. Hàm insert này có validation trùng tên (`existsByNameAndCluster`) **không lọc theo useYn**, nên khi image bị Unused thì đối chiếu ra "chưa có" nhưng insert lại bị chặn → ném `err.17.alreadyExist` → cả transaction rollback. Lưu ý: hai bên đang so khớp bằng tiêu chí khác nhau (đối chiếu dùng 4 field, validation chỉ dùng tên + cluster) — chỗ này còn khe hở, xem Open Questions.

> Chi tiết đầy đủ (API/DB impact, AC, edge case...) xem tại `R26037_analysis_vi.md`.
