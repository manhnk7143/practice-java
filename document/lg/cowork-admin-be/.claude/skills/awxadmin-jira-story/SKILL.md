---
name: awxadmin-jira-story
description: Sinh nội dung Jira story (title, story description, acceptance criteria, specification) bằng cả VI và EN từ 1 file requirement .html do user gửi. Dùng khi user gửi/đính kèm file requirement .html mới và cần tạo hoặc update ticket Jira.
---

# Jira Story Generator

## Input
- User gửi 1 file requirement dạng `.html`.
- `ticket_id` = phần prefix của tên file, lấy trước dấu `_` đầu tiên.
  Ví dụ: `R26042_권한관리 개선(9월) - Permission Management Improvement (September).html` → `ticket_id = R26042`.

## Xác định sprint
Hỏi lại user requirement này thuộc sprint nào. Gợi ý mặc định = số lớn nhất trong các folder `sprint-[No]` hiện có tại `C:\Users\R40369\Desktop\work\cowork-admin-be\`.

## Output
File duy nhất:
`C:\Users\R40369\Desktop\work\cowork-admin-be\sprint-[No]\[ticket_id]\[ticket_id]_jira_story.md`

**Nếu file đã tồn tại:** hỏi user muốn update vào file cũ hay tạo file mới, không tự ý ghi đè.

## Cấu trúc file (gộp cả VI và EN trong cùng 1 file)

```markdown
## Title jira
[ticket_id] <tiêu đề ngắn gọn>

---

## VI

**Story Description**
As a [role]
I want to [action/feature]
So that I can [benefit/goal]

**Acceptance Criteria**
- [ ] [điều kiện 1 — mô tả hành vi cụ thể, có thể verify được]
- [ ] [điều kiện 2]

**Specification**
- [điểm kỹ thuật/nghiệp vụ quan trọng cần dev biết — 1 dòng mỗi điểm]

---

## EN

**Story Description**
As a [role]
I want to [action/feature]
So that I can [benefit/goal]

**Acceptance Criteria**
- [ ] [same content, translated]

**Specification**
- [same content, translated]
```

## Hướng dẫn viết
- Title: ngắn gọn, có prefix `[ticket_id]`.
- Story Description: role = đối tượng dùng chức năng (vd: System Administrator), action = chức năng cụ thể, benefit = lợi ích nghiệp vụ.
- Acceptance Criteria: mỗi dòng là 1 điều kiện verify được. Không viết quá 6 dòng.
- Specification: chỉ viết khi có điểm kỹ thuật/business rule quan trọng dev cần biết mà không nằm trong AC (vd: file/class/method liên quan, API liên quan). Không viết quá 5 dòng. Có thể bỏ qua nếu không cần thiết.
- **Ngắn gọn, xúc tích, không dài dòng, không quá nhiều thuật ngữ kỹ thuật** — viết theo kiểu cho người không rành kỹ thuật cũng đọc hiểu được (trừ phần Specification).
