# R26038 — Mô tả nhanh cho Dev

## BA muốn gì & tại sao
LGES chạy multi-tenant (Tích hợp / DAVINCI / R&D) trên multi-cluster nên Notice phải tách theo công ty, không dùng chung cho tất cả.

## Cần làm/update/phát triển mới cái gì
- Tạo bảng `tbl_notice_comp_rel` (Notice ↔ công ty, quan hệ nhiều-nhiều).
- Màn Notice list: thêm điều kiện tìm kiếm công ty (mặc định All).
- Màn Notice chi tiết/đăng ký/sửa: thêm radio All/Individual + chọn nhiều công ty bằng chip.
- API `/list`, `/download-list`, `/create`, `/update`, `GET /{noticeId}` nhận/trả danh sách công ty.
- Phần Portal (lọc theo công ty user chọn khi login) do team khác làm, không thuộc task này.

## Logic/context liên quan cần biết trước khi code
- Notice hiện chưa có khái niệm công ty; danh sách công ty lấy từ common code `COMP`.
- Đề xuất: All = không có dòng nào trong bảng rel, nên Notice cũ tự thành All.
- Filter danh sách nằm ở 2 hàm trùng nhau (list và count) trong `NoticeQueryDslRepositoryImpl`, cần sửa cả hai.

> Chi tiết đầy đủ (API/DB impact, câu hỏi mở...) xem tại `R26038_analysis_vi.md`.
