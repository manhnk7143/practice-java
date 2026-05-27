# Git Flow — Hướng Dẫn Thực Chiến Trên Production

> **Mục tiêu:** Không chỉ học lý thuyết git flow, mà biết xử lý đúng từng tình huống thực tế: hotfix khẩn, revert sai lầm, merge conflict khó, release bị delay...

---

## Mục lục

1. [Ba mô hình Git Workflow phổ biến](#1-ba-mô-hình-git-workflow-phổ-biến)
2. [Git Flow Chuẩn — Kiến trúc nhánh](#2-git-flow-chuẩn--kiến-trúc-nhánh)
3. [Quy ước đặt tên nhánh & commit](#3-quy-ước-đặt-tên-nhánh--commit)
4. [Vòng đời một Feature](#4-vòng-đời-một-feature)
5. [Vòng đời một Release](#5-vòng-đời-một-release)
6. [PRODUCTION SCENARIOS — Tình huống thực tế](#6-production-scenarios--tình-huống-thực-tế)
   - [S1: Hotfix khẩn cấp lúc 2 giờ sáng](#s1-hotfix-khẩn-cấp-lúc-2-giờ-sáng)
   - [S2: Revert một commit đã push lên main](#s2-revert-một-commit-đã-push-lên-main)
   - [S3: Merge conflict "không thể giải quyết"](#s3-merge-conflict-không-thể-giải-quyết)
   - [S4: Đồng nghiệp force push đè mất code của bạn](#s4-đồng-nghiệp-force-push-đè-mất-code-của-bạn)
   - [S5: Lỡ commit secret key / password lên GitHub](#s5-lỡ-commit-secret-key--password-lên-github)
   - [S6: Feature branch bị outdated quá lâu](#s6-feature-branch-bị-outdated-quá-lâu)
   - [S7: Cherry-pick một fix từ nhánh khác](#s7-cherry-pick-một-fix-từ-nhánh-khác)
   - [S8: Release bị delay, cần merge nhiều feature theo thứ tự](#s8-release-bị-delay-cần-merge-nhiều-feature-theo-thứ-tự)
   - [S9: Rollback toàn bộ release trên production](#s9-rollback-toàn-bộ-release-trên-production)
   - [S10: Chia nhỏ một commit quá lớn trước khi review](#s10-chia-nhỏ-một-commit-quá-lớn-trước-khi-review)
   - [S11: Xóa nhầm nhánh chưa merge](#s11-xóa-nhầm-nhánh-chưa-merge)
   - [S12: Stash đúng cách khi bị gọi fix bug giữa chừng](#s12-stash-đúng-cách-khi-bị-gọi-fix-bug-giữa-chừng)
7. [Rebase vs Merge — Khi nào dùng cái nào](#7-rebase-vs-merge--khi-nào-dùng-cái-nào)
8. [Git Tags & Versioning](#8-git-tags--versioning)
9. [Bảo vệ nhánh quan trọng](#9-bảo-vệ-nhánh-quan-trọng)
10. [Git Aliases — Phím tắt cho developer](#10-git-aliases--phím-tắt-cho-developer)

---

## 1. Ba mô hình Git Workflow phổ biến

### 1.1 Git Flow (Vincent Driessen)

```
main ─────────────────────────────────────────────────────────→
  └── develop ──────────────────────────────────────────────→
        ├── feature/xxx ──────────────┐
        │                merge back ──┘
        ├── feature/yyy ──────────────────────┐
        │                          merge back ┘
        └── release/1.0 ──────────────────────────────────┐
                                              hotfix/xxx ──┘
```

**Phù hợp:** Team lớn, có release cycle rõ ràng (2 tuần sprint), nhiều môi trường.  
**Nhược điểm:** Phức tạp, overhead cao.

---

### 1.2 GitHub Flow (đơn giản hơn)

```
main ──────────────────────────────────────────────────────→
  ├── feature/xxx ──────── PR ──→ merge to main → deploy
  ├── fix/yyy ─────────── PR ──→ merge to main → deploy
  └── chore/zzz ─────────PR ──→ merge to main → deploy
```

**Phù hợp:** Startup, team nhỏ, CI/CD mạnh, deploy liên tục.  
**Nguyên tắc:** `main` luôn deployable, feature branch ngắn (< 1 tuần).

---

### 1.3 Trunk Based Development

```
main (trunk) ──────────────────────────────────────────────→
  ├── short-lived/feat-a (1-2 ngày) ──→ merge
  └── short-lived/feat-b (1-2 ngày) ──→ merge
  
  [Feature lớn dùng Feature Flag để ẩn]
```

**Phù hợp:** Team senior, CI/CD rất mạnh, muốn tốc độ release cao.

---

### Chọn workflow nào?

| Tiêu chí | Git Flow | GitHub Flow | Trunk Based |
|----------|----------|-------------|-------------|
| Team size | Lớn (10+) | Nhỏ-vừa | Mọi quy mô |
| Release cycle | Theo sprint | Liên tục | Liên tục |
| Rollback dễ không | Khó | Vừa | Feature flag |
| Complexity | Cao | Thấp | Trung bình |

> **Khuyến nghị thực tế:** Hầu hết startup nên dùng **GitHub Flow**. Công ty có QA/release manager nên dùng **Git Flow**.

---

## 2. Git Flow Chuẩn — Kiến trúc nhánh

```
┌─────────────────────────────────────────────────────────────┐
│  NHÁNH VĨNH VIỄN (không bao giờ xóa)                       │
│                                                             │
│  main    → Code trên production, luôn stable               │
│  develop → Code đang phát triển, staging environment       │
└─────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────┐
│  NHÁNH TẠM THỜI (tạo rồi xóa sau khi merge)                │
│                                                             │
│  feature/*  → Tính năng mới       (tách từ develop)        │
│  release/*  → Chuẩn bị release    (tách từ develop)        │
│  hotfix/*   → Sửa lỗi production  (tách từ main)           │
└─────────────────────────────────────────────────────────────┘
```

### Quy tắc merge

```
feature/* ──────────────────────→ develop
release/* ──────────────────────→ main + develop
hotfix/*  ──────────────────────→ main + develop
```

**Quan trọng:** `feature` KHÔNG bao giờ merge thẳng vào `main`.

---

## 3. Quy ước đặt tên nhánh & commit

### Đặt tên nhánh

```bash
# Pattern: <type>/<ticket-id>-<mô-tả-ngắn>

feature/AUTH-123-google-login
feature/SHOP-456-add-to-cart
fix/BUG-789-null-pointer-checkout
hotfix/PROD-999-payment-crash
release/1.4.0
chore/upgrade-nodejs-20
refactor/user-service-clean-up
```

**Không đặt:**
```bash
fix-bug          # Quá chung chung
my-branch        # Không có ý nghĩa
feature_new      # Dùng / thay vì _
```

---

### Conventional Commits

Format: `<type>(<scope>): <subject>`

```bash
feat(auth): add Google OAuth login
fix(cart): correct quantity calculation on update
docs(api): update authentication endpoint docs
style(ui): format button component
refactor(user): extract validation to separate service
test(payment): add unit test for Stripe webhook
chore(deps): upgrade spring-boot to 3.2.0
perf(query): add index on orders.created_at
ci(pipeline): add k6 performance test stage
revert: revert "feat(auth): add Google OAuth login"
```

**Tại sao quan trọng?**
- `git log --oneline` dễ đọc
- Tự động generate CHANGELOG
- CI/CD có thể auto-bump version (patch/minor/major)
- Reviewer hiểu ngay mục đích commit

---

## 4. Vòng đời một Feature

```bash
# ── BƯỚC 1: Tạo feature branch từ develop ──
git checkout develop
git pull origin develop          # Luôn pull mới nhất trước
git checkout -b feature/AUTH-123-google-login

# ── BƯỚC 2: Làm việc, commit thường xuyên ──
git add src/auth/
git commit -m "feat(auth): add Google OAuth config"

git add src/auth/
git commit -m "feat(auth): implement callback handler"

git add tests/
git commit -m "test(auth): add OAuth integration tests"

# ── BƯỚC 3: Cập nhật với develop trước khi tạo PR ──
git fetch origin
git rebase origin/develop        # Rebase thay vì merge để lịch sử sạch

# Nếu có conflict:
# git rebase --continue (sau khi fix conflict)
# git rebase --abort    (nếu muốn hủy)

# ── BƯỚC 4: Push và tạo Pull Request ──
git push origin feature/AUTH-123-google-login

# ── BƯỚC 5: Sau khi PR được approve, merge vào develop ──
# Dùng "Squash and merge" trên GitHub để gom commit lại 1
# Hoặc "Rebase and merge" để giữ lịch sử linear

# ── BƯỚC 6: Xóa feature branch sau khi merge ──
git branch -d feature/AUTH-123-google-login
git push origin --delete feature/AUTH-123-google-login
```

---

## 5. Vòng đời một Release

```bash
# ── BƯỚC 1: Tạo release branch từ develop ──
git checkout develop
git pull origin develop
git checkout -b release/1.4.0

# ── BƯỚC 2: Chỉ fix bugs, KHÔNG thêm feature mới ──
git commit -m "fix(release): correct version number in package.json"
git commit -m "fix(payment): edge case on zero-amount order"
git commit -m "chore(release): update CHANGELOG for v1.4.0"

# ── BƯỚC 3: Merge vào main để deploy production ──
git checkout main
git pull origin main
git merge --no-ff release/1.4.0 -m "chore: merge release/1.4.0 into main"

# ── BƯỚC 4: Tag version ──
git tag -a v1.4.0 -m "Release version 1.4.0"
git push origin main --tags

# ── BƯỚC 5: Merge lại vào develop (quan trọng!) ──
git checkout develop
git merge --no-ff release/1.4.0 -m "chore: merge release/1.4.0 back to develop"
git push origin develop

# ── BƯỚC 6: Xóa release branch ──
git branch -d release/1.4.0
git push origin --delete release/1.4.0
```

---

## 6. PRODUCTION SCENARIOS — Tình huống thực tế

---

### S1: Hotfix khẩn cấp lúc 2 giờ sáng

**Tình huống:** Production đang bị lỗi thanh toán. Khách không checkout được. Mỗi phút mất tiền.

```
main (production) ──────── v1.3.0 ──── BUG! ──────────────────→
develop           ──────── (có 3 feature đang làm dở) ────────→
```

**Nguyên tắc:** Hotfix KHÔNG tách từ develop (vì develop có code chưa ổn định). Tách từ `main`.

```bash
# ── BƯỚC 1: Tách hotfix từ main (không phải develop!) ──
git checkout main
git pull origin main
git checkout -b hotfix/PROD-999-payment-crash

# ── BƯỚC 2: Sửa bug NHANH, commit ──
# ... sửa code ...
git add src/payment/checkout.js
git commit -m "fix(payment): handle null coupon code causing NPE"

# ── BƯỚC 3: Test nhanh ──
npm test -- --grep "payment"

# ── BƯỚC 4: Merge vào main → deploy production ──
git checkout main
git merge --no-ff hotfix/PROD-999-payment-crash
git tag -a v1.3.1 -m "Hotfix: fix payment crash on null coupon"
git push origin main --tags

# ── BƯỚC 5: QUAN TRỌNG — Merge hotfix vào develop luôn ──
# Nếu không làm bước này, lần sau develop lại có bug cũ!
git checkout develop
git merge --no-ff hotfix/PROD-999-payment-crash
git push origin develop

# ── BƯỚC 6: Dọn dẹp ──
git branch -d hotfix/PROD-999-payment-crash
git push origin --delete hotfix/PROD-999-payment-crash
```

**Sau khi xong:**

```
main    ──── v1.3.0 ──── v1.3.1 (fixed) ─────────────────────→
                  ↘ hotfix ↗ ↘
develop ──────────────────────── (đã có fix, tiếp tục làm) ──→
```

---

### S2: Revert một commit đã push lên main

**Tình huống:** Bạn vừa merge một PR vào main, CI/CD deploy lên production rồi mới phát hiện lỗi nghiêm trọng.

**Hai cách:**

#### Cách 1: `git revert` — An toàn, được khuyến nghị

```bash
# Xem log để tìm commit cần revert
git log --oneline -10
# a3f9c21 feat(auth): add Google OAuth login   ← cái này lỗi
# 8b2d4f1 fix(cart): correct quantity
# ...

# Tạo commit đảo ngược (KHÔNG xóa lịch sử)
git revert a3f9c21

# Nếu nhiều commit cần revert
git revert a3f9c21 b4e2d30 --no-commit  # gom lại thành 1 commit
git commit -m "revert: remove broken OAuth feature"

git push origin main
```

```
Lịch sử sau revert:
... → feat(auth): add OAuth → fix(cart) → Revert "feat(auth): add OAuth"
                                           ↑ commit mới, lịch sử còn nguyên
```

**Tại sao dùng revert thay vì reset?**  
Vì `main` là shared branch. `reset --hard` + force push sẽ phá lịch sử của mọi người.

#### Cách 2: `git reset` — CHỈ dùng khi bạn là người duy nhất trên nhánh đó

```bash
# NGUY HIỂM — chỉ dùng cho nhánh cá nhân chưa ai pull về
git reset --hard HEAD~1          # Xóa commit cuối khỏi lịch sử
git push --force-with-lease      # force push an toàn hơn --force
```

> ⚠️ **`--force-with-lease`** thay vì `--force`: sẽ thất bại nếu ai đó đã push lên sau bạn, tránh đè code người khác.

---

### S3: Merge conflict "không thể giải quyết"

**Tình huống:** Bạn rebase feature branch vào develop và bị conflict ở 15 file, không biết giữ code ai.

#### Chiến lược giải quyết conflict

```bash
git rebase origin/develop

# Git dừng lại, báo conflict:
# CONFLICT (content): Merge conflict in src/services/UserService.java

# Xem tất cả file đang conflict
git status
# both modified: src/services/UserService.java

# Mở file, bạn thấy:
# <<<<<<< HEAD (code của develop)
# public User findByEmail(String email) {
#     return userRepo.findByEmailIgnoreCase(email);
# }
# =======
# public Optional<User> findByEmail(String email) {
#     return userRepo.findByEmail(email);
# }
# >>>>>>> feat: change return type to Optional

# Sau khi quyết định giữ code nào:
git add src/services/UserService.java
git rebase --continue
```

#### Công cụ visual merge

```bash
# Dùng VS Code làm merge tool
git config --global merge.tool vscode
git config --global mergetool.vscode.cmd 'code --wait $MERGED'
git mergetool  # Mở VS Code với conflict view

# Hoặc dùng IntelliJ
git config --global merge.tool intellij
```

#### Khi không biết nên giữ code nào

```bash
# Xem ai viết dòng đó và khi nào
git log -p --follow src/services/UserService.java

# Blame — dòng nào ai viết
git blame src/services/UserService.java

# So sánh hai phiên bản
git diff HEAD...origin/develop -- src/services/UserService.java
```

#### "Tôi muốn bỏ hết, lấy hoàn toàn từ develop"

```bash
# Lấy toàn bộ file từ develop (bỏ code của mình)
git checkout --theirs src/services/UserService.java
git add src/services/UserService.java

# Ngược lại: giữ toàn bộ code của mình
git checkout --ours src/services/UserService.java
git add src/services/UserService.java
```

#### Hủy rebase nếu quá phức tạp

```bash
git rebase --abort  # Trở về trạng thái trước khi rebase
```

---

### S4: Đồng nghiệp force push đè mất code của bạn

**Tình huống:** Bạn và đồng nghiệp cùng làm trên `develop`. Họ force push và mất 2 commit của bạn.

```bash
# Tìm lại commit bị mất qua reflog
git reflog
# a3f9c21 HEAD@{0}: reset: moving to origin/develop  ← đây là lúc bị đè
# 8b2d4f1 HEAD@{1}: commit: feat(cart): add quantity  ← commit bị mất
# c1d2e3f HEAD@{2}: commit: feat(cart): cart UI       ← commit bị mất

# Tạo nhánh mới từ commit bị mất
git checkout -b recovery/lost-cart-feature 8b2d4f1

# Cherry-pick từng commit vào develop
git checkout develop
git cherry-pick c1d2e3f  # commit cũ hơn trước
git cherry-pick 8b2d4f1  # commit mới hơn sau

git push origin develop
```

> **Bài học:** `git reflog` lưu MỌI thao tác HEAD trong 90 ngày. Không có gì thực sự mất trong local repo.

---

### S5: Lỡ commit secret key / password lên GitHub

**Tình huống:** Bạn vừa push `API_KEY=sk-abc123` lên GitHub public repo. Phải xử lý ngay.

#### Bước 0: Thu hồi key NGAY LẬP TỨC

Trước khi làm bất cứ điều gì với git, vào ngay console của provider (AWS, Stripe, Google...) và **revoke/rotate key**. Dù có xóa khỏi git, bots đã crawl GitHub có thể đã lấy rồi.

#### Bước 1: Xóa khỏi git history với `git filter-repo`

```bash
# Cài git-filter-repo (thay thế BFG Repo Cleaner)
pip install git-filter-repo

# Xóa file chứa secret khỏi TOÀN BỘ lịch sử
git filter-repo --path config/secrets.env --invert-paths

# Hoặc thay thế string cụ thể trong toàn bộ lịch sử
git filter-repo --replace-text <(echo "sk-abc123==>***REMOVED***")

# Force push lên tất cả remote
git push origin --force --all
git push origin --force --tags
```

#### Bước 2: Yêu cầu mọi người re-clone

Sau khi force push rewrite history, mọi người cần:
```bash
# Xóa repo cũ và clone lại
# (KHÔNG dùng git pull vì sẽ conflict với rewritten history)
git clone <repo-url>
```

#### Bước 3: Phòng ngừa tương lai

```bash
# Dùng .gitignore
echo ".env" >> .gitignore
echo "*.env" >> .gitignore
echo "config/secrets*" >> .gitignore

# Cài pre-commit hook quét secret
# https://github.com/zricethezav/gitleaks
brew install gitleaks
gitleaks protect --staged  # quét trước khi commit
```

---

### S6: Feature branch bị outdated quá lâu

**Tình huống:** Branch `feature/big-refactor` đã 3 tuần không rebase, develop đã chạy xa 50 commits. Giờ rebase thì conflict khủng khiếp.

#### Chiến lược "Interactive Rebase trước, rebase lên develop sau"

```bash
# Bước 1: Xem feature branch có bao nhiêu commit
git log --oneline develop..feature/big-refactor
# có 20 commit lộn xộn: wip, fix, fix typo, actually fix...

# Bước 2: Squash + gọn gàng trước (interactive rebase)
git rebase -i develop
# Editor mở ra với danh sách commit:
# pick a1b2c3 wip: half done auth
# pick d4e5f6 fix: oops wrong file
# pick g7h8i9 fix typo
# pick j0k1l2 feat(auth): complete Google login
# pick m3n4o5 test(auth): add tests
# pick p6q7r8 docs(auth): update README

# Đổi thành:
# pick a1b2c3 wip: half done auth   ← giữ làm base
# squash d4e5f6 fix: oops            ← gộp vào trên
# squash g7h8i9 fix typo             ← gộp vào trên
# pick j0k1l2 feat(auth): Google login ← commit sạch
# pick m3n4o5 test(auth): add tests
# pick p6q7r8 docs(auth): update README

# Sau squash: chỉ còn 3 commit gọn gàng

# Bước 3: Giờ mới rebase lên develop (ít conflict hơn nhiều)
git fetch origin
git rebase origin/develop

# Bước 4: Giải quyết conflict từng commit một (chỉ còn 3 commit)
```

#### Nếu conflict quá nhiều: "Rebase từng bước nhỏ"

```bash
# Thay vì rebase thẳng 50 commits, rebase từng 10 commit một
git log --oneline develop..feature/big-refactor | tail -10
# Tìm commit thứ 10 từ dưới lên: abc1234

# Tạo checkpoint
git checkout -b checkpoint/refactor-step1 abc1234
git rebase origin/develop  # ít conflict hơn
git checkout feature/big-refactor
git rebase checkpoint/refactor-step1
```

---

### S7: Cherry-pick một fix từ nhánh khác

**Tình huống:** Bug được fix trên `develop` nhưng `release/1.3` đang cần fix đó ngay để deploy.

```bash
# Tìm commit cần cherry-pick
git log --oneline develop
# bf3a291 fix(payment): handle timeout on slow network
# a2c4d1e feat(user): new profile page  ← không cần cái này
# ...

# Cherry-pick CHỈ commit fix đó vào release branch
git checkout release/1.3
git cherry-pick bf3a291

# Nếu commit đó phụ thuộc vào commit khác
git cherry-pick bf3a291 a2c4d1e  # theo thứ tự

# Cherry-pick range (từ commit A đến commit B)
git cherry-pick abc123^..def456  # dấu ^ để include abc123
```

**Khi cherry-pick bị conflict:**

```bash
git cherry-pick bf3a291
# CONFLICT: ...
# Sửa conflict
git add .
git cherry-pick --continue
# Hoặc hủy:
git cherry-pick --abort
```

> **Lưu ý:** Cherry-pick tạo commit MỚI (hash khác). Nếu sau này merge develop vào, sẽ có "duplicate" commit về nội dung nhưng hash khác — git thường xử lý được, nhưng đôi khi cần squash.

---

### S8: Release bị delay, cần merge nhiều feature theo thứ tự

**Tình huống:** Release 2.0 cần 5 features. Feature A, B đã xong. Feature C đang review. D, E chưa done. Nhưng bây giờ chỉ muốn release A + B.

#### Dùng Release Branch như "staging area"

```bash
# Tạo release branch trống từ main (không phải develop!)
git checkout main
git checkout -b release/2.0

# Merge CHỈ những feature đã ready
git merge --no-ff feature/A
git merge --no-ff feature/B

# Test trên release/2.0
# CI/CD deploy release/2.0 lên staging

# Khi C xong review:
git merge --no-ff feature/C

# Khi đã sẵn sàng deploy production:
git checkout main
git merge --no-ff release/2.0
git tag -a v2.0.0 -m "Release 2.0.0"
git push origin main --tags
```

#### Dùng Feature Flag để kiểm soát tinh tế hơn

```java
// Code feature mới nhưng ẩn sau flag
if (featureFlag.isEnabled("new-checkout-flow", user)) {
    return newCheckoutService.process(order);
} else {
    return legacyCheckoutService.process(order);
}
```

Với flag, tất cả code lên production nhưng chỉ bật cho % user nhất định.

---

### S9: Rollback toàn bộ release trên production

**Tình huống:** Deploy v2.0 lên production, error rate từ 0.1% tăng lên 15%. Phải rollback ngay.

#### Cách 1: Revert merge commit (nhanh nhất)

```bash
# Tìm merge commit của release
git log --oneline main
# f3a9b21 Merge branch 'release/2.0' into main  ← đây
# a1b2c3d v1.9.0 last stable

# Revert merge commit (-m 1: giữ theo parent thứ 1 = main)
git revert -m 1 f3a9b21
git push origin main

# CI/CD tự động deploy lại (bây giờ giống v1.9)
```

#### Cách 2: Reset về tag version cũ (chỉ dùng nếu main chưa ai pull)

```bash
git checkout main
git reset --hard v1.9.0
git push --force-with-lease origin main
```

#### Cách 3: Deploy lại từ tag cũ (không đụng git)

```bash
# Nếu dùng Docker:
docker pull myapp:v1.9.0
docker run myapp:v1.9.0

# Nếu dùng Kubernetes:
kubectl set image deployment/myapp myapp=myapp:v1.9.0

# Nếu dùng Helm:
helm rollback myapp 1  # rollback về revision 1
```

> **Best practice:** Dùng **immutable tags** (`v1.9.0` không bao giờ bị overwrite). CI/CD deploy theo tag, rollback = deploy lại tag cũ.

---

### S10: Chia nhỏ một commit quá lớn trước khi review

**Tình huống:** Bạn làm một feature lớn và commit tất cả vào 1 commit khổng lồ. Reviewer yêu cầu chia nhỏ để dễ review.

```bash
# Xem commit cuối có những gì
git show --stat HEAD
# 47 files changed, 1203 insertions(+), 89 deletions(-)
# Quá to!

# Soft reset: bỏ commit nhưng giữ thay đổi trong staging
git reset HEAD~1

# Giờ tất cả file đang ở trạng thái "modified"
# Chia thành nhiều commit nhỏ:

# Commit 1: Database changes
git add src/migrations/ src/models/
git commit -m "feat(db): add user_sessions table and model"

# Commit 2: Service layer
git add src/services/SessionService.java
git commit -m "feat(auth): implement session management service"

# Commit 3: API endpoints
git add src/controllers/SessionController.java
git commit -m "feat(api): add session CRUD endpoints"

# Commit 4: Tests
git add tests/
git commit -m "test(auth): add session service and controller tests"

# Commit 5: Docs
git add docs/ README.md
git commit -m "docs: document session management API"
```

**Chia nhỏ commit cũ bằng interactive rebase:**

```bash
# Muốn chia commit ở giữa lịch sử
git rebase -i HEAD~5

# Đổi "pick" thành "edit" cho commit muốn chia:
# edit a1b2c3 feat: big commit

# Git dừng lại ở commit đó
git reset HEAD~1      # Unstage toàn bộ
git add file1 file2
git commit -m "feat: part 1"
git add file3 file4
git commit -m "feat: part 2"
git rebase --continue
```

---

### S11: Xóa nhầm nhánh chưa merge

**Tình huống:** Bạn vừa chạy `git branch -D feature/important` và nhận ra nhánh đó chưa merge.

```bash
# Tìm lại hash của commit cuối trên nhánh đó
git reflog
# Tìm dòng: abc1234 HEAD@{5}: checkout: moving from feature/important to develop
# → abc1234 là commit cuối của nhánh bị xóa

# Khôi phục nhánh
git checkout -b feature/important abc1234

# Hoặc nếu reflog khó tìm:
git fsck --lost-found
# Xem trong .git/lost-found/commit/
```

---

### S12: Stash đúng cách khi bị gọi fix bug giữa chừng

**Tình huống:** Đang làm feature dở dang, sếp gọi "fix gấp bug trên staging đi". Code đang sửa không thể commit vì chưa xong.

```bash
# ── Lưu công việc đang làm ──
git stash push -m "feat: half-done OAuth - Google callback pending"
# -m để đặt tên dễ nhớ, quan trọng!

# ── Chuyển sang fix bug ──
git checkout develop
git checkout -b fix/STAG-456-null-user

# ... fix bug ...
git commit -m "fix(user): handle null user in session middleware"
git push origin fix/STAG-456-null-user

# ── Quay lại feature đang làm ──
git checkout feature/AUTH-123-google-login

# Xem danh sách stash
git stash list
# stash@{0}: On feature/AUTH-123: feat: half-done OAuth - Google callback pending

# Lấy lại công việc
git stash pop         # lấy stash mới nhất và xóa
# hoặc:
git stash apply stash@{0}  # lấy nhưng không xóa (dùng khi cần apply cho nhiều branch)
```

**Stash nâng cao:**

```bash
# Stash cả untracked files (file mới tạo chưa git add)
git stash push -u -m "stash with new files"

# Stash chỉ một số file
git stash push src/auth/ -m "stash only auth files"

# Xem nội dung stash trước khi apply
git stash show -p stash@{0}

# Xóa stash không cần nữa
git stash drop stash@{0}
git stash clear  # xóa hết
```

---

## 7. Rebase vs Merge — Khi nào dùng cái nào

### Sự khác biệt

```
Lịch sử BAN ĐẦU:
main:    A → B → C
feature:         C → D → E

──────────────────────────────────────────────────────────

Sau MERGE (--no-ff):
main: A → B → C → D → E → M (merge commit)
                    ↑
              Giữ nguyên lịch sử, rõ ràng có merge

Sau REBASE:
main: A → B → C → D' → E' (commit D, E được "replay" lại)
                    ↑
              Lịch sử linear, sạch, nhưng hash thay đổi
```

### Quy tắc vàng

```
┌────────────────────────────────────────────────────────────┐
│                                                            │
│  REBASE: Dùng cho nhánh CÁ NHÂN chưa ai dùng              │
│  → feature branch của mình, trước khi tạo PR              │
│                                                            │
│  MERGE: Dùng cho nhánh SHARED đã được người khác dùng     │
│  → develop, main, release branches                         │
│                                                            │
│  KHÔNG BAO GIỜ rebase shared branch!                       │
│                                                            │
└────────────────────────────────────────────────────────────┘
```

### So sánh thực tế

| | Merge | Rebase |
|--|-------|--------|
| Lịch sử | Rõ có merge point | Linear, sạch |
| Hash commit | Giữ nguyên | Thay đổi |
| Conflict | Giải quyết 1 lần | Giải quyết từng commit |
| An toàn | Luôn an toàn | Nguy hiểm với shared branch |
| `git bisect` | Khó | Dễ hơn (linear) |
| Dùng khi | Merge feature vào develop | Update feature branch từ develop |

### Interactive Rebase — Dọn dẹp lịch sử

```bash
# Nhìn lại 5 commit gần nhất và chỉnh sửa
git rebase -i HEAD~5

# Editor mở:
# pick 1a2b3c feat: add login page
# pick 4d5e6f wip: half done
# pick 7g8h9i fix typo in login
# pick 0j1k2l feat: add OAuth button
# pick 3m4n5o test: login tests

# Các lệnh có thể dùng:
# pick   = giữ nguyên commit
# reword = giữ commit nhưng sửa message
# edit   = dừng lại ở commit này để sửa code
# squash = gộp vào commit trước (giữ message)
# fixup  = gộp vào commit trước (bỏ message)
# drop   = xóa commit này

# Kết quả tốt:
# pick 1a2b3c feat: add login page
# squash 4d5e6f wip: half done       ← gộp vào commit trên
# fixup  7g8h9i fix typo              ← gộp, bỏ message
# pick 0j1k2l feat: add OAuth button
# pick 3m4n5o test: login tests
```

---

## 8. Git Tags & Versioning

### Semantic Versioning

```
v MAJOR . MINOR . PATCH
v  2   .   4   .   1

MAJOR: Breaking change (API thay đổi không tương thích)
MINOR: Tính năng mới, backward compatible
PATCH: Bug fix, backward compatible
```

### Tạo và quản lý tags

```bash
# Annotated tag (khuyến nghị — có message, tác giả, ngày)
git tag -a v1.4.0 -m "Release 1.4.0: Add payment module"

# Tag một commit cũ
git tag -a v1.3.1 abc1234 -m "Hotfix: payment crash"

# Xem tags
git tag
git tag -l "v1.*"         # filter
git show v1.4.0           # xem chi tiết

# Push tags lên remote
git push origin v1.4.0    # push 1 tag
git push origin --tags    # push tất cả tags

# Xóa tag (cẩn thận!)
git tag -d v1.4.0                    # xóa local
git push origin --delete v1.4.0     # xóa remote

# Checkout code tại một version
git checkout v1.3.0                  # xem code tại v1.3.0 (detached HEAD)
git checkout -b hotfix/v1.3.1 v1.3.0  # tạo branch từ tag
```

---

## 9. Bảo vệ nhánh quan trọng

### Cấu hình trên GitHub (Branch Protection Rules)

Vào `Settings > Branches > Add rule` cho nhánh `main` và `develop`:

```
✅ Require pull request reviews before merging
   - Required approving reviews: 1 (hoặc 2)
   - Dismiss stale pull request approvals when new commits pushed

✅ Require status checks to pass before merging
   - Require branches to be up to date before merging
   - Chọn CI checks: build, test, lint

✅ Require conversation resolution before merging

✅ Restrict who can push to matching branches
   - Chỉ cho phép tech lead push thẳng (không qua PR)

✅ Do not allow bypassing the above settings
```

### Pre-commit hooks (local)

```bash
# Tạo file .git/hooks/pre-commit
cat > .git/hooks/pre-commit << 'EOF'
#!/bin/sh

# Không cho commit thẳng vào main/develop
branch=$(git symbolic-ref HEAD | sed -e 's,.*/\(.*\),\1,')
if [ "$branch" = "main" ] || [ "$branch" = "develop" ]; then
  echo "❌ Không được commit trực tiếp vào $branch!"
  echo "   Hãy tạo feature branch và tạo Pull Request."
  exit 1
fi

# Chạy tests trước khi commit
npm test
if [ $? -ne 0 ]; then
  echo "❌ Tests failed! Fix tests trước khi commit."
  exit 1
fi

echo "✅ Pre-commit checks passed!"
EOF

chmod +x .git/hooks/pre-commit
```

---

## 10. Git Aliases — Phím tắt cho developer

Thêm vào `~/.gitconfig`:

```ini
[alias]
  # Log đẹp hơn
  lg    = log --oneline --graph --decorate --all
  ll    = log --oneline -15
  last  = log -1 HEAD --stat

  # Status ngắn gọn
  st    = status -sb

  # Shortcuts thông dụng
  co    = checkout
  br    = branch
  ci    = commit
  ca    = commit --amend --no-edit     # sửa commit cuối, giữ message
  cam   = commit --amend               # sửa commit cuối, đổi message

  # Undo
  unstage = reset HEAD --             # bỏ staging
  undo    = reset HEAD~1 --soft       # undo commit cuối, giữ code

  # Branch management
  brd   = branch -d                   # xóa branch local
  brD   = branch -D                   # force xóa branch local
  branches = branch -a                # xem tất cả branch

  # Remote
  po    = push origin
  pof   = push origin --force-with-lease
  fp    = fetch --prune               # xóa remote tracking branch đã bị xóa

  # Stash shortcuts
  ss    = stash push
  sl    = stash list
  sp    = stash pop

  # Diff
  d     = diff
  ds    = diff --staged               # xem những gì đã staged

  # Tìm commit chứa text
  find  = log --all --grep

  # Xem ai đã thay đổi dòng này
  who   = blame -w

  # Reset về origin (cẩn thận!)
  sync  = !git fetch origin && git reset --hard origin/$(git symbolic-ref --short HEAD)
```

### Sử dụng:

```bash
git lg           # Log đẹp với graph
git st           # Status ngắn gọn
git undo         # Undo commit vừa làm
git ca           # Thêm staged changes vào commit cuối (không đổi message)
git pof          # Force push an toàn
git find "fix payment"  # Tìm commit nào có "fix payment" trong message
```

---

## Tổng kết — Checklist hàng ngày

### Bắt đầu ngày làm việc
```bash
git checkout develop
git pull origin develop   # Sync code mới nhất
```

### Khi tạo feature mới
```bash
git checkout -b feature/<ticket-id>-<mô-tả>
```

### Trước khi tạo Pull Request
```bash
git fetch origin
git rebase origin/develop    # Update với develop mới nhất
git log --oneline develop..HEAD  # Review lại commits của mình
```

### Commit message checklist
- [ ] Bắt đầu bằng type: `feat`, `fix`, `docs`, `chore`...
- [ ] Có scope rõ ràng: `(auth)`, `(payment)`, `(api)`...
- [ ] Subject < 72 ký tự
- [ ] Dùng imperative mood: "add" không phải "added"

### Trước khi merge PR
- [ ] Đã có ít nhất 1 review approval
- [ ] CI/CD pass (build, test, lint)
- [ ] Không có conflict với base branch
- [ ] PR description mô tả rõ "what" và "why"

---

*Tài liệu này dành để tra cứu khi gặp tình huống thực tế. Bookmark lại và dùng khi cần.*
