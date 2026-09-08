# Nhật ký sự cố — mẫu

> Copy file này vào từng thư mục module, đổi tên thành `NHAT-KY.md`.
>
> **Đây là phần giá trị nhất của cả lộ trình.** Sau 4 tháng, đây là thứ bạn mang ra kể khi phỏng vấn — không phải danh sách công nghệ đã dùng.

---

## Cách ghi

Mỗi lần vướng gì, ghi đúng **4 dòng**. Đừng viết dài, đừng đợi "rảnh rồi viết" — viết ngay lúc vừa sửa xong, khi còn nhớ.

```
Ngày            :
Triệu chứng     : (chính xác thông báo lỗi, không diễn giải)
Mình đoán       : (ghi cả cái đoán SAI — đây mới là phần đáng giá)
Thật ra là      :
Lần sau nhận ra : (dấu hiệu nào giúp bạn nhận ra ngay từ đầu)
Mất bao lâu     :
```

**Vì sao phải ghi cả cái đoán sai**: lần sau gặp triệu chứng tương tự, bạn sẽ nhớ *"lần trước mình đoán thế này và sai"* — đó chính là thứ rút ngắn thời gian debug từ hàng giờ xuống vài phút.

---

## Ví dụ

```
Ngày            : 2026-09-20
Triệu chứng     : curl từ máy khác → "Connection refused" ngay lập tức,
                  nhưng curl localhost trên server thì 200
Mình đoán       : firewall chặn port 8080
Thật ra là      : app bind 127.0.0.1 thay vì 0.0.0.0
Lần sau nhận ra : lỗi trả về NGAY (không phải chờ) → có ai đó đã trả lời
                  → không phải firewall. Chạy `ss -tlnp` xem cột địa chỉ.
Mất bao lâu     : 40 phút
```

```
Ngày            : 2026-09-28
Triệu chứng     : browser vào https://domain.com xanh lè bình thường,
                  nhưng service gọi nhau báo "unable to get local issuer certificate"
Mình đoán       : cert hết hạn hoặc sai domain
Thật ra là      : nginx trỏ vào cert.pem thay vì fullchain.pem → thiếu intermediate.
                  Browser tự tải phần thiếu nên che mất lỗi.
Lần sau nhận ra : browser OK mà curl fail → luôn nghi thiếu chain trước tiên.
                  Kiểm bằng openssl s_client -showcerts, phải thấy >= 2 cert.
Mất bao lâu     : 1.5 giờ
```

---

## Nhật ký của bạn

<!-- Ghi từ đây xuống -->
