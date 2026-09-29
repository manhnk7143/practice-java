## Title jira

R26037 Init Data Load fails when a Framework Image is set to Unused

---

## VI

**Story Description**
As a System Administrator
I want to chạy Init Data Load thành công kể cả khi có Framework Image đang `Unused`
So that I can cập nhật được built-in image mới

**Acceptance Criteria**
- [ ] Đổi 1 Framework Image sang `Unused` → bấm `Init Data Load` vẫn chạy thành công, không báo trùng tên.
- [ ] Image `Unused` không bị tạo lại, `Use Y/N` giữ nguyên `Unused` sau khi chạy.
- [ ] Built-in image mới vẫn được thêm đủ dù cluster đang có image `Unused`.

**Specification**
- Bỏ điều kiện `USE_YN = 'Y'` ở LEFT JOIN trong `BuiltinImageRepository.retrieveAnalysisImageListByCluster`.
- Không sửa validation trùng tên trong `insertAnalysisImage` (dùng chung với luồng đăng ký image thủ công).
- Không đổi DB, API, UI.

---

## EN

**Story Description**
As a System Administrator
I want Init Data Load to succeed even when a Framework Image is `Unused`
So that I can pick up newly released built-in images

**Acceptance Criteria**
- [ ] Switch a Framework Image to `Unused` → `Init Data Load` still succeeds with no duplicate-name error.
- [ ] The `Unused` image is not recreated; its `Use Y/N` stays `Unused` after the run.
- [ ] New built-in images are still added in full while the cluster holds an `Unused` image.

**Specification**
- Drop the `USE_YN = 'Y'` condition from the LEFT JOIN in `BuiltinImageRepository.retrieveAnalysisImageListByCluster`.
- Do not relax the duplicate-name validation in `insertAnalysisImage` (shared with the manual image registration flow).
- No DB, API or UI change.
