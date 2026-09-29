# R26037 — Kịch bản chính

> Chi tiết đầy đủ xem `R26037_analysis_vi.md`. File này chỉ giữ 4 kịch bản quan trọng nhất.

---

## NGHIỆP VỤ: Framework và Framework Image

| | Là gì | Bảng |
|---|---|---|
| **Framework** | Cái tên user chọn khi tạo môi trường phân tích ("Refiner", "PyTorch"). Chỉ là khái niệm logic, **không chạy được** | `tae_anly_env_mgmt` |
| **Framework Image** | Container image thật, có URL registry. Gắn với 1 framework + **1 cluster** + 1 mục đích (`IMG_USAGE` = DEV/INF/ALL) | `tae_anly_env_img_mgmt` |
| **Catalog built-in** | Danh mục image platform phát hành sẵn. Là bản thiết kế, chưa chạy được | `tae_framework_img_init_mgmt` |

→ **1 Framework : N Image**. Framework = *"chọn Refiner"*; Image = *"Refiner bản nào, ở cluster nào, cho dev hay inference"*. Mỗi cluster có registry riêng nên **cùng 1 image phải đăng ký lại cho từng cluster**.

Nút **`Init Data Load`** (Basic Information > Framework) = nhân bản catalog ra thành Image thật cho từng cluster. Được thiết kế để **chạy lại nhiều lần** (cluster mới / image mới thì bấm lại là bù đủ), nguyên tắc: *chưa có thì thêm, có rồi thì bỏ qua*.

**Chỗ sinh ra bug:** site tắt 1 image (Use Y/N → Unused) khi không muốn user thấy nó. Nhưng **tắt ≠ xoá** — bản ghi vẫn nằm nguyên trong bảng. Initialize khi kiểm tra "cái nào chưa có" lại **chỉ nhìn image đang dùng** → tưởng nó biến mất → đòi tạo lại → đụng ràng buộc *tên image duy nhất trong 1 cluster* → nổ.

---

## LỖI LÀ LỖI GÌ

**Hiện tượng:** sAdmin bấm nút **`Init Data Load`** ở màn Basic Information > Framework → hiện popup cảnh báo rồi dừng, không tạo được gì.

**Message lỗi:**
```
The same name: AWX Refiner Common Inference already exists
```

**HTTP:** `400 Bad Request`, mã lỗi `err.17.alreadyExist`

**Bắn ra từ:** `AnalysisImageServiceImpl.insertAnalysisImage` — dòng 217
Chuỗi gọi: `FrameworkController.insertAnalysisFrameworkInitialize` → `FrameworkServiceImpl.initializeFramework` → `initializeFrameworkImage` (dòng 273) → `insertAnalysisImage` (dòng 217) 💥

**Khi nào bị:** chỉ khi site đã tự tay đổi 1 built-in image sang **Unused** ở màn Framework Image rồi bấm initialize lại. Site chưa động gì thì chạy bao nhiêu lần cũng bình thường.

**Tại sao lỗi — hai câu hỏi lệch nhau:**

| Bước | Câu hỏi | Điều kiện dùng |
|---|---|---|
| Đối chiếu `isExist` (quyết định có insert không) | "Có image nào **đang dùng** khớp không?" | **có** lọc `img.useYn = 'Y'` |
| Validate bên trong hàm insert | "Có image nào **trùng tên** không?" | **không** lọc `useYn` |

Image ở trạng thái Unused rơi đúng vào kẽ hở: đối chiếu bảo *"chưa có, insert đi"* → gọi insert → validate bảo *"có rồi, cấm"* → văng exception.

**Tác hại thật:** cả luồng nằm trong **1 transaction** nên không phải chỉ 1 image lỗi — **toàn bộ initialize bị rollback**. Platform vừa phát hành image mới thì image đó cũng không vào được. Site **mất luôn khả năng đồng bộ image mới**, chỉ vì 1 image chẳng liên quan đang bị tắt.

**Fix:** bỏ điều kiện `img.useYn = 'Y'` khỏi LEFT JOIN trong `BuiltinImageRepository.retrieveAnalysisImageListByCluster` → image Unused vẫn được nhận là "đã tồn tại" → bỏ qua, không insert lại.

---

## Dữ liệu nền dùng cho các kịch bản

**Catalog** `tae_framework_img_init_mgmt` (platform phát hành, site không sửa) — platform `REFINER`, 3 image: `AWX Refiner Common Inference` (DEV), `AWX Refiner GPU` (DEV), `AWX Refiner Infer` (INF).

**Cluster đang chạy:** `AWX004`, `AWX005`.

**Image đã đăng ký** `tae_anly_env_img_mgmt` (site sửa được qua màn Framework Image) — ban đầu rỗng.

---

## KB1 — Baseline ✅

Init lần đầu trên site sạch → insert đủ 6 bản ghi (2 cluster × 3 image), `USE_YN = 'Y'`.
Chạy lại ngay lần 2 → tất cả `isExist = true` → bỏ qua hết, không lỗi, không phát sinh dòng mới.

---

## KB2 — ★ BUG CHÍNH ❌ 400

**Thao tác:**
1. Vào Framework Image → đổi Use Y/N của `AWX Refiner Common Inference` (cluster `AWX004`) sang **Unused** → DB: `USE_YN` từ `Y` → `N`.
2. Bấm **`Init Data Load`** → tick Platform `Refiner` → **Create**.

| Cặp | Đối chiếu | isExist | Kết quả |
|---|---|---|---|
| `AWX004` × `AWX Refiner Common Inference` | **không thấy** (bị lọc `useYn='Y'` loại ra) | **false** | gọi insert → validate thấy trùng tên → **`err.17.alreadyExist`** 💥 |
| Các cặp còn lại | — | — | rollback theo |

---

## KB3 — Sau khi FIX ✅

Cùng thao tác KB2:

| Cặp | Đối chiếu | isExist | Kết quả |
|---|---|---|---|
| `AWX004` × `AWX Refiner Common Inference` | **thấy** (dòng `USE_YN='N'` vẫn join ra) | **true** | BỎ QUA |
| `AWX Refiner Vision` (image mới platform vừa ra) | không thấy | false | **INSERT** ✅ |

→ Initialize chạy xong bình thường, image mới vẫn vào được.

**Phải verify:** mở lại màn Framework Image, `AWX Refiner Common Inference` của `AWX004` — Use Y/N **vẫn phải là Unused**. Nếu bị bật lại thành Use là SAI (BA yêu cầu rõ: Unused là quyết định có chủ đích của site).

---

## KB4 — ⚠️ Khe hở còn lại (ngoài scope, cần chốt BA)

Nếu catalog có 2 dòng **trùng tên image nhưng khác `IMG_USAGE`** (vd `AWX Common`/`DEV` và `AWX Common`/`INF`):

| Cặp | Đối chiếu (4 tiêu chí) | Validate (2 tiêu chí) | Kết quả |
|---|---|---|---|
| `AWX Common` / `DEV` | không khớp → false | chưa có | ✅ insert OK |
| `AWX Common` / `INF` | không khớp (`imgUsage` khác) → false | **thấy dòng DEV vừa insert** | ❌ `err.17.alreadyExist` |

→ **Lỗi y hệt KB2 dù đã fix.** Nguyên nhân: đối chiếu khoá theo `clusterId + tên + imgUsage + frameworkType`, còn validate chỉ khoá `tên + clusterId`.

Cần hỏi BA: catalog có tồn tại trường hợp trùng tên khác `imgUsage` không? Nếu có → phải sửa cả tiêu chí đối chiếu (Open Question #2).

---

## Checklist verify

| # | Kiểm tra | Mong đợi |
|---|---|---|
| 1 | Init lần đầu / init lại ngay | Đủ image, lần 2 không đẻ dòng mới, không lỗi |
| 2 | Tắt 1 image → Unused → init lại | **Hết popup lỗi trùng tên** |
| 3 | Sau (2), mở màn Framework Image | Use Y/N **vẫn là Unused** |
| 4 | Thêm image mới vào catalog → init | Image mới vào được dù đang có image Unused |
| 5 | Thêm cluster mới → init | Cluster mới nhận đủ image |
| 6 | Login user thường (không phải sAdmin) | Vẫn bị chặn — không nới lỏng quyền |
