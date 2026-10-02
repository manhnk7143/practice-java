# R26032 — Mô tả nhanh cho Dev

## BA muốn gì & tại sao
- `Init Data Load` cần tạo sẵn image **hermes** kèm service port mặc định để serving thử được ngay.
- `Custom Key` của Connection Solution đang nhận chuỗi bất kỳ → bị lỗi khi dùng làm tên port (Kubernetes giới hạn tên port: chữ thường/số/`-`, ≤15 ký tự, bắt đầu bằng chữ). Cần chặn từ lúc nhập.

## Cần làm gì (đều bên Admin)
- **Data** — màn **Basic Information > Framework**, nút `Init Data Load`: thêm dòng hermes vào `tae_framework_img_init_mgmt` — chờ script từ team AI Platform Core.
- **BE** — màn **Basic Information > Framework Image** (Register/Edit, bảng Connection Solution): trong `AnalysisImageServiceImpl.validateCustomConnectSolution`, key Custom sai format → `400 err.13.isInvalid` (`{0} is invalid.`). Áp dụng cho create/update và cả Init Data Load.
- **FE**: validate cùng rule ở cột `Custom Key`, tự hiển thị message mô tả rule.

## Context cần biết
- Key là Custom khi `connectSolutionCd` không nằm trong common code `CNTSLT` — BE đang tự set `customYn` tại hàm trên.
- Init Data Load gọi lại `insertAnalysisImage` → script hermes có key sai sẽ làm fail cả lần init.

Nguyên văn rule trong requirement (để đối chiếu với BA):

| 항목 | 내용 |
|---|---|
| 허용 문자 | 영문 소문자(a-z), 숫자(0-9), 하이픈(-) |
| 최대 길이 | 15자 |
| 첫 글자 | 영문 |
| 마지막 글자 | 영문 또는 숫자 |
| 글자 구성 | 숫자로만 구성할 수 없음 |
| 대문자 | 사용불가 |
| 특수문자 | 언더스코어(_) 등 다른 특수문자 사용 불가 |

> Chi tiết đầy đủ (API/DB impact, edge case, Open Questions) xem tại `R26032_analysis_vi.md`.
