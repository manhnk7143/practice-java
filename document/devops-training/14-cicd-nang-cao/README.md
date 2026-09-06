# Module 14 — CI/CD nâng cao

> **Module trước**: [13 — Deploy bằng Kubernetes](../13-deploy-bang-kubernetes/) · **Module tiếp**: [15 — Monitoring](../15-monitoring/) · [📚 Mục lục](../README.md)

---

## Mục tiêu

Pipeline hoàn chỉnh: commit → test → build image → push registry → deploy lên K8s. **Rollback được trong một lệnh.**

---

## Yêu cầu

- [ ] Pipeline chạy test trước, fail thì dừng
- [ ] Build image, **tag theo commit SHA** — không dùng `latest`
- [ ] Push lên registry (Docker Hub, GHCR, hoặc registry của cloud)
- [ ] Deploy tự động lên môi trường staging
- [ ] Deploy lên production cần **duyệt thủ công**
- [ ] **Rollback về phiên bản trước trong một lệnh**, đã test thật
- [ ] Quét lỗ hổng bảo mật của image trong pipeline
- [ ] **Bonus**: canary hoặc blue-green
- [ ] **Bonus**: GitOps với ArgoCD

---

## Gợi ý

**Vì sao tag theo commit SHA**: `latest` khiến bạn không biết đang chạy code nào, và **rollback thành bất khả thi** — không có gì để quay về. Tag theo SHA thì mỗi build là một artifact bất biến, truy được về đúng dòng code.

**Về rollback**: đây là yêu cầu quan trọng nhất module này. K8s có sẵn cơ chế lưu lịch sử rollout. Nhưng nó chỉ hoạt động nếu bạn **không dùng `latest`** — vì rollback về "revision trước" mà cả hai revision cùng trỏ vào `latest` thì chẳng đổi gì.

**Test rollback thật**: deploy một phiên bản **cố tình hỏng**, xác nhận nó hỏng, rồi rollback. Đừng chỉ đọc tài liệu rồi tin.

**Về ba chiến lược deploy**:

| | Cách làm | Chi phí | Rủi ro |
|---|---|---|---|
| **Rolling** | Thay từng phần | Rẻ | 2 version chạy song song → **API phải tương thích ngược** |
| **Blue-Green** | Dựng full môi trường mới, gạt traffic một lần | Gấp đôi tài nguyên | Thấp, rollback tức thì |
| **Canary** | 5% traffic sang bản mới, quan sát, tăng dần | Trung bình | An toàn nhất, **cần đo lường tốt** |

Canary chỉ có ý nghĩa nếu bạn **đo được** bản mới tốt hay xấu — nên nó phụ thuộc module 15. Làm module 15 trước rồi quay lại nếu muốn.

**Về GitOps**: ý tưởng là Git là **nguồn sự thật duy nhất** — bạn không `kubectl apply` nữa, mà commit YAML rồi để ArgoCD tự đồng bộ. Lợi ích: mọi thay đổi hạ tầng đều có lịch sử và review như code.

---

## Bẫy

- **Build image trong CI mà không cache Maven** → mỗi build tải lại toàn bộ dependency, pipeline 10 phút thành thường lệ.
- **Secret của registry** để lộ trong log CI.
- Rollback được image nhưng **quên schema database**. Migration là thứ khó rollback nhất — nghĩ về nó trước khi cần.
- Quét bảo mật báo hàng trăm CVE rồi bạn bỏ qua hết. Bắt đầu bằng cách chỉ fail pipeline ở mức HIGH/CRITICAL.

---

## Đọc trước nếu cần

- [Bài 12 — Load balancer](../../operation-system/phase-0/networking-tu-zero/12-chia-tai-load-balancer.md) — mục 8: ba chiến lược deploy, và vì sao rolling đòi API tương thích ngược
- [Bài 15 — HTTP khi vận hành](../../operation-system/phase-0/networking-tu-zero/15-http-khi-van-hanh.md) — retry storm, vì sao retry phải kèm backoff

---

## Tài liệu tự đọc

- [Kubernetes — Rolling updates & rollback](https://kubernetes.io/docs/tutorials/kubernetes-basics/update/update-intro/)
- [Argo CD — Getting started](https://argo-cd.readthedocs.io/en/stable/getting_started/)
- [Trivy](https://trivy.dev/) — quét lỗ hổng image
- [GitLab — Environments and deployments](https://docs.gitlab.com/ee/ci/environments/)

---

## Tự đánh giá

- [ ] Push code → vài phút sau staging đã chạy bản mới, không đụng tay
- [ ] `kubectl get deployment -o yaml | grep image:` — thấy **SHA**, không phải `latest`
- [ ] Bạn đã deploy một bản **cố tình hỏng** rồi rollback thành công — có ghi lại mất bao lâu
- [ ] Production cần bấm nút mới deploy
- [ ] Pipeline fail khi test fail
- [ ] Bạn biết đang chạy **đúng commit nào** trên production, tra được trong 30 giây

---

## Nhật ký

`NHAT-KY.md`
