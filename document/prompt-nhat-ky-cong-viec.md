# Prompt tạo nhật ký công việc

> Copy nguyên khối prompt bên dưới dán vào Claude. Có **2 prompt**: một để khởi tạo lần đầu, một để thêm mỗi task mới.

---

## Prompt 1 — Khởi tạo (chạy đúng một lần)

```
Tạo cho tôi một bộ tài liệu lưu lại các task tôi đã làm ở công ty, để sau này
nhìn lại biết mình đã xử lý những việc gì và xử lý ra sao.

## Nơi đặt
document/nhat-ky-cong-viec/

## Cấu trúc thư mục
nhat-ky-cong-viec/
├── README.md        ← mục lục, bảng tra, thống kê
├── build.py         ← script nạp .md vào index.html
├── index.html       ← bản web đọc offline, mở bằng double-click
└── NNN-ten-task.md  ← mỗi task một file, đánh số tăng dần

## Cấu trúc MỖI file task
# TASK-NNN — <tên ngắn gọn, nói đúng vấn đề>

> **Ngày**: · **Hệ thống**: · **Vai trò của tôi**: · **Thời gian xử lý**:
> **Loại**: sự cố | tính năng | tối ưu | migration | điều tra
> **Công nghệ**: <tag, phân tách bằng dấu ·>

## Bối cảnh
Hệ thống lúc đó đang thế nào, ai dùng, quy mô ra sao. Ngắn, 3-5 câu.

## Vấn đề
Viết như một câu hỏi cụ thể, KHÔNG viết như định nghĩa.
Có số liệu thật: bao nhiêu request lỗi, chậm bao nhiêu ms, ảnh hưởng bao nhiêu user.

## Mình đã nghi gì
Liệt kê các giả thuyết ban đầu — GHI CẢ CÁI ĐOÁN SAI.
Đây là phần giá trị nhất và hay bị bỏ mất nhất.

## Cách xử lý
Từng bước theo đúng thứ tự đã làm. Có lệnh thật, code thật, config thật.
Mỗi bước nói rõ: làm gì → thấy gì → suy ra gì.

## Vì sao chọn cách đó
Các phương án khác đã cân nhắc, và lý do loại chúng.

## Đã thử gì mà không được
Ngõ cụt, cách sai, thứ tưởng đúng mà không phải. Ghi rõ vì sao không được.

## Kết quả
Số đo được trước và sau. Nếu không đo được thì nói thẳng là không đo được.

## Bài học
2-4 gạch đầu dòng. Mỗi cái phải áp dụng được cho task khác, không chỉ task này.

## Nếu làm lại
Sẽ làm khác chỗ nào, và vì sao.

## Tự kiểm tra
3-5 câu hỏi kiểm tra xem 6 tháng sau mình còn nhớ không.
Mỗi câu có đáp án trong khối <details><summary>Đáp án</summary>...</details>

## Tham chiếu
Link ticket, PR, tài liệu, monitoring dashboard, log query.

## Quy tắc viết
- Mở bằng vấn đề cụ thể có số liệu, không mở bằng định nghĩa.
- Ưu tiên BẢNG SO SÁNH hơn là tường code dài.
- Câu ngắn. Bỏ mọi câu không thêm thông tin.
- Không tô hồng: cái gì làm ẩu thì ghi là làm ẩu, cái gì may mắn thì ghi là may.
- Che thông tin nhạy cảm: tên khách hàng, IP thật, credential, tên nội bộ.
  Thay bằng placeholder nhất quán (CLIENT_A, 10.0.x.x, <token>).

## README.md phải có
- Bảng tất cả task: số · tên · ngày · loại · công nghệ · thời gian xử lý
- Bảng tra ngược: "gặp triệu chứng này → xem task nào"
- Thống kê: tổng số task theo loại, công nghệ hay gặp nhất
- Hướng dẫn thêm task mới

## index.html
Một file HTML tự chứa, nhúng sẵn toàn bộ .md:
- Sidebar liệt kê task, nhóm theo loại, có badge công nghệ
- Tìm kiếm toàn văn có highlight
- Mục lục bên phải cho task đang đọc
- Giao diện sáng/tối đủ 3 trạng thái (system / ép sáng / ép tối)
- Phím tắt: / tìm kiếm, j/k chuyển task
- Render markdown bằng marked từ cdnjs (pin phiên bản cụ thể)
- Nhúng dữ liệu trong <script type="application/json">, escape </ thành <\/

## build.py
Đọc mọi .md trong thư mục, sinh lại khối dữ liệu nhúng trong index.html,
GIỮ NGUYÊN phần CSS/JS. Chạy: python3 build.py

## Bắt đầu
Tạo khung trước (README + build.py + index.html rỗng), rồi HỎI TÔI về task
đầu tiên theo từng phần của cấu trúc trên. Đừng bịa nội dung.
```

---

## Prompt 2 — Thêm một task mới (dùng lại mỗi lần)

```
Thêm một task mới vào document/nhat-ky-cong-viec/ theo đúng cấu trúc và
quy tắc viết của các file có sẵn trong thư mục đó.

Đây là ghi chép thô của tôi:

<<<
[dán ghi chép thô vào đây — gạch đầu dòng lộn xộn cũng được,
 nhớ gì viết nấy, không cần sắp xếp]
>>>

Việc của bạn:
1. Đọc một file task có sẵn để nắm đúng format và giọng văn.
2. Sắp ghi chép trên vào đúng các mục.
3. Chỗ nào tôi ghi thiếu thì HỎI TÔI, đừng tự bịa. Đặc biệt là:
   - số liệu trước/sau
   - những giả thuyết sai ban đầu
   - thứ đã thử mà không được
4. Che mọi thông tin nhạy cảm bằng placeholder nhất quán.
5. Cập nhật README.md: thêm dòng vào bảng task, bảng tra ngược, thống kê.
6. Chạy python3 build.py để cập nhật index.html.
7. Báo tôi biết mục nào còn trống để tôi bổ sung sau.
```

---

## Vì sao cấu trúc này

| Mục | Vì sao có mặt |
|---|---|
| **Vấn đề viết như câu hỏi** | Sáu tháng sau bạn tìm lại bằng *triệu chứng*, không phải bằng *tên giải pháp* |
| **Mình đã nghi gì** | Cái đoán sai dạy nhiều hơn cái đoán đúng — và nó luôn là thứ đầu tiên bị quên |
| **Đã thử gì mà không được** | Ngăn bạn đi lại đúng ngõ cụt đó lần sau |
| **Kết quả có số** | Phân biệt "tôi đã sửa" với "tôi nghĩ là tôi đã sửa" |
| **Nếu làm lại** | Biến kinh nghiệm thành cải tiến, không dừng ở kể chuyện |
| **Tự kiểm tra** | Kiểm tra bạn còn *hiểu*, không chỉ còn *lưu* |
| **Bảng tra ngược** | Lúc đang có sự cố, bạn tra bằng triệu chứng chứ không lật từng file |

## Mẹo dùng

- **Viết ngay trong ngày** xử lý xong, đừng đợi cuối tuần. Chi tiết bay rất nhanh, nhất là phần đoán sai.
- Ghi chép thô lộn xộn cũng được — prompt 2 lo phần sắp xếp.
- Mỗi quý đọc lại một lượt. Sẽ thấy mấy bài học lặp lại — đó là chỗ đáng sửa quy trình chứ không phải sửa từng sự cố.
- Bộ này cũng là **tài liệu chuẩn bị phỏng vấn** tốt nhất: câu hỏi kiểu *"kể một sự cố khó bạn từng xử lý"* trả lời được ngay bằng số liệu thật.
