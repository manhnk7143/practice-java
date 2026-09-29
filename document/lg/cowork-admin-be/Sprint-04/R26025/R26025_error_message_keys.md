# R26025 — Error Message Keys

Danh sách toàn bộ error message key được throw qua `ApiException` hoặc dùng trong Bean Validation `message = "..."` trong scope R26025 (GPU Virtualization Setting).

Message được load từ DB table `tbl_dctnr_mgmt` (theo `admin.message.*` trong `application.yml`), KHÔNG phải từ file `.properties`. Cần INSERT vào bảng này cho 3 locale: `ko`, `en`, `vi`.

Schema `tbl_dctnr_mgmt`:
- `dctnr_code` — message key
- `lang` — locale (`ko` / `en` / `vi`)
- `lable_nm` — nội dung message (support `{0}`, `{1}`, ... placeholder cho args)

---

## 1. Key đã tồn tại (convention chung admin-be, dùng khắp codebase)

Chỉ cần verify tồn tại trong DB, không cần thêm mới nếu đã có.

| Key | Placeholder | Sử dụng ở R26025 | 
|---|---|---|
| `err.7.isRequired` | `{0}` = tên field | `@NotBlank` / `@NotNull` trên toàn bộ request DTO; service throw manual cho `paramValueList` |
| `err.13.isInvalid` | không có | `@Pattern(regexp=...)` fixed-value violation: profileTypeCd, migEnabledYn, builtinProfileYn, configmapApplyYn, migDevicesTypeCd, envTypeCode, viewType |

---

## 2. Key MỚI cần INSERT (R26025-specific)

### 2.1. Group `err.32.*` — CM API failure (Cluster-Manager)

| Key | Ngữ cảnh | Placeholder |
|---|---|---|
| `err.32.failUpdateGpuConfigmap` | CM API `updateGpuVirtualConfigmap` trả non-SUCCESS khi update MIG/TS ConfigMap | không |
| `err.32.failApplyNodeGpuLabel` | `KubernetesClient.updateNodeLabel` trả non-SUCCESS khi apply MIG/TS profile / reset | không |

### 2.2. Group `gpuvirtual.err.*` — Business domain error

| Key | Ngữ cảnh | Placeholder |
|---|---|---|
| `gpuvirtual.err.profileNotFound` | `retrieveGpuProfileById` không tìm thấy profile; `validateProfile` trước delete/update; `createGpuProfile` lookup after-insert fail | không |
| `gpuvirtual.err.nodeNotFound` | `readNodeLabelsByNodeName` trả empty; node không tồn tại trong cluster | không |
| `gpuvirtual.err.invalidViewType` | `retrieveGpuConfigmapYaml` với `viewType` khác `current`/`expected` | không |
| `gpuvirtual.err.invalidProfileType` | `buildConfigmapRenderResult` với `profileTypeCd` khác `MIG`/`TS` | không |

### 2.3. Group `gpu.profile.message.*` — Copy nguyên văn từ MLDL

| Key | Ngữ cảnh | Placeholder |
|---|---|---|
| `gpu.profile.message.cannotDeleteBuiltInProfile` | Xoá/update profile có `builtinProfileYn = 'Y'` | không |
| `gpu.profile.message.cannotDeleteInUseProfile` | Xoá/update profile đang được áp dụng lên ít nhất 1 node trong cluster | không |

---

## 3. SQL init data (gợi ý)

```sql
INSERT INTO tbl_dctnr_mgmt (dctnr_code, lang, lable_nm) VALUES
  -- err.32.* (CM API failure)
  ('err.32.failUpdateGpuConfigmap', 'ko', 'GPU ConfigMap 업데이트에 실패했습니다.'),
  ('err.32.failUpdateGpuConfigmap', 'en', 'Failed to update GPU ConfigMap.'),
  ('err.32.failUpdateGpuConfigmap', 'vi', 'Cập nhật GPU ConfigMap thất bại.'),

  ('err.32.failApplyNodeGpuLabel', 'ko', '노드 GPU 라벨 적용에 실패했습니다.'),
  ('err.32.failApplyNodeGpuLabel', 'en', 'Failed to apply GPU label to node.'),
  ('err.32.failApplyNodeGpuLabel', 'vi', 'Áp dụng GPU label lên node thất bại.'),

  -- gpuvirtual.err.* (business domain)
  ('gpuvirtual.err.profileNotFound', 'ko', 'GPU 프로파일을 찾을 수 없습니다.'),
  ('gpuvirtual.err.profileNotFound', 'en', 'GPU profile not found.'),
  ('gpuvirtual.err.profileNotFound', 'vi', 'Không tìm thấy GPU profile.'),

  ('gpuvirtual.err.nodeNotFound', 'ko', '노드를 찾을 수 없습니다.'),
  ('gpuvirtual.err.nodeNotFound', 'en', 'Node not found.'),
  ('gpuvirtual.err.nodeNotFound', 'vi', 'Không tìm thấy node.'),

  ('gpuvirtual.err.invalidViewType', 'ko', '잘못된 조회 타입입니다.'),
  ('gpuvirtual.err.invalidViewType', 'en', 'Invalid view type.'),
  ('gpuvirtual.err.invalidViewType', 'vi', 'View type không hợp lệ.'),

  ('gpuvirtual.err.invalidProfileType', 'ko', '잘못된 프로파일 유형입니다.'),
  ('gpuvirtual.err.invalidProfileType', 'en', 'Invalid profile type.'),
  ('gpuvirtual.err.invalidProfileType', 'vi', 'Profile type không hợp lệ.'),

  -- gpu.profile.message.* (copy MLDL)
  ('gpu.profile.message.cannotDeleteBuiltInProfile', 'ko', '기본 제공 프로파일은 삭제할 수 없습니다.'),
  ('gpu.profile.message.cannotDeleteBuiltInProfile', 'en', 'Built-in profile cannot be deleted.'),
  ('gpu.profile.message.cannotDeleteBuiltInProfile', 'vi', 'Không thể xoá profile built-in.'),

  ('gpu.profile.message.cannotDeleteInUseProfile', 'ko', '사용 중인 프로파일은 삭제할 수 없습니다.'),
  ('gpu.profile.message.cannotDeleteInUseProfile', 'en', 'Profile in use cannot be deleted.'),
  ('gpu.profile.message.cannotDeleteInUseProfile', 'vi', 'Không thể xoá profile đang được sử dụng.');
```

Tổng: **8 mã mới × 3 locale = 24 rows** cần INSERT.

---

## 4. Verify script

Chạy để check các mã đã tồn tại hay chưa:

```sql
SELECT dctnr_code, lang, lable_nm
FROM tbl_dctnr_mgmt
WHERE dctnr_code IN (
  'err.7.isRequired',
  'err.13.isInvalid',
  'err.32.failUpdateGpuConfigmap',
  'err.32.failApplyNodeGpuLabel',
  'gpuvirtual.err.profileNotFound',
  'gpuvirtual.err.nodeNotFound',
  'gpuvirtual.err.invalidViewType',
  'gpuvirtual.err.invalidProfileType',
  'gpu.profile.message.cannotDeleteBuiltInProfile',
  'gpu.profile.message.cannotDeleteInUseProfile'
)
ORDER BY dctnr_code, lang;
```
