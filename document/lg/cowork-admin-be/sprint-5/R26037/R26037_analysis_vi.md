# R26037 — Review validation of Framework Image initialization

**Bug fix** · `POST /v1/api/analysis/framework/initialize` · quyền `sAdmin`

## 1. Màn hình

- **Basic Information > Framework** → nút `Init Data Load` → popup tick Platform (`Refiner`/`Builder`/`Hub`/`Knowledge Lake`/`Router`) → `Create` → gọi API.
- **Basic Information > Framework Image** → cột `Use Y/N`, đổi `Use` ⇄ `Unused`.

## 2. Hiện trạng & vấn đề

**Hiện tại** — API init lấy image đang `Use` (`USE_YN='Y'`) của cluster, so image name với catalog built-in, cái nào chưa có thì insert.

**Vấn đề** — set 1 image sang `Unused` → image đó không lọt vào danh sách cluster đang có → tưởng chưa tồn tại → insert. Nhưng bước insert check trùng name **không quan tâm Use/Unused** → conflict → `err.17.alreadyExist` (400) → **rollback toàn bộ transaction**, ảnh hưởng cả cluster khác.

**Yêu cầu** — image `Unused` loại khỏi danh sách insert, không tự bật lại `Use Y/N`.

## 3. Nguyên nhân

| Bước | Query | Lọc `useYn` |
|---|---|---|
| Đối chiếu (`initializeFrameworkImage`) | `retrieveAnalysisImageListByCluster` | **có** `img.useYn='Y'` trong LEFT JOIN → dòng `Unused` không join ra, `clusterId = null` → `isExist = false` |
| Validate (`insertAnalysisImage`) | `existsByNameAndCluster` | **không** → thấy trùng → ném lỗi |

## 4. Cách sửa

Bỏ lọc `USE_YN = 'Y'` trong `BuiltinImageRepository.retrieveAnalysisImageListByCluster`:

```diff
  LEFT JOIN AnlyEnvImgMgmt img ON init.analysisEnvImgNm = img.analysisEnvImgNm
       AND init.imgUsage = img.imgUsage
-      AND img.useYn = 'Y'
```

Giữ `fw.useYn='Y'` / `init.useYn='Y'`. Không đổi DB, API, UI.

## 5. Verify

1. Đổi 1 image sang `Unused` → `Init Data Load` lại → không lỗi, `Use Y/N` vẫn là `Unused`.
2. Image mới trong catalog vẫn insert được dù đang có image `Unused`.
3. Chạy 2–3 lần liên tiếp → không đẻ dòng trùng.
4. Thêm cluster mới → insert đủ. User thường vẫn bị chặn.

## 6. Open Questions

| # | Question | Status |
|---|---|---|
| 1 | Đối chiếu khoá 4 field (`clusterId`+name+`imgUsage`+`frameworkType`), validate chỉ khoá 2 (name+`clusterId`) → catalog có 2 image trùng name khác `imgUsage` thì **vẫn lỗi dù đã fix**. Có case này không? | Open |
| 2 | Delete là hard delete (`deleteById`, không có `DEL_YN`) → image đã xoá sẽ được init tạo lại. Chấp nhận không? | Open |
| 3 | Cuối luồng set catalog `useYn='N'` cho platform `GENTEXT` → chỉ init được 1 lần; mà popup UI cũng không có `GENTEXT`. Code chết? | Open |
| 4 | Requirement ghi "Need to confirm with Manager Park" — còn gì chưa chốt? | Open |

## 7. References

Requirement **R26037** · DAP Platform / Sprint#5 Requirements (WIRE-Wiki), 2026-08-31.
Code: `FrameworkServiceImpl:261` → `AnalysisImageServiceImpl:215`. Sửa tại `BuiltinImageRepository:52-54`.
Kịch bản chi tiết: `R26037_scenario-vi.md`.
