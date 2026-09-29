# R26035 — Quản lý Gateway Listener chặt chẽ hơn (mô tả cho người không chuyên kỹ thuật)

Ticket: SVBPP049-2976 · Phiên bản áp dụng: v1.5 · Trạng thái: đã code xong, đã merge

## Bối cảnh — "Listener" là gì?

Hình dung hệ thống như một tòa nhà văn phòng. Mỗi **Listener** là một **địa chỉ cổng chính** (ví dụ `awx.lgcns.com`) mà từ đó người dùng đi vào các dịch vụ bên trong.

Từ một địa chỉ cổng, có 2 cách tạo đường vào cho dịch vụ:

| Cách | Ví dụ | Ví von |
|---|---|---|
| **Theo tên miền con (Host)** | `aer00010.awx.lgcns.com` | Mỗi dịch vụ có biển hiệu riêng trước cổng |
| **Theo đường dẫn (Path)** | `awx.lgcns.com/path0001` | Chung một cổng, rẽ vào từng phòng bên trong |

## Vấn đề gốc — chuyện cái "giấy chứng nhận" (certificate)

Để trình duyệt hiện ổ khóa xanh (HTTPS), mỗi địa chỉ cần một **certificate** phủ đúng tên địa chỉ đó. Có 2 loại phổ biến, và **không loại nào phủ được cả 2 cách đánh địa chỉ ở trên**:

```
Cert loại A  "*.awx.lgcns.com"  →  phủ  aer00010.awx.lgcns.com   ✅ (Host)
                                  →  phủ  awx.lgcns.com            ❌ (Path)

Cert loại B  "awx.lgcns.com"    →  phủ  awx.lgcns.com            ✅ (Path)
                                  →  phủ  aer00010.awx.lgcns.com   ❌ (Host)
```

Đây là **quy tắc của chuẩn bảo mật TLS**, không phải lỗi hệ thống — cert dấu `*` không bao giờ phủ được chính tên miền gốc.

**Điều gì xảy ra trước đây:** khách đăng ký một Listener `awx.lgcns.com`, chỉ xin cert loại A vì nghĩ mình dùng Host-based. Nhưng hệ thống **âm thầm cho phép** dùng cả Path-based trên cùng Listener đó. Một ngày nào đó có người tạo dịch vụ kiểu Path → sinh ra địa chỉ `awx.lgcns.com/path0001` → **không có cert nào phủ** → người dùng truy cập bị trình duyệt chặn *"Kết nối không an toàn"*. Lỗi chỉ lộ ra ở **bước cuối cùng** (lúc truy cập thật), không ai cảnh báo từ đầu.

Ngoài ra còn 3 lỗ hổng nhỏ: nhập địa chỉ sai định dạng vẫn được chấp nhận; cùng một địa chỉ có thể đăng ký trùng 2 lần (chỉ khác hoa/thường); và có thể xóa một cổng đang được dịch vụ khác sử dụng.

## Một ca thật — từ ngày 1 đến ngày 62

**Bối cảnh:** khách hàng X có domain `awx.lgcns.com`, DevOps dựng Gateway trên cluster, mở port 80/443.

| Ngày | Chuyện gì xảy ra |
|---|---|
| **1** | DevOps hỏi "hệ thống sinh URL dạng gì?" — Admin trả lời "dạng `<mã-môi-trường>.awx.lgcns.com`". DevOps xin **1 cert wildcard `*.awx.lgcns.com`**, gắn vào Gateway, trỏ DNS. Mọi thứ chạy ngon. |
| **30** | User A tạo môi trường phân tích → sinh `https://aer00010.awx.lgcns.com`. Cert wildcard phủ được → ổ khóa xanh, bình thường. |
| **60** | User B tạo inference service, chọn kiểu **Path** (muốn URL ngắn). Portal sinh `https://awx.lgcns.com/path0001`, tạo Route, Kubernetes báo `Accepted`. Portal hiện *"Deploy thành công"*. **Không ai thấy gì bất thường.** |
| **61** | Khách của User B gọi API. Gateway chìa cert `*.awx.lgcns.com`, client đang gọi `awx.lgcns.com` → **không khớp** (wildcard chỉ phủ *một cấp con*, không phủ chính nó). Trình duyệt hiện màn đỏ *"Your connection is not private"*; curl báo *"no alternative certificate subject name matches target host name"*; app mobile chỉ log *"handshake failed"*. |
| **61 chiều** | User B mở ticket. Portal check: Route `Accepted`, pod `Running` → *"hệ thống không lỗi"*. DevOps check: cert còn hạn → *"cert không lỗi"*. Mất nửa ngày mới có người thử `openssl s_client` và nhận ra cert đúng nhưng **không phủ tên gốc**. Rồi tranh cãi lỗi của ai: Admin không cấm, Portal không cảnh báo, DevOps không được báo sẽ có URL kiểu Path. |
| **62** | Sửa: xin thêm cert `awx.lgcns.com` hoặc xin lại cert SAN gộp 2 tên — đều mất vài ngày quy trình. Trong lúc chờ, User B phải đổi tạm sang Host-based, đổi URL, báo lại khách. |

**Nhìn lại:** không có dòng code nào sai. Cái sai là **thông tin "domain này dùng cho kiểu URL nào" không tồn tại ở đâu cả** — nó chỉ nằm trong đầu Admin ngày 1, đến ngày 60 không ai còn nhớ. R26035 làm đúng một việc: bắt ghi thông tin đó xuống sổ lúc tạo Listener, và Portal đọc sổ trước khi cho tạo Route. Nếu ngày 1 Admin đã khai "Chỉ Host" thì ngày 60 User B bị Portal chặn ngay với lý do rõ ràng, thay vì ngày 61 khách của họ gặp màn đỏ.

**Hai ca phụ cũng hay gặp thật:**
- **Gõ `AWX.lgcns.com`** khi tạo listener thứ 2 → trước đây lọt (so chuỗi nguyên văn) → 2 listener trùng nghĩa → 2 Route cùng hostname → Gateway gộp cả 2, traffic bị "cắt nhánh" tùy độ dài path, **im lặng không lỗi**.
- **Admin dọn dẹp, xóa listener cũ** vì thấy "không còn Route nào dùng" — nhưng môi trường của User A vẫn trỏ vào listener đó qua bảng môi trường (không phải bảng Route) → xóa lọt → lần sau User A restart, Portal không tìm thấy listener để ghép hostname → **môi trường mất đường vào**.

## Flow hoàn chỉnh — ai làm gì, lỗi phát sinh ở đâu, R26035 chặn ở đâu

```mermaid
flowchart TB
    subgraph DEVOPS["DevOps / Khách hàng"]
        S0["0. Dựng Gateway trên Kubernetes<br/>+ chuẩn bị DNS & certificate"]
    end

    subgraph ADMIN["Admin Portal  (admin-be — phạm vi R26035)"]
        S1["1. Đăng ký Gateway vào hệ thống"]
        S2["2. Tạo Listener<br/>HOST_NAME = awx.lgcns.com<br/>⭐ chọn: Chỉ Host / Chỉ Path / Cả hai"]
        V{"R26035 kiểm tra<br/>• đúng định dạng?<br/>• trùng địa chỉ?<br/>• đụng dịch vụ đang chạy?"}
        S6["6. Xóa Listener / Gateway<br/>⭐ chặn nếu còn dịch vụ dùng"]
    end

    subgraph PORTAL["Portal  (người dùng cuối)"]
        S3["3. Tạo môi trường / dịch vụ,<br/>chọn Listener"]
        S4["4. Ghép địa chỉ thật & tạo Route<br/>⭐ chỉ cho phép đúng kiểu Listener khai báo"]
    end

    subgraph K8S["Kubernetes"]
        S5["5. Người dùng truy cập URL<br/>⚠ DNS phải trỏ đúng<br/>⚠ Cert phải phủ đúng địa chỉ"]
    end

    S0 --> S1 --> S2 --> V
    V -- "hợp lệ" --> DB[("Ghi sổ:<br/>Listener + kiểu hỗ trợ")]
    V -- "vi phạm" --> ERR["Từ chối ngay (400 / 409)<br/>kèm hướng dẫn"]
    DB --> S3 --> S4 --> S5
    DB -.-> S6

    style V fill:#ffe9a8,stroke:#c98a00,color:#000
    style ERR fill:#ffd6d6,stroke:#c00,color:#000
    style S5 fill:#e8f0ff,stroke:#4a6fd6,color:#000
```

**Đọc diagram:**
- **Trước R26035**: bước 2 chỉ "ghi sổ" không hỏi gì → sai sót lọt hết xuống bước 5 mới lộ (người dùng bị chặn vì thiếu cert), lúc đó rất khó truy ngược ai sai ở đâu.
- **Sau R26035**: bước 2 bắt khai báo kiểu hỗ trợ và kiểm tra ngay → khách biết cần xin cert loại nào **trước khi** có dịch vụ nào chạy; Portal ở bước 4 cũng chỉ cho gắn đúng kiểu đã khai → không thể "vô tình" sinh ra địa chỉ không có cert.
- Admin Portal **không kiểm tra cert có tồn tại hay không** (việc đó của DevOps) — nó chỉ đảm bảo *ý định* được khai báo rõ ràng và nhất quán, để lỗi được phát hiện sớm nhất có thể.

## Giải pháp

**1. Khi tạo Listener, bắt buộc khai báo nó phục vụ cách nào** — chọn 1 trong 3:
- **Chỉ Host** — chỉ tạo được đường vào theo tên miền con
- **Chỉ Path** — chỉ tạo được đường vào theo đường dẫn
- **Cả Host & Path** — dùng được cả 2

Lựa chọn này hiển thị ở màn danh sách và màn chi tiết. Toàn bộ Listener cũ được tự động gán "Cả Host & Path" để không ảnh hưởng vận hành hiện tại.

**2. Chỉ được "mở rộng", không được "thu hẹp".** Listener "Chỉ Host" hoặc "Chỉ Path" có thể đổi thành "Cả Host & Path". Chiều ngược lại (thu hẹp) hoặc đổi ngang (Host ↔ Path) đều bị từ chối, vì có thể làm hỏng dịch vụ đang chạy.

**3. Địa chỉ mới phải đúng chuẩn.** Chỉ chấp nhận tên miền cố định — không dấu `*`, không `http://`, không số cổng, không đường dẫn. Quy tắc này **không áp ngược** lên dữ liệu cũ: Listener cũ vẫn xem và sửa bình thường.

**4. Không cho trùng địa chỉ trên toàn hệ thống.** `AWX.lgcns.com` và `awx.lgcns.com` được coi là một. Nếu trùng, hệ thống từ chối và **gợi ý mở rộng Listener cũ** sang "Cả Host & Path" thay vì tạo cái mới.

**5. Không cho xóa khi đang có người dùng.** Nếu Listener (hoặc Gateway chứa nó) đang được bất kỳ dịch vụ, môi trường phát triển hay môi trường suy luận nào sử dụng → từ chối xóa và yêu cầu gỡ liên kết trước.

## Kết quả mang lại

- Khách hàng biết trước mỗi cổng phục vụ dạng địa chỉ nào → chuẩn bị đúng certificate, không bị bất ngờ.
- Không còn địa chỉ sai định dạng hoặc trùng lặp lọt vào hệ thống.
- Không còn rủi ro xóa nhầm cổng đang phục vụ dịch vụ thật.

## Việc còn tồn đọng cần lưu ý

| Nội dung | Mức |
|---|---|
| Trên môi trường dev, bước migration cuối chưa chạy → còn có thể lọt bản ghi thiếu thông tin "cách phục vụ" | Cao |
| Thông báo lỗi "trùng địa chỉ" chưa kèm câu hướng dẫn mở rộng Listener cũ (cần cập nhật 5 ngôn ngữ) | Trung bình |
| Thông báo "Listener không tồn tại" còn viết cứng tiếng Anh, chưa đa ngôn ngữ | Trung bình |
