## Title jira
[R26032] Framework Image: validate Custom Key & add hermes to Init Data Load

---

## VI

**Story Description**
As a System Administrator
I want to Custom Key được kiểm tra định dạng khi lưu Framework Image
So that không còn lỗi khi chạy môi trường do Custom Key sai

**Acceptance Criteria**
- [ ] Custom Key chỉ gồm `a-z`, `0-9`, `-`; tối đa 15 ký tự; đầu là chữ, cuối là chữ/số; không có `--`.
- [ ] Sai định dạng → không lưu được, hiện message lỗi.
- [ ] `Init Data Load` tạo được image hermes.

**Specification**
- BE: check trong `AnalysisImageServiceImpl.validateCustomConnectSolution`, sai → `err.13.isInvalid`.
- Script hermes do team AI Platform Core cung cấp.

---

## EN

**Story Description**
As a System Administrator
I want the Custom Key format to be validated when saving a Framework Image
So that environments no longer fail because of an invalid Custom Key

**Acceptance Criteria**
- [ ] Custom Key only contains `a-z`, `0-9`, `-`; max 15 characters; starts with a letter, ends with a letter/digit; no `--`.
- [ ] Invalid format → cannot save, an error message is shown.
- [ ] `Init Data Load` creates the hermes image.

**Specification**
- BE: check in `AnalysisImageServiceImpl.validateCustomConnectSolution`, invalid → `err.13.isInvalid`.
- Hermes script is provided by the AI Platform Core team.
