# R26038 — Báo cáo TDD (admin-be)

## Kết quả test
| Phạm vi | Kết quả |
|---|---|
| `NoticeServiceImplTest` (40 test cũ + 8 test mới) | 48 test, 0 lỗi |
| Toàn project (chạy trước khi đổi sang `err.13.isInvalid`) | 2406 test, 50 lỗi, không có lỗi nào ở Notice |

50 lỗi nằm ở: `AboutManagerServiceImplTest`, `AnalysisImageServiceImplTest`, `HistoryMapperTest`, `InferAuthKeyServiceImplTest`, `LogServiceImplTest`, `NodeGroupServiceImplTest`, `QuartzJobServiceImplTest`, `ResourceSkuServiceImplTest`. Chưa đối chiếu với bản gốc nên chưa khẳng định lỗi có từ trước.

## Test mới (viết trước, thấy fail đúng lý do rồi mới viết code)
- Create Notice lưu 1 dòng rel cho mỗi công ty; `null`/rỗng (All) không lưu dòng nào.
- Công ty không có trong danh sách code `COMP` (lấy qua `CodeService`, cùng nguồn với `/v1/api/code/list`) bị từ chối bằng `err.13.isInvalid`, Notice không được lưu.
- Update Notice xóa dòng rel cũ rồi lưu mới; update về All chỉ xóa.
- Chi tiết Notice trả `compCdList` (rỗng khi All).
- Danh sách Notice trả `compCdList` (rỗng khi All) và `compNm` (`null` khi All).
- Bộ lọc `compCd` được truyền xuống repository cho list và count.
- File Excel có cột Company (header key `com.5.company`), dòng All để trống.

## Chưa kiểm chứng
- Điều kiện lọc QueryDSL (`compCondition`), truy vấn `retrieveNoticeCompList` và lệnh xóa bulk chỉ được kiểm tra qua compile, chưa chạy trên DB thật (dev chưa có bảng `tbl_notice_comp_rel`).

## File thay đổi
Mới: `NoticeCompRel`, `NoticeCompRelId`, `NoticeCompRelRepository`.
Sửa: `Notice`, `NoticeInput`, `NoticeOutput`, `NoticeRequest`, `NoticeQueryDslRepository`, `NoticeQueryDslRepositoryImpl`, `NoticeServiceImpl`, `NoticeServiceImplTest`.
