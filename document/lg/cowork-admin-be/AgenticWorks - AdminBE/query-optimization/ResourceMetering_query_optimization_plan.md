# Tối ưu query `ResourceMeteringHistRepository.retrieveOnPremiseResourceMeteringList`

DB: MariaDB | API: `POST /v1/api/resource/metering/on-premise/list`

## Tóm tắt

| | Trước | Sau fix #1 | Sau fix #2 | Mục tiêu |
|---|---|---|---|---|
| Thời gian | ~13-14s | ~5.44s (đã test thật) | **chưa test — cần bạn đo lại** | < 1s |

## Nguyên nhân đã xác định (qua EXPLAIN + test đo thời gian)

1. **[Đã fix] Hàm `func_get_code_value_by_user_lang` gọi ~89.200 lần** — chiếm ~10s. Bên trong hàm còn có 1 subquery tới `tbl_user_mgmt` bị lặp lại y hệt ở mọi lần gọi (vì tham số `userId` luôn cố định), hoàn toàn dư thừa.
2. **[Đã fix] Subquery `MTR` không lọc theo ngày trước khi JOIN+GROUP BY** — kéo theo toàn bộ 17 JOIN phía sau phải chạy trên ~44.600 dòng trung gian thay vì chỉ số dòng thực sự nằm trong khoảng ngày yêu cầu.

## Đã fix #1 (áp dụng vào code, đã test)

File: `admin-be/src/main/java/com/lgcns/admin/domain/dashboard/repository/ResourceMeteringHistRepository.java`, method `retrieveOnPremiseResourceMeteringList`.

- Bỏ 2 lời gọi `func_get_code_value_by_user_lang(...)` trong SELECT.
- Thay bằng 4 `LEFT JOIN` trực tiếp vào `tbl_cmn_code` / `tbl_cmn_code_lang` (2 cặp cho `COMP` và `ZONETYPE`), lọc theo `LANG = :#{#req.lang}`.
- `req.lang` đã có sẵn (set qua `CommonUtil.getLang()` ở controller, dòng 56) — không cần sửa thêm file Java nào khác.
- 2 bảng code đã có PK đúng cột join (`tbl_cmn_code`: `CODE_TYPE, CODE_ID`; `tbl_cmn_code_lang`: `CODE_TYPE, CODE_ID, LANG`) — không cần tạo index.
- Không đụng `retrieveOnPremiseResourceMeteringListCount` (không có function ở đó).

**Kết quả test thật**: 5.44s, dữ liệu `compNm`/`resSpaceTypeNm` đúng.

## Đã fix #2 (áp dụng vào code, chưa test)

File: cùng file trên — đã sửa cả `retrieveOnPremiseResourceMeteringList` (list) và `retrieveOnPremiseResourceMeteringListCount` (count), vì 2 method share y hệt cấu trúc subquery `MTR`.

Thêm 2 điều kiện vào `WHERE` của subquery `MTR` (trước `GROUP BY`):
```sql
AND (:#{#req.useDateFrom} IS NULL OR :#{#req.useDateFrom} = '' OR MTR.RES_STOP_DATE >= STR_TO_DATE(:#{#req.useDateFrom}, '%Y-%m-%d'))
AND (:#{#req.useDateTo} IS NULL OR :#{#req.useDateTo} = '' OR MTR.RES_START_DATE < STR_TO_DATE(:#{#req.useDateTo}, '%Y-%m-%d') + INTERVAL 1 DAY)
```

**Quyết định về câu hỏi RES_STOP_DATE NULL**: câu trả lời trước đó chưa rõ ràng, nên mình chọn **phương án an toàn nhất — giữ nguyên `WHERE MTR.RES_STOP_DATE >= MTR.RES_START_DATE` y như cũ**, không đổi hành vi hiện tại (resource đang chạy vẫn bị loại như trước giờ). 2 điều kiện mới chỉ prune sớm những dòng chắc chắn không nằm trong khoảng ngày yêu cầu — **không làm thay đổi kết quả trả về so với trước fix #2**, chỉ nhanh hơn.

→ Câu hỏi "có nên hiển thị resource đang chạy hay không" vẫn còn mở, tách riêng thành việc cần làm sau (đổi hành vi output, cần PM/QA quyết định rõ ràng trước khi đổi).

**Cần bạn build + test lại** để đo thời gian mới và xác nhận số liệu trả về không đổi so với bản fix #1.
